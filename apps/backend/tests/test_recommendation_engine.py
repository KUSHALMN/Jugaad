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
                    }
                ],
                "reviews": [],
            }
        ),
    )

    client = TestClient(main.app)
    resp = client.get("/v1/workers/recommended?lat=12.304&lng=76.644&service_type=plumber&limit=5")
    assert resp.status_code == 200
    body = resp.json()
    assert body["algorithm"] == "hybrid_bayesian_v1"
    assert body["total"] == 1
    first = body["workers"][0]
    assert "recommendation_score" in first
    assert "recommendation_reasons" in first
    assert "documents" not in first
    assert "phone" not in first
    assert "phone_masked" in first
