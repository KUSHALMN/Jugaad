import os
import sys
from types import SimpleNamespace

from fastapi.testclient import TestClient

BACKEND_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
if BACKEND_DIR not in sys.path:
    sys.path.insert(0, BACKEND_DIR)

import firebase_admin  # noqa: E402
if not firebase_admin._apps:
    firebase_admin.initialize_app()

import main  # noqa: E402
from routers import jobs as jobs_router  # noqa: E402
from routers import workers as workers_router  # noqa: E402
from shared.auth import verify_firebase_token  # noqa: E402


class _FakeTableQuery:
    def __init__(self, table_name, storage):
        self._table_name = table_name
        self._storage = storage
        self._limit = None
        self._single_mode = False
        self._filters = {}

    def select(self, *args, **kwargs):
        return self

    def eq(self, col, val):
        self._filters[col] = val
        return self

    def or_(self, *args, **kwargs):
        return self

    def order(self, *args, **kwargs):
        return self

    def limit(self, val):
        self._limit = val
        return self

    def maybe_single(self):
        self._single_mode = True
        return self

    def insert(self, payload):
        self._storage["inserts"].append((self._table_name, payload))
        return self

    def update(self, payload):
        self._storage["updates"].append((self._table_name, payload))
        return self

    def execute(self):
        rows = self._storage["tables"].get(self._table_name, [])
        if self._filters and isinstance(rows, list):
            rows = [
                r for r in rows
                if all(str(r.get(k)) == str(v) for k, v in self._filters.items())
            ]
        if self._single_mode:
            data = rows[0] if isinstance(rows, list) and rows else (rows if isinstance(rows, dict) else None)
            return SimpleNamespace(data=data)
        if isinstance(rows, list) and self._limit is not None:
            rows = rows[: self._limit]
        return SimpleNamespace(data=rows)


class _FakeSupabase:
    def __init__(self, tables=None):
        self.storage = {
            "tables": tables or {},
            "inserts": [],
            "updates": [],
        }

    def table(self, name):
        return _FakeTableQuery(name, self.storage)


def test_save_and_get_worker_face_verification(monkeypatch):
    fake_db = _FakeSupabase(
        tables={
            "users": [{"id": "worker-uuid-1", "firebase_uid": "firebase-uid-1"}],
            "worker_face_verifications": [
                {
                    "id": "verif-1",
                    "worker_id": "worker-uuid-1",
                    "verification_type": "registration",
                    "face_photo_url": "https://cdn.example/face.jpg",
                    "face_hash": "a" * 64,
                }
            ],
        }
    )
    monkeypatch.setattr(workers_router, "supabase", fake_db)
    main.app.dependency_overrides[verify_firebase_token] = lambda: "firebase-uid-1"

    try:
        client = TestClient(main.app)
        resp = client.post(
            "/v1/workers/me/face-verification",
            json={
                "face_photo_url": "https://cdn.example/face.jpg",
                "aadhaar_document_url": "worker-verification/aadhaar.jpg",
                "face_hash": "a" * 64,
                "live_verified": True,
                "verification_type": "registration",
            },
        )
        assert resp.status_code == 200
        body = resp.json()
        assert body["status"] == "success"
        assert body["worker_id"] == "worker-uuid-1"
        assert body["face_hash"] == "a" * 64

        assert len(fake_db.storage["inserts"]) == 1
        table_name, inserted = fake_db.storage["inserts"][0]
        assert table_name == "worker_face_verifications"
        assert inserted["aadhaar_document_url"] == "worker-verification/aadhaar.jpg"
        assert len(fake_db.storage["updates"]) == 1
        assert fake_db.storage["updates"][0][0] == "workers"

        list_resp = client.get("/v1/workers/me/face-verifications?limit=5")
        assert list_resp.status_code == 200
        assert len(list_resp.json()["verifications"]) == 1
    finally:
        main.app.dependency_overrides.clear()


def test_save_job_arrival_selfie_enforces_worker_ownership(monkeypatch):
    fake_db = _FakeSupabase(
        tables={
            "users": [{"id": "worker-uuid-1", "firebase_uid": "firebase-uid-1"}],
            "jobs": [{"id": "job-101", "worker_id": "worker-uuid-1"}],
        }
    )
    monkeypatch.setattr(jobs_router, "supabase", fake_db)
    main.app.dependency_overrides[verify_firebase_token] = lambda: "firebase-uid-1"

    try:
        client = TestClient(main.app)
        ok_resp = client.post(
            "/v1/jobs/job-101/arrival-selfie",
            json={
                "face_photo_url": "https://cdn.example/arrival.jpg",
                "face_hash": "b" * 64,
                "verification_type": "job_arrival",
            },
        )
        assert ok_resp.status_code == 200
        assert ok_resp.json()["job_id"] == "job-101"
        assert ok_resp.json()["verification_match_status"] in (
            "verified_against_registered_profile",
            "live_checkin_only",
        )
        assert any(t == "worker_face_verifications" for t, _ in fake_db.storage["inserts"])
        assert any(t == "jobs" for t, _ in fake_db.storage["updates"])

        # Invalid SHA-256 face_hash must return 400
        bad_hash_resp = client.post(
            "/v1/jobs/job-101/arrival-selfie",
            json={
                "face_photo_url": "https://cdn.example/arrival.jpg",
                "face_hash": "not-a-valid-sha256",
            },
        )
        assert bad_hash_resp.status_code == 400

        # Different worker must get 403
        main.app.dependency_overrides[verify_firebase_token] = lambda: "other-worker"
        fake_db.storage["tables"]["users"] = [{"id": "other-uuid", "firebase_uid": "other-worker"}]
        forbidden_resp = client.post(
            "/v1/jobs/job-101/arrival-selfie",
            json={
                "face_photo_url": "https://cdn.example/arrival.jpg",
                "face_hash": "b" * 64,
            },
        )
        assert forbidden_resp.status_code == 403
    finally:
        main.app.dependency_overrides.clear()


def test_public_worker_profile_uses_ttl_cache(monkeypatch):
    workers_router._PUBLIC_PROFILE_CACHE.clear()
    fake_db = _FakeSupabase(
        tables={
            "workers": [
                {
                    "id": "worker-cache-1",
                    "name": "Ramesh",
                    "status": "approved",
                    "approval_status": "approved",
                    "phone": "+919845012345",
                    "face_photo_url": "https://cdn.example/face-cache.jpg",
                    "total_completed_jobs": 12,
                    "rating": 4.9,
                }
            ],
            "reviews": [],
        }
    )
    monkeypatch.setattr(workers_router, "supabase", fake_db)
    client = TestClient(main.app)

    r1 = client.get("/v1/workers/worker-cache-1/public-profile")
    assert r1.status_code == 200
    assert r1.headers.get("X-Profile-Cache") == "MISS"
    assert r1.headers.get("Cache-Control") == "public, max-age=30"
    assert r1.json()["profile_photo"] == "https://cdn.example/face-cache.jpg"

    r2 = client.get("/v1/workers/worker-cache-1/public-profile")
    assert r2.status_code == 200
    assert r2.headers.get("X-Profile-Cache") == "HIT"
    assert r2.json()["id"] == "worker-cache-1"
    workers_router._PUBLIC_PROFILE_CACHE.clear()
