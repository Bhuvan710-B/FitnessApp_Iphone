-- Phase 3: Ghost Snapshots for Race Feature
-- Run order: 001_initial_schema.sql, 002_rls_policies.sql, 003_triggers.sql, 004_test_rls.sql, 005_sync_metadata.sql, 006_ghost_snapshots.sql

-- ============================================
-- GHOST SNAPSHOTS TABLE
-- Stores serialized Ghost sets for race comparisons
-- ============================================

CREATE TABLE IF NOT EXISTS public.ghost_snapshots (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    exercise_id TEXT NOT NULL,
    exercise_name TEXT NOT NULL,
    source_session_id UUID,
    kind_raw TEXT NOT NULL DEFAULT 'last',
    sets_json JSONB NOT NULL DEFAULT '[]'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    deleted_at TIMESTAMPTZ,
    client_updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Index for efficient querying by user + exercise + kind
CREATE INDEX IF NOT EXISTS idx_ghost_snapshots_user_exercise ON public.ghost_snapshots(user_id, exercise_id, kind_raw);
CREATE INDEX IF NOT EXISTS idx_ghost_snapshots_user_updated ON public.ghost_snapshots(user_id, updated_at);

-- RLS Policy
ALTER TABLE public.ghost_snapshots ENABLE ROW LEVEL SECURITY;

-- Users can only access their own ghost snapshots
CREATE POLICY "Ghost Snapshots: Select own" ON public.ghost_snapshots
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Ghost Snapshots: Insert own" ON public.ghost_snapshots
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Ghost Snapshots: Update own" ON public.ghost_snapshots
    FOR UPDATE USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Ghost Snapshots: Delete own" ON public.ghost_snapshots
    FOR DELETE USING (auth.uid() = user_id);

-- Trigger to auto-update updated_at
DROP TRIGGER IF EXISTS trigger_ghost_snapshots_updated_at ON public.ghost_snapshots;
CREATE TRIGGER trigger_ghost_snapshots_updated_at
    BEFORE UPDATE ON public.ghost_snapshots
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_updated_at();

DROP TRIGGER IF EXISTS trigger_ghost_snapshots_prevent_user_id_change ON public.ghost_snapshots;
CREATE TRIGGER trigger_ghost_snapshots_prevent_user_id_change
    BEFORE UPDATE ON public.ghost_snapshots
    FOR EACH ROW
    EXECUTE FUNCTION public.prevent_user_id_change();

COMMENT ON TABLE public.ghost_snapshots IS 'Stores serialized Ghost race snapshots per exercise per user';
COMMENT ON COLUMN public.ghost_snapshots.kind_raw IS 'Ghost kind: last, best, or avg3';
COMMENT ON COLUMN public.ghost_snapshots.sets_json IS 'Array of GhostSet objects serialized as JSON';
COMMENT ON COLUMN public.ghost_snapshots.source_session_id IS 'Reference to the workout session this ghost was created from';