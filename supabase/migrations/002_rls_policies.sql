-- Phase 1: Row Level Security Policies
-- Run AFTER 001_initial_schema.sql
-- Ensures users can ONLY access their own data

-- ============================================
-- ENABLE ROW LEVEL SECURITY ON ALL TABLES
-- ============================================

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.goals ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.workouts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.workout_sets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.water_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.food_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pantry_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ember_state ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sync_metadata ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ghost_snapshots ENABLE ROW LEVEL SECURITY;

-- ============================================
-- RLS POLICIES: USER ISOLATION
-- ============================================
-- Pattern: A user can SELECT/INSERT/UPDATE/DELETE only rows where user_id = auth.uid()

-- Profiles
CREATE POLICY "Profiles: Select own" ON public.profiles
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Profiles: Insert own" ON public.profiles
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Profiles: Update own" ON public.profiles
    FOR UPDATE USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Profiles: Delete own" ON public.profiles
    FOR DELETE USING (auth.uid() = user_id);

-- Goals
CREATE POLICY "Goals: Select own" ON public.goals
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Goals: Insert own" ON public.goals
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Goals: Update own" ON public.goals
    FOR UPDATE USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Goals: Delete own" ON public.goals
    FOR DELETE USING (auth.uid() = user_id);

-- Workouts
CREATE POLICY "Workouts: Select own" ON public.workouts
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Workouts: Insert own" ON public.workouts
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Workouts: Update own" ON public.workouts
    FOR UPDATE USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Workouts: Delete own" ON public.workouts
    FOR DELETE USING (auth.uid() = user_id);

-- Workout Sets
CREATE POLICY "Workout Sets: Select own" ON public.workout_sets
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Workout Sets: Insert own" ON public.workout_sets
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Workout Sets: Update own" ON public.workout_sets
    FOR UPDATE USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Workout Sets: Delete own" ON public.workout_sets
    FOR DELETE USING (auth.uid() = user_id);

-- Water Logs
CREATE POLICY "Water Logs: Select own" ON public.water_logs
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Water Logs: Insert own" ON public.water_logs
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Water Logs: Update own" ON public.water_logs
    FOR UPDATE USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Water Logs: Delete own" ON public.water_logs
    FOR DELETE USING (auth.uid() = user_id);

-- Food Logs
CREATE POLICY "Food Logs: Select own" ON public.food_logs
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Food Logs: Insert own" ON public.food_logs
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Food Logs: Update own" ON public.food_logs
    FOR UPDATE USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Food Logs: Delete own" ON public.food_logs
    FOR DELETE USING (auth.uid() = user_id);

-- Pantry Items
CREATE POLICY "Pantry Items: Select own" ON public.pantry_items
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Pantry Items: Insert own" ON public.pantry_items
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Pantry Items: Update own" ON public.pantry_items
    FOR UPDATE USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Pantry Items: Delete own" ON public.pantry_items
    FOR DELETE USING (auth.uid() = user_id);

-- Ember State
CREATE POLICY "Ember State: Select own" ON public.ember_state
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Ember State: Insert own" ON public.ember_state
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Ember State: Update own" ON public.ember_state
    FOR UPDATE USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Ember State: Delete own" ON public.ember_state
    FOR DELETE USING (auth.uid() = user_id);

-- User Settings
CREATE POLICY "User Settings: Select own" ON public.user_settings
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "User Settings: Insert own" ON public.user_settings
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "User Settings: Update own" ON public.user_settings
    FOR UPDATE USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "User Settings: Delete own" ON public.user_settings
    FOR DELETE USING (auth.uid() = user_id);

-- ============================================
-- PREVENT USER_ID TAMPERING
-- ============================================
-- Ensure a user cannot change the user_id to another user's ID

CREATE POLICY "Profiles: Prevent user_id change" ON public.profiles
    FOR UPDATE USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- Note: The above pattern (USING + WITH CHECK with same condition)
-- already prevents user_id changes for all tables.

-- ============================================
-- GRANT USAGE ON SEQUENCES
-- ============================================

-- No sequences needed as we use UUID with gen_random_uuid()

-- ============================================
-- COMMENTS
-- ============================================

COMMENT ON POLICY "Profiles: Select own" ON public.profiles IS 'Users can only view their own profile';
COMMENT ON POLICY "Workouts: Select own" ON public.workouts IS 'Users can only view their own workouts';
COMMENT ON POLICY "Water Logs: Select own" ON public.water_logs IS 'Users can only view their own hydration logs';
COMMENT ON POLICY "Food Logs: Select own" ON public.food_logs IS 'Users can only view their own nutrition logs';

-- Sync Metadata
CREATE POLICY "Sync Metadata: Select own" ON public.sync_metadata
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Sync Metadata: Insert own" ON public.sync_metadata
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Sync Metadata: Update own" ON public.sync_metadata
    FOR UPDATE USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Sync Metadata: Delete own" ON public.sync_metadata
    FOR DELETE USING (auth.uid() = user_id);

-- Ghost Snapshots
CREATE POLICY "Ghost Snapshots: Select own" ON public.ghost_snapshots
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Ghost Snapshots: Insert own" ON public.ghost_snapshots
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Ghost Snapshots: Update own" ON public.ghost_snapshots
    FOR UPDATE USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Ghost Snapshots: Delete own" ON public.ghost_snapshots
    FOR DELETE USING (auth.uid() = user_id);