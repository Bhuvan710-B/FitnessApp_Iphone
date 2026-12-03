// Phase 5: Edge Function - Delete Account
// Deploy with: supabase functions deploy delete-account
// Matches schema from 001_initial_schema.sql

import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from "https://esm.sh/@supabase/supabase-js@2"

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
}

serve(async (req) => {
  // Handle CORS preflight
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    // Verify Authorization header
    const authHeader = req.headers.get('Authorization')
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      return new Response(
        JSON.stringify({ error: 'Missing or invalid Authorization header' }),
        { status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    const jwt = authHeader.replace('Bearer ', '')

    // Create Supabase client with user's JWT
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!
    const supabaseAnonKey = Deno.env.get('SUPABASE_ANON_KEY')!
    const supabaseServiceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!

    const supabase = createClient(supabaseUrl, supabaseAnonKey, {
      global: { headers: { Authorization: `Bearer ${jwt}` } },
    })

    // Get the user from JWT
    const { data: { user }, error: userError } = await supabase.auth.getUser(jwt)
    if (userError || !user) {
      return new Response(
        JSON.stringify({ error: 'Invalid token', details: userError?.message }),
        { status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    const userId = user.id

    // Parse request body for confirmation
    const { confirm, password } = await req.json()
    if (!confirm) {
      return new Response(
        JSON.stringify({ error: 'Deletion not confirmed' }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    // Optional: Re-authenticate with password for extra security
    if (password) {
      const { error: reauthError } = await supabase.auth.reauthenticate(password)
      if (reauthError) {
        return new Response(
          JSON.stringify({ error: 'Re-authentication failed', details: reauthError.message }),
          { status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
        )
      }
    }

    // Create service role client for admin operations
    const adminSupabase = createClient(supabaseUrl, supabaseServiceKey, {
      auth: { autoRefreshToken: false, persistSession: false }
    })

    // Delete user data from all tables (RLS allows service role to bypass)
    // Order matters: delete dependent tables first
    const tables = [
      'workout_sets',
      'workouts',
      'ghost_snapshots',
      'water_logs',
      'food_logs',
      'pantry_items',
      'ember_state',
      'user_settings',
      'goals',
      'profiles',
    ]

    for (const table of tables) {
      const { error } = await adminSupabase
        .from(table)
        .delete()
        .eq('user_id', userId)

      if (error) {
        console.error(`Error deleting from ${table}:`, error)
        // Continue with other tables
      }
    }

    // Delete the auth user
    const { error: deleteError } = await adminSupabase.auth.admin.deleteUser(userId)
    if (deleteError) {
      return new Response(
        JSON.stringify({ error: 'Failed to delete auth user', details: deleteError.message }),
        { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    return new Response(
      JSON.stringify({ success: true, message: 'Account deleted successfully' }),
      { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )

  } catch (error) {
    console.error('Delete account error:', error)
    return new Response(
      JSON.stringify({ error: 'Internal server error', details: error.message }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )
  }
})