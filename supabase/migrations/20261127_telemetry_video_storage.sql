-- ============================================================================
-- Jugaad Ops: Telemetry, Video Diagnosis & Storage Bucket Migration
-- Idempotent migration safe to re-run across environments.
-- ============================================================================

-- 1. public.users telemetry, device & personalization columns
ALTER TABLE public.users
    ADD COLUMN IF NOT EXISTS battery_level INTEGER,
    ADD COLUMN IF NOT EXISTS is_low_battery BOOLEAN DEFAULT FALSE,
    ADD COLUMN IF NOT EXISTS battery_state TEXT,
    ADD COLUMN IF NOT EXISTS network_mode TEXT,
    ADD COLUMN IF NOT EXISTS device_platform TEXT,
    ADD COLUMN IF NOT EXISTS recent_searches JSONB DEFAULT '[]'::jsonb,
    ADD COLUMN IF NOT EXISTS last_booked_skill TEXT,
    ADD COLUMN IF NOT EXISTS has_trusted_contact BOOLEAN DEFAULT FALSE,
    ADD COLUMN IF NOT EXISTS last_location JSONB,
    ADD COLUMN IF NOT EXISTS behavior_pattern TEXT,
    ADD COLUMN IF NOT EXISTS cookie_profile JSONB DEFAULT '{}'::jsonb,
    ADD COLUMN IF NOT EXISTS activity_log JSONB DEFAULT '[]'::jsonb,
    ADD COLUMN IF NOT EXISTS last_active_at TIMESTAMPTZ;

-- 2. public.jobs 30s diagnosis video URL & doorstep/completion PINs
ALTER TABLE public.jobs
    ADD COLUMN IF NOT EXISTS diagnosis_video_url TEXT,
    ADD COLUMN IF NOT EXISTS start_pin TEXT,
    ADD COLUMN IF NOT EXISTS completion_pin TEXT;

-- 3. Index for active user telemetry queries
CREATE INDEX IF NOT EXISTS idx_users_last_active_at
    ON public.users (last_active_at DESC);

-- 4. Storage bucket for 30s diagnosis videos
INSERT INTO storage.buckets (id, name, public)
VALUES ('diagnosis-videos', 'diagnosis-videos', true)
ON CONFLICT (id) DO NOTHING;

-- 5. Storage object policies for diagnosis-videos
DROP POLICY IF EXISTS "Public read access for diagnosis-videos" ON storage.objects;
CREATE POLICY "Public read access for diagnosis-videos"
    ON storage.objects
    FOR SELECT
    USING (bucket_id = 'diagnosis-videos');

DROP POLICY IF EXISTS "Authenticated upload access for diagnosis-videos" ON storage.objects;
CREATE POLICY "Authenticated upload access for diagnosis-videos"
    ON storage.objects
    FOR INSERT
    TO authenticated
    WITH CHECK (bucket_id = 'diagnosis-videos');
