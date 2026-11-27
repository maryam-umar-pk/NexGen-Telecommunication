CREATE OR REPLACE FUNCTION public.generate_monthly_bills(p_billing_month date DEFAULT date_trunc('month', current_date)::date)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_month DATE;
  v_count INT;
BEGIN
  IF auth.role() <> 'service_role' AND NOT public.is_admin() THEN
    RAISE EXCEPTION 'Forbidden: Admin access required' USING ERRCODE = '42501';
  END IF;

  v_month := date_trunc('month', p_billing_month)::date;

  INSERT INTO public.bills (
    customer_id,
    package_id,
    billing_month,
    due_date,
    package_name_snapshot,
    amount_pkr,
    status
  )
  SELECT 
    c.id,
    c.package_id,
    v_month,
    (v_month + interval '9 days')::date,
    p.name,
    p.monthly_price_pkr,
    'unpaid'
  FROM public.customers c
  JOIN public.packages p ON p.id = c.package_id
  WHERE c.connection_status = 'active'
    AND c.deleted_at IS NULL
  ON CONFLICT (customer_id, billing_month) DO NOTHING;

  GET DIAGNOSTICS v_count = ROW_COUNT;

  RETURN json_build_object('generated_count', v_count);
END;
$$;

GRANT EXECUTE ON FUNCTION public.generate_monthly_bills(date) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.transition_overdue_bills(p_today date DEFAULT current_date)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_count INT;
BEGIN
  IF auth.role() <> 'service_role' AND NOT public.is_admin() THEN
    RAISE EXCEPTION 'Forbidden: Admin access required' USING ERRCODE = '42501';
  END IF;

  UPDATE public.bills
  SET status = 'overdue'
  WHERE status = 'unpaid'
    AND due_date < p_today;

  GET DIAGNOSTICS v_count = ROW_COUNT;

  RETURN json_build_object('transitioned_count', v_count);
END;
$$;

GRANT EXECUTE ON FUNCTION public.transition_overdue_bills(date) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.admin_mark_bill_paid(
  p_bill_id UUID,
  p_method TEXT,
  p_notes TEXT DEFAULT NULL
)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_bill RECORD;
  v_payment_id UUID;
  v_year_month TEXT;
  v_seq TEXT;
  v_receipt_number TEXT;
  v_paid_at TIMESTAMPTZ := now();
BEGIN
  IF auth.role() <> 'service_role' AND NOT public.is_admin() THEN
    RAISE EXCEPTION 'Forbidden: Admin access required' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_bill
  FROM public.bills
  WHERE id = p_bill_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Bill not found' USING ERRCODE = 'P0002';
  END IF;

  IF v_bill.status = 'paid' THEN
    RAISE EXCEPTION 'Bill is already paid' USING ERRCODE = '23505';
  END IF;

  v_year_month := to_char(v_bill.billing_month, 'YYYYMM');

  LOOP
    v_seq := lpad(floor(random() * 9000 + 1000)::text, 4, '0');
    v_receipt_number := 'RCP-' || v_year_month || '-' || v_seq;
    EXIT WHEN NOT EXISTS (
      SELECT 1 FROM public.payments WHERE receipt_number = v_receipt_number
    );
  END LOOP;

  INSERT INTO public.payments (
    bill_id,
    customer_id,
    verified_by,
    receipt_number,
    method,
    submission_type,
    amount_pkr,
    transaction_ref,
    verification_status,
    paid_at
  ) VALUES (
    v_bill.id,
    v_bill.customer_id,
    auth.uid(),
    v_receipt_number,
    p_method,
    'admin_manual',
    v_bill.amount_pkr,
    p_notes,
    'approved',
    v_paid_at
  )
  RETURNING id INTO v_payment_id;

  UPDATE public.bills
  SET status = 'paid'
  WHERE id = v_bill.id;

  RETURN json_build_object(
    'payment_id', v_payment_id,
    'bill_id', v_bill.id,
    'receipt_number', v_receipt_number,
    'amount_pkr', v_bill.amount_pkr,
    'method', p_method,
    'paid_at', v_paid_at
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.admin_mark_bill_paid(UUID, TEXT, TEXT) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.admin_verify_payment(
  p_payment_id uuid,
  p_decision text,
  p_rejection_reason text DEFAULT NULL
)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_payment RECORD;
  v_bill RECORD;
  v_year_month TEXT;
  v_seq TEXT;
  v_receipt_number TEXT := NULL;
  v_now TIMESTAMPTZ := now();
BEGIN
  IF auth.role() <> 'service_role' AND NOT public.is_admin() THEN
    RAISE EXCEPTION 'Forbidden: Admin access required' USING ERRCODE = '42501';
  END IF;

  IF p_decision NOT IN ('approved', 'rejected') THEN
    RAISE EXCEPTION 'Invalid decision' USING ERRCODE = '22023';
  END IF;

  SELECT * INTO v_payment
  FROM public.payments
  WHERE id = p_payment_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Payment not found' USING ERRCODE = 'P0002';
  END IF;

  IF v_payment.verification_status <> 'pending' THEN
    RAISE EXCEPTION 'Payment is not pending' USING ERRCODE = '23505';
  END IF;

  SELECT * INTO v_bill
  FROM public.bills
  WHERE id = v_payment.bill_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Bill not found' USING ERRCODE = 'P0002';
  END IF;

  IF p_decision = 'approved' THEN
    v_year_month := to_char(v_bill.billing_month, 'YYYYMM');
    LOOP
      v_seq := lpad(floor(random() * 9000 + 1000)::text, 4, '0');
      v_receipt_number := 'RCP-' || v_year_month || '-' || v_seq;
      EXIT WHEN NOT EXISTS (
        SELECT 1 FROM public.payments WHERE receipt_number = v_receipt_number
      );
    END LOOP;

    UPDATE public.payments
    SET verification_status = 'approved',
        receipt_number = v_receipt_number,
        verified_by = auth.uid(),
        paid_at = v_now
    WHERE id = v_payment.id;

    UPDATE public.bills
    SET status = 'paid'
    WHERE id = v_bill.id;

  ELSIF p_decision = 'rejected' THEN
    IF p_rejection_reason IS NULL OR length(trim(p_rejection_reason)) = 0 THEN
      RAISE EXCEPTION 'Rejection reason is required' USING ERRCODE = '22023';
    END IF;

    UPDATE public.payments
    SET verification_status = 'rejected',
        rejection_reason = trim(p_rejection_reason),
        verified_by = auth.uid()
    WHERE id = v_payment.id;

    UPDATE public.bills
    SET status = CASE 
      WHEN due_date < (now() AT TIME ZONE 'Asia/Karachi')::date THEN 'overdue'
      ELSE 'unpaid'
    END
    WHERE id = v_bill.id;
  END IF;

  RETURN json_build_object(
    'payment_id', v_payment.id,
    'bill_id', v_bill.id,
    'verification_status', p_decision,
    'bill_status', CASE WHEN p_decision = 'approved' THEN 'paid' WHEN v_bill.due_date < (now() AT TIME ZONE 'Asia/Karachi')::date THEN 'overdue' ELSE 'unpaid' END,
    'receipt_number', v_receipt_number,
    'verified_at', v_now
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.admin_verify_payment(uuid, text, text) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.client_simulated_checkout(
  p_bill_id UUID,
  p_method TEXT,
  p_transaction_ref TEXT DEFAULT NULL
)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_customer_id UUID;
  v_bill RECORD;
  v_payment_id UUID;
  v_year_month TEXT;
  v_seq TEXT;
  v_receipt_number TEXT;
  v_paid_at TIMESTAMPTZ := now();
  v_ref TEXT;
BEGIN
  v_customer_id := public.current_customer_id();
  IF v_customer_id IS NULL THEN
    RAISE EXCEPTION 'Forbidden: Customer access required' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_bill
  FROM public.bills
  WHERE id = p_bill_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Bill not found' USING ERRCODE = 'P0002';
  END IF;

  IF v_bill.customer_id <> v_customer_id THEN
    RAISE EXCEPTION 'Forbidden: Cannot pay another customer bill' USING ERRCODE = '42501';
  END IF;

  IF v_bill.status IN ('paid', 'pending_verification') THEN
    RAISE EXCEPTION 'Bill is already paid or pending verification' USING ERRCODE = '23505';
  END IF;

  v_year_month := to_char(v_bill.billing_month, 'YYYYMM');
  LOOP
    v_seq := lpad(floor(random() * 9000 + 1000)::text, 4, '0');
    v_receipt_number := 'RCP-' || v_year_month || '-' || v_seq;
    EXIT WHEN NOT EXISTS (
      SELECT 1 FROM public.payments WHERE receipt_number = v_receipt_number
    );
  END LOOP;

  v_ref := COALESCE(NULLIF(trim(p_transaction_ref), ''), 'SIM-' || upper(substr(md5(random()::text), 1, 8)));

  INSERT INTO public.payments (
    bill_id,
    customer_id,
    receipt_number,
    method,
    submission_type,
    amount_pkr,
    transaction_ref,
    verification_status,
    paid_at
  ) VALUES (
    v_bill.id,
    v_customer_id,
    v_receipt_number,
    p_method,
    'simulated_checkout',
    v_bill.amount_pkr,
    v_ref,
    'approved',
    v_paid_at
  )
  RETURNING id INTO v_payment_id;

  UPDATE public.bills
  SET status = 'paid'
  WHERE id = v_bill.id;

  RETURN json_build_object(
    'payment_id', v_payment_id,
    'bill_id', v_bill.id,
    'receipt_number', v_receipt_number,
    'amount_pkr', v_bill.amount_pkr,
    'method', p_method,
    'transaction_ref', v_ref,
    'paid_at', v_paid_at
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.client_simulated_checkout(UUID, TEXT, TEXT) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.client_submit_payment_proof(
  p_bill_id UUID,
  p_method TEXT,
  p_screenshot_url TEXT,
  p_transaction_ref TEXT DEFAULT NULL
)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_customer_id UUID;
  v_bill RECORD;
  v_payment_id UUID;
BEGIN
  v_customer_id := public.current_customer_id();
  IF v_customer_id IS NULL THEN
    RAISE EXCEPTION 'Forbidden: Customer access required' USING ERRCODE = '42501';
  END IF;

  IF p_screenshot_url IS NULL OR length(trim(p_screenshot_url)) = 0 THEN
    RAISE EXCEPTION 'Screenshot path is required' USING ERRCODE = '22023';
  END IF;

  SELECT * INTO v_bill
  FROM public.bills
  WHERE id = p_bill_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Bill not found' USING ERRCODE = 'P0002';
  END IF;

  IF v_bill.customer_id <> v_customer_id THEN
    RAISE EXCEPTION 'Forbidden: Cannot submit proof for another customer bill' USING ERRCODE = '42501';
  END IF;

  IF v_bill.status IN ('paid', 'pending_verification') THEN
    RAISE EXCEPTION 'Bill is already paid or pending verification' USING ERRCODE = '23505';
  END IF;

  INSERT INTO public.payments (
    bill_id,
    customer_id,
    method,
    submission_type,
    amount_pkr,
    transaction_ref,
    screenshot_url,
    verification_status
  ) VALUES (
    v_bill.id,
    v_customer_id,
    p_method,
    'screenshot_proof',
    v_bill.amount_pkr,
    NULLIF(trim(p_transaction_ref), ''),
    trim(p_screenshot_url),
    'pending'
  )
  RETURNING id INTO v_payment_id;

  UPDATE public.bills
  SET status = 'pending_verification'
  WHERE id = v_bill.id;

  RETURN json_build_object(
    'payment_id', v_payment_id,
    'bill_id', v_bill.id,
    'verification_status', 'pending',
    'bill_status', 'pending_verification'
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.client_submit_payment_proof(UUID, TEXT, TEXT, TEXT) TO authenticated, service_role;