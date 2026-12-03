-- Phase 2: Sync Metadata Table
-- Run order: 001_initial_schema.sql, 002_rls_policies.sql, 003_triggers.sql, 004_test_rls.sql, 005_sync_metadata.sql

-- ============================================
-- SYNC METADATA TABLE
-- Tracks per-user, per-device sync state for delta synchronization
-- ============================================

CREATE TABLE IF NOT EXISTS public.sync_metadata (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    device_id TEXT NOT NULL,
    last_synced_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    sync_version INTEGER NOT NULL DEFAULT 1,
    per_table_cursors JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Unique constraint: one sync metadata per user per device
ALTER TABLE public.sync_metadata
    ADD CONSTRAINT unq_sync_metadata_user_device UNIQUE (user_id, device_id);

-- Index for efficient querying by user
CREATE INDEX IF NOT EXISTS idx_sync_metadata_user_id ON public.sync_metadata(user_id);

-- Index for finding stale devices
CREATE INDEX IF NOT EXISTS idx_sync_metadata_last_synced ON public.sync_metadata(last_synced_at);

-- RLS Policy
ALTER TABLE public.sync_metadata ENABLE ROW LEVEL SECURITY;

-- Users can only access their own sync metadata
CREATE POLICY "Users can view own sync metadata"
    ON public.sync_metadata
    FOR SELECT
    USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own sync metadata"
    ON public.sync_metadata
    FOR INSERT
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own sync metadata"
    ON public.sync_metadata
    FOR UPDATE
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- Trigger to auto-update updated_at
CREATE TRIGGER sync_metadata_updated_at
    BEFORE UPDATE ON public.sync_metadata
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_updated_at();

COMMENT ON TABLE public.sync_metadata IS 'Tracks sync state per user per device for offline-first delta synchronization';