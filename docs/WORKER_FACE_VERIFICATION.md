# Worker Live Face Verification Architecture

## Overview
Jugaad enforces live front-camera selfie capture (anti-spoof, no gallery bypass) during:
1. **Worker Registration (Step 2 & 3)** — linked to `worker_id` and `aadhaar_document_url`.
2. **House Job Doorstep Arrival** — required before entering the customer's 4-digit Start PIN.
3. **Doorstep PIN Bypass** — required alongside GPS proximity and bypass rationale.

## Database Schema
Migration: `apps/backend/supabase/worker_face_verification_migration.sql`

- **`public.workers`**: `face_photo_url`, `face_verified`, `face_captured_at`, `face_hash` (SHA-256), `face_verification_id`.
- **`public.jobs`**: `arrival_selfie_url`, `arrival_selfie_verified_at`, `arrival_face_hash`, `arrival_face_verification_id`.
- **`public.worker_face_verifications`**: Audit table storing `id`, `worker_id`, `job_id`, `verification_type` (`registration` | `job_arrival` | `doorstep_bypass`), `face_photo_url`, `aadhaar_document_url`, `face_hash`, `live_verified`, and `captured_at`.

## Backend API Endpoints
- `POST /v1/workers/me/face-verification` — Saves registration face data + Aadhaar ID linkage to `worker_face_verifications` and `workers`.
- `GET /v1/workers/me/face-verifications` — Lists recent face verification records for the authenticated worker.
- `POST /v1/jobs/{job_id}/arrival-selfie` — Verifies worker ownership and persists house-job arrival/bypass selfie to `worker_face_verifications` and `jobs`.
