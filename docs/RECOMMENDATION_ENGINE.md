# Hybrid Worker Recommendation Engine

Jugaad ranks service providers using a deterministic, explainable multi-factor hybrid recommendation engine implemented consistently on both the backend and mobile client:

- **Backend**: [`apps/backend/services/recommendation_engine.py`](../apps/backend/services/recommendation_engine.py)
- **API Endpoint**: `GET /v1/workers/recommended` in [`apps/backend/routers/workers.py`](../apps/backend/routers/workers.py)
- **Mobile Mirror (Offline-Capable)**: [`apps/mobile/lib/core/services/recommendation_service.dart`](../apps/mobile/lib/core/services/recommendation_service.dart)
- **Consumer Integration**: [`apps/mobile/lib/features/user/screens/matching/worker_search_provider.dart`](../apps/mobile/lib/features/user/screens/matching/worker_search_provider.dart)

---

## Scoring Formula

For each candidate worker $w$, the base score is a weighted linear combination of seven normalized signals in $[0, 1]$:

$$S_{\text{base}}(w) = \sum_{i} \alpha_i \, s_i(w)$$

| Signal | Weight ($\alpha_i$) | Definition |
| --- | :---: | --- |
| Distance decay | `0.28` | $e^{-d / \tau}$ where $\tau = 3.5\text{ km}$ (`0.35` when coordinates are missing) |
| Bayesian rating | `0.24` | $\frac{v \cdot R + m \cdot C}{v + m} \div 5$ with prior $C = 4.35$, confidence $m = 10.0$ |
| Experience | `0.14` | $\min\left(1.0,\; \frac{\ln(1 + v)}{\ln(1 + 500)}\right)$ |
| Skill match | `0.14` | Exact = `1.0`, partial/substring = `0.72`, unspecified/`"All"` = `0.80`, miss = `0.25` |
| Availability | `0.08` | Online / available = `1.0`, offline = `0.35` |
| Price fairness | `0.06` | `1.0` at or below category median (`₹200` default); linear decay above median floored at `0.20` |
| Trust verification | `0.06` | `+0.50` for ID/KYC verification (`0.15` fallback) + `+0.50` for Live Face ID verification |

### Why Bayesian Smoothing?

Raw averages unfairly elevate new workers with `5.0` from 1 job over established workers with `4.9` from 200 jobs. With $C = 4.35$ and $m = 10.0$:

- 1 job at `5.0` → Bayesian rating `4.41`
- 200 jobs at `4.9` → Bayesian rating `4.87`

### Repeat-Hire Affinity Bonus

When historical customer ratings are available, a personalized affinity adjustment is applied and the final score is clamped to $[0, 1]$ (scaled to `0–100` in output):

- Previous rating $\ge 4.0$ → `+0.12`
- Previous rating $\ge 3.0$ → `+0.04`
- Previous rating $< 3.0$ → `-0.10`

### Category Diversity Re-Ranking

When browsing `"All"` services, a lightweight MMR-style diversity penalty (`penalty = 4.0` on the `0–100` scale) promotes varied trades near the top of the list instead of clustering a single category.

### Explainable Reason Tags

Each ranked worker returns up to **3** concise tags in `recommendation_reasons`:

- `Previously Hired` (affinity bonus $\ge 0.10$)
- `Closest (<2 km)` or `Nearby` ($\le 5\text{ km}$)
- `Top Rated` (Bayesian rating $\ge 4.65$ and $\ge 15$ completed jobs)
- `Face ID Verified` or `KYC Verified`
- `Best Value` (hourly rate $\le$ category median)
- `Online Now`

---

## API Reference

```http
GET /v1/workers/recommended
```

Placed before `GET /v1/workers/{worker_id}/public-profile` so FastAPI matches the static route cleanly. Responses set `Cache-Control: public, max-age=15` and strip sensitive fields (`documents`, `rejection_reason`, raw `phone` replaced with `phone_masked`).

### Returned Ranking Fields

Each worker object is enriched with:

- `distance_km`: rounded haversine distance (or `null`)
- `bayesian_rating`: smoothed rating rounded to 2 decimals
- `recommendation_score`: final score on a `0.0–100.0` scale
- `recommendation_reasons`: up to 3 human-readable tags
- `score_breakdown`: individual normalized component scores plus `affinity_bonus`

---

## Testing

- **Backend unit & API contract tests**: [`apps/backend/tests/test_recommendation_engine.py`](../apps/backend/tests/test_recommendation_engine.py)
  ```powershell
  cd apps\backend
  .\.venv\Scripts\python.exe -m pytest tests/ -q
  ```
- **Mobile unit tests**: [`apps/mobile/test/recommendation_service_test.dart`](../apps/mobile/test/recommendation_service_test.dart)
  ```powershell
  cd apps\mobile
  flutter test test/recommendation_service_test.dart
  ```
