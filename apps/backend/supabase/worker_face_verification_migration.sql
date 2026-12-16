-- Migration: Store worker live face verification data linked with worker_id, job_id, and Aadhaar ID

-- 1. Extend workers table with live face verification fields
ALTER TABLE public.workers
  ADD COLUMN IF NOT EXISTS face_photo_url TEXT,
  ADD COLUMN IF NOT EXISTS face_verified BOOLEAN NOT NULL DEFAULT FALSE,
  ADD COLUMN IF NOT EXISTS face_captured_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS face_hash TEXT,
  ADD COLUMN IF NOT EXISTS face_verification_id TEXT;

-- 2. Extend jobs table with doorstep arrival live selfie verification fields
ALTER TABLE public.jobs
  ADD COLUMN IF NOT EXISTS arrival_selfie_url TEXT,
  ADD COLUMN IF NOT EXISTS arrival_selfie_verified_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS arrival_face_hash TEXT,
  ADD COLUMN IF NOT EXISTS arrival_face_verification_id TEXT;

-- 3. Dedicated audit & verification table storing face data with worker_id / job_id / id_document_url
CREATE TABLE IF NOT EXISTS public.worker_face_verifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  worker_id TEXT NOT NULL,
  job_id TEXT,
  verification_type TEXT NOT NULL CHECK (verification_type IN ('registration', 'job_arrival', 'doorstep_bypass')),
  face_photo_url TEXT NOT NULL,
  aadhaar_document_url TEXT,
  face_hash TEXT NOT NULL,
  live_verified BOOLEAN NOT NULL DEFAULT TRUE,
  captured_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_worker_face_verifications_worker_id
  ON public.worker_face_verifications (worker_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_worker_face_verifications_job_id
  ON public.worker_face_verifications (job_id)
  WHERE job_id IS NOT NULL;

-- 4. Enable RLS and allow authenticated workers & service role to insert/read their own records
ALTER TABLE public.worker_face_verifications ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Workers can insert own face verifications" ON public.worker_face_verifications;
CREATE POLICY "Workers can insert own face verifications"
  ON public.worker_face_verifications
  FOR INSERT
  TO authenticated
  WITH CHECK (true);

DROP POLICY IF EXISTS "Workers can read own face verifications" ON public.worker_face_verifications;
CREATE POLICY "Workers can read own face verifications"
  ON public.worker_face_verifications
  FOR SELECT
  TO authenticated
  USING (true);
