// @ts-nocheck
import { serve } from 'https://deno.land/std@0.168.0/http/server.ts'
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type, x-cron-secret',
}

serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  if (req.method !== 'POST') {
    return new Response(
      JSON.stringify({ error: { message: 'Method not allowed' } }),
      { status: 405, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )
  }

  try {
    const authHeader = req.headers.get('Authorization')
    const xCronSecret = req.headers.get('x-cron-secret')
    const cronSecret = Deno.env.get('CRON_SECRET')

    const isAuthorized =
      cronSecret &&
      ((authHeader && authHeader === `Bearer ${cronSecret}`) ||
       (xCronSecret && xCronSecret === cronSecret))

    if (!isAuthorized) {
      return new Response(
        JSON.stringify({ error: { message: 'Unauthorized: Invalid or missing CRON_SECRET' } }),
        { status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    const supabaseUrl = Deno.env.get('SUPABASE_URL') ?? ''
    const supabaseServiceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''

    if (!supabaseUrl || !supabaseServiceKey) {
      return new Response(
        JSON.stringify({ error: { message: 'Server configuration error' } }),
        { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    let body = {}
    try {
      body = await req.json()
    } catch {
      // Body may be empty or not json
    }

    const forceGenerate = body?.force_generate === true

    // Compute current date and day-of-month in Asia/Karachi (UTC+5)
    const now = new Date()
    const formatter = new Intl.DateTimeFormat('en-CA', {
      timeZone: 'Asia/Karachi',
      year: 'numeric',
      month: '2-digit',
      day: '2-digit',
    })
    const karachiDate = formatter.format(now) // YYYY-MM-DD
    const karachiFirstOfMonth = `${karachiDate.substring(0, 8)}01`

    const dayFormatter = new Intl.DateTimeFormat('en-US', {
      timeZone: 'Asia/Karachi',
      day: 'numeric',
    })
    const karachiDay = parseInt(dayFormatter.format(now), 10)

    const adminClient = createClient(supabaseUrl, supabaseServiceKey)

    let generatedCount = 0
    if (karachiDay === 1 || forceGenerate) {
      const { data: genData, error: genError } = await adminClient.rpc(
        'generate_monthly_bills',
        { p_billing_month: karachiFirstOfMonth }
      )
      if (genError) {
        throw new Error(`generate_monthly_bills RPC failed: ${genError.message}`)
      }
      generatedCount = genData?.generated_count ?? genData?.[0]?.generated_count ?? 0
    }

    const { data: transData, error: transError } = await adminClient.rpc(
      'transition_overdue_bills',
      { p_today: karachiDate }
    )
    if (transError) {
      throw new Error(`transition_overdue_bills RPC failed: ${transError.message}`)
    }
    const overdueCount = transData?.transitioned_count ?? transData?.[0]?.transitioned_count ?? 0

    return new Response(
      JSON.stringify({
        date_pkt: karachiDate,
        bills_generated: generatedCount,
        bills_marked_overdue: overdueCount,
      }),
      { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )
  } catch (err) {
    return new Response(
      JSON.stringify({ error: { message: err instanceof Error ? err.message : 'Internal Server Error' } }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )
  }
})
