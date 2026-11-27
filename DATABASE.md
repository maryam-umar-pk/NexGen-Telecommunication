# Database Design (`DATABASE.md`): Wi-Fi Billing & Payment Management App

**Source of Truth:** `PRD.md` (v1.0 MVP) & `ARCHITECTURE.md`  
**Database Engine:** Supabase PostgreSQL 15+  
**Design Rules:** Normalized relational model, `snake_case` naming, `UUID` primary keys, `created_at`/`updated_at` auto-update triggers on every table, `deleted_at` soft-delete on master records, and **immutable financial audit history** on `bills` and `payments`.

---

## 1. Migration Execution Order

Run database scripts in the exact order below (matching `supabase/migrations/` in `ARCHITECTURE.md`):

1. **`001_initial_schema.sql`** — Extensions (`pgcrypto`, `pg_trgm`), `set_updated_at()` trigger function, all tables (`profiles`, `packages`, `customers`, `bills`, `payments`, `saved_payment_methods`), constraints, triggers, and performance indexes.
2. **`002_rls_policies.sql`** — Enable RLS on all tables, create `SECURITY DEFINER` role helper functions (`is_admin()`, `current_customer_id()`), table access policies, and Supabase Storage (`payment-proofs`) bucket policies.
3. **`003_billing_rpcs.sql`** — Transactional PostgreSQL RPC functions (`generate_monthly_bills`, `transition_overdue_bills`, `admin_mark_bill_paid`, `client_simulated_checkout`, `client_submit_payment_proof`, `admin_verify_payment`) ensuring atomic state locking.
4. **`seed.sql` (Dev / Demo Only)** — Sample Pakistani ISP packages, subscribers, bills across all 4 states, payments, and saved payment methods.

---

## 2. Entity-Relationship (ER) Diagram

```mermaid
erDiagram
    AUTH_USERS ||--|| PROFILES : "1:1 maps auth account"
    PROFILES ||--o| CUSTOMERS : "1:0..1 client login"
    PROFILES ||--o{ PAYMENTS : "1:N verifies (admin)"
    PACKAGES ||--o{ CUSTOMERS : "1:N assigned plan"
    PACKAGES ||--o{ BILLS : "1:N snapshot reference"
    CUSTOMERS ||--o{ BILLS : "1:N monthly bills"
    CUSTOMERS ||--o{ PAYMENTS : "1:N payment history"
    CUSTOMERS ||--o{ SAVED_PAYMENT_METHODS : "1:N saved wallets/cards"
    BILLS ||--o{ PAYMENTS : "1:N payment attempts (max 1 approved, 1 pending)"

    PROFILES {
        uuid id PK
        text role
        text full_name
        text phone UK
        timestamptz created_at
        timestamptz updated_at
    }

    PACKAGES {
        uuid id PK
        text name
        text speed_label
        integer monthly_price_pkr
        text description
        boolean is_archived
        timestamptz deleted_at
        timestamptz created_at
        timestamptz updated_at
    }

    CUSTOMERS {
        uuid id PK
        uuid auth_user_id FK
        uuid package_id FK
        text full_name
        text phone
        text address_area
        text connection_status
        timestamptz deleted_at
        timestamptz created_at
        timestamptz updated_at
    }

    BILLS {
        uuid id PK
        uuid customer_id FK
        uuid package_id FK
        date billing_month
        date due_date
        text package_name_snapshot
        integer amount_pkr
        text status
        timestamptz last_reminded_at
        timestamptz created_at
        timestamptz updated_at
    }

    PAYMENTS {
        uuid id PK
        uuid bill_id FK
        uuid customer_id FK
        uuid verified_by FK
        text receipt_number UK
        text method
        text submission_type
        integer amount_pkr
        text transaction_ref
        text screenshot_path
        text verification_status
        text rejection_reason
        timestamptz paid_at
        timestamptz created_at
        timestamptz updated_at
    }

    SAVED_PAYMENT_METHODS {
        uuid id PK
        uuid customer_id FK
        text provider
        text account_title
        text masked_label
        boolean is_default
        timestamptz deleted_at
        timestamptz created_at
        timestamptz updated_at
    }
```

---

## 3. Relationships Explained

- **`auth.users` ↔ `profiles` (One-to-One):** Every authenticated Supabase user (the single ISP Admin and each Client user) has exactly one `profiles` row storing their `role` (`admin` or `client`) and display metadata.
- **`profiles` ↔ `customers` (One-to-One, Optional):** A `customers` record links via unique `auth_user_id` to a `profiles` row. Nullable so subscribers can still be managed by the Admin even if their Client login is provisioned separately or unlinked.
- **`packages` → `customers` (One-to-Many):** One internet package (e.g., *Standard 20 Mbps*) is assigned to many subscribers; each subscriber has one active package at a time.
- **`customers` → `bills` (One-to-Many):** Each active subscriber receives one bill per calendar month (`UNIQUE(customer_id, billing_month)`).
- **`packages` → `bills` (One-to-Many Snapshot):** `bills` references `package_id` (`ON DELETE RESTRICT`) and snapshots `package_name_snapshot` and `amount_pkr` at bill generation time so later package price edits never alter historical bills.
- **`bills` → `payments` (One-to-Many Audit Ledger):** A bill can have multiple payment attempts over time (e.g., a `rejected` screenshot followed by an `approved` retry), while **partial unique indexes** guarantee at most **1 `pending`** and **1 `approved`** payment per bill.
- **`customers` → `payments` (One-to-Many):** Direct `customer_id` foreign key allows fast receipt history queries and `O(1)` Client RLS checks.
- **`profiles` (Admin) → `payments` (One-to-Many):** Tracks which Admin approved or rejected a payment proof (`verified_by`).
- **`customers` → `saved_payment_methods` (One-to-Many):** Each Client can store multiple simulated checkout methods (`jazzcash`, `easypaisa`, `bank`, `card`), with at most one marked `is_default = true`.

---

## 4. Complete Table Definitions (`001_initial_schema.sql`)

### Shared Trigger Function (`updated_at` Automation)
Every table attaches a `BEFORE UPDATE` trigger calling `public.set_updated_at()` so `updated_at` stays accurate automatically.

```sql
CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE EXTENSION IF NOT EXISTS pg_trgm;

CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;
```

### 4.1 `profiles` (Admins & Client Auth Profiles)
*Note: Auth accounts are audit-linked to `auth.users`. Deleting an auth account cascades only to `profiles`, while `customers.auth_user_id` becomes `NULL` (`ON DELETE SET NULL`) to preserve subscriber billing history.*

```sql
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
```

### 4.2 `packages` (Internet Plans — Soft Deletable)
*Uses `is_archived` (UI archive tab from `DESIGN.md`) and `deleted_at` (soft delete). Never hard-deleted once referenced by bills.*

```sql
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
```

### 4.3 `customers` (500–600 Subscribers — Soft Deletable)
*Soft delete via `deleted_at` allows archiving departed subscribers while preserving historical bills/payments and letting the same `03xx` phone number re-subscribe later.*

```sql
CREATE TABLE public.customers (
  id                 UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  auth_user_id       UUID UNIQUE REFERENCES public.profiles(id) ON DELETE SET NULL,
  package_id         UUID NOT NULL REFERENCES public.packages(id) ON DELETE RESTRICT,
  full_name          TEXT NOT NULL CHECK (char_length(trim(full_name)) >= 2),
  phone              TEXT NOT NULL CHECK (phone ~ '^03[0-9]{9}$'),
  address_area       TEXT NOT NULL CHECK (char_length(trim(address_area)) >= 2),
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
```

### 4.4 `bills` (Monthly Billing Ledger — Immutable History, No Soft Delete)
*Enforces the **Unique Monthly Bill Lock** (`UNIQUE (customer_id, billing_month)`) and guarantees `billing_month` is always stored as the 1st of the month.*

```sql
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
```

### 4.5 `payments` (Payment & Receipt Ledger — Immutable History, No Soft Delete)
*Enforces the **Single-Settled-Payment Guard** and **Single-Pending-Submission Guard** via partial unique indexes, while preserving `rejected` proof attempts for full auditability.*

```sql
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
```

### 4.6 `saved_payment_methods` (Client Simulated Checkout Methods — Soft Deletable)

```sql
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
```

---

## 5. Performance Indexes (`001_initial_schema.sql`)

| Index Name | Table & Columns | Query Pattern Accelerated |
|---|---|---|
| `idx_bills_month_status` | `bills (billing_month DESC, status)` | Admin Dashboard KPIs, Monthly Bills filter tabs, Reminders queue |
| `idx_bills_customer_month` | `bills (customer_id, billing_month DESC)` | Client Home current bill & Client Payment History |
| `idx_bills_status_due_date` | `bills (status, due_date)` | Daily overdue transition & "Due for Disconnection" queue |
| `idx_customers_status_active` | `customers (connection_status) WHERE deleted_at IS NULL` | 1st-of-month active subscriber bill generation & Active/Suspended counts |
| `idx_customers_package_active` | `customers (package_id) WHERE deleted_at IS NULL` | Package subscriber count & filtering by plan |
| `idx_customers_name_trgm` | `customers USING gin (full_name gin_trgm_ops)` | Instant substring search on subscriber names |
| `idx_customers_area_trgm` | `customers USING gin (address_area gin_trgm_ops)` | Instant substring search on neighborhood/street areas |
| `idx_customers_phone_prefix` | `customers (phone text_pattern_ops) WHERE deleted_at IS NULL` | Prefix search (`0300...`) across 500–600 subscribers |
| `idx_payments_pending_queue` | `payments (verification_status, created_at ASC) WHERE verification_status = 'pending'` | Admin Pending Screenshot Verifications queue |
| `idx_payments_customer_paid` | `payments (customer_id, paid_at DESC)` | Client & Admin receipt history lookups |

```sql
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
```

---

## 6. Row-Level Security (RLS) Helpers & Policies (`002_rls_policies.sql`)

### Design Principle
- **Admin** has full operational access to `packages`, `customers`, `bills`, and `payments`, while hard `DELETE` is blocked on `bills` and `payments` for all roles to protect financial audit history.
- **Client** has strict self-only `SELECT` access to their own `profiles`, `customers`, `bills`, and `payments` rows, plus self-only CRUD on `saved_payment_methods`.
- Clients **cannot** `INSERT` or `UPDATE` `bills` or `payments` directly via REST—all Client checkout and proof submissions execute through validated `SECURITY DEFINER` RPC functions (`003_billing_rpcs.sql`) so no user can spoof a `paid` status.

### Helper Functions
```sql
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
```

### Enable RLS & Table Policies
```sql
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.packages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.customers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bills ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.saved_payment_methods ENABLE ROW LEVEL SECURITY;

-- 1. PROFILES
CREATE POLICY profiles_select_admin_or_self ON public.profiles
  FOR SELECT TO authenticated
  USING (public.is_admin() OR id = auth.uid());

CREATE POLICY profiles_update_admin_only ON public.profiles
  FOR UPDATE TO authenticated
  USING (public.is_admin())
  WITH CHECK (public.is_admin());

-- 2. PACKAGES (Admin full manage; Clients can view active non-deleted plans)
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

-- 3. CUSTOMERS (Admin full manage; Client reads own row only)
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

-- 4. BILLS (Immutable delete; Admin reads/inserts/updates; Client reads own only)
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

-- 5. PAYMENTS (Immutable delete; Admin reads/inserts/updates; Client reads own only)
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

-- 6. SAVED_PAYMENT_METHODS (Client full self-control; Admin read-only for support)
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
```

### Supabase Storage Policies (`payment-proofs` Private Bucket)
Path convention: `{customer_id}/{bill_id}_{timestamp}.jpg`

```sql
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'payment-proofs',
  'payment-proofs',
  false,
  524288, -- 512 KB hard ceiling (client compresses to <= 200 KB)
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
```

---

## 7. Atomic Billing & Payment RPC Summary (`003_billing_rpcs.sql`)

All state-critical mutations execute inside database transactions with `FOR UPDATE` row locks:

1. **`generate_monthly_bills(p_billing_month DATE)`** — Truncates input to 1st of month, sets `due_date = p_billing_month + 9 days` (10th), inserts `unpaid` bills for all `customers` where `connection_status = 'active'` and `deleted_at IS NULL`, using `ON CONFLICT (customer_id, billing_month) DO NOTHING`. Returns count of newly generated bills.
2. **`transition_overdue_bills(p_today DATE DEFAULT CURRENT_DATE)`** — Updates `bills` from `unpaid` to `overdue` where `due_date < p_today`.
3. **`admin_mark_bill_paid(p_bill_id UUID, p_method TEXT, p_notes TEXT)`** — Verifies `is_admin()`, locks the `bills` row (`status IN ('unpaid', 'overdue')`), inserts an `approved` payment with generated `receipt_number` (`RCP-YYYYMM-XXXX`), and sets `bills.status = 'paid'`.
4. **`client_simulated_checkout(p_bill_id UUID, p_method TEXT)`** — Verifies `bill.customer_id = current_customer_id()`, locks the `bills` row (`status IN ('unpaid', 'overdue')`), inserts an `approved` `simulated_checkout` payment with generated `receipt_number`, and locks `bills.status = 'paid'`.
5. **`client_submit_payment_proof(p_bill_id UUID, p_method TEXT, p_transaction_ref TEXT, p_screenshot_path TEXT)`** — Verifies ownership, locks the `bills` row (`status IN ('unpaid', 'overdue')`), inserts a `pending` `screenshot_proof` payment, and locks `bills.status = 'pending_verification'`.
6. **`admin_verify_payment(p_payment_id UUID, p_decision TEXT, p_rejection_reason TEXT)`** — Verifies `is_admin()`, locks both `payments` (`pending`) and `bills` (`pending_verification`):
   - If `p_decision = 'approved'`: generates `receipt_number`, sets `paid_at = now()`, sets `bills.status = 'paid'`.
   - If `p_decision = 'rejected'`: stores `rejection_reason`, reverts `bills.status` to `'overdue'` if `due_date < CURRENT_DATE` else `'unpaid'`.

---

## 8. Realistic Pakistani ISP Sample Seed Data (`seed.sql`)

*Assumes sample auth users exist in `auth.users` for the Admin (`Tariq Mehmood`) and two Client-app adopters (`Ayesha Khan`, `Bilal Ahmed`). Other subscribers represent cash/WhatsApp-only customers whose `auth_user_id` is `NULL`.*

```sql
-- 1. Profiles (1 Admin + 2 Client logins matching sample auth.users UUIDs)
INSERT INTO public.profiles (id, role, full_name, phone) VALUES
  ('11111111-1111-1111-1111-111111111111', 'admin',  'Tariq Mehmood', '03001112233'),
  ('22222222-2222-2222-2222-222222222222', 'client', 'Ayesha Khan',   '03014445566'),
  ('33333333-3333-3333-3333-333333333333', 'client', 'Bilal Ahmed',   '03217778899');

-- 2. Internet Packages (PKR)
INSERT INTO public.packages (id, name, speed_label, monthly_price_pkr, description, is_archived) VALUES
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa1', 'Basic Home',    '10 Mbps', 1800, 'Unlimited data for light browsing & WhatsApp', false),
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa2', 'Standard Plus', '20 Mbps', 2500, 'Ideal for WFH, Zoom & HD streaming', false),
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa3', 'Family Fiber',  '35 Mbps', 3500, 'Multi-device household & 4K streaming', false),
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa4', 'Pro Ultra',     '50 Mbps', 5000, 'Low-latency gaming & office teams', false),
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa5', 'Legacy 5M',     '5 Mbps',  1200, 'Discontinued starter plan', true);

-- 3. Customers (Lahore / Rawalpindi style neighborhood areas)
INSERT INTO public.customers (id, auth_user_id, package_id, full_name, phone, address_area, connection_status) VALUES
  ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb1', '22222222-2222-2222-2222-222222222222', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa2', 'Ayesha Khan',    '03014445566', 'House 14, Block G, Johar Town',       'active'),
  ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb2', '33333333-3333-3333-3333-333333333333', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa3', 'Bilal Ahmed',    '03217778899', 'Flat 3, Main Boulevard, Gulberg III', 'active'),
  ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb3', NULL,                                   'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa1', 'Usman Farooq',   '03339990011', 'Street 7, Satellite Town',            'suspended'),
  ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb4', NULL,                                   'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa2', 'Sana Tariq',     '03452223344', 'House 88, Sector C, Bahria Town',     'active'),
  ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb5', NULL,                                   'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa4', 'Hamza Siddiqui', '03126667788', 'Shop 5, Model Town Link Road',        'active');

-- 4. Bills (Covering all 4 statuses: paid, unpaid, pending_verification, overdue)
INSERT INTO public.bills (id, customer_id, package_id, billing_month, due_date, package_name_snapshot, amount_pkr, status, last_reminded_at) VALUES
  ('cccccccc-cccc-cccc-cccc-ccccccccccc1', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb1', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa2', '2026-11-01', '2026-11-10', 'Standard Plus', 2500, 'paid',                 NULL),
  ('cccccccc-cccc-cccc-cccc-ccccccccccc2', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb2', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa3', '2026-11-01', '2026-11-10', 'Family Fiber',  3500, 'unpaid',               '2026-11-07 10:15:00+05'),
  ('cccccccc-cccc-cccc-cccc-ccccccccccc3', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb4', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa2', '2026-11-01', '2026-11-10', 'Standard Plus', 2500, 'pending_verification', NULL),
  ('cccccccc-cccc-cccc-cccc-ccccccccccc4', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb3', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa1', '2026-10-01', '2026-10-10', 'Basic Home',    1800, 'overdue',              '2026-10-14 14:30:00+05'),
  ('cccccccc-cccc-cccc-cccc-ccccccccccc5', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb5', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa4', '2026-11-01', '2026-11-10', 'Pro Ultra',     5000, 'paid',                 NULL);

-- 5. Payments (Approved receipts + 1 Pending screenshot proof)
INSERT INTO public.payments (id, bill_id, customer_id, verified_by, receipt_number, method, submission_type, amount_pkr, transaction_ref, screenshot_path, verification_status, paid_at) VALUES
  ('dddddddd-dddd-dddd-dddd-ddddddddddd1', 'cccccccc-cccc-cccc-cccc-ccccccccccc1', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb1', NULL,                                   'RCP-202611-0001', 'easypaisa', 'simulated_checkout', 2500, NULL,          NULL, 'approved', '2026-11-05 14:20:00+05'),
  ('dddddddd-dddd-dddd-dddd-ddddddddddd2', 'cccccccc-cccc-cccc-cccc-ccccccccccc5', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb5', '11111111-1111-1111-1111-111111111111', 'RCP-202611-0002', 'cash',      'admin_manual',       5000, 'Cash Book #4', NULL, 'approved', '2026-11-06 18:05:00+05'),
  ('dddddddd-dddd-dddd-dddd-ddddddddddd3', 'cccccccc-cccc-cccc-cccc-ccccccccccc3', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb4', NULL,                                   NULL,              'jazzcash',  'screenshot_proof',   2500, 'TID-9948120', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb4/cccccccc-cccc-cccc-cccc-ccccccccccc3.jpg', 'pending', NULL);

-- 6. Saved Payment Methods (Client simulated checkout wallets/cards)
INSERT INTO public.saved_payment_methods (id, customer_id, provider, account_title, masked_label, is_default) VALUES
  ('eeeeeeee-eeee-eeee-eeee-eeeeeeeeeee1', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb1', 'easypaisa', 'Ayesha Khan', 'EasyPaisa •••• 5566', true),
  ('eeeeeeee-eeee-eeee-eeee-eeeeeeeeeee2', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb1', 'jazzcash',  'Ayesha Khan', 'JazzCash •••• 5566',  false),
  ('eeeeeeee-eeee-eeee-eeee-eeeeeeeeeee3', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb2', 'bank',      'Bilal Ahmed', 'Meezan Bank •••• 8899', true);
```