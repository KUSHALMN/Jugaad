-- ============================================================================
-- Jugaad Ops: Unified Platform Rules & Realtime Sync Migration
-- Ensures all 12 Admin-controlled rules exist and broadcast via Realtime.
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.platform_config (
    id INTEGER PRIMARY KEY DEFAULT 1,
    surge_fee NUMERIC DEFAULT 50.0,
    surge_multiplier NUMERIC DEFAULT 1.0,
    dispatch_radius_km NUMERIC DEFAULT 5.0,
    expanded_radius_km NUMERIC DEFAULT 10.0,
    sms_mode TEXT DEFAULT 'sandbox',
    websockets_sync BOOLEAN DEFAULT TRUE,
    system_load TEXT DEFAULT 'optimal',
    maintenance_mode BOOLEAN DEFAULT FALSE,
    min_base_fare NUMERIC DEFAULT 150.0,
    cancellation_fee NUMERIC DEFAULT 50.0,
    auto_assign BOOLEAN DEFAULT TRUE,
    otp_bypass BOOLEAN DEFAULT FALSE,
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    updated_by TEXT
);

ALTER TABLE public.platform_config
    ADD COLUMN IF NOT EXISTS surge_fee NUMERIC DEFAULT 50.0,
    ADD COLUMN IF NOT EXISTS surge_multiplier NUMERIC DEFAULT 1.0,
    ADD COLUMN IF NOT EXISTS dispatch_radius_km NUMERIC DEFAULT 5.0,
    ADD COLUMN IF NOT EXISTS expanded_radius_km NUMERIC DEFAULT 10.0,
    ADD COLUMN IF NOT EXISTS sms_mode TEXT DEFAULT 'sandbox',
    ADD COLUMN IF NOT EXISTS websockets_sync BOOLEAN DEFAULT TRUE,
    ADD COLUMN IF NOT EXISTS system_load TEXT DEFAULT 'optimal',
    ADD COLUMN IF NOT EXISTS maintenance_mode BOOLEAN DEFAULT FALSE,
    ADD COLUMN IF NOT EXISTS min_base_fare NUMERIC DEFAULT 150.0,
    ADD COLUMN IF NOT EXISTS cancellation_fee NUMERIC DEFAULT 50.0,
    ADD COLUMN IF NOT EXISTS auto_assign BOOLEAN DEFAULT TRUE,
    ADD COLUMN IF NOT EXISTS otp_bypass BOOLEAN DEFAULT FALSE,
    ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ DEFAULT NOW(),
    ADD COLUMN IF NOT EXISTS updated_by TEXT;

INSERT INTO public.platform_config (id)
VALUES (1)
ON CONFLICT (id) DO NOTHING;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_publication_tables
        WHERE pubname = 'supabase_realtime'
          AND schemaname = 'public'
          AND tablename = 'platform_config'
    ) THEN
        ALTER PUBLICATION supabase_realtime ADD TABLE public.platform_config;
    END IF;
EXCEPTION WHEN OTHERS THEN
    NULL;
END $$;
