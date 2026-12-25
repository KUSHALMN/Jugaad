# Hybrid Worker Recommendation Engine (`hybrid_bayesian_v2`)

Jugaad ranks approved, non-suspended service providers using a deterministic, explainable multi-factor hybrid recommendation engine implemented consistently across the backend and mobile client:

- **Backend engine**: [`apps/backend/services/recommendation_engine.py`](../apps/backend/services/recommendation_engine.py)
- **API endpoint**: `GET /v1/workers/recommended` in [`apps/backend/routers/workers.py`](../apps/backend/routers/workers.py)
- **Mobile mirror (offline-capable)**: [`apps/mobile/lib/core/services/recommendation_service.dart`](../apps/mobile/lib/core/services/recommendation_service.dart)
- **App integration**: [`apps/mobile/lib/features/user/screens/matching/worker_search_provider.dart`](../apps/mobile/lib/features/user/screens/matching/worker_search_provider.dart) & [`worker_search_screen.dart`](../apps/mobile/lib/features/user/screens/matching/worker_search_screen.dart)

---

## Scoring Formula

For each candidate worker $w$, the base score is a weighted linear combination of nine normalized signals in $[0, 1]$, adjusted by repeat-hire affinity and active workload penalty:

$$S(w) = \text{clip}_{[0,1]}\!\left(\sum_{i} \alpha_i \, s_i(w) + \text{affinity}(w) - \text{load\_penalty}(w)\right)$$

| Signal | Standard ($\alpha_i$) | Urgent ($\alpha_i$) | Definition |
| --- | :---: | :---: | --- |
| Distance decay | `0.25` | `0.34` | $e^{-d / 3.5}$ (`0.35` when missing); parses `lat`/`lng`, PostGIS EWKB hex, and WKT `POINT(lng lat)` |
| Bayesian rating | `0.21` | `0.15` | $\frac{v \cdot R + 10 \cdot 4.35}{v + 10} \div 5$ (prevents 1-job 5.0 bias) |
| Experience | `0.11` | `0.07` | $\min\!\left(1.0,\; \frac{\ln(1 + v)}{\ln(1 + 500)}\right)$ |
| Skill match | `0.13` | `0.12` | Exact = `1.0`, partial = `0.72`, `"All"` = `0.80`, miss = `0.25` (normalized via `resolve_search_category`) |
| Availability | `0.08` | `0.13` | Strictly `is_online == true` → `1.0`, else `0.35` (does not treat offline-but-available as online) |
| Freshness | `0.06` | `0.08` | Exponential recency decay from `last_seen_at` / `updated_at` (half-life `12h`, $\le 15\text{m} \to 1.0$) |
| Reliability | `0.06` | `0.04` | Completion rate or smoothed $(v + 4)/(v + c + 5)$ (`0.85` prior for new workers) |
| Price fairness | `0.05` | `0.02` | `1.0` at or below category median (`₹200` default); linear decay floored at `0.20` |
| Trust verification | `0.05` | `0.05` | `+0.50` for ID/KYC verification (`0.15` fallback) + `+0.50` for Live Face ID verification |

### Adjustments & Re-Ranking

- **Repeat-hire affinity**: `+0.12` ($\ge 4.0$), `+0.04` ($\ge 3.0$), `-0.10` ($< 3.0$) — derived strictly from the authenticated user's verified token.
- **Workload penalty**: `min(0.18, active_jobs * 0.06)` so busy workers don't monopolize top slots.
- **MMR-style category diversity**: When browsing `"All"`, applies a penalty of `4.0` per repeat category (on the `0–100` scale) to surface varied trades near the top.
- **Confidence level**: `high` ($\ge 20$ jobs and known distance), `medium` ($\ge 5$ jobs or known distance), else `low`.

### Explainable Reason Tags (max 3)

- `Previously Hired`, `Fastest Dispatch` (urgent + online + $\le 3\text{ km}$), `Closest (<2 km)` / `Nearby`, `Top Rated`, `Face ID Verified` / `KYC Verified`, `High Reliability`, `Best Value`, `Online Now`.

---

## Security & Privacy Guarantees

- **Strict allowlist**: DB query uses `WORKER_RECOMMENDED_FIELDS` and output uses `_build_safe_recommended_worker()`. Never exposes `documents`, `id_document_url`, `face_hash`, `fcm_token`, `rejection_reason`, raw `phone`, or exact `lat`/`lng`/`location`.
- **Auth-derived personalization**: No `user_id` query parameter. Guests receive non-personalized results with `Cache-Control: public, max-age=15`; signed-in users resolve `users.id` from the verified Firebase token and receive `Cache-Control: private, max-age=15`.
- **No unapproved fallback**: Excludes `rejected`, `pending`, and `suspended` workers; returns `[]` if none are approved.
- **Profile photo safety**: `id_document_url` is never used as a profile photo fallback on backend or mobile.

---

## API Reference

```http
GET /v1/workers/recommended?lat=...&lng=...&service_type=...&area=...&diversify=true&urgent=false&limit=20
```

Returns:
```json
{
  "status": "ok",
  "algorithm": "hybrid_bayesian_v2",
  "personalized": false,
  "urgent": false,
  "total": 1,
  "workers": [
    {
      "id": "...",
      "recommendation_score": 87.4,
      "bayesian_rating": 4.82,
      "confidence": "high",
      "recommendation_reasons": ["Closest (<2 km)", "Top Rated", "Face ID Verified"],
      "score_breakdown": { "...": "..." }
    }
  ]
}
```

---

## App Integration & Fallback

`WorkerSearchNotifier.search()` calls `GET /v1/workers/recommended` first, normalizes `distance_km` ↔ `distance_m` for the radar map and ETA labels, and falls back seamlessly to `GET /v1/workers/search` and offline `WorkerRecommendationService.rankWorkers()` if needed. `worker_search_screen.dart` displays a compact `% match` badge and top reason chips on each worker card.

---

## Testing

```powershell
# Backend (31 tests)
cd apps\backend
.\.venv\Scripts\python.exe -m pytest tests/ -q

# Mobile
cd apps\mobile
flutter test test/recommendation_service_test.dart
```
