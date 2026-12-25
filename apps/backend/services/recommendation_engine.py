"""
Hybrid Multi-Factor Worker Recommendation Engine for Jugaad.

Combines:
- Exponential distance decay (proximity / ETA fairness)
- Bayesian-smoothed rating (eliminates small-sample 1-job 5.0 bias)
- Log-scaled completed-job reliability & experience
- Price fairness relative to category median
- Live availability & skill relevance
- Trust verification boost (Aadhaar + Live Face ID)
- Personalized repeat-hire affinity from customer booking history
- Optional category diversity re-ranking when browsing "All"
"""

from __future__ import annotations

import math
import struct
from datetime import datetime, timezone
from typing import Any, Callable, Mapping, Sequence

try:
    from shared.geo import haversine_km
except ImportError:
    def haversine_km(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
        r = 6371.0
        d_lat = math.radians(lat2 - lat1)
        d_lon = math.radians(lon2 - lon1)
        a = (
            math.sin(d_lat / 2) ** 2
            + math.cos(math.radians(lat1))
            * math.cos(math.radians(lat2))
            * math.sin(d_lon / 2) ** 2
        )
        return 2 * r * math.asin(min(1.0, math.sqrt(a)))


DEFAULT_PRIOR_RATING = 4.35
DEFAULT_MIN_CONFIDENCE = 10.0
DEFAULT_DISTANCE_TAU_KM = 3.5
DEFAULT_JOB_SATURATION = 500
DEFAULT_MEDIAN_RATE = 200.0
DEFAULT_FRESHNESS_HALF_LIFE_HOURS = 12.0

# Normalized weights summing to 1.0 (before personalization bonus & workload penalty)
WEIGHTS: dict[str, float] = {
    "distance": 0.25,
    "rating": 0.21,
    "experience": 0.11,
    "skill_match": 0.13,
    "availability": 0.08,
    "freshness": 0.06,
    "reliability": 0.06,
    "price_fairness": 0.05,
    "trust": 0.05,
}

# Urgent / night-dispatch weights summing to 1.0 (prioritizes ETA & live presence)
WEIGHTS_URGENT: dict[str, float] = {
    "distance": 0.34,
    "rating": 0.15,
    "experience": 0.07,
    "skill_match": 0.12,
    "availability": 0.13,
    "freshness": 0.08,
    "reliability": 0.04,
    "price_fairness": 0.02,
    "trust": 0.05,
}


def freshness_score(
    last_seen: Any,
    *,
    now: datetime | None = None,
    half_life_hours: float = DEFAULT_FRESHNESS_HALF_LIFE_HOURS,
) -> float:
    """Exponential recency decay from last heartbeat/update timestamp in [0.0, 1.0]."""
    if not last_seen:
        return 0.5
    ts: datetime | None = None
    if isinstance(last_seen, datetime):
        ts = last_seen if last_seen.tzinfo else last_seen.replace(tzinfo=timezone.utc)
    elif isinstance(last_seen, str):
        try:
            parsed = datetime.fromisoformat(last_seen.strip().replace("Z", "+00:00"))
            ts = parsed if parsed.tzinfo else parsed.replace(tzinfo=timezone.utc)
        except ValueError:
            return 0.5
    if ts is None:
        return 0.5
    ref = now if now is not None else datetime.now(timezone.utc)
    age_hours = max(0.0, (ref - ts).total_seconds() / 3600.0)
    if age_hours <= 0.25:  # Active within last 15 minutes
        return 1.0
    return max(0.1, math.exp(-age_hours * math.log(2) / max(half_life_hours, 0.5)))


def reliability_score(
    completed_jobs: int,
    *,
    completion_rate: float | None = None,
    cancelled_jobs: int = 0,
) -> float:
    """Scores fulfillment reliability in [0.0, 1.0] with neutral prior for new workers."""
    if completion_rate is not None:
        return max(0.0, min(1.0, float(completion_rate)))
    total = max(0, completed_jobs) + max(0, cancelled_jobs)
    if total == 0:
        return 0.85
    # Smoothed with pseudo-count so 1 cancellation doesn't destroy a new worker
    return max(0.1, min(1.0, (completed_jobs + 4.0) / (total + 5.0)))


def workload_penalty(active_jobs: int) -> float:
    """Light penalty so busy workers don't crowd out idle nearby pros."""
    busy = max(0, active_jobs)
    if busy == 0:
        return 0.0
    return min(0.18, busy * 0.06)


def bayesian_rating(
    rating: float | None,
    completed_jobs: int,
    prior_mean: float = DEFAULT_PRIOR_RATING,
    min_confidence: float = DEFAULT_MIN_CONFIDENCE,
) -> float:
    """Computes Bayesian-smoothed rating so 5.0 (1 job) < 4.9 (200 jobs)."""
    v = max(0, completed_jobs)
    r = float(rating) if (rating is not None and rating > 0) else prior_mean
    return (v * r + min_confidence * prior_mean) / (v + min_confidence)


def distance_decay_score(
    distance_km: float | None,
    tau_km: float = DEFAULT_DISTANCE_TAU_KM,
) -> float:
    """Exponential decay favoring close workers: e^(-d / tau)."""
    if distance_km is None or distance_km < 0:
        return 0.35
    return math.exp(-distance_km / max(tau_km, 0.1))


def experience_score(
    completed_jobs: int,
    saturation: int = DEFAULT_JOB_SATURATION,
) -> float:
    """Log-scaled reliability score bounded in [0.0, 1.0]."""
    v = max(0, completed_jobs)
    return min(1.0, math.log1p(v) / math.log1p(max(saturation, 1)))


def price_fairness_score(
    hourly_rate: float | None,
    median_rate: float = DEFAULT_MEDIAN_RATE,
) -> float:
    """Scores price fairness around the category median, penalizing extreme spikes."""
    if hourly_rate is None or hourly_rate <= 0:
        return 0.75
    ratio = hourly_rate / max(median_rate, 1.0)
    if ratio <= 1.0:
        return 1.0
    # Gentle linear decay above median, floored at 0.2
    return max(0.2, 1.0 - (ratio - 1.0) * 0.65)


def _extract_skills(worker: Mapping[str, Any]) -> list[str]:
    skills: list[str] = []
    for key in ("skills", "specialities"):
        raw = worker.get(key)
        if isinstance(raw, list):
            skills.extend(str(item).strip().lower() for item in raw if str(item).strip())
        elif isinstance(raw, str) and raw.strip():
            skills.append(raw.strip().lower())
    for key in ("work_category", "category", "trade"):
        raw = worker.get(key)
        if raw:
            skills.append(str(raw).strip().lower())
    return list(dict.fromkeys(skills))


def _normalize_category_token(raw: str) -> str:
    return raw.strip().lower().replace("-", "_").replace(" ", "_")


def parse_wkb_point(wkb_val: Any) -> tuple[float | None, float | None]:
    """Parse lat, lng from PostGIS EWKB/WKB hex string or WKT POINT(lng lat)."""
    if not wkb_val or not isinstance(wkb_val, str):
        return None, None
    s = wkb_val.strip()
    if s.upper().startswith("POINT(") and s.endswith(")"):
        try:
            parts = s[6:-1].strip().split()
            if len(parts) >= 2:
                return float(parts[1]), float(parts[0])
        except (TypeError, ValueError):
            return None, None
    if len(s) < 42:
        return None, None
    try:
        data = bytes.fromhex(s)
        byte_order = "<" if data[0] == 1 else ">"
        geom_type = struct.unpack(f"{byte_order}I", data[1:5])[0]
        offset = 5
        if geom_type & 0x20000000:
            offset += 4
        lng, lat = struct.unpack(f"{byte_order}dd", data[offset : offset + 16])
        return lat, lng
    except Exception:
        return None, None


def skill_match_score(
    worker_skills: Sequence[str],
    target_skill: str | None,
    category_resolver: Callable[[str | None], tuple[str, bool]] | None = None,
) -> float:
    """Exact match = 1.0, substring/partial = 0.72, unspecified search = 0.8, miss = 0.25."""
    if not target_skill or target_skill.strip().lower() in ("", "all", "service"):
        return 0.8
    if category_resolver is not None:
        resolved_target, is_all = category_resolver(target_skill)
        if is_all or not resolved_target:
            return 0.8
        target = _normalize_category_token(resolved_target)
        norm_skills = []
        for s in worker_skills:
            res_s, s_is_all = category_resolver(s)
            norm_skills.append(_normalize_category_token(res_s if (res_s and not s_is_all) else s))
    else:
        target = _normalize_category_token(target_skill)
        norm_skills = [_normalize_category_token(s) for s in worker_skills]

    if any(s == target for s in norm_skills):
        return 1.0
    if any(target in s or s in target for s in norm_skills if s):
        return 0.72
    return 0.25


def _extract_coords(worker: Mapping[str, Any]) -> tuple[float | None, float | None]:
    for lat_k, lng_k in (("lat", "lng"), ("latitude", "longitude")):
        lat = worker.get(lat_k)
        lng = worker.get(lng_k)
        if lat is not None and lng is not None:
            try:
                return float(lat), float(lng)
            except (TypeError, ValueError):
                pass
    loc = worker.get("location")
    if loc is not None:
        return parse_wkb_point(loc)
    return None, None


def _safe_int(val: Any, default: int = 0) -> int:
    try:
        return max(0, int(float(val)))
    except (TypeError, ValueError):
        return default


def _safe_float(val: Any) -> float | None:
    if val is None:
        return None
    try:
        return float(val)
    except (TypeError, ValueError):
        return None


def _primary_category(worker: Mapping[str, Any]) -> str:
    skills = _extract_skills(worker)
    return skills[0] if skills else "general"


def score_worker(
    worker: Mapping[str, Any],
    *,
    user_lat: float | None = None,
    user_lng: float | None = None,
    service_type: str | None = None,
    median_rate: float = DEFAULT_MEDIAN_RATE,
    past_worker_ratings: Mapping[str, float] | None = None,
    category_resolver: Callable[[str | None], tuple[str, bool]] | None = None,
    urgent: bool = False,
    now: datetime | None = None,
) -> dict[str, Any]:
    """Scores a single worker and returns explainable breakdown + reason tags."""
    worker_id = str(worker.get("id") or worker.get("worker_id") or "")
    completed_jobs = _safe_int(
        worker.get("total_completed_jobs")
        or worker.get("total_jobs")
        or worker.get("totalJobsCompleted")
        or 0
    )
    cancelled_jobs = _safe_int(worker.get("cancelled_jobs") or 0)
    active_jobs = _safe_int(worker.get("active_jobs") or 0)
    raw_completion_rate = _safe_float(worker.get("completion_rate"))
    raw_rating = _safe_float(worker.get("rating"))
    hourly_rate = _safe_float(worker.get("hourly_rate") or worker.get("rate_per_hour"))
    w_lat, w_lng = _extract_coords(worker)

    dist_km: float | None = None
    if user_lat is not None and user_lng is not None and w_lat is not None and w_lng is not None:
        dist_km = round(haversine_km(user_lat, user_lng, w_lat, w_lng), 2)

    skills = _extract_skills(worker)
    b_rating = bayesian_rating(raw_rating, completed_jobs)
    s_dist = distance_decay_score(dist_km)
    s_rating = max(0.0, min(1.0, b_rating / 5.0))
    s_exp = experience_score(completed_jobs)
    s_skill = skill_match_score(skills, service_type, category_resolver=category_resolver)
    is_online = bool(worker.get("is_online"))
    s_avail = 1.0 if is_online else 0.35
    s_fresh = freshness_score(worker.get("last_seen_at") or worker.get("updated_at"), now=now)
    s_rel = reliability_score(
        completed_jobs,
        completion_rate=raw_completion_rate,
        cancelled_jobs=cancelled_jobs,
    )
    s_price = price_fairness_score(hourly_rate, median_rate=median_rate)

    face_verified = bool(worker.get("face_verified"))
    id_verified = bool(worker.get("id_verified", worker.get("is_verified", False)))
    s_trust = (0.5 if id_verified else 0.15) + (0.5 if face_verified else 0.0)

    w = WEIGHTS_URGENT if urgent else WEIGHTS
    base_score = (
        w["distance"] * s_dist
        + w["rating"] * s_rating
        + w["experience"] * s_exp
        + w["skill_match"] * s_skill
        + w["availability"] * s_avail
        + w["freshness"] * s_fresh
        + w["reliability"] * s_rel
        + w["price_fairness"] * s_price
        + w["trust"] * s_trust
    )

    # Repeat-hire affinity bonus (personalized signal)
    affinity_bonus = 0.0
    if past_worker_ratings and worker_id in past_worker_ratings:
        prev_r = float(past_worker_ratings[worker_id])
        if prev_r >= 4.0:
            affinity_bonus = 0.12
        elif prev_r >= 3.0:
            affinity_bonus = 0.04
        else:
            affinity_bonus = -0.10

    load_pen = workload_penalty(active_jobs)
    final_score = max(0.0, min(1.0, base_score + affinity_bonus - load_pen))

    if completed_jobs >= 20 and dist_km is not None:
        confidence = "high"
    elif completed_jobs >= 5 or dist_km is not None:
        confidence = "medium"
    else:
        confidence = "low"

    reasons: list[str] = []
    if affinity_bonus >= 0.10:
        reasons.append("Previously Hired")
    if urgent and is_online and dist_km is not None and dist_km <= 3.0:
        reasons.append("Fastest Dispatch")
    elif dist_km is not None and dist_km <= 2.0:
        reasons.append("Closest (<2 km)")
    elif dist_km is not None and dist_km <= 5.0:
        reasons.append("Nearby")
    if b_rating >= 4.65 and completed_jobs >= 15:
        reasons.append("Top Rated")
    if face_verified:
        reasons.append("Face ID Verified")
    elif id_verified:
        reasons.append("KYC Verified")
    if s_rel >= 0.92 and completed_jobs >= 10:
        reasons.append("High Reliability")
    if hourly_rate is not None and 0 < hourly_rate <= median_rate:
        reasons.append("Best Value")
    if is_online:
        reasons.append("Online Now")

    return {
        **dict(worker),
        "distance_km": dist_km,
        "bayesian_rating": round(b_rating, 2),
        "recommendation_score": round(final_score * 100.0, 1),
        "recommendation_reasons": reasons[:3],
        "confidence": confidence,
        "score_breakdown": {
            "distance": round(s_dist, 3),
            "rating": round(s_rating, 3),
            "experience": round(s_exp, 3),
            "skill_match": round(s_skill, 3),
            "availability": round(s_avail, 3),
            "freshness": round(s_fresh, 3),
            "reliability": round(s_rel, 3),
            "price_fairness": round(s_price, 3),
            "trust": round(s_trust, 3),
            "affinity_bonus": round(affinity_bonus, 3),
            "load_penalty": round(load_pen, 3),
        },
    }


def _apply_category_diversity(ranked: list[dict[str, Any]], penalty: float = 4.0) -> list[dict[str, Any]]:
    """Lightweight MMR-style diversity re-rank so 'All' shows varied trades at top."""
    remaining = list(ranked)
    selected: list[dict[str, Any]] = []
    category_counts: dict[str, int] = {}

    while remaining:
        best_idx = 0
        best_adj = -1e9
        for i, item in enumerate(remaining):
            cat = _primary_category(item)
            count = category_counts.get(cat, 0)
            adj = float(item["recommendation_score"]) - (count * penalty)
            if adj > best_adj:
                best_adj = adj
                best_idx = i
        chosen = remaining.pop(best_idx)
        chosen_cat = _primary_category(chosen)
        category_counts[chosen_cat] = category_counts.get(chosen_cat, 0) + 1
        selected.append(chosen)

    return selected


def recommend_workers(
    workers: Sequence[Mapping[str, Any]],
    *,
    user_lat: float | None = None,
    user_lng: float | None = None,
    service_type: str | None = None,
    past_worker_ratings: Mapping[str, float] | None = None,
    diversify: bool = True,
    limit: int = 20,
    category_resolver: Callable[[str | None], tuple[str, bool]] | None = None,
    urgent: bool = False,
    now: datetime | None = None,
) -> list[dict[str, Any]]:
    """Ranks candidate workers using the hybrid v2 Bayesian + freshness + reliability + affinity engine."""
    if not workers:
        return []

    rates = [
        r
        for w in workers
        if (r := _safe_float(w.get("hourly_rate") or w.get("rate_per_hour"))) is not None and r > 0
    ]
    rates.sort()
    median_rate = rates[len(rates) // 2] if rates else DEFAULT_MEDIAN_RATE

    scored = [
        score_worker(
            w,
            user_lat=user_lat,
            user_lng=user_lng,
            service_type=service_type,
            median_rate=median_rate,
            past_worker_ratings=past_worker_ratings,
            category_resolver=category_resolver,
            urgent=urgent,
            now=now,
        )
        for w in workers
    ]
    scored.sort(key=lambda item: float(item["recommendation_score"]), reverse=True)

    is_browse_all = not service_type or service_type.strip().lower() in ("", "all")
    if diversify and is_browse_all and len(scored) > 2:
        scored = _apply_category_diversity(scored)

    safe_limit = max(1, min(limit, 100))
    return scored[:safe_limit]
