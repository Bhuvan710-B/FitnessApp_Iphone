-- Supabase Seed: Demo User with 3 Weeks of Realistic Data
-- Run AFTER all migrations are applied
-- Replace 'DEMO_USER_UUID_HERE' with actual user UUID from auth.users

-- ============================================
-- INSTRUCTIONS
-- ============================================
/*
1. Create a user in Supabase Auth Dashboard (or via sign-up in app)
2. Get their UUID: SELECT id FROM auth.users WHERE email = 'demo@example.com';
3. Replace DEMO_USER_UUID_HERE below with that UUID
4. Run this script in Supabase SQL Editor
*/

DO $$
DECLARE
    v_user_id UUID := 'DEMO_USER_UUID_HERE'::UUID; -- REPLACE THIS
    v_workout_id UUID;
    v_exercise_log_id UUID;
    v_set_id UUID;
    v_day_offset INTEGER;
    v_set_num INTEGER;
    v_base_date DATE := CURRENT_DATE - INTERVAL '21 days';
BEGIN
    -- ============================================
    -- PROFILE & SETTINGS
    -- ============================================
    INSERT INTO public.profiles (user_id, name, daily_calorie_target, daily_water_target_ml,
        daily_protein_target_grams, daily_carbs_target_grams, daily_fat_target_grams,
        weight_kg, height_cm, age, timezone, is_lava_animation_theme)
    VALUES (v_user_id, 'Demo Athlete', 2400, 3000, 160.0, 250.0, 70.0, 75.0, 178.0, 26, 'America/Los_Angeles', true)
    ON CONFLICT (user_id) DO UPDATE SET
        name = EXCLUDED.name,
        daily_calorie_target = EXCLUDED.daily_calorie_target,
        daily_water_target_ml = EXCLUDED.daily_water_target_ml,
        daily_protein_target_grams = EXCLUDED.daily_protein_target_grams,
        daily_carbs_target_grams = EXCLUDED.daily_carbs_target_grams,
        daily_fat_target_grams = EXCLUDED.daily_fat_target_grams;

    INSERT INTO public.goals (user_id, calorie_goal, water_goal_ml, sets_goal,
        protein_goal_grams, carbs_goal_grams, fat_goal_grams, streak_days, last_active_date, has_onboarded)
    VALUES (v_user_id, 2400, 3000, 16, 160.0, 250.0, 70.0, 14, CURRENT_DATE, true)
    ON CONFLICT (user_id) DO UPDATE SET
        streak_days = EXCLUDED.streak_days,
        last_active_date = EXCLUDED.last_active_date;

    INSERT INTO public.user_settings (user_id, timezone, units, theme, reminders_enabled,
        reminder_interval_minutes, sound_enabled, haptics_enabled)
    VALUES (v_user_id, 'America/Los_Angeles', 'metric', 'system', true, 90, true, true)
    ON CONFLICT (user_id) DO NOTHING;

    INSERT INTO public.ember_state (user_id, current_stage, current_xp, xp_to_next_stage,
        streak_days, last_activity_date, mood, total_workouts_completed, total_volume_kg)
    VALUES (v_user_id, 3, 150, 300, 14, CURRENT_DATE - INTERVAL '1 day', 'energized', 28, 45000.0)
    ON CONFLICT (user_id) DO UPDATE SET
        current_stage = EXCLUDED.current_stage,
        current_xp = EXCLUDED.current_xp,
        streak_days = EXCLUDED.streak_days,
        mood = EXCLUDED.mood;

    -- ============================================
    -- PANTRY ITEMS
    -- ============================================
    INSERT INTO public.pantry_items (user_id, name, category, current_quantity, total_capacity, unit,
        daily_usage, restock_threshold, storage_location, calories_per_serving, protein_per_serving,
        carbs_per_serving, fat_per_serving, expiry_date, added_date) VALUES
    (v_user_id, 'Whey Protein Isolate', 'supplement', 1.5, 2.0, 'kg', 0.03, 0.3, 'cupboard', 120, 27.0, 2.0, 1.0, CURRENT_DATE + INTERVAL '90 days', v_base_date),
    (v_user_id, 'Creatine Monohydrate', 'supplement', 0.3, 0.5, 'kg', 0.005, 0.05, 'cupboard', 0, 0.0, 0.0, 0.0, CURRENT_DATE + INTERVAL '180 days', v_base_date),
    (v_user_id, 'Chicken Breast', 'meatAndEggs', 1.2, 2.0, 'kg', 0.2, 0.3, 'fridge', 165, 31.0, 0.0, 3.6, CURRENT_DATE + INTERVAL '3 days', v_base_date + INTERVAL '1 day'),
    (v_user_id, 'Brown Rice', 'grainsAndFlour', 3.0, 5.0, 'kg', 0.15, 0.5, 'cupboard', 130, 2.7, 28.0, 0.9, CURRENT_DATE + INTERVAL '365 days', v_base_date),
    (v_user_id, 'Greek Yogurt', 'dairy', 0.5, 1.0, 'kg', 0.17, 0.2, 'fridge', 59, 10.0, 3.6, 0.4, CURRENT_DATE + INTERVAL '7 days', v_base_date + INTERVAL '2 days'),
    (v_user_id, 'Bananas', 'fruit', 6.0, 8.0, 'pcs', 2.0, 2.0, 'cupboard', 89, 1.1, 23.0, 0.3, CURRENT_DATE + INTERVAL '5 days', v_base_date + INTERVAL '3 days'),
    (v_user_id, 'Spinach', 'vegetables', 0.3, 0.5, 'kg', 0.06, 0.1, 'fridge', 23, 2.9, 3.6, 0.4, CURRENT_DATE + INTERVAL '4 days', v_base_date + INTERVAL '4 days'),
    (v_user_id, 'Olive Oil', 'oilsAndSpices', 0.4, 0.5, 'L', 0.015, 0.05, 'cupboard', 884, 0.0, 0.0, 100.0, CURRENT_DATE + INTERVAL '365 days', v_base_date),
    (v_user_id, 'Eggs', 'meatAndEggs', 10.0, 12.0, 'pcs', 2.0, 4.0, 'fridge', 70, 6.3, 0.6, 5.0, CURRENT_DATE + INTERVAL '14 days', v_base_date + INTERVAL '5 days'),
    (v_user_id, 'Oats', 'grainsAndFlour', 1.5, 2.0, 'kg', 0.05, 0.3, 'cupboard', 389, 16.9, 66.3, 6.9, CURRENT_DATE + INTERVAL '365 days', v_base_date + INTERVAL '6 days')
    ON CONFLICT DO NOTHING;

    -- ============================================
    -- 3 WEEKS OF WORKOUT DATA
    -- ============================================
    FOR v_day_offset IN 0..20 LOOP
        -- Workout every other day (roughly 10-11 workouts in 21 days)
        IF v_day_offset % 2 = 0 THEN
            -- Alternate workout types
            CASE (v_day_offset / 2) % 4
                WHEN 0 THEN -- Push Day (Chest/Shoulders/Triceps)
                    v_workout_id := gen_random_uuid();
                    INSERT INTO public.workouts (id, user_id, name, date, duration_seconds, is_completed, started_at, completed_at)
                    VALUES (v_workout_id, v_user_id, 'Push Day', v_base_date + v_day_offset, 3600 + (random() * 1800)::int, true,
                        v_base_date + v_day_offset + TIME '07:00:00', v_base_date + v_day_offset + TIME '08:00:00');

                    -- Bench Press
                    v_exercise_log_id := gen_random_uuid();
                    INSERT INTO public.workout_sets (id, user_id, workout_id, exercise_name, set_number, weight_kg, reps, is_completed, is_warmup, rest_seconds, timestamp)
                    SELECT gen_random_uuid(), v_user_id, v_workout_id, 'Barbell Bench Press', n,
                        60.0 + (n * 10.0) + (random() * 5.0)::decimal(5,2),
                        12 - n + 1, true, false, 120,
                        v_base_date + v_day_offset + TIME '07:10:00' + (n || ' minutes')::interval
                    FROM generate_series(1, 4) n;

                    -- Incline Dumbbell Press
                    v_exercise_log_id := gen_random_uuid();
                    INSERT INTO public.workout_sets (id, user_id, workout_id, exercise_name, set_number, weight_kg, reps, is_completed, is_warmup, rest_seconds, timestamp)
                    SELECT gen_random_uuid(), v_user_id, v_workout_id, 'Incline Dumbbell Press', n,
                        20.0 + (n * 2.5) + (random() * 2.5)::decimal(5,2),
                        10 - n + 1, true, false, 90,
                        v_base_date + v_day_offset + TIME '07:25:00' + (n || ' minutes')::interval
                    FROM generate_series(1, 3) n;

                    -- Overhead Press
                    v_exercise_log_id := gen_random_uuid();
                    INSERT INTO public.workout_sets (id, user_id, workout_id, exercise_name, set_number, weight_kg, reps, is_completed, is_warmup, rest_seconds, timestamp)
                    SELECT gen_random_uuid(), v_user_id, v_workout_id, 'Standing Overhead Press', n,
                        35.0 + (n * 2.5) + (random() * 2.5)::decimal(5,2),
                        8 - n + 1, true, false, 90,
                        v_base_date + v_day_offset + TIME '07:40:00' + (n || ' minutes')::interval
                    FROM generate_series(1, 3) n;

                WHEN 1 THEN -- Pull Day (Back/Biceps)
                    v_workout_id := gen_random_uuid();
                    INSERT INTO public.workouts (id, user_id, name, date, duration_seconds, is_completed, started_at, completed_at)
                    VALUES (v_workout_id, v_user_id, 'Pull Day', v_base_date + v_day_offset, 3300 + (random() * 1800)::int, true,
                        v_base_date + v_day_offset + TIME '07:00:00', v_base_date + v_day_offset + TIME '07:55:00');

                    -- Pull-ups
                    v_exercise_log_id := gen_random_uuid();
                    INSERT INTO public.workout_sets (id, user_id, workout_id, exercise_name, set_number, weight_kg, reps, is_completed, is_warmup, rest_seconds, timestamp)
                    SELECT gen_random_uuid(), v_user_id, v_workout_id, 'Pull-ups', n,
                        0.0, 10 - n + 1, true, false, 120,
                        v_base_date + v_day_offset + TIME '07:10:00' + (n || ' minutes')::interval
                    FROM generate_series(1, 3) n;

                    -- Barbell Row
                    v_exercise_log_id := gen_random_uuid();
                    INSERT INTO public.workout_sets (id, user_id, workout_id, exercise_name, set_number, weight_kg, reps, is_completed, is_warmup, rest_seconds, timestamp)
                    SELECT gen_random_uuid(), v_user_id, v_workout_id, 'Barbell Row', n,
                        50.0 + (n * 5.0) + (random() * 2.5)::decimal(5,2),
                        10 - n + 1, true, false, 90,
                        v_base_date + v_day_offset + TIME '07:22:00' + (n || ' minutes')::interval
                    FROM generate_series(1, 4) n;

                    -- Dumbbell Curl
                    v_exercise_log_id := gen_random_uuid();
                    INSERT INTO public.workout_sets (id, user_id, workout_id, exercise_name, set_number, weight_kg, reps, is_completed, is_warmup, rest_seconds, timestamp)
                    SELECT gen_random_uuid(), v_user_id, v_workout_id, 'Dumbbell Bicep Curl', n,
                        12.0 + (random() * 2.0)::decimal(5,2),
                        12 - n + 1, true, false, 60,
                        v_base_date + v_day_offset + TIME '07:35:00' + (n || ' minutes')::interval
                    FROM generate_series(1, 3) n;

                WHEN 2 THEN -- Legs Day
                    v_workout_id := gen_random_uuid();
                    INSERT INTO public.workouts (id, user_id, name, date, duration_seconds, is_completed, started_at, completed_at)
                    VALUES (v_workout_id, v_user_id, 'Legs Day', v_base_date + v_day_offset, 3900 + (random() * 1800)::int, true,
                        v_base_date + v_day_offset + TIME '07:00:00', v_base_date + v_day_offset + TIME '08:05:00');

                    -- Squat
                    v_exercise_log_id := gen_random_uuid();
                    INSERT INTO public.workout_sets (id, user_id, workout_id, exercise_name, set_number, weight_kg, reps, is_completed, is_warmup, rest_seconds, timestamp)
                    SELECT gen_random_uuid(), v_user_id, v_workout_id, 'Barbell Back Squat', n,
                        80.0 + (n * 10.0) + (random() * 5.0)::decimal(5,2),
                        10 - n + 1, true, false, 150,
                        v_base_date + v_day_offset + TIME '07:12:00' + (n || ' minutes')::interval
                    FROM generate_series(1, 4) n;

                    -- Romanian Deadlift
                    v_exercise_log_id := gen_random_uuid();
                    INSERT INTO public.workout_sets (id, user_id, workout_id, exercise_name, set_number, weight_kg, reps, is_completed, is_warmup, rest_seconds, timestamp)
                    SELECT gen_random_uuid(), v_user_id, v_workout_id, 'Romanian Deadlift', n,
                        60.0 + (n * 5.0) + (random() * 2.5)::decimal(5,2),
                        8 - n + 1, true, false, 120,
                        v_base_date + v_day_offset + TIME '07:30:00' + (n || ' minutes')::interval
                    FROM generate_series(1, 3) n;

                    -- Leg Press
                    v_exercise_log_id := gen_random_uuid();
                    INSERT INTO public.workout_sets (id, user_id, workout_id, exercise_name, set_number, weight_kg, reps, is_completed, is_warmup, rest_seconds, timestamp)
                    SELECT gen_random_uuid(), v_user_id, v_workout_id, 'Leg Press', n,
                        120.0 + (n * 20.0) + (random() * 10.0)::decimal(5,2),
                        12 - n + 1, true, false, 90,
                        v_base_date + v_day_offset + TIME '07:45:00' + (n || ' minutes')::interval
                    FROM generate_series(1, 3) n;

                WHEN 3 THEN -- Full Body
                    v_workout_id := gen_random_uuid();
                    INSERT INTO public.workouts (id, user_id, name, date, duration_seconds, is_completed, started_at, completed_at)
                    VALUES (v_workout_id, v_user_id, 'Full Body', v_base_date + v_day_offset, 3000 + (random() * 1800)::int, true,
                        v_base_date + v_day_offset + TIME '07:00:00', v_base_date + v_day_offset + TIME '07:50:00');

                    -- Deadlift
                    v_exercise_log_id := gen_random_uuid();
                    INSERT INTO public.workout_sets (id, user_id, workout_id, exercise_name, set_number, weight_kg, reps, is_completed, is_warmup, rest_seconds, timestamp)
                    SELECT gen_random_uuid(), v_user_id, v_workout_id, 'Deadlift', n,
                        90.0 + (n * 10.0) + (random() * 5.0)::decimal(5,2),
                        8 - n + 1, true, false, 150,
                        v_base_date + v_day_offset + TIME '07:10:00' + (n || ' minutes')::interval
                    FROM generate_series(1, 3) n;

                    -- Dumbbell Bench Press
                    v_exercise_log_id := gen_random_uuid();
                    INSERT INTO public.workout_sets (id, user_id, workout_id, exercise_name, set_number, weight_kg, reps, is_completed, is_warmup, rest_seconds, timestamp)
                    SELECT gen_random_uuid(), v_user_id, v_workout_id, 'Dumbbell Bench Press', n,
                        25.0 + (random() * 5.0)::decimal(5,2),
                        10, true, false, 90,
                        v_base_date + v_day_offset + TIME '07:25:00' + (n || ' minutes')::interval
                    FROM generate_series(1, 3) n;

                    -- Lat Pulldown
                    v_exercise_log_id := gen_random_uuid();
                    INSERT INTO public.workout_sets (id, user_id, workout_id, exercise_name, set_number, weight_kg, reps, is_completed, is_warmup, rest_seconds, timestamp)
                    SELECT gen_random_uuid(), v_user_id, v_workout_id, 'Lat Pulldown', n,
                        50.0 + (n * 5.0) + (random() * 2.5)::decimal(5,2),
                        12 - n + 1, true, false, 90,
                        v_base_date + v_day_offset + TIME '07:38:00' + (n || ' minutes')::interval
                    FROM generate_series(1, 3) n;
            END CASE;
        END IF;
    END LOOP;

    -- ============================================
    -- WATER LOGS (daily, 2-4 entries per day)
    -- ============================================
    FOR v_day_offset IN 0..20 LOOP
        INSERT INTO public.water_logs (user_id, amount_ml, timestamp)
        SELECT v_user_id,
            250 + (random() * 500)::int,
            v_base_date + v_day_offset + TIME '08:00:00' + (n || ' hours')::interval
        FROM generate_series(0, 2 + (random() * 2)::int) n;
    END LOOP;

    -- ============================================
    -- FOOD LOGS (3-5 meals per day)
    -- ============================================
    FOR v_day_offset IN 0..20 LOOP
        -- Breakfast
        INSERT INTO public.food_logs (user_id, name, meal_type, calories, protein_grams, carbs_grams, fat_grams, timestamp)
        VALUES (v_user_id, 'Oatmeal with Protein', 'Breakfast', 450 + (random() * 100)::int,
            35.0 + (random() * 10.0)::decimal(4,1), 55.0 + (random() * 15.0)::decimal(4,1), 10.0 + (random() * 5.0)::decimal(4,1),
            v_base_date + v_day_offset + TIME '07:30:00');

        -- Lunch
        INSERT INTO public.food_logs (user_id, name, meal_type, calories, protein_grams, carbs_grams, fat_grams, timestamp)
        VALUES (v_user_id, 'Chicken Rice Bowl', 'Lunch', 650 + (random() * 150)::int,
            45.0 + (random() * 15.0)::decimal(4,1), 70.0 + (random() * 20.0)::decimal(4,1), 15.0 + (random() * 8.0)::decimal(4,1),
            v_base_date + v_day_offset + TIME '12:30:00');

        -- Dinner
        INSERT INTO public.food_logs (user_id, name, meal_type, calories, protein_grams, carbs_grams, fat_grams, timestamp)
        VALUES (v_user_id, 'Salmon with Veggies', 'Dinner', 550 + (random() * 100)::int,
            40.0 + (random() * 10.0)::decimal(4,1), 35.0 + (random() * 15.0)::decimal(4,1), 25.0 + (random() * 10.0)::decimal(4,1),
            v_base_date + v_day_offset + TIME '19:00:00');

        -- Random snack
        IF random() < 0.7 THEN
            INSERT INTO public.food_logs (user_id, name, meal_type, calories, protein_grams, carbs_grams, fat_grams, timestamp)
            VALUES (v_user_id, 'Greek Yogurt & Banana', 'Snacks', 200 + (random() * 100)::int,
                20.0 + (random() * 10.0)::decimal(4,1), 25.0 + (random() * 10.0)::decimal(4,1), 5.0 + (random() * 5.0)::decimal(4,1),
                v_base_date + v_day_offset + TIME '15:30:00');
        END IF;
    END LOOP;

    RAISE NOTICE 'Demo data seeded for user %', v_user_id;
END $$;

-- ============================================
-- VERIFICATION QUERIES
-- ============================================

/*
-- Check data counts:
SELECT
    'profiles' as table_name, COUNT(*) as rows FROM public.profiles WHERE user_id = 'DEMO_USER_UUID_HERE'::UUID
UNION ALL SELECT 'goals', COUNT(*) FROM public.goals WHERE user_id = 'DEMO_USER_UUID_HERE'::UUID
UNION ALL SELECT 'workouts', COUNT(*) FROM public.workouts WHERE user_id = 'DEMO_USER_UUID_HERE'::UUID
UNION ALL SELECT 'workout_sets', COUNT(*) FROM public.workout_sets WHERE user_id = 'DEMO_USER_UUID_HERE'::UUID
UNION ALL SELECT 'water_logs', COUNT(*) FROM public.water_logs WHERE user_id = 'DEMO_USER_UUID_HERE'::UUID
UNION ALL SELECT 'food_logs', COUNT(*) FROM public.food_logs WHERE user_id = 'DEMO_USER_UUID_HERE'::UUID
UNION ALL SELECT 'pantry_items', COUNT(*) FROM public.pantry_items WHERE user_id = 'DEMO_USER_UUID_HERE'::UUID
UNION ALL SELECT 'ember_state', COUNT(*) FROM public.ember_state WHERE user_id = 'DEMO_USER_UUID_HERE'::UUID
UNION ALL SELECT 'user_settings', COUNT(*) FROM public.user_settings WHERE user_id = 'DEMO_USER_UUID_HERE'::UUID;

-- Check workout variety:
SELECT name, COUNT(*) as sessions FROM public.workouts WHERE user_id = 'DEMO_USER_UUID_HERE'::UUID GROUP BY name;
*/