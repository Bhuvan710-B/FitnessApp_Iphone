/**
 * Sync Delta Edge Function
 * Handles bidirectional sync between iOS client and Supabase
 *
 * POST /functions/v1/sync-delta
 * Request body: {
 *   lastSyncedAt: string (ISO timestamp),
 *   deviceId: string,
 *   changes: {
 *     upserts: {table: string, rows: any[]}[],
 *     tombstones: {table: string, id: string}[]
 *   }
 * }
 *
 * Response: {
 *   changes: {
 *     upserts: {table: string, rows: any[]}[],
 *     tombstones: {table: string, id: string, deletedAt: string}[]
 *   },
 *   syncVersion: number
 * }
 */

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
const supabaseServiceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

const supabase = createClient(supabaseUrl, supabaseServiceRoleKey, {
  db: { schemaName: "public" },
  auth: { autoRefreshToken: false },
});

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

interface SyncDeltaRequest {
  lastSyncedAt: string;
  deviceId?: string;
  changes: {
    upserts: Array<{
      table: string;
      rows: unknown[];
    }>;
    tombstones: Array<{
      table: string;
      id: string;
    }>;
  };
}

// Tables matching 001_initial_schema.sql + 005_sync_metadata + 006_ghost_snapshots migrations
const VALID_TABLES = [
  "profiles",
  "goals",
  "workouts",
  "workout_sets",
  "water_logs",
  "food_logs",
  "pantry_items",
  "ember_state",
  "user_settings",
  "ghost_snapshots",
];

const TABLE_COLUMN_MAP: Record<string, string[]> = {
  profiles: [
    "id", "user_id", "name", "daily_calorie_target", "daily_water_target_ml",
    "daily_protein_target_grams", "daily_carbs_target_grams", "daily_fat_target_grams",
    "weight_kg", "height_cm", "age", "biological_sex", "health_sync_date",
    "is_lava_animation_theme", "live_activities_enabled", "reminder_interval_minutes",
    "sound_and_haptics_enabled", "timezone"
  ],
  goals: [
    "id", "user_id", "calorie_goal", "water_goal_ml", "sets_goal",
    "protein_goal_grams", "carbs_goal_grams", "fat_goal_grams",
    "streak_days", "last_active_date", "has_onboarded", "health_kit_enabled",
    "sound_and_haptics_enabled"
  ],
  workouts: [
    "id", "user_id", "name", "date", "duration_seconds", "is_completed", "notes",
    "started_at", "completed_at"
  ],
  workout_sets: [
    "id", "user_id", "workout_id", "exercise_name", "set_number", "weight_kg",
    "reps", "is_completed", "is_pr", "is_warmup", "rest_seconds", "rpe", "timestamp"
  ],
  water_logs: ["id", "user_id", "timestamp", "amount_ml"],
  food_logs: [
    "id", "user_id", "timestamp", "name", "meal_type", "calories",
    "protein_grams", "carbs_grams", "fat_grams"
  ],
  pantry_items: [
    "id", "user_id", "name", "category", "current_quantity", "total_capacity",
    "unit", "daily_usage", "restock_threshold", "last_used_date", "target_muscle_focus",
    "notes", "is_available", "calories_per_serving", "protein_per_serving",
    "carbs_per_serving", "fat_per_serving", "storage_location", "expiry_date",
    "is_ticked_in_shopping_list", "added_date"
  ],
  ember_state: [
    "id", "user_id", "current_stage", "current_xp", "xp_to_next_stage",
    "streak_days", "last_activity_date", "last_activity_timestamp", "mood",
    "total_workouts_completed", "total_volume_kg"
  ],
  user_settings: [
    "id", "user_id", "timezone", "units", "theme", "reminders_enabled",
    "reminder_interval_minutes", "sound_enabled", "haptics_enabled", "health_kit_sync_enabled"
  ],
  ghost_snapshots: [
    "id", "user_id", "exercise_id", "exercise_name", "source_session_id",
    "kind_raw", "sets_json"
  ],
};

export const handler = serve(async (req: Request) => {
  // Handle CORS preflight
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  const authHeader = req.headers.get("Authorization");
  if (!authHeader?.startsWith("Bearer ")) {
    return new Response(JSON.stringify({ error: "Missing or invalid authorization header" }), {
      status: 401,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }

  const token = authHeader.substring(7);
  const { data: { user }, error: authError } = await supabase.auth.getUser(token);

  if (authError || !user) {
    return new Response(JSON.stringify({ error: "Invalid authentication token" }), {
      status: 401,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }

  if (req.method !== "POST") {
    return new Response(JSON.stringify({ error: "Method not allowed" }), {
      status: 405,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }

  try {
    const body: SyncDeltaRequest = await req.json();
    const { lastSyncedAt, deviceId, changes } = body;

    // Validate request
    if (!lastSyncedAt) {
      return new Response(JSON.stringify({ error: "lastSyncedAt is required" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    // Validate tables
    for (const upsert of changes.upserts) {
      if (!VALID_TABLES.includes(upsert.table)) {
        return new Response(JSON.stringify({ error: `Invalid table: ${upsert.table}` }), {
          status: 400,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }
    }

    for (const tombstone of changes.tombstones) {
      if (!VALID_TABLES.includes(tombstone.table)) {
        return new Response(JSON.stringify({ error: `Invalid table: ${tombstone.table}` }), {
          status: 400,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }
    }

    // Begin transaction
    const results: {
      upserts: Array<{ table: string; rows: unknown[] }>;
      tombstones: Array<{ table: string; id: string; deletedAt: string }>;
    } = { upserts: [], tombstones: [] };

    // Process upserts (server-side validation)
    for (const upsert of changes.upserts) {
      try {
        // Validate user_id matches authenticated user
        for (const row of upsert.rows as Record<string, unknown>[]) {
          if ((row as Record<string, unknown>).user_id !== user.id) {
            return new Response(JSON.stringify({ error: "Cannot modify another user's data" }), {
              status: 403,
              headers: { ...corsHeaders, "Content-Type": "application/json" },
            });
          }
        }

        // Validate numeric fields for negative values
        for (const row of upsert.rows as Record<string, unknown>[]) {
          const tableColumns = TABLE_COLUMN_MAP[upsert.table] || [];

          for (const [key, value] of Object.entries(row)) {
            if (!tableColumns.includes(key)) continue;

            // Numeric validation
            if (typeof value === "number") {
              if (value < 0 && !["weight_kg", "rest_seconds", "calories", "protein_grams",
                "carbs_grams", "fat_grams", "current_quantity", "total_capacity",
                "daily_usage", "restock_threshold", "amount_ml", "duration_seconds",
                "reps", "set_number", "age", "weight_kg"]
                .includes(key)) {
                // Allow 0 for most numeric fields, but validate upper bounds
                if (value < -1000000 || value > 1000000) {
                  return new Response(JSON.stringify({
                    error: `Invalid value for ${key}: must be between -1000000 and 1000000`
                  }), { status: 400, headers: { "Content-Type": "application/json" } });
                }
              }
            }
          }
        }

        // Perform upsert
        const { data, error } = await supabase
          .from(upsert.table)
          .upsert(upsert.rows, { onConflict: "id" })
          .select("*");

        if (error) {
          console.error(`Upsert error for ${upsert.table}:`, error);
          return new Response(JSON.stringify({ error: `Failed to upsert: ${error.message}` }), {
            status: 500,
            headers: { ...corsHeaders, "Content-Type": "application/json" },
          });
        }

        results.upserts.push({ table: upsert.table, rows: data || [] });
      } catch (e) {
        console.error(`Upsert processing error for ${upsert.table}:`, e);
        return new Response(JSON.stringify({ error: `Upsert processing failed: ${e}` }), {
          status: 500,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }
    }

    // Process soft deletes (tombstones)
    for (const tombstone of changes.tombstones) {
      try {
        const { error } = await supabase
          .from(tombstone.table)
          .update({
            deleted_at: new Date().toISOString(),
            updated_at: new Date().toISOString(),
          })
          .eq("id", tombstone.id)
          .eq("user_id", user.id);

        if (error) {
          console.error(`Tombstone error for ${tombstone.table}:`, error);
          return new Response(JSON.stringify({ error: `Failed to soft-delete: ${error.message}` }), {
            status: 500,
            headers: { ...corsHeaders, "Content-Type": "application/json" },
          });
        }

        results.tombstones.push({
          table: tombstone.table,
          id: tombstone.id,
          deletedAt: new Date().toISOString(),
        });
      } catch (e) {
        console.error(`Tombstone processing error for ${tombstone.table}:`, e);
        return new Response(JSON.stringify({ error: `Tombstone processing failed: ${e}` }), {
          status: 500,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }
    }

    // Update sync metadata
    const now = new Date().toISOString();
    await supabase.from("sync_metadata").upsert({
      user_id: user.id,
      device_id: deviceId || "unknown",
      last_synced_at: now,
      updated_at: now,
    }, { onConflict: "user_id" });

    // Fetch server changes since last sync (last-write-wins by updated_at)
    for (const table of VALID_TABLES) {
      const { data: serverData, error: serverError } = await supabase
        .from(table)
        .select("*")
        .eq("user_id", user.id)
        .gt("updated_at", lastSyncedAt)
        .is("deleted_at", null);

      if (serverError) {
        console.error(`Server fetch error for ${table}:`, serverError);
        continue;
      }

      if (serverData && serverData.length > 0) {
        results.upserts.push({ table, rows: serverData });
      }

      // Fetch soft-deleted records
      const { data: deletedData, error: deletedError } = await supabase
        .from(table)
        .select("id, deleted_at")
        .eq("user_id", user.id)
        .gt("deleted_at", lastSyncedAt);

      if (deletedError) {
        console.error(`Deleted fetch error for ${table}:`, deletedError);
        continue;
      }

      if (deletedData && deletedData.length > 0) {
        for (const row of deletedData as Array<{ id: string; deleted_at: string }>) {
          results.tombstones.push({
            table,
            id: row.id,
            deletedAt: row.deleted_at,
          });
        }
      }
    }

    // Get current sync version
    const { data: syncMeta, error: syncError } = await supabase
      .from("sync_metadata")
      .select("sync_version")
      .eq("user_id", user.id)
      .single();

    const response = {
      changes: results,
      syncVersion: syncMeta?.sync_version || 1,
    };

    return new Response(JSON.stringify(response), {
      status: 200,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (e) {
    console.error("Sync error:", e);
    return new Response(JSON.stringify({ error: "Internal server error", details: String(e) }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});