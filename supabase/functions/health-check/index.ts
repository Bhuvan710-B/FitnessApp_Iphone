// Phase 6: Edge Function - Health Check
// Deploy with: supabase functions deploy health-check

import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from "https://esm.sh/@supabase/supabase-js@2"

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'GET, OPTIONS',
}

serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!
    const supabaseServiceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!

    const supabase = createClient(supabaseUrl, supabaseServiceKey, {
      auth: { autoRefreshToken: false, persistSession: false }
    })

    // Check database connectivity
    const { data: profiles, error: dbError } = await supabase
      .from('profiles')
      .select('id')
      .limit(1)

    if (dbError) {
      return new Response(
        JSON.stringify({
          status: 'degraded',
          database: 'error',
          error: dbError.message,
          timestamp: new Date().toISOString()
        }),
        { status: 503, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    // Check auth
    const { data: authData, error: authError } = await supabase.auth.admin.listUsers({ page: 1, perPage: 1 })
    if (authError) {
      return new Response(
        JSON.stringify({
          status: 'degraded',
          auth: 'error',
          error: authError.message,
          timestamp: new Date().toISOString()
        }),
        { status: 503, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    return new Response(
      JSON.stringify({
        status: 'healthy',
        database: 'connected',
        auth: 'connected',
        timestamp: new Date().toISOString(),
        version: '1.0.0'
      }),
      { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )

  } catch (error) {
    return new Response(
      JSON.stringify({
        status: 'unhealthy',
        error: error.message,
        timestamp: new Date().toISOString()
      }),
      { status: 503, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )
  }
})