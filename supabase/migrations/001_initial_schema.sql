-- ============================================================================
-- Migration: 001_initial_schema.sql
-- Description: Initial PostgreSQL DDL for Wi-Fi Billing & Payment Management App
-- Tables: profiles, packages, customers, bills, payments, saved_payment_methods
-- Features: pgcrypto, pg_trgm, updated_at triggers, constraints, partial unique indexes
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- Shared Trigger Function (`updated_at` Automation)
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

-- ----------------------------------------------------------------------------
-- 4.1 profiles (Admins & Client Auth Profiles)
-- ----------------------------------------------------------------------------
CREATE TABLE public.profiles (
  id          UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  role        TEXT NOT NULL CHECK (role IN ('admin', 'client')),
  full_name   TEXT NOT NULL CHECK (char_length(trim(full_name)) >= 2),
  phone       TEXT NOT NULL UNIQUE CHECK (phone ~ '^03[0-9]{9}$'),
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TRIGGER trg_profiles_updated_at
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- ----------------------------------------------------------------------------
-- 4.2 packages (Internet Plans — Soft Deletable)
-- ----------------------------------------------------------------------------
CREATE TABLE public.packages (
  id                 UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name               TEXT NOT NULL CHECK (char_length(trim(name)) >= 2),
  speed_label        TEXT NOT NULL CHECK (char_length(trim(speed_label)) >= 2),
  monthly_price_pkr  INTEGER NOT NULL CHECK (monthly_price_pkr > 0),
  description        TEXT NULL,
  is_archived        BOOLEAN NOT NULL DEFAULT false,
  deleted_at         TIMESTAMPTZ NULL,
  created_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at         TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX uq_packages_active_name
  ON public.packages (lower(trim(name)))
  WHERE deleted_at IS NULL;

CREATE TRIGGER trg_packages_updated_at
  BEFORE UPDATE ON public.packages
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- ----------------------------------------------------------------------------
-- 4.3 customers (500–600 Subscribers — Soft Deletable)
-- ----------------------------------------------------------------------------
CREATE TABLE public.customers (
  id                 UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  auth_user_id       UUID UNIQUE REFERENCES public.profiles(id) ON DELETE SET NULL,
  package_id         UUID NOT NULL REFERENCES public.packages(id) ON DELETE RESTRICT,
  full_name          TEXT NOT NULL CHECK (char_length(trim(full_name)) >= 2),
  phone              TEXT NOT NULL CHECK (phone ~ '^03[0-9]{9}$'),
  email              TEXT NULL,
  cnic               TEXT NULL,
  address_area       TEXT NOT NULL CHECK (char_length(trim(address_area)) >= 2),
  billing_day        INTEGER NOT NULL DEFAULT 5 CHECK (billing_day BETWEEN 1 AND 28),
  notes              TEXT NULL,
  connection_status  TEXT NOT NULL DEFAULT 'active'
                       CHECK (connection_status IN ('active', 'suspended', 'inactive')),
  deleted_at         TIMESTAMPTZ NULL,
  created_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at         TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX uq_customers_active_phone
  ON public.customers (phone)
  WHERE deleted_at IS NULL;

CREATE TRIGGER trg_customers_updated_at
  BEFORE UPDATE ON public.customers
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- ----------------------------------------------------------------------------
-- 4.4 bills (Monthly Billing Ledger — Immutable History, No Soft Delete)
-- ----------------------------------------------------------------------------
CREATE TABLE public.bills (
  id                     UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  customer_id            UUID NOT NULL REFERENCES public.customers(id) ON DELETE RESTRICT,
  package_id             UUID NOT NULL REFERENCES public.packages(id) ON DELETE RESTRICT,
  billing_month          DATE NOT NULL
                           CHECK (billing_month = date_trunc('month', billing_month)::date),
  due_date               DATE NOT NULL CHECK (due_date >= billing_month),
  package_name_snapshot  TEXT NOT NULL,
  amount_pkr             INTEGER NOT NULL CHECK (amount_pkr > 0),
  status                 TEXT NOT NULL DEFAULT 'unpaid'
                           CHECK (status IN ('unpaid', 'pending_verification', 'paid', 'overdue')),
  last_reminded_at       TIMESTAMPTZ NULL,
  created_at             TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at             TIMESTAMPTZ NOT NULL DEFAULT now(),

  CONSTRAINT uq_bills_customer_month UNIQUE (customer_id, billing_month)
);

CREATE TRIGGER trg_bills_updated_at
  BEFORE UPDATE ON public.bills
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- ----------------------------------------------------------------------------
-- 4.5 payments (Payment & Receipt Ledger — Immutable History, No Soft Delete)
-- ----------------------------------------------------------------------------
CREATE TABLE public.payments (
  id                   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  bill_id              UUID NOT NULL REFERENCES public.bills(id) ON DELETE RESTRICT,
  customer_id          UUID NOT NULL REFERENCES public.customers(id) ON DELETE RESTRICT,
  verified_by          UUID NULL REFERENCES public.profiles(id) ON DELETE SET NULL,
  receipt_number       TEXT NULL UNIQUE,
  method               TEXT NOT NULL
                         CHECK (method IN ('cash', 'jazzcash', 'easypaisa', 'bank', 'card')),
  submission_type      TEXT NOT NULL
                         CHECK (submission_type IN ('admin_manual', 'simulated_checkout', 'screenshot_proof')),
  amount_pkr           INTEGER NOT NULL CHECK (amount_pkr > 0),
  transaction_ref      TEXT NULL,
  screenshot_path      TEXT NULL,
  verification_status  TEXT NOT NULL DEFAULT 'pending'
                         CHECK (verification_status IN ('pending', 'approved', 'rejected')),
  rejection_reason     TEXT NULL,
  paid_at              TIMESTAMPTZ NULL,
  created_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at           TIMESTAMPTZ NOT NULL DEFAULT now(),

  CONSTRAINT chk_payments_screenshot_required
    CHECK (submission_type <> 'screenshot_proof' OR screenshot_path IS NOT NULL),
  CONSTRAINT chk_payments_receipt_on_approved
    CHECK (
      (verification_status = 'approved' AND receipt_number IS NOT NULL AND paid_at IS NOT NULL)
      OR (verification_status IN ('pending', 'rejected'))
    ),
  CONSTRAINT chk_payments_rejection_reason
    CHECK (
      verification_status <> 'rejected' OR char_length(trim(coalesce(rejection_reason, ''))) > 0
    )
);

-- Single-Settled-Payment Guard: at most 1 approved payment per bill
CREATE UNIQUE INDEX uq_payments_one_approved_per_bill
  ON public.payments (bill_id)
  WHERE verification_status = 'approved';

-- Concurrency Lock: at most 1 pending verification per bill
CREATE UNIQUE INDEX uq_payments_one_pending_per_bill
  ON public.payments (bill_id)
  WHERE verification_status = 'pending';

CREATE TRIGGER trg_payments_updated_at
  BEFORE UPDATE ON public.payments
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- ----------------------------------------------------------------------------
-- 4.6 saved_payment_methods (Client Simulated Checkout Methods — Soft Deletable)
-- ----------------------------------------------------------------------------
CREATE TABLE public.saved_payment_methods (
  id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  customer_id    UUID NOT NULL REFERENCES public.customers(id) ON DELETE CASCADE,
  provider       TEXT NOT NULL CHECK (provider IN ('jazzcash', 'easypaisa', 'bank', 'card')),
  account_title  TEXT NOT NULL CHECK (char_length(trim(account_title)) >= 2),
  masked_label   TEXT NOT NULL CHECK (char_length(trim(masked_label)) >= 4),
  is_default     BOOLEAN NOT NULL DEFAULT false,
  deleted_at     TIMESTAMPTZ NULL,
  created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX uq_saved_methods_one_default_per_customer
  ON public.saved_payment_methods (customer_id)
  WHERE is_default = true AND deleted_at IS NULL;

CREATE TRIGGER trg_saved_payment_methods_updated_at
  BEFORE UPDATE ON public.saved_payment_methods
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- ----------------------------------------------------------------------------
-- 5. Performance Indexes
-- ----------------------------------------------------------------------------
CREATE INDEX idx_bills_month_status
  ON public.bills (billing_month DESC, status);

CREATE INDEX idx_bills_customer_month
  ON public.bills (customer_id, billing_month DESC);

CREATE INDEX idx_bills_status_due_date
  ON public.bills (status, due_date)
  WHERE status IN ('unpaid', 'overdue');

CREATE INDEX idx_customers_status_active
  ON public.customers (connection_status)
  WHERE deleted_at IS NULL;

CREATE INDEX idx_customers_package_active
  ON public.customers (package_id)
  WHERE deleted_at IS NULL;

CREATE INDEX idx_customers_name_trgm
  ON public.customers USING gin (full_name gin_trgm_ops);

CREATE INDEX idx_customers_area_trgm
  ON public.customers USING gin (address_area gin_trgm_ops);

CREATE INDEX idx_customers_phone_prefix
  ON public.customers (phone text_pattern_ops)
  WHERE deleted_at IS NULL;

CREATE INDEX idx_payments_pending_queue
  ON public.payments (created_at ASC)
  WHERE verification_status = 'pending';

CREATE INDEX idx_payments_customer_paid
  ON public.payments (customer_id, paid_at DESC);
