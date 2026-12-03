-- Migration 007: Auto-create user rows on signup
-- Creates profile, goals, user_settings, and ember_state for each new auth user

-- ============================================
-- TRIGGER FUNCTION: Handle new user signup
-- ============================================

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    -- Create profile
    INSERT INTO public.profiles (user_id, name)
    VALUES (
        NEW.id,
        COALESCE(NEW.raw_user_meta_data->>'full_name', 'Athlete')
    )
    ON CONFLICT (user_id) DO NOTHING;

    -- Create goals
    INSERT INTO public.goals (user_id)
    VALUES (NEW.id)
    ON CONFLICT (user_id) DO NOTHING;

    -- Create user settings
    INSERT INTO public.user_settings (user_id, timezone)
    VALUES (NEW.id, COALESCE(NEW.raw_user_meta_data->>'timezone', 'UTC'))
    ON CONFLICT (user_id) DO NOTHING;

    -- Create ember state (starts as a spark)
    INSERT INTO public.ember_state (user_id, current_stage, mood)
    VALUES (NEW.id, 1, 'energized')
    ON CONFLICT (user_id) DO NOTHING;

    RETURN NEW;
END;
$$;

-- ============================================
-- TRIGGER: Fire on auth.users INSERT
-- ============================================

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_new_user();

COMMENT ON FUNCTION public.handle_new_user() IS 'Auto-creates profile, goals, user_settings, and ember_state when a new user signs up';