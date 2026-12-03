-- Phase 1: Initial Database Schema for Fitness App
-- Generated for Supabase Free Tier
-- Run order: 001_initial_schema.sql, 002_rls_policies.sql, 003_triggers.sql, 004_test_rls.sql

-- ============================================
-- CORE TABLES
-- ============================================

-- Profiles table (extends auth.users)
CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    name TEXT NOT NULL DEFAULT 'Athlete',
    daily_calorie_target INTEGER NOT NULL DEFAULT 2400,
    daily_water_target_ml INTEGER NOT NULL DEFAULT 3000,
    daily_protein_target_grams DECIMAL(6,1) NOT NULL DEFAULT 160.0,
    daily_carbs_target_grams DECIMAL(6,1) NOT NULL DEFAULT 250.0,
    daily_fat_target_grams DECIMAL(6,1) NOT NULL DEFAULT 70.0,
    weight_kg DECIMAL(5,1) DEFAULT 75.0,
    height_cm DECIMAL(5,1) DEFAULT 178.0,
    age INTEGER DEFAULT 26,
    biological_sex TEXT CHECK (biological_sex IN ('male', 'female') OR biological_sex IS NULL),
    health_sync_date TIMESTAMPTZ,
    is_lava_animation_theme BOOLEAN NOT NULL DEFAULT true,
    live_activities_enabled BOOLEAN NOT NULL DEFAULT true,
    reminder_interval_minutes INTEGER NOT NULL DEFAULT 90,
    sound_and_haptics_enabled BOOLEAN NOT NULL DEFAULT true,
    timezone TEXT NOT NULL DEFAULT 'UTC',
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    deleted_at TIMESTAMPTZ,
    client_updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Goals table (daily targets)
CREATE TABLE IF NOT EXISTS public.goals (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    calorie_goal INTEGER NOT NULL DEFAULT 2400,
    water_goal_ml INTEGER NOT NULL DEFAULT 3000,
    sets_goal INTEGER NOT NULL DEFAULT 16,
    protein_goal_grams DECIMAL(6,1) NOT NULL DEFAULT 160.0,
    carbs_goal_grams DECIMAL(6,1) NOT NULL DEFAULT 250.0,
    fat_goal_grams DECIMAL(6,1) NOT NULL DEFAULT 70.0,
    streak_days INTEGER NOT NULL DEFAULT 0,
    last_active_date DATE,
    has_onboarded BOOLEAN NOT NULL DEFAULT false,
    health_kit_enabled BOOLEAN NOT NULL DEFAULT false,
    sound_and_haptics_enabled BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    deleted_at TIMESTAMPTZ,
    client_updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Workout Sessions
CREATE TABLE IF NOT EXISTS public.workouts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    name TEXT NOT NULL DEFAULT 'Daily Workout',
    date TIMESTAMPTZ NOT NULL DEFAULT now(),
    duration_seconds INTEGER NOT NULL DEFAULT 0,
    is_completed BOOLEAN NOT NULL DEFAULT false,
    notes TEXT DEFAULT '',
    started_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    deleted_at TIMESTAMPTZ,
    client_updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Workout Sets (individual sets within exercises)
CREATE TABLE IF NOT EXISTS public.workout_sets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    workout_id UUID NOT NULL REFERENCES public.workouts(id) ON DELETE CASCADE,
    exercise_name TEXT NOT NULL,
    set_number INTEGER NOT NULL DEFAULT 1,
    weight_kg DECIMAL(6,2) NOT NULL DEFAULT 0.0,
    reps INTEGER NOT NULL DEFAULT 10,
    is_completed BOOLEAN NOT NULL DEFAULT false,
    is_pr BOOLEAN NOT NULL DEFAULT false,
    is_warmup BOOLEAN NOT NULL DEFAULT false,
    rest_seconds INTEGER NOT NULL DEFAULT 90,
    rpe DECIMAL(3,1),
    timestamp TIMESTAMPTZ NOT NULL DEFAULT now(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    deleted_at TIMESTAMPTZ,
    client_updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Water Logs (hydration tracking)
CREATE TABLE IF NOT EXISTS public.water_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    amount_ml INTEGER NOT NULL DEFAULT 250,
    timestamp TIMESTAMPTZ NOT NULL DEFAULT now(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    deleted_at TIMESTAMPTZ,
    client_updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Food Logs (nutrition tracking)
CREATE TABLE IF NOT EXISTS public.food_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    name TEXT NOT NULL DEFAULT 'Meal',
    meal_type TEXT NOT NULL DEFAULT 'Breakfast',
    calories INTEGER NOT NULL DEFAULT 0,
    protein_grams DECIMAL(6,1) NOT NULL DEFAULT 0.0,
    carbs_grams DECIMAL(6,1) NOT NULL DEFAULT 0.0,
    fat_grams DECIMAL(6,1) NOT NULL DEFAULT 0.0,
    timestamp TIMESTAMPTZ NOT NULL DEFAULT now(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    deleted_at TIMESTAMPTZ,
    client_updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Pantry Items
CREATE TABLE IF NOT EXISTS public.pantry_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    category TEXT NOT NULL DEFAULT 'supplement',
    current_quantity DECIMAL(10,3) NOT NULL DEFAULT 0.0,
    total_capacity DECIMAL(10,3) NOT NULL DEFAULT 30.0,
    unit TEXT NOT NULL DEFAULT 'servings',
    daily_usage DECIMAL(10,3) NOT NULL DEFAULT 1.0,
    restock_threshold DECIMAL(10,3) NOT NULL DEFAULT 5.0,
    last_used_date TIMESTAMPTZ,
    target_muscle_focus TEXT NOT NULL DEFAULT 'All',
    notes TEXT DEFAULT '',
    is_available BOOLEAN NOT NULL DEFAULT true,
    calories_per_serving INTEGER NOT NULL DEFAULT 0,
    protein_per_serving DECIMAL(6,1) NOT NULL DEFAULT 0.0,
    carbs_per_serving DECIMAL(6,1) NOT NULL DEFAULT 0.0,
    fat_per_serving DECIMAL(6,1) NOT NULL DEFAULT 0.0,
    storage_location TEXT NOT NULL DEFAULT 'cupboard',
    expiry_date TIMESTAMPTZ,
    is_ticked_in_shopping_list BOOLEAN NOT NULL DEFAULT false,
    added_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    deleted_at TIMESTAMPTZ,
    client_updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Ember State (Gamification)
CREATE TABLE IF NOT EXISTS public.ember_state (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    current_stage INTEGER NOT NULL DEFAULT 1,  -- 1=spark, 2=ember, 3=flame, 4=blaze, 5=inferno, 6=starfire
    current_xp INTEGER NOT NULL DEFAULT 0,
    xp_to_next_stage INTEGER NOT NULL DEFAULT 100,
    streak_days INTEGER NOT NULL DEFAULT 0,
    last_activity_date DATE,
    last_activity_timestamp TIMESTAMPTZ,
    mood TEXT NOT NULL DEFAULT 'energized',
    total_workouts_completed INTEGER NOT NULL DEFAULT 0,
    total_volume_kg DECIMAL(10,2) NOT NULL DEFAULT 0.0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    deleted_at TIMESTAMPTZ,
    client_updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- User Settings
CREATE TABLE IF NOT EXISTS public.user_settings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    timezone TEXT NOT NULL DEFAULT 'UTC',
    units TEXT NOT NULL DEFAULT 'metric',  -- 'metric' or 'imperial'
    theme TEXT NOT NULL DEFAULT 'system', -- 'light', 'dark', 'system'
    reminders_enabled BOOLEAN NOT NULL DEFAULT true,
    reminder_interval_minutes INTEGER NOT NULL DEFAULT 90,
    sound_enabled BOOLEAN NOT NULL DEFAULT true,
    haptics_enabled BOOLEAN NOT NULL DEFAULT true,
    health_kit_sync_enabled BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    deleted_at TIMESTAMPTZ,
    client_updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ============================================
-- INDEXES
-- ============================================

-- Composite indexes for efficient querying by user + updated_at (sync cursor)
CREATE INDEX IF NOT EXISTS idx_profiles_user_id ON public.profiles(user_id);
CREATE INDEX IF NOT EXISTS idx_profiles_user_updated ON public.profiles(user_id, updated_at);

CREATE INDEX IF NOT EXISTS idx_goals_user_id ON public.goals(user_id);
CREATE INDEX IF NOT EXISTS idx_goals_user_updated ON public.goals(user_id, updated_at);

CREATE INDEX IF NOT EXISTS idx_workouts_user_id ON public.workouts(user_id);
CREATE INDEX IF NOT EXISTS idx_workouts_user_updated ON public.workouts(user_id, updated_at);
CREATE INDEX IF NOT EXISTS idx_workouts_user_date ON public.workouts(user_id, date DESC);

CREATE INDEX IF NOT EXISTS idx_workout_sets_user_id ON public.workout_sets(user_id);
CREATE INDEX IF NOT EXISTS idx_workout_sets_workout_id ON public.workout_sets(workout_id);
CREATE INDEX IF NOT EXISTS idx_workout_sets_user_updated ON public.workout_sets(user_id, updated_at);

CREATE INDEX IF NOT EXISTS idx_water_logs_user_id ON public.water_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_water_logs_user_updated ON public.water_logs(user_id, updated_at);
CREATE INDEX IF NOT EXISTS idx_water_logs_user_timestamp ON public.water_logs(user_id, timestamp DESC);

CREATE INDEX IF NOT EXISTS idx_food_logs_user_id ON public.food_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_food_logs_user_updated ON public.food_logs(user_id, updated_at);
CREATE INDEX IF NOT EXISTS idx_food_logs_user_timestamp ON public.food_logs(user_id, timestamp DESC);

CREATE INDEX IF NOT EXISTS idx_pantry_items_user_id ON public.pantry_items(user_id);
CREATE INDEX IF NOT EXISTS idx_pantry_items_user_updated ON public.pantry_items(user_id, updated_at);

CREATE INDEX IF NOT EXISTS idx_ember_state_user_id ON public.ember_state(user_id);
CREATE INDEX IF NOT EXISTS idx_ember_state_user_updated ON public.ember_state(user_id, updated_at);

CREATE INDEX IF NOT EXISTS idx_user_settings_user_id ON public.user_settings(user_id);
CREATE INDEX IF NOT EXISTS idx_user_settings_user_updated ON public.user_settings(user_id, updated_at);

-- ============================================
-- CONSTRAINTS (mirroring app validation)
-- ============================================

-- Workout Sets constraints
ALTER TABLE public.workout_sets
    ADD CONSTRAINT chk_reps CHECK (reps BETWEEN 1 AND 100),
    ADD CONSTRAINT chk_weight CHECK (weight_kg BETWEEN 0 AND 500),
    ADD CONSTRAINT chk_rest_seconds CHECK (rest_seconds BETWEEN 0 AND 3600),
    ADD CONSTRAINT chk_rpe CHECK (rpe IS NULL OR (rpe >= 1 AND rpe <= 10));

-- Water Logs constraints
ALTER TABLE public.water_logs
    ADD CONSTRAINT chk_water_amount CHECK (amount_ml BETWEEN 1 AND 3000);

-- Food Logs constraints
ALTER TABLE public.food_logs
    ADD CONSTRAINT chk_calories CHECK (calories BETWEEN 0 AND 5000),
    ADD CONSTRAINT chk_protein CHECK (protein_grams >= 0 AND protein_grams <= 500),
    ADD CONSTRAINT chk_carbs CHECK (carbs_grams >= 0 AND carbs_grams <= 500),
    ADD CONSTRAINT chk_fat CHECK (fat_grams >= 0 AND fat_grams <= 500);

-- Pantry Items constraints
ALTER TABLE public.pantry_items
    ADD CONSTRAINT chk_current_quantity CHECK (current_quantity >= 0),
    ADD CONSTRAINT chk_total_capacity CHECK (total_capacity >= 0),
    ADD CONSTRAINT chk_daily_usage CHECK (daily_usage >= 0),
    ADD CONSTRAINT chk_restock_threshold CHECK (restock_threshold >= 0);

-- Ember State constraints
ALTER TABLE public.ember_state
    ADD CONSTRAINT chk_current_stage CHECK (current_stage BETWEEN 1 AND 6),
    ADD CONSTRAINT chk_current_xp CHECK (current_xp >= 0),
    ADD CONSTRAINT chk_xp_to_next CHECK (xp_to_next_stage >= 0),
    ADD CONSTRAINT chk_streak_days CHECK (streak_days >= 0);

-- User Settings constraints
ALTER TABLE public.user_settings
    ADD CONSTRAINT chk_reminder_interval CHECK (reminder_interval_minutes BETWEEN 5 AND 1440);

-- ============================================
-- UNIQUE CONSTRAINTS (one profile/goals/settings per user)
-- ============================================

ALTER TABLE public.profiles ADD CONSTRAINT unq_profiles_user_id UNIQUE (user_id);
ALTER TABLE public.goals ADD CONSTRAINT unq_goals_user_id UNIQUE (user_id);
ALTER TABLE public.ember_state ADD CONSTRAINT unq_ember_state_user_id UNIQUE (user_id);
ALTER TABLE public.user_settings ADD CONSTRAINT unq_user_settings_user_id UNIQUE (user_id);

-- ============================================
-- COMMENTS
-- ============================================

COMMENT ON TABLE public.profiles IS 'User profile extending auth.users with fitness preferences';
COMMENT ON TABLE public.goals IS 'Daily fitness goals (calories, macros, water, sets)';
COMMENT ON TABLE public.workouts IS 'Workout sessions with exercises and sets';
COMMENT ON TABLE public.workout_sets IS 'Individual sets within workout exercises';
COMMENT ON TABLE public.water_logs IS 'Hydration log entries (append-only)';
COMMENT ON TABLE public.food_logs IS 'Nutrition/food log entries (append-only)';
COMMENT ON TABLE public.pantry_items IS 'Pantry/Stash inventory items';
COMMENT ON TABLE public.ember_state IS 'Gamification state for Ember companion';
COMMENT ON TABLE public.user_settings IS 'User app settings and preferences';