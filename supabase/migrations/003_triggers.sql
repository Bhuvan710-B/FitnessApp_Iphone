-- Phase 1: Triggers for auto-updated timestamps
-- Run AFTER 002_rls_policies.sql

-- ============================================
-- UPDATED_AT TRIGGER FUNCTION
-- ============================================

CREATE OR REPLACE FUNCTION public.handle_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$;

-- ============================================
-- TRIGGER: Prevent user_id changes on UPDATE
-- ============================================

CREATE OR REPLACE FUNCTION public.prevent_user_id_change()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    IF OLD.user_id IS DISTINCT FROM NEW.user_id THEN
        RAISE EXCEPTION 'Cannot change user_id';
    END IF;
    RETURN NEW;
END;
$$;

-- ============================================
-- APPLY UPDATED_AT TRIGGERS TO ALL TABLES
-- ============================================

-- Profiles
DROP TRIGGER IF EXISTS trigger_profiles_updated_at ON public.profiles;
CREATE TRIGGER trigger_profiles_updated_at
    BEFORE UPDATE ON public.profiles
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_updated_at();

DROP TRIGGER IF EXISTS trigger_profiles_prevent_user_id_change ON public.profiles;
CREATE TRIGGER trigger_profiles_prevent_user_id_change
    BEFORE UPDATE ON public.profiles
    FOR EACH ROW
    EXECUTE FUNCTION public.prevent_user_id_change();

-- Goals
DROP TRIGGER IF EXISTS trigger_goals_updated_at ON public.goals;
CREATE TRIGGER trigger_goals_updated_at
    BEFORE UPDATE ON public.goals
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_updated_at();

DROP TRIGGER IF EXISTS trigger_goals_prevent_user_id_change ON public.goals;
CREATE TRIGGER trigger_goals_prevent_user_id_change
    BEFORE UPDATE ON public.goals
    FOR EACH ROW
    EXECUTE FUNCTION public.prevent_user_id_change();

-- Workouts
DROP TRIGGER IF EXISTS trigger_workouts_updated_at ON public.workouts;
CREATE TRIGGER trigger_workouts_updated_at
    BEFORE UPDATE ON public.workouts
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_updated_at();

DROP TRIGGER IF EXISTS trigger_workouts_prevent_user_id_change ON public.workouts;
CREATE TRIGGER trigger_workouts_prevent_user_id_change
    BEFORE UPDATE ON public.workouts
    FOR EACH ROW
    EXECUTE FUNCTION public.prevent_user_id_change();

-- Workout Sets
DROP TRIGGER IF EXISTS trigger_workout_sets_updated_at ON public.workout_sets;
CREATE TRIGGER trigger_workout_sets_updated_at
    BEFORE UPDATE ON public.workout_sets
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_updated_at();

DROP TRIGGER IF EXISTS trigger_workout_sets_prevent_user_id_change ON public.workout_sets;
CREATE TRIGGER trigger_workout_sets_prevent_user_id_change
    BEFORE UPDATE ON public.workout_sets
    FOR EACH ROW
    EXECUTE FUNCTION public.prevent_user_id_change();

-- Water Logs
DROP TRIGGER IF EXISTS trigger_water_logs_updated_at ON public.water_logs;
CREATE TRIGGER trigger_water_logs_updated_at
    BEFORE UPDATE ON public.water_logs
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_updated_at();

DROP TRIGGER IF EXISTS trigger_water_logs_prevent_user_id_change ON public.water_logs;
CREATE TRIGGER trigger_water_logs_prevent_user_id_change
    BEFORE UPDATE ON public.water_logs
    FOR EACH ROW
    EXECUTE FUNCTION public.prevent_user_id_change();

-- Food Logs
DROP TRIGGER IF EXISTS trigger_food_logs_updated_at ON public.food_logs;
CREATE TRIGGER trigger_food_logs_updated_at
    BEFORE UPDATE ON public.food_logs
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_updated_at();

DROP TRIGGER IF EXISTS trigger_food_logs_prevent_user_id_change ON public.food_logs;
CREATE TRIGGER trigger_food_logs_prevent_user_id_change
    BEFORE UPDATE ON public.food_logs
    FOR EACH ROW
    EXECUTE FUNCTION public.prevent_user_id_change();

-- Pantry Items
DROP TRIGGER IF EXISTS trigger_pantry_items_updated_at ON public.pantry_items;
CREATE TRIGGER trigger_pantry_items_updated_at
    BEFORE UPDATE ON public.pantry_items
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_updated_at();

DROP TRIGGER IF EXISTS trigger_pantry_items_prevent_user_id_change ON public.pantry_items;
CREATE TRIGGER trigger_pantry_items_prevent_user_id_change
    BEFORE UPDATE ON public.pantry_items
    FOR EACH ROW
    EXECUTE FUNCTION public.prevent_user_id_change();

-- Ember State
DROP TRIGGER IF EXISTS trigger_ember_state_updated_at ON public.ember_state;
CREATE TRIGGER trigger_ember_state_updated_at
    BEFORE UPDATE ON public.ember_state
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_updated_at();

DROP TRIGGER IF EXISTS trigger_ember_state_prevent_user_id_change ON public.ember_state;
CREATE TRIGGER trigger_ember_state_prevent_user_id_change
    BEFORE UPDATE ON public.ember_state
    FOR EACH ROW
    EXECUTE FUNCTION public.prevent_user_id_change();

-- User Settings
DROP TRIGGER IF EXISTS trigger_user_settings_updated_at ON public.user_settings;
CREATE TRIGGER trigger_user_settings_updated_at
    BEFORE UPDATE ON public.user_settings
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_updated_at();

DROP TRIGGER IF EXISTS trigger_user_settings_prevent_user_id_change ON public.user_settings;
CREATE TRIGGER trigger_user_settings_prevent_user_id_change
    BEFORE UPDATE ON public.user_settings
    FOR EACH ROW
    EXECUTE FUNCTION public.prevent_user_id_change();

-- Sync Metadata
DROP TRIGGER IF EXISTS trigger_sync_metadata_updated_at ON public.sync_metadata;
CREATE TRIGGER trigger_sync_metadata_updated_at
    BEFORE UPDATE ON public.sync_metadata
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_updated_at();

DROP TRIGGER IF EXISTS trigger_sync_metadata_prevent_user_id_change ON public.sync_metadata;
CREATE TRIGGER trigger_sync_metadata_prevent_user_id_change
    BEFORE UPDATE ON public.sync_metadata
    FOR EACH ROW
    EXECUTE FUNCTION public.prevent_user_id_change();

-- Ghost Snapshots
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

-- ============================================
-- HELPER FUNCTION: Get current user's profile (for edge functions)
-- ============================================

CREATE OR REPLACE FUNCTION public.get_current_user_profile()
RETURNS public.profiles
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT * FROM public.profiles
    WHERE user_id = auth.uid()
    LIMIT 1;
$$;

-- ============================================
-- HELPER FUNCTION: Check if user owns a resource
-- ============================================

CREATE OR REPLACE FUNCTION public.user_owns_resource(resource_user_id UUID)
RETURNS BOOLEAN
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT resource_user_id = auth.uid();
$$;

-- ============================================
-- COMMENTS
-- ============================================

COMMENT ON FUNCTION public.handle_updated_at() IS 'Auto-updates updated_at timestamp on row modification';
COMMENT ON FUNCTION public.prevent_user_id_change() IS 'Prevents changing user_id to another user';
COMMENT ON FUNCTION public.get_current_user_profile() IS 'Returns the profile of the currently authenticated user';
COMMENT ON FUNCTION public.user_owns_resource(UUID) IS 'Checks if the authenticated user owns the resource';