import os
import pathlib
import re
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
from routers import admin as admin_router  # noqa: E402
from routers import spare_parts as spare_parts_router  # noqa: E402


def test_no_router_uses_select_star():
    routers_dir = pathlib.Path(BACKEND_DIR) / "routers"
    offenders = []
    for f in routers_dir.glob("*.py"):
        txt = f.read_text(encoding="utf-8", errors="ignore")
        matches = re.findall(r'select\(\s*["\']\*["\']\s*\)', txt)
        if matches:
            offenders.append((f.name, len(matches)))
    assert offenders == [], f"Unexpected select('*') found: {offenders}"


def test_spare_parts_enforces_worker_and_customer_authorization(monkeypatch):
    class _FakeQuery:
        def __init__(self, rows):
            self._rows = rows
            self._single = False

        def select(self, *args, **kwargs):
            return self

        def eq(self, *args, **kwargs):
            return self

        def maybe_single(self):
            self._single = True
            return self

        def execute(self):
            if self._single and isinstance(self._rows, list):
                return SimpleNamespace(data=self._rows[0] if self._rows else None)
            return SimpleNamespace(data=self._rows)

    class _FakeSupabase:
        def table(self, name):
            if name == "jobs":
                return _FakeQuery([
                    {
                        "id": "job-1",
                        "employer_id": "cust-1",
                        "worker_id": "work-1",
                        "status": "in_progress",
                        "amount": 300,
                    }
                ])
            if name == "users":
                return _FakeQuery([{"id": "intruder-99"}])
            return _FakeQuery([])

    monkeypatch.setattr(spare_parts_router, "supabase", _FakeSupabase())
    main.app.dependency_overrides[spare_parts_router.verify_firebase_token] = lambda: "fb-intruder"
    try:
        client = TestClient(main.app)
        add_resp = client.post(
            "/v1/jobs/job-1/spare-parts",
            json={"name": "Capacitor", "price": 150},
        )
        assert add_resp.status_code == 403

        resp = client.patch(
            "/v1/jobs/job-1/spare-parts/part-1/respond",
            json={"action": "approve"},
        )
        assert resp.status_code == 403
    finally:
        main.app.dependency_overrides.pop(spare_parts_router.verify_firebase_token, None)


def test_admin_recommendation_funnel_computes_ctr_and_conversion(monkeypatch):
    class _FunnelQuery:
        def select(self, *args, **kwargs):
            return self

        def gte(self, *args, **kwargs):
            return self

        def limit(self, *args, **kwargs):
            return self

        def execute(self):
            return SimpleNamespace(data=[
                {"event_type": "impression", "service_type": "plumber"},
                {"event_type": "impression", "service_type": "plumber"},
                {"event_type": "impression", "service_type": "electrician"},
                {"event_type": "impression", "service_type": "electrician"},
                {"event_type": "tap", "service_type": "plumber"},
                {"event_type": "tap", "service_type": "electrician"},
                {"event_type": "booking", "service_type": "plumber"},
            ])

    class _FunnelSupabase:
        def table(self, name):
            return _FunnelQuery()

    monkeypatch.setattr(admin_router, "supabase", _FunnelSupabase())
    main.app.dependency_overrides[admin_router.verify_admin] = lambda: "admin-1"
    try:
        client = TestClient(main.app)
        resp = client.get("/v1/admin/recommendation-funnel?days=7")
        assert resp.status_code == 200
        body = resp.json()
        assert body["impressions"] == 4
        assert body["taps"] == 2
        assert body["bookings"] == 1
        assert body["ctr_pct"] == 50.0
        assert body["booking_conversion_pct"] == 50.0
        assert body["by_service"]["plumber"]["bookings"] == 1
    finally:
        main.app.dependency_overrides.pop(admin_router.verify_admin, None)
