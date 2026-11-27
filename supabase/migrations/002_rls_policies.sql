-- ============================================================================
-- Migration: 002_rls_policies.sql
-- Description: Enables Row Level Security (RLS) across all tables, creates
--              SECURITY DEFINER helper functions (is_admin(), current_customer_id()),
--              applies Admin vs Client self-only policies, and configures the
--              private 'payment-proofs' storage bucket and folder policies.
-- ============================================================================

-- 1. Helper Functions
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.profiles
    WHERE id = auth.uid()
      AND role = 'admin'
  );
$$;

CREATE OR REPLACE FUNCTION public.current_customer_id()
RETURNS UUID
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT id
  FROM public.customers
  WHERE auth_user_id = auth.uid()
    AND deleted_at IS NULL
  LIMIT 1;
$$;

-- 2. Enable Row Level Security (RLS) on all tables
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.packages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.customers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bills ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.saved_payment_methods ENABLE ROW LEVEL SECURITY;

-- 3. Table Access Policies

-- 3.1 PROFILES
CREATE POLICY profiles_select_admin_or_self ON public.profiles
  FOR SELECT TO authenticated
  USING (public.is_admin() OR id = auth.uid());

CREATE POLICY profiles_update_admin_only ON public.profiles
  FOR UPDATE TO authenticated
  USING (public.is_admin())
  WITH CHECK (public.is_admin());

-- 3.2 PACKAGES (Admin full manage; Clients can view active non-deleted plans)
CREATE POLICY packages_select_authenticated ON public.packages
  FOR SELECT TO authenticated
  USING (public.is_admin() OR deleted_at IS NULL);

CREATE POLICY packages_admin_insert ON public.packages
  FOR INSERT TO authenticated
  WITH CHECK (public.is_admin());

CREATE POLICY packages_admin_update ON public.packages
  FOR UPDATE TO authenticated
  USING (public.is_admin())
  WITH CHECK (public.is_admin());

-- 3.3 CUSTOMERS (Admin full manage; Client reads own row only)
CREATE POLICY customers_select_admin_or_self ON public.customers
  FOR SELECT TO authenticated
  USING (public.is_admin() OR id = public.current_customer_id());

CREATE POLICY customers_admin_insert ON public.customers
  FOR INSERT TO authenticated
  WITH CHECK (public.is_admin());

CREATE POLICY customers_admin_update ON public.customers
  FOR UPDATE TO authenticated
  USING (public.is_admin())
  WITH CHECK (public.is_admin());

-- 3.4 BILLS (Admin full manage; Client reads own only; immutable financial history)
CREATE POLICY bills_select_admin_or_self ON public.bills
  FOR SELECT TO authenticated
  USING (public.is_admin() OR customer_id = public.current_customer_id());

CREATE POLICY bills_admin_insert ON public.bills
  FOR INSERT TO authenticated
  WITH CHECK (public.is_admin());

CREATE POLICY bills_admin_update ON public.bills
  FOR UPDATE TO authenticated
  USING (public.is_admin())
  WITH CHECK (public.is_admin());

-- 3.5 PAYMENTS (Admin full manage; Client reads own only; immutable audit ledger)
CREATE POLICY payments_select_admin_or_self ON public.payments
  FOR SELECT TO authenticated
  USING (public.is_admin() OR customer_id = public.current_customer_id());

CREATE POLICY payments_admin_insert ON public.payments
  FOR INSERT TO authenticated
  WITH CHECK (public.is_admin());

CREATE POLICY payments_admin_update ON public.payments
  FOR UPDATE TO authenticated
  USING (public.is_admin())
  WITH CHECK (public.is_admin());

-- 3.6 SAVED_PAYMENT_METHODS (Client full self-control; Admin read-only for support)
CREATE POLICY saved_methods_select_self_or_admin ON public.saved_payment_methods
  FOR SELECT TO authenticated
  USING (public.is_admin() OR customer_id = public.current_customer_id());

CREATE POLICY saved_methods_insert_self ON public.saved_payment_methods
  FOR INSERT TO authenticated
  WITH CHECK (customer_id = public.current_customer_id());

CREATE POLICY saved_methods_update_self ON public.saved_payment_methods
  FOR UPDATE TO authenticated
  USING (customer_id = public.current_customer_id())
  WITH CHECK (customer_id = public.current_customer_id());

-- 4. Supabase Storage Policies ('payment-proofs' Private Bucket)
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'payment-proofs',
  'payment-proofs',
  false,
  524288, -- 512 KB hard ceiling
  ARRAY['image/jpeg', 'image/png', 'image/webp']
)
ON CONFLICT (id) DO NOTHING;

CREATE POLICY storage_proofs_select_admin_or_owner ON storage.objects
  FOR SELECT TO authenticated
  USING (
    bucket_id = 'payment-proofs'
    AND (
      public.is_admin()
      OR (storage.foldername(name))[1] = public.current_customer_id()::text
    )
  );

CREATE POLICY storage_proofs_insert_owner_only ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'payment-proofs'
    AND (storage.foldername(name))[1] = public.current_customer_id()::text
  );

GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO anon, authenticated;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEM
A public TO anon, authenticated;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO anon, authenticated;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT USAGE, SELECT ON SEQUENCES TO anon, authenticated;