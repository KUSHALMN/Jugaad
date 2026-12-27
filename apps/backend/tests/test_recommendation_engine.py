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
from routers import workers as workers_router  # noqa: E402
from services.recommendation_engine import (  # noqa: E402
    bayesian_rating,
    distance_decay_score,
    experience_score,
    price_fairness_score,
    recommend_workers,
    skill_match_score,
)


def test_bayesian_rating_prevents_small_sample_bias():
    one_job_five_star = bayesian_rating(5.0, 1)
    pro_four_nine = bayesian_rating(4.9, 200)
    assert pro_four_nine > one_job_five_star


def test_distance_decay_and_experience_curves():
    assert distance_decay_score(0.5) > distance_decay_score(5.0)
    assert distance_decay_score(None) == 0.35
    assert experience_score(0) == 0.0
    assert experience_score(500) == 1.0
    assert price_fairness_score(180, median_rate=200) == 1.0
    assert price_fairness_score(400, median_rate=200) < 0.5
    assert skill_match_score(["electrician"], "Electrician") == 1.0
    assert skill_match_score(["ac repair"], "ac") == 0.72


def test_recommend_workers_affinity_and_diversity():
    workers = [
        {
            "id": "w1",
            "name": "Ravi Elec",
            "skills": ["electrician"],
            "rating": 4.9,
            "total_jobs": 180,
            "hourly_rate": 200,
            "lat": 12.305,
            "lng": 76.645,
            "is_online": True,
            "face_verified": True,
            "id_verified": True,
        },
        {
            "id": "w2",
            "name": "Sunil Elec",
            "skills": ["electrician"],
            "rating": 4.85,
            "total_jobs": 150,
            "hourly_rate": 210,
            "lat": 12.306,
            "lng": 76.646,
            "is_online": True,
            "face_verified": True,
            "id_verified": True,
        },
        {
            "id": "w3",
            "name": "Manju Plumb",
            "skills": ["plumber"],
            "rating": 4.8,
            "total_jobs": 140,
            "hourly_rate": 200,
            "lat": 12.307,
            "lng": 76.647,
            "is_online": True,
            "face_verified": True,
            "id_verified": True,
        },
    ]

    ranked = recommend_workers(
        workers,
        user_lat=12.304,
        user_lng=76.644,
        service_type="",
        diversify=True,
    )
    assert len(ranked) == 3
    assert ranked[0]["id"] == "w1"
    # Diversity re-ranking should surface plumber in slot 2 before 2nd electrician
    assert ranked[1]["id"] == "w3"
    assert "Face ID Verified" in ranked[0]["recommendation_reasons"]

    # Repeat-hire affinity boosts previously loved worker to #1
    personalized = recommend_workers(
        workers,
        user_lat=12.304,
        user_lng=76.644,
        service_type="electrician",
        past_worker_ratings={"w2": 5.0},
        diversify=False,
    )
    assert personalized[0]["id"] == "w2"
    assert "Previously Hired" in personalized[0]["recommendation_reasons"]


class _FakeQuery:
    def __init__(self, rows):
        self._rows = rows

    def select(self, *args, **kwargs):
        return self

    def eq(self, *args, **kwargs):
        return self

    def limit(self, *args, **kwargs):
        return self

    def execute(self):
        return SimpleNamespace(data=self._rows)


class _FakeSupabase:
    def __init__(self, tables):
        self._tables = tables

    def table(self, name):
        return _FakeQuery(self._tables.get(name, []))


def test_recommended_workers_api_contract(monkeypatch):
    monkeypatch.setattr(
        workers_router,
        "supabase",
        _FakeSupabase(
            {
                "workers": [
                    {
                        "id": "w-api-1",
                        "name": "Kiran Tech",
                        "status": "approved",
                        "phone": "+919845011223",
                        "skills": ["plumber"],
                        "rating": 4.9,
                        "total_jobs": 120,
                        "hourly_rate": 200,
                        "lat": 12.305,
                        "lng": 76.645,
                        "is_online": True,
                        "face_verified": True,
                        "documents": [{"name": "aadhaar", "url": "secret"}],
                        "id_document_url": "https://secret/id.png",
                        "face_hash": "deadbeefhash",
                        "fcm_token": "secret-fcm",
                        "rejection_reason": "internal note",
                    }
                ],
                "reviews": [],
            }
        ),
    )

    client = TestClient(main.app)
    resp = client.get("/v1/workers/recommended?lat=12.304&lng=76.644&service_type=plumber&limit=5")
    assert resp.status_code == 200
    assert resp.headers.get("cache-control") == "public, max-age=15"
    body = resp.json()
    assert body["algorithm"] == "hybrid_bayesian_v2"
    assert body["personalized"] is False
    assert body["total"] == 1
    first = body["workers"][0]
    assert "recommendation_score" in first
    assert "recommendation_reasons" in first
    assert "confidence" in first
    assert "updated_at" not in first
    for leaked in (
        "documents",
        "id_document_url",
        "face_hash",
        "fcm_token",
        "rejection_reason",
        "phone",
        "lat",
        "lng",
        "location",
    ):
        assert leaked not in first
    assert "phone_masked" in first


def test_recommended_never_falls_back_to_unapproved_or_suspended(monkeypatch):
    monkeypatch.setattr(
        workers_router,
        "supabase",
        _FakeSupabase(
            {
                "workers": [
                    {"id": "w-rej", "name": "Rejected", "status": "rejected", "skills": ["plumber"]},
                    {"id": "w-sus", "name": "Suspended", "status": "approved", "suspended": True, "skills": ["plumber"]},
                    {"id": "w-pen", "name": "Pending", "approval_status": "pending", "skills": ["plumber"]},
                ],
                "reviews": [],
            }
        ),
    )
    client = TestClient(main.app)
    resp = client.get("/v1/workers/recommended?service_type=plumber")
    assert resp.status_code == 200
    assert resp.json()["total"] == 0
    assert resp.json()["workers"] == []


def test_recommended_uses_verified_token_not_query_user_id(monkeypatch):
    seen_tables = []

    class _TrackingQuery(_FakeQuery):
        def __init__(self, name, rows):
            super().__init__(rows)
            self._name = name

        def maybe_single(self):
            self._single = True
            return self

        def execute(self):
            if getattr(self, "_single", False) and isinstance(self._rows, list):
                return SimpleNamespace(data=self._rows[0] if self._rows else None)
            return SimpleNamespace(data=self._rows)

        def eq(self, col, val):
            seen_tables.append((self._name, col, val))
            return self

    class _TrackingSupabase:
        def __init__(self, tables):
            self._tables = tables

        def table(self, name):
            return _TrackingQuery(name, self._tables.get(name, []))

    monkeypatch.setattr(
        workers_router,
        "supabase",
        _TrackingSupabase(
            {
                "workers": [
                    {
                        "id": "w1",
                        "name": "Pro",
                        "status": "approved",
                        "skills": ["AC Service"],
                        "rating": 4.8,
                        "total_jobs": 50,
                        "is_online": False,
                        "is_available": True,
                        "location": "POINT(76.645 12.305)",
                    }
                ],
                "users": [{"id": "internal-u-99", "firebase_uid": "fb-uid-1"}],
                "reviews": [{"reviewee_id": "w1", "rating": 5.0}],
            }
        ),
    )

    client = TestClient(main.app)
    # Guest passing ?user_id=victim must NOT trigger reviews lookup
    guest_resp = client.get("/v1/workers/recommended?user_id=victim&service_type=ac_service&lat=12.304&lng=76.644")
    assert guest_resp.status_code == 200
    assert guest_resp.headers.get("cache-control") == "public, max-age=15"
    assert not any(t == "reviews" for t, _, _ in seen_tables)
    guest_w = guest_resp.json()["workers"][0]
    # WKT POINT parsed for distance, offline+available not marked online, ac_service == "AC Service"
    assert guest_w["distance_km"] is not None
    assert guest_w["score_breakdown"]["availability"] == 0.35
    assert "Online Now" not in guest_w["recommendation_reasons"]
    assert guest_w["score_breakdown"]["skill_match"] == 1.0

    # Signed-in user gets private Cache-Control and uses internal users.id from token
    main.app.dependency_overrides[workers_router.get_optional_firebase_uid] = lambda: "fb-uid-1"
    try:
        auth_resp = client.get("/v1/workers/recommended?user_id=victim&service_type=ac_service&lat=12.304&lng=76.644")
        assert auth_resp.status_code == 200
        assert auth_resp.headers.get("cache-control") == "private, max-age=15"
        assert ("reviews", "reviewer_id", "internal-u-99") in seen_tables
        assert not any(val == "victim" for _, _, val in seen_tables)
    finally:
        main.app.dependency_overrides.pop(workers_router.get_optional_firebase_uid, None)


def test_wkb_point_parsing_and_put_me_blocks_protected_fields(monkeypatch):
    import struct
    from services.recommendation_engine import parse_wkb_point

    # Build EWKB hex for POINT(76.645 12.305) with SRID 4326
    ewkb = struct.pack("<BII2d", 1, 0x20000001, 4326, 76.645, 12.305).hex()
    lat, lng = parse_wkb_point(ewkb)
    assert abs(lat - 12.305) < 1e-6
    assert abs(lng - 76.645) < 1e-6

    captured_updates = []

    class _UpdateQuery:
        def __init__(self, name, rows):
            self._name = name
            self._rows = rows

        def select(self, *args, **kwargs):
            return self

        def eq(self, *args, **kwargs):
            return self

        def maybe_single(self):
            self._single = True
            return self

        def execute(self):
            if getattr(self, "_single", False) and isinstance(self._rows, list):
                return SimpleNamespace(data=self._rows[0] if self._rows else None)
            return SimpleNamespace(data=self._rows)

        def update(self, payload):
            captured_updates.append((self._name, payload))
            return self

        def insert(self, payload):
            captured_updates.append((self._name, payload))
            return self

        def or_(self, *args, **kwargs):
            return self

        def execute(self):
            return SimpleNamespace(data=self._rows[0] if isinstance(self._rows, list) and self._rows else self._rows)

    class _UpdateSupabase:
        def table(self, name):
            if name == "users":
                return _UpdateQuery(name, [{"id": "w-self"}])
            return _UpdateQuery(name, [])

    monkeypatch.setattr(workers_router, "supabase", _UpdateSupabase())
    main.app.dependency_overrides[workers_router.verify_firebase_token] = lambda: "fb-self"
    try:
        client = TestClient(main.app)
        resp = client.put(
            "/v1/workers/me",
            json={
                "bio": "Updated bio",
                "id_verified": True,
                "face_verified": True,
                "last_strike_at": "2020-01-01T00:00:00Z",
            },
        )
        assert resp.status_code == 200
        _, upd = [x for x in captured_updates if x[0] == "workers"][0]
        assert upd["bio"] == "Updated bio"
        for blocked in ("id_verified", "face_verified", "last_strike_at"):
            assert blocked not in upd

        captured_updates.clear()
        fv_resp = client.post(
            "/v1/workers/me/face-verification",
            json={
                "face_photo_url": "https://cdn.example/selfie.jpg",
                "face_hash": "abc123",
                "live_verified": True,
            },
        )
        assert fv_resp.status_code == 200
        for tbl, payload in captured_updates:
            if tbl == "worker_face_verifications":
                assert payload["live_verified"] is False
            if tbl == "workers":
                assert payload["face_verified"] is False
                assert "id_document_url" not in payload
    finally:
        main.app.dependency_overrides.pop(workers_router.verify_firebase_token, None)


def test_v2_freshness_reliability_load_balance_and_urgency():
    from datetime import datetime, timedelta, timezone
    from services.recommendation_engine import (
        freshness_score,
        reliability_score,
        workload_penalty,
    )

    now = datetime(2026, 12, 25, 18, 0, tzinfo=timezone.utc)
    assert freshness_score((now - timedelta(minutes=5)).isoformat(), now=now) == 1.0
    assert freshness_score((now - timedelta(hours=12)).isoformat(), now=now) < 0.6
    assert freshness_score(None, now=now) == 0.5

    assert reliability_score(0, cancelled_jobs=0) == 0.85
    assert reliability_score(50, cancelled_jobs=1) > reliability_score(5, cancelled_jobs=5)
    assert workload_penalty(0) == 0.0
    assert workload_penalty(2) > workload_penalty(1)

    close_online = {
        "id": "fast-near",
        "name": "Near Pro",
        "skills": ["electrician"],
        "rating": 4.5,
        "total_jobs": 30,
        "hourly_rate": 250,
        "lat": 12.305,
        "lng": 76.645,
        "is_online": True,
        "last_seen_at": (now - timedelta(minutes=3)).isoformat(),
        "id_verified": True,
        "face_verified": True,
    }
    far_offline = {
        "id": "slow-far",
        "name": "Far Pro",
        "skills": ["electrician"],
        "rating": 4.95,
        "total_jobs": 250,
        "hourly_rate": 180,
        "lat": 12.390,
        "lng": 76.720,
        "is_online": False,
        "last_seen_at": (now - timedelta(hours=48)).isoformat(),
        "active_jobs": 2,
        "id_verified": True,
        "face_verified": True,
    }

    urgent_ranked = recommend_workers(
        [far_offline, close_online],
        user_lat=12.304,
        user_lng=76.644,
        service_type="electrician",
        urgent=True,
        now=now,
    )
    assert urgent_ranked[0]["id"] == "fast-near"
    assert "Fastest Dispatch" in urgent_ranked[0]["recommendation_reasons"]
    assert urgent_ranked[0]["confidence"] == "high"
    assert urgent_ranked[1]["score_breakdown"]["load_penalty"] > 0


def test_postgis_rpc_job_enrichment_bbox_and_feedback_events(monkeypatch):
    # 1. PostGIS ST_DWithin RPC preferred path
    rpc_calls = []

    class _RpcQuery:
        def __init__(self, data):
            self._data = data

        def execute(self):
            return SimpleNamespace(data=self._data)

    class _RpcSupabase:
        def rpc(self, fn_name, params):
            rpc_calls.append((fn_name, params))
            return _RpcQuery([
                {
                    "id": "w-rpc-1",
                    "name": "RPC Pro",
                    "status": "approved",
                    "skills": ["plumber"],
                    "rating": 4.9,
                    "total_jobs": 80,
                    "hourly_rate": 200,
                    "is_online": True,
                    "id_verified": True,
                    "face_verified": True,
                    "distance_km": 1.1,
                    "active_jobs": 1,
                    "cancelled_jobs": 2,
                }
            ])

        def table(self, name):
            return _FakeQuery([])

    monkeypatch.setattr(workers_router, "supabase", _RpcSupabase())
    client = TestClient(main.app)
    resp = client.get("/v1/workers/recommended?lat=12.304&lng=76.644&radius_km=12&service_type=plumber")
    assert resp.status_code == 200
    body = resp.json()
    assert body["retrieval"] == "postgis_st_dwithin"
    assert rpc_calls[0][0] == "recommend_nearby_workers"
    assert rpc_calls[0][1]["radius_meters"] == 12000.0
    assert body["workers"][0]["score_breakdown"]["load_penalty"] == 0.06

    # 2. Direct fallback uses bbox prefilter AND hydrates real active/cancelled jobs
    bbox_ops = []
    inserted_events = []

    class _RichQuery:
        def __init__(self, name, rows):
            self._name = name
            self._rows = rows
            self._single = False

        def select(self, *args, **kwargs):
            return self

        def or_(self, *args, **kwargs):
            return self

        def ilike(self, *args, **kwargs):
            return self

        def gte(self, col, val):
            bbox_ops.append(("gte", col, val))
            return self

        def lte(self, col, val):
            bbox_ops.append(("lte", col, val))
            return self

        def in_(self, *args, **kwargs):
            return self

        def eq(self, *args, **kwargs):
            return self

        def maybe_single(self):
            self._single = True
            return self

        def limit(self, *args, **kwargs):
            return self

        def insert(self, payload):
            inserted_events.append((self._name, payload))
            return self

        def execute(self):
            if self._single and isinstance(self._rows, list):
                return SimpleNamespace(data=self._rows[0] if self._rows else None)
            return SimpleNamespace(data=self._rows)

    class _RichSupabase:
        def table(self, name):
            if name == "workers":
                return _RichQuery(name, [
                    {
                        "id": "w-bb-1",
                        "name": "BBox Pro",
                        "status": "approved",
                        "skills": ["plumber"],
                        "rating": 4.8,
                        "total_jobs": 40,
                        "hourly_rate": 200,
                        "lat": 12.305,
                        "lng": 76.645,
                        "is_online": True,
                        "id_verified": True,
                    }
                ])
            if name == "jobs":
                return _RichQuery(name, [
                    {"worker_id": "w-bb-1", "status": "in_progress"},
                    {"worker_id": "w-bb-1", "status": "accepted"},
                    {"worker_id": "w-bb-1", "status": "cancelled"},
                ])
            if name == "users":
                return _RichQuery(name, [{"id": "u-auth-7"}])
            return _RichQuery(name, [])

    monkeypatch.setattr(workers_router, "supabase", _RichSupabase())
    bb_resp = client.get("/v1/workers/recommended?lat=12.304&lng=76.644&radius_km=10&service_type=plumber")
    assert bb_resp.status_code == 200
    bb_body = bb_resp.json()
    assert bb_body["retrieval"] == "bbox_prefilter"
    assert any(op == "gte" and col == "lat" for op, col, _ in bbox_ops)
    assert any(op == "lte" and col == "lng" for op, col, _ in bbox_ops)
    # 2 active jobs -> load_penalty = 0.12
    assert bb_body["workers"][0]["score_breakdown"]["load_penalty"] == 0.12

    # 3. Feedback loop event logging derives user_id from token & validates event_type
    bad_ev = client.post(
        "/v1/workers/recommendation-events",
        json={"events": [{"worker_id": "w-bb-1", "event_type": "hack", "session_id": "s1"}]},
    )
    assert bad_ev.status_code == 400

    main.app.dependency_overrides[workers_router.get_optional_firebase_uid] = lambda: "fb-u-7"
    try:
        good_ev = client.post(
            "/v1/workers/recommendation-events",
            json={
                "events": [
                    {
                        "worker_id": "w-bb-1",
                        "event_type": "impression",
                        "session_id": "sess-123",
                        "service_type": "plumber",
                        "rank_position": 0,
                        "recommendation_score": 88.5,
                        "urgent": True,
                    },
                    {
                        "worker_id": "w-bb-1",
                        "event_type": "booking",
                        "session_id": "sess-123",
                        "service_type": "plumber",
                        "rank_position": 0,
                    },
                ]
            },
        )
        assert good_ev.status_code == 200
        assert good_ev.json()["logged"] == 2
        tbl, rows = inserted_events[0]
        assert tbl == "recommendation_events"
        assert rows[0]["user_id"] == "u-auth-7"
        assert rows[1]["event_type"] == "booking"
        assert rows[0]["urgent"] is True
    finally:
        main.app.dependency_overrides.pop(workers_router.get_optional_firebase_uid, None)
