-- ============================================================================
-- Jugaad App — Recommendation Engine v3 (PostGIS Pre-Filter + Feedback Loop)
-- ============================================================================
-- 1. Creates `public.recommendation_events` to capture impression -> tap ->
--    booking conversion funnels for empirical weight tuning / LTR training.
-- 2. Creates `public.recommend_nearby_workers(...)` PostGIS ST_DWithin RPC
--    that pre-filters approved, non-suspended workers within radius AND
--    aggregates real `active_jobs` and `cancelled_jobs` from `public.jobs`.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS postgis;

-- ─── 1. Feedback Loop Table ─────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS public.recommendation_events (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    session_id VARCHAR(64) NOT NULL,
    user_id VARCHAR(128) NULL REFERENCES public.users(id) ON DELETE SET NULL,
    worker_id VARCHAR(128) NOT NULL,
    event_type VARCHAR(16) NOT NULL CHECK (event_type IN ('impression', 'tap', 'booking')),
    service_type VARCHAR(64) NULL,
    rank_position INTEGER NULL CHECK (rank_position IS NULL OR (rank_position >= 0 AND rank_position <= 100)),
    recommendation_score REAL NULL CHECK (recommendation_score IS NULL OR (recommendation_score >= 0 AND recommendation_score <= 100)),
    urgent BOOLEAN NOT NULL DEFAULT FALSE,
    algorithm VARCHAR(40) NOT NULL DEFAULT 'hybrid_bayesian_v2',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_reco_events_type_created
    ON public.recommendation_events (event_type, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_reco_events_worker_created
    ON public.recommendation_events (worker_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_reco_events_session
    ON public.recommendation_events (session_id);

ALTER TABLE public.recommendation_events ENABLE ROW LEVEL SECURITY;

-- Service role (backend API) handles writes and analytics reads; block direct public reads.
DROP POLICY IF EXISTS "reco_events_service_only" ON public.recommendation_events;
CREATE POLICY "reco_events_service_only"
    ON public.recommendation_events
    FOR ALL
    USING (auth.role() = 'service_role')
    WITH CHECK (auth.role() = 'service_role');


-- ─── 2. PostGIS ST_DWithin Candidate Pre-Filter RPC ─────────────────────────

DROP FUNCTION IF EXISTS public.recommend_nearby_workers(FLOAT, FLOAT, FLOAT, TEXT, INT) CASCADE;

CREATE OR REPLACE FUNCTION public.recommend_nearby_workers(
    user_lat FLOAT,
    user_lng FLOAT,
    radius_meters FLOAT DEFAULT 15000,
    area_filter TEXT DEFAULT NULL,
    max_candidates INT DEFAULT 200
)
RETURNS TABLE (
    id TEXT,
    name TEXT,
    phone TEXT,
    work_category TEXT,
    category TEXT,
    skills TEXT[],
    specialities TEXT[],
    area TEXT,
    city TEXT,
    division TEXT,
    status TEXT,
    approval_status TEXT,
    suspended BOOLEAN,
    is_verified BOOLEAN,
    id_verified BOOLEAN,
    face_verified BOOLEAN,
    is_online BOOLEAN,
    is_available BOOLEAN,
    rating FLOAT,
    total_jobs INT,
    total_completed_jobs INT,
    completed_jobs INT,
    hourly_rate FLOAT,
    profile_photo TEXT,
    face_photo_url TEXT,
    updated_at TIMESTAMPTZ,
    distance_km FLOAT,
    active_jobs INT,
    cancelled_jobs INT
) AS $$
DECLARE
    user_geom GEOGRAPHY;
    safe_limit INT;
BEGIN
    user_geom := ST_SetSRID(ST_MakePoint(user_lng, user_lat), 4326)::geography;
    safe_limit := GREATEST(1, LEAST(COALESCE(max_candidates, 200), 500));

    RETURN QUERY
    WITH job_stats AS (
        SELECT
            j.worker_id::TEXT AS wid,
            COUNT(*) FILTER (WHERE j.status IN ('matched', 'accepted', 'in_progress'))::INT AS active_cnt,
            COUNT(*) FILTER (WHERE j.status = 'cancelled')::INT AS cancelled_cnt
        FROM public.jobs j
        WHERE j.worker_id IS NOT NULL
          AND j.status IN ('matched', 'accepted', 'in_progress', 'cancelled')
        GROUP BY j.worker_id::TEXT
    )
    SELECT
        w.id::TEXT,
        w.name::TEXT,
        w.phone::TEXT,
        w.work_category::TEXT,
        w.category::TEXT,
        w.skills::TEXT[],
        w.specialities::TEXT[],
        w.area::TEXT,
        w.city::TEXT,
        w.division::TEXT,
        w.status::TEXT,
        w.approval_status::TEXT,
        COALESCE(w.suspended, FALSE) AS suspended,
        COALESCE(w.is_verified, FALSE) AS is_verified,
        COALESCE(w.id_verified, FALSE) AS id_verified,
        COALESCE(w.face_verified, FALSE) AS face_verified,
        COALESCE(w.is_online, FALSE) AS is_online,
        COALESCE(w.is_available, FALSE) AS is_available,
        w.rating::FLOAT,
        COALESCE(w.total_jobs, 0)::INT,
        COALESCE(w.total_completed_jobs, 0)::INT,
        COALESCE(w.completed_jobs, 0)::INT,
        COALESCE(w.hourly_rate, w.rate_per_hour, 200)::FLOAT,
        w.profile_photo::TEXT,
        w.face_photo_url::TEXT,
        w.updated_at,
        ROUND((ST_Distance(w.location, user_geom) / 1000.0)::NUMERIC, 2)::FLOAT AS distance_km,
        COALESCE(js.active_cnt, 0)::INT AS active_jobs,
        COALESCE(js.cancelled_cnt, 0)::INT AS cancelled_jobs
    FROM public.workers w
    LEFT JOIN job_stats js ON js.wid = w.id::TEXT
    WHERE COALESCE(w.suspended, FALSE) = FALSE
      AND LOWER(COALESCE(w.approval_status, w.status, '')) IN ('approved', 'verified', 'active')
      AND LOWER(COALESCE(w.status, w.approval_status, '')) NOT IN ('rejected', 'suspended', 'pending')
      AND (area_filter IS NULL OR area_filter = '' OR w.area ILIKE ('%' || area_filter || '%'))
      AND w.location IS NOT NULL
      AND ST_DWithin(w.location, user_geom, GREATEST(1000, LEAST(radius_meters, 50000)))
    ORDER BY ST_Distance(w.location, user_geom) ASC
    LIMIT safe_limit;
END;
$$ LANGUAGE plpgsql STABLE;
