// @ts-nocheck
import { serve } from 'https://deno.land/std@0.168.0/http/server.ts'
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    const authHeader = req.headers.get('Authorization')
    if (!authHeader) {
      return new Response(
        JSON.stringify({ error: { message: 'Missing Authorization header' } }),
        { status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    const supabaseUrl = Deno.env.get('SUPABASE_URL') ?? ''
    const supabaseAnonKey = Deno.env.get('SUPABASE_ANON_KEY') ?? ''
    const supabaseServiceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''

    if (!supabaseUrl || !supabaseAnonKey || !supabaseServiceKey) {
      return new Response(
        JSON.stringify({ error: { message: 'Server configuration error' } }),
        { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    const supabaseClient = createClient(supabaseUrl, supabaseAnonKey, {
      global: { headers: { Authorization: authHeader } },
    })

    const token = authHeader.replace('Bearer ', '')
    const { data: { user }, error: userError } = await supabaseClient.auth.getUser(token)

    if (userError || !user) {
      return new Response(
        JSON.stringify({ error: { message: 'Invalid or expired token' } }),
        { status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    const adminClient = createClient(supabaseUrl, supabaseServiceKey)

    const { data: profile, error: profileError } = await adminClient
      .from('profiles')
      .select('role')
      .eq('id', user.id)
      .single()

    if (profileError || !profile || profile.role !== 'admin') {
      return new Response(
        JSON.stringify({ error: { message: 'Forbidden: Admin access required' } }),
        { status: 403, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    let body
    try {
      body = await req.json()
    } catch {
      return new Response(
        JSON.stringify({ error: { message: 'Malformed JSON request body' } }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    const action = body.action ?? 'create'

    // =========================================================================
    // ACTION: DISABLE APP LOGIN (Convert App User -> Cash Only)
    // =========================================================================
    if (action === 'disable_app_login') {
      const { customer_id } = body
      if (!customer_id) {
        return new Response(
          JSON.stringify({ error: { message: 'customer_id is required' } }),
          { status: 422, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
        )
      }

      const { data: customer, error: custErr } = await adminClient
        .from('customers')
        .select('id, auth_user_id')
        .eq('id', customer_id)
        .single()

      if (custErr || !customer) {
        return new Response(
          JSON.stringify({ error: { message: 'Customer not found' } }),
          { status: 404, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
        )
      }

      await adminClient
        .from('customers')
        .update({ auth_user_id: null })
        .eq('id', customer_id)

      if (customer.auth_user_id) {
        await adminClient.from('profiles').delete().eq('id', customer.auth_user_id)
        await adminClient.auth.admin.deleteUser(customer.auth_user_id)
      }

      return new Response(
        JSON.stringify({ success: true }),
        { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    // =========================================================================
    // ACTION: ENABLE APP LOGIN OR RESET PIN (Cash Only -> App User / Update PIN)
    // =========================================================================
    if (action === 'enable_app_login' || action === 'reset_pin') {
      const { customer_id, pin } = body
      const pinRegex = /^[0-9]{4}$/
      if (!customer_id || !pin || !pinRegex.test(String(pin))) {
        return new Response(
          JSON.stringify({ error: { message: 'Valid customer_id and 4-digit PIN are required' } }),
          { status: 422, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
        )
      }

      const { data: customer, error: custErr } = await adminClient
        .from('customers')
        .select('id, full_name, phone, email, auth_user_id')
        .eq('id', customer_id)
        .single()

      if (custErr || !customer) {
        return new Response(
          JSON.stringify({ error: { message: 'Customer not found' } }),
          { status: 404, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
        )
      }

      const normalizedPin = String(pin) + '00'

      if (customer.auth_user_id) {
        const { error: updErr } = await adminClient.auth.admin.updateUserById(
          customer.auth_user_id,
          { password: normalizedPin }
        )
        if (updErr) {
          return new Response(
            JSON.stringify({ error: { message: updErr.message } }),
            { status: 422, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
          )
        }
        return new Response(
          JSON.stringify({ success: true }),
          { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
        )
      }

      const email = customer.email && customer.email.trim().length > 0
        ? customer.email.trim()
        : `${customer.phone}@nextgent.local`

      const { data: authData, error: authError } = await adminClient.auth.admin.createUser({
        email,
        password: normalizedPin,
        email_confirm: true,
        user_metadata: { full_name: customer.full_name },
      })

      if (authError || !authData.user) {
        return new Response(
          JSON.stringify({ error: { message: authError?.message || 'Failed to create app login' } }),
          { status: 422, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
        )
      }

      const newUserId = authData.user.id

      const { error: profErr } = await adminClient.from('profiles').insert({
        id: newUserId,
        role: 'client',
        full_name: customer.full_name,
        phone: customer.phone,
      })

      if (profErr) {
        await adminClient.auth.admin.deleteUser(newUserId)
        return new Response(
          JSON.stringify({ error: { message: `Failed to create profile: ${profErr.message}` } }),
          { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
        )
      }

      const { error: linkErr } = await adminClient
        .from('customers')
        .update({ auth_user_id: newUserId })
        .eq('id', customer_id)

      if (linkErr) {
        await adminClient.from('profiles').delete().eq('id', newUserId)
        await adminClient.auth.admin.deleteUser(newUserId)
        return new Response(
          JSON.stringify({ error: { message: `Failed to link customer: ${linkErr.message}` } }),
          { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
        )
      }

      return new Response(
        JSON.stringify({ success: true }),
        { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    // =========================================================================
    // DEFAULT ACTION: CREATE NEW APP CUSTOMER
    // =========================================================================
    const {
      full_name,
      phone,
      pin,
      package_id,
      address_area,
      connection_status = 'active',
      email: rawEmail,
      cnic,
      billing_day = 5,
      notes,
    } = body

    const errors: Record<string, string> = {}

    if (!full_name || typeof full_name !== 'string' || full_name.trim().length < 2) {
      errors.full_name = 'Full name must be at least 2 characters.'
    }

    const phoneRegex = /^03[0-9]{9}$/
    if (!phone || typeof phone !== 'string' || !phoneRegex.test(phone)) {
      errors.phone = 'Phone must be a valid Pakistani mobile number matching ^03[0-9]{9}$.'
    }

    const pinRegex = /^[0-9]{4}$/
    if (!pin || typeof pin !== 'string' || !pinRegex.test(pin)) {
      errors.pin = 'PIN must be exactly 4 digits.'
    }

    if (!package_id || typeof package_id !== 'string') {
      errors.package_id = 'Package ID is required.'
    }

    if (!address_area || typeof address_area !== 'string' || address_area.trim().length < 2) {
      errors.address_area = 'Address area must be at least 2 characters.'
    }

    if (Object.keys(errors).length > 0) {
      return new Response(
        JSON.stringify({ error: { message: 'Validation failed', details: errors } }),
        { status: 422, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    const { data: pkg, error: pkgError } = await adminClient
      .from('packages')
      .select('id, deleted_at, is_archived')
      .eq('id', package_id)
      .single()

    if (pkgError || !pkg || pkg.deleted_at !== null || pkg.is_archived) {
      return new Response(
        JSON.stringify({ error: { message: 'Package not found or inactive' } }),
        { status: 404, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    const { data: existingCustomer } = await adminClient
      .from('customers')
      .select('id')
      .eq('phone', phone)
      .is('deleted_at', null)
      .maybeSingle()

    if (existingCustomer) {
      return new Response(
        JSON.stringify({ error: { message: 'Active customer with this phone number already exists' } }),
        { status: 409, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    const normalizedPin = pin + '00'
    const email = rawEmail && typeof rawEmail === 'string' && rawEmail.trim().length > 0
      ? rawEmail.trim()
      : `${phone}@nextgent.local`

    const { data: authData, error: authError } = await adminClient.auth.admin.createUser({
      email,
      password: normalizedPin,
      email_confirm: true,
      user_metadata: { full_name: full_name.trim() },
    })

    if (authError || !authData.user) {
      return new Response(
        JSON.stringify({ error: { message: authError?.message || 'Failed to create auth user' } }),
        { status: 422, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    const userId = authData.user.id

    const { error: newProfileError } = await adminClient.from('profiles').insert({
      id: userId,
      role: 'client',
      full_name: full_name.trim(),
      phone,
    })

    if (newProfileError) {
      await adminClient.auth.admin.deleteUser(userId)
      return new Response(
        JSON.stringify({ error: { message: `Failed to create profile: ${newProfileError.message}` } }),
        { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    const { data: customerData, error: customerInsertError } = await adminClient
      .from('customers')
      .insert({
        auth_user_id: userId,
        package_id,
        full_name: full_name.trim(),
        phone,
        address_area: address_area.trim(),
        connection_status,
        email,
        ...(cnic && typeof cnic === 'string' && cnic.trim().length > 0 ? { cnic: cnic.trim() } : {}),
        billing_day: typeof billing_day === 'number' ? billing_day : (parseInt(billing_day, 10) || 5),
        ...(notes && typeof notes === 'string' && notes.trim().length > 0 ? { notes: notes.trim() } : {}),
      })
      .select()
      .single()

    if (customerInsertError || !customerData) {
      await adminClient.from('profiles').delete().eq('id', userId)
      await adminClient.auth.admin.deleteUser(userId)
      return new Response(
        JSON.stringify({ error: { message: `Failed to create customer: ${customerInsertError?.message}` } }),
        { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    return new Response(
      JSON.stringify({ customer: customerData }),
      { status: 201, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )
  } catch (err) {
    return new Response(
      JSON.stringify({ error: { message: err instanceof Error ? err.message : 'Internal Server Error' } }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )
  }
})