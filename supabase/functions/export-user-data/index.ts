/**
 * Export User Data Edge Function
 * Returns complete JSON export of authenticated user's data for GDPR/account portability
 *
 * GET /functions/v1/export-user-data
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
  "Access-Control-Allow-Methods": "GET, OPTIONS",
};

// Tables matching 001_initial_schema.sql + 005_sync_metadata + 006_ghost_snapshots migrations
const ALL_TABLES = [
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
  "sync_metadata",
];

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

  if (req.method !== "GET") {
    return new Response(JSON.stringify({ error: "Method not allowed" }), {
      status: 405,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }

  const exportData: Record<string, unknown[]> = {};
  const errors: string[] = [];

  // Export all user data
  for (const table of ALL_TABLES) {
    try {
      const { data, error } = await supabase
        .from(table)
        .select("*")
        .eq("user_id", user.id)
        .order("created_at", { descending: true });

      if (error) {
        console.error(`Error exporting ${table}:`, error);
        errors.push(`Failed to export ${table}: ${error.message}`);
        continue;
      }

      exportData[table] = data || [];
    } catch (e) {
      console.error(`Exception exporting ${table}:`, e);
      errors.push(`Failed to export ${table}`);
    }
  }

  // Include export metadata
  const exportMeta = {
    exportDate: new Date().toISOString(),
    userId: user.id,
    email: user.email,
    tableCounts: Object.fromEntries(
      Object.entries(exportData).map(([table, rows]) => [table, rows.length])
    ),
    errors: errors.length > 0 ? errors : undefined,
  };

  const response = {
    user: {
      id: user.id,
      email: user.email,
      created_at: user.created_at,
    },
    metadata: exportMeta,
    data: exportData,
  };

  return new Response(JSON.stringify(response, null, 2), {
    status: 200,
    headers: {
      ...corsHeaders,
      "Content-Type": "application/json",
      "Content-Disposition": `attachment; filename="fitness-app-data-${user.id}.json"`,
    },
  });
});