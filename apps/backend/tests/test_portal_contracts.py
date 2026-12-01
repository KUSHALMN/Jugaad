import os
import sys
from types import SimpleNamespace
from unittest.mock import MagicMock

import pytest
from fastapi import BackgroundTasks, HTTPException
from fastapi.testclient import TestClient
from pydantic import ValidationError

BACKEND_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
if BACKEND_DIR not in sys.path:
    sys.path.insert(0, BACKEND_DIR)

# In CI environments without firebase-credentials.json, pre-initialize a default
# Firebase app so shared.firebase_init skips credential file lookup.
import firebase_admin  # noqa: E402
if not firebase_admin._apps:
    firebase_admin.initialize_app()

import main  # noqa: E402
from routers import admin as admin_router  # noqa: E402
from routers import jobs as jobs_router  # noqa: E402
from shared import auth as shared_auth  # noqa: E402
from shared.auth import verify_admin_user, verify_firebase_token  # noqa: E402
from shared.models import CreateJobRequest  # noqa: E402


class _FakeQuery:
    """Minimal chainable Supabase table query stub for contract tests."""

    def __init__(self, data=None, count=None, on_update=None):
        self._data = data
        self._count = count
        self._on_update = on_update

    def select(self, *args, **kwargs):
        return self

    def insert(self, payload, *args, **kwargs):
        return self

    def update(self, payload, *args, **kwargs):
        if self._on_update is not None:
            self._on_update(payload)
        return self

    def eq(self, *args, **kwargs):
        return self

    def or_(self, *args, **kwargs):
        return self

    def order(self, *args, **kwargs):
        return self

    def limit(self, *args, **kwargs):
        return self

    def range(self, *args, **kwargs):
        return self

    def in_(self, *args, **kwargs):
        return self

    def maybe_single(self):
        return self

    def execute(self):
        return SimpleNamespace(data=self._data, count=self._count)


def test_create_job_request_validation():
    req = CreateJobRequest(
        skill="Electrician",
        lat=12.2958,
        lng=76.6394,
        description="Main MCB keeps tripping every 10 minutes",
        urgency="now",
        job_type="emergency",
        diagnosis_video_url="https://example.supabase.co/storage/v1/object/public/diagnosis-videos/clip.mp4",
    )
    assert req.skill == "electrician"
    assert req.diagnosis_video_url.endswith("clip.mp4")

    with pytest.raises(ValidationError):
        CreateJobRequest(
            skill="electrician",
            lat=12.2958,
            lng=76.6394,
            description="Too short",
            urgency="now",
        )


def test_create_job_persists_diagnosis_video_url(monkeypatch):
    update_payloads = []

    class _FakeSupabase:
        def table(self, name):
            if name == "users":
                return _FakeQuery(data={"id": "user-uuid-1"})
            if name == "jobs":
                return _FakeQuery(data=[{"id": "job-1"}], on_update=update_payloads.append)
            return _FakeQuery(data=[])

    monkeypatch.setattr(jobs_router, "supabase", _FakeSupabase())

    req = CreateJobRequest(
        skill="plumber",
        lat=12.2958,
        lng=76.6394,
        description="Kitchen sink pipe leaking continuously under cabinet",
        urgency="now",
        job_type="emergency",
        service_fee_type="emergency",
        surcharge_amount=99.0,
        diagnosis_video_url="https://example.supabase.co/storage/v1/object/public/diagnosis-videos/sink.mp4",
    )

    result = jobs_router.create_job(req, BackgroundTasks(), uid="firebase-uid-1")
    assert result["status"] == "ok"
    assert any(
        p.get("diagnosis_video_url")
        == "https://example.supabase.co/storage/v1/object/public/diagnosis-videos/sink.mp4"
        for p in update_payloads
    )


def test_admin_users_enrichment_contract(monkeypatch):
    sample_users = [
        {
            "id": "u-1",
            "name": "Asha Rao",
            "phone": "+919900112233",
            "battery_level": 78,
            "network_mode": "5G",
            "behavior_pattern": "weekend_emergency_booker",
            "cookie_profile": {"preferred_city": "Mysuru", "theme": "light"},
        }
    ]
    sample_jobs = [
        {
            "id": "j-101",
            "employer_id": "u-1",
            "skill_required": "electrician",
            "status": "completed",
            "amount": 350,
            "created_at": "2026-11-27T08:00:00Z",
        }
    ]

    class _FakeSupabase:
        def table(self, name):
            if name == "users":
                return _FakeQuery(data=sample_users)
            if name == "jobs":
                return _FakeQuery(data=sample_jobs)
            return _FakeQuery(data=[])

    monkeypatch.setattr(admin_router, "supabase", _FakeSupabase())
    main.app.dependency_overrides[admin_router.verify_admin] = lambda: "admin-1"
    try:
        client = TestClient(main.app)
        resp = client.get("/v1/admin/users")
    finally:
        main.app.dependency_overrides.clear()

    assert resp.status_code == 200
    body = resp.json()
    assert len(body["users"]) == 1
    user = body["users"][0]
    assert user["battery_level"] == 78
    assert user["network_mode"] == "5G"
    assert user["behavior_pattern"] == "weekend_emergency_booker"
    assert user["cookie_profile"] == {"preferred_city": "Mysuru", "theme": "light"}
    assert len(user["recent_jobs"]) == 1
    assert user["recent_jobs"][0]["id"] == "j-101"


def test_health_and_dashboard_stats_contracts(monkeypatch):
    main._STATS_CACHE["data"] = None
    main._STATS_CACHE["timestamp"] = 0.0

    mock_sb = MagicMock()
    mock_sb.table.side_effect = lambda name: _FakeQuery(
        data=[] if name == "jobs" else None,
        count=12 if name == "users" else 5 if name == "workers" else 0,
    )
    monkeypatch.setattr(main, "supabase", mock_sb)

    client = TestClient(main.app)

    health_resp = client.get("/health")
    assert health_resp.status_code == 200
    health_data = health_resp.json()
    assert health_data["status"] == "ok"
    for key in ("timestamp", "env", "sms_mode", "queue_mode"):
        assert key in health_data

    # Unauthenticated request in non-local mode must be rejected (401)
    monkeypatch.setattr(shared_auth, "_IS_LOCAL", False)
    unauth_resp = client.get("/v1/admin/dashboard/stats")
    assert unauth_resp.status_code == 401

    main.app.dependency_overrides[verify_admin_user] = lambda: "admin-1"
    try:
        stats_resp = client.get("/v1/admin/dashboard/stats")
    finally:
        main.app.dependency_overrides.clear()
    assert stats_resp.status_code == 200
    stats_data = stats_resp.json()
    for key in (
        "usersCount",
        "workersCount",
        "pendingWorkers",
        "emergencyRequestsCount",
        "emergencyAcceptanceRate",
        "emergencyCompletionRate",
        "emergencyAvgResponseTime",
        "emergencyAvgArrivalTime",
        "emergencyRevenue",
    ):
        assert key in stats_data


def test_start_and_complete_pin_verification(monkeypatch):
    job_row = {
        "id": "job-pin-1",
        "worker_id": "worker-uuid-1",
        "employer_id": "cust-uuid-1",
        "status": "accepted",
        "start_pin": "4321",
        "completion_pin": "8765",
        "payment_status": "escrowed",
    }
    updates = []

    class _PinFakeSupabase:
        def table(self, name):
            if name == "users":
                return _FakeQuery(data={"id": "worker-uuid-1", "role": "worker"})
            if name == "jobs":
                return _FakeQuery(data=job_row, on_update=updates.append)
            return _FakeQuery(data=[])

    monkeypatch.setattr(jobs_router, "supabase", _PinFakeSupabase())
    monkeypatch.setattr(jobs_router.redis_client, "get_state", lambda *a, **kw: None)
    monkeypatch.setattr(jobs_router.redis_client, "incr_state", lambda *a, **kw: 1)
    monkeypatch.setattr(jobs_router.redis_client, "delete_state", lambda *a, **kw: None)

    # Wrong start PIN -> HTTP 400
    with pytest.raises(HTTPException) as exc:
        jobs_router.start_job_with_pin("job-pin-1", jobs_router.PinVerifyRequest(pin="0000"), uid="w-fb-1")
    assert exc.value.status_code == 400

    # Valid start PIN -> in_progress
    res_start = jobs_router.start_job_with_pin("job-pin-1", jobs_router.PinVerifyRequest(pin=" 4321 "), uid="w-fb-1")
    assert res_start["status"] == "ok"
    assert any(u.get("status") == "in_progress" for u in updates)

    # Wrong completion PIN -> HTTP 400
    job_row["status"] = "in_progress"
    with pytest.raises(HTTPException) as exc_comp:
        jobs_router.complete_job_with_pin("job-pin-1", jobs_router.PinVerifyRequest(pin="1111"), uid="w-fb-1")
    assert exc_comp.value.status_code == 400

    # Valid completion PIN -> completed & escrowed payment released
    res_comp = jobs_router.complete_job_with_pin("job-pin-1", jobs_router.PinVerifyRequest(pin="8765"), uid="w-fb-1")
    assert res_comp["status"] == "completed"
    assert any(u.get("status") == "completed" and u.get("payment_status") == "released" for u in updates)


def test_platform_config_exposes_all_admin_rules_and_enforces_maintenance(monkeypatch):
    from core import platform_rules

    platform_rules.invalidate_platform_config_cache()
    sample_row = {
        "id": 1,
        "surge_fee": 75.0,
        "surge_multiplier": 1.5,
        "dispatch_radius_km": 7.0,
        "expanded_radius_km": 12.0,
        "sms_mode": "sandbox",
        "websockets_sync": True,
        "system_load": "high",
        "maintenance_mode": True,
        "min_base_fare": 199.0,
        "cancellation_fee": 60.0,
        "auto_assign": True,
        "otp_bypass": False,
        "updated_at": "2026-11-30T10:00:00Z",
    }
    monkeypatch.setattr(platform_rules, "supabase", SimpleNamespace(table=lambda *_: _FakeQuery(data=sample_row)))

    client = TestClient(main.app)
    resp = client.get("/v1/platform/config")
    assert resp.status_code == 200
    data = resp.json()
    for key in (
        "surge_fee",
        "surge_multiplier",
        "dispatch_radius_km",
        "expanded_radius_km",
        "maintenance_mode",
        "min_base_fare",
        "cancellation_fee",
        "auto_assign",
        "otp_bypass",
    ):
        assert key in data
    assert data["maintenance_mode"] is True
    assert data["surge_multiplier"] == 1.5

    req = CreateJobRequest(
        skill="electrician",
        lat=12.2958,
        lng=76.6394,
        description="Ceiling fan regulator spark and smell in bedroom",
        urgency="now",
    )
    with pytest.raises(HTTPException) as exc:
        jobs_router.create_job(req, BackgroundTasks(), uid="firebase-uid-1")
    assert exc.value.status_code == 503


def test_workers_radius_reads_live_platform_config(monkeypatch):
    from routers import workers as workers_router
    from core import platform_rules

    monkeypatch.setattr(
        platform_rules,
        "get_live_platform_config",
        lambda: {"dispatch_radius_km": 8.5, "expanded_radius_km": 15.0},
    )
    default_km, expanded_km = workers_router._get_radius_config()
    assert default_km == 8.5
    assert expanded_km == 15.0
