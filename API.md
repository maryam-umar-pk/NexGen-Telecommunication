# API Specification (`API.md`): Wi-Fi Billing & Payment Management App

**Sources of Truth:** `PRD.md` (v1.0), `ARCHITECTURE.md`, and `DATABASE.md`  
**Base URL:** `https://<PROJECT_REF>.supabase.co`  
**Transport:** HTTPS / JSON (UTF-8), `PKR` integer amounts, `YYYY-MM-DD` dates, ISO-8601 `TIMESTAMPTZ`  

---

## 1. Global Conventions, Standard Error Format & Alignment Notes

### 1.1 Standard Headers
Every request from the Android app includes:
- `apikey: <SUPABASE_ANON_KEY>`
- `Authorization: Bearer <USER_ACCESS_JWT>` *(or `Bearer <CRON_SECRET>` for GitHub Actions cron)*
- `Content-Type: application/json` *(for JSON requests; `image/jpeg` / `multipart/form-data` for Storage uploads)*
- `Prefer`: PostgREST directive where applicable (`return=representation`, `return=minimal`, `count=exact`)

### 1.2 Standard JSON Error Format (Normalized for `ErrorMapper`)
Supabase Auth, PostgREST, Storage, and Edge Functions may return slightly different native error payloads. Inside `ErrorMapper` (`ARCHITECTURE.md`), all HTTP failures (`4xx` / `5xx`) normalize to this standard JSON error contract before reaching UI state:

```json
{
  "error": {
    "status": 409,
    "code": "BILL_ALREADY_SETTLED",
    "message": "This bill has already been paid or is pending verification.",
    "details": "uq_payments_one_approved_per_bill",
    "timestamp": "2026-11-08T09:14:22Z"
  }
}
```

#### Common HTTP Status Codes Used Across All Endpoints
| Status | Meaning | Typical Cause & `ErrorMapper` Behavior |
|---|---|---|
| `400` | Bad Request | Malformed JSON, invalid UUID/date format, missing required query/body parameter |
| `401` | Unauthorized | Missing, expired, or invalid JWT / wrong login PIN / invalid `CRON_SECRET` |
| `403` | Forbidden | RLS policy or role check rejected (`Client` calling `Admin` endpoint, or accessing another customer's record) |
| `404` | Not Found | Target `bill_id`, `customer_id`, `package_id`, or `screenshot_path` does not exist |
| `409` | Conflict | Unique constraint violated (`uq_customers_active_phone`, `uq_bills_customer_month`, `uq_payments_one_approved_per_bill`, `uq_payments_one_pending_per_bill`) |
| `422` | Unprocessable Entity | `CHECK` constraint or business rule failed (invalid `03xx` phone, `amount_pkr <= 0`, missing `rejection_reason`, file > 512 KB) |
| `429` | Too Many Requests | Supabase Free-Tier burst/auth rate limit exceeded; retry with exponential backoff |
| `500` | Internal Server Error | Unexpected Postgres or Edge Function runtime failure; prompt user retry |

### 1.3 Pagination, Filtering, Sorting & Free-Tier Rate Limits
- **Pagination:** PostgREST uses `Range: 0-99` (or `limit=100&offset=0`) with `Prefer: count=exact`. Response returns `Content-Range: 0-99/560`. For 500–600 subscribers, the Customer Directory loads in 1–2 pages (`Range: 0-599`) and filters instantaneously in memory (`ARCHITECTURE.md`).
- **Filtering:** PostgREST query operators: `eq.`, `neq.`, `is.null`, `in.(unpaid,overdue)`, `gte.`, `lt.`.
- **Sorting:** `order=full_name.asc`, `order=billing_month.desc`, `order=created_at.asc`.
- **Free-Tier Limits & Guardrails:**
  - Auth endpoints: capped at burst limits (~30 sign-ins/minute per IP on Free Tier).
  - Edge Functions: 500,000 invocations/month (MVP uses ~35 cron runs + ~50 client provisioning calls/month).
  - Storage: 1 GB storage / 5 GB egress/month (screenshots compressed to `<= 200 KB`; signed URLs cached for 5 minutes).
  - **7-Day Pause Protection:** Daily `run-monthly-billing` cron call keeps the Supabase Free-Tier project active year-round.

### 1.4 API Versioning & Backward-Compatibility Rules
1. **Path & RPC Stability:** Supabase exposes `/rest/v1/`, `/auth/v1/`, `/storage/v1/`, and `/functions/v1/`. Never rename existing tables, columns, or RPC parameter names without a versioned RPC (e.g., `admin_mark_bill_paid_v2`).
2. **Additive Changes Only:** New response fields may be added safely; existing fields (`status`, `amount_pkr`, `receipt_number`) must never be removed or change type while older Android APKs are in circulation.
3. **Client Version Header (Optional):** Send `X-App-Version: 1.0.0` on Edge Function calls so future releases can gracefully prompt APK updates if breaking changes are ever introduced.

### 1.5 Source-of-Truth Alignment & Gaps Flagged
Every endpoint below maps directly to `PRD.md` and `DATABASE.md`. The following minor alignment points are flagged for implementation:
- **Flag 1 (`admin_mark_bill_paid` `p_notes` vs. `payments.transaction_ref`):** `DATABASE.md` §7 lists `p_notes TEXT` on `admin_mark_bill_paid`, while `DATABASE.md` §4.5 `payments` stores notes/cash-book references in `transaction_ref` (as shown in `seed.sql`: `'Cash Book #4'`). **Resolution:** Map `p_notes` into `payments.transaction_ref`.
- **Flag 2 (`Dashboard KPIs`):** `DATABASE.md` has no dedicated `get_dashboard_kpis` RPC. Dashboard KPIs are computed cleanly from two lightweight queries (`GET /rest/v1/customers` status slice + `GET /rest/v1/bills` for the selected `billing_month`) and `GET /rest/v1/payments?verification_status=eq.pending`.
- **Flag 3 (Admin Resetting Existing Client PIN):** `PRD.md` mentions Admin setting a Client PIN during onboarding (`create-client-user`), while resetting an existing Client's PIN later is not backed by an Edge Function in `ARCHITECTURE.md`. Flagged as a small V1.1 enhancement if needed.

---

## 2. Endpoints Grouped by Resource

---

### Group A: Auth & Provisioning

#### A1. Role-Based Login (Admin & Client)
- **Method & Path:** `POST /auth/v1/token?grant_type=password`
- **Purpose & PRD Mapping:** Unified Role-Based Authentication (`PRD.md` §3 MVP #1 — Admin & Client login). Client phone numbers (e.g., `03014445566`) are normalized to synthetic email `923014445566@client.local` by the app before calling auth.
- **Auth Required:** No (public login using `apikey`)
- **Headers:** `apikey: <ANON_KEY>`, `Content-Type: application/json`
- **Request Body:**
```json
{
  "email": "923014445566@client.local",
  "password": "482910"
}
```
- **Success Response (`200 OK`):**
```json
{
  "access_token": "eyJhbGciOiJIUzI1NiIs...",
  "token_type": "bearer",
  "expires_in": 3600,
  "refresh_token": "v1.MR8x...",
  "user": {
    "id": "22222222-2222-2222-2222-222222222222",
    "email": "923014445566@client.local"
  }
}
```
- **Error Responses:** `400` (Invalid login credentials / malformed payload), `401` (Invalid PIN or password), `422` (Empty email/password), `429` (Too many failed login attempts), `500` (Auth service error).

#### A2. Fetch Logged-In User Profile & Role
- **Method & Path:** `GET /rest/v1/profiles?id=eq.{user_id}&select=id,role,full_name,phone`
- **Purpose & PRD Mapping:** Determines whether to route to Admin Shell or Client Shell (`PRD.md` §3 MVP #1; `DATABASE.md` `profiles`).
- **Auth Required:** Yes (`Admin` or `Client` — own row via `profiles_select_admin_or_self`)
- **Headers:** `apikey: <ANON_KEY>`, `Authorization: Bearer <USER_JWT>`
- **Query Params:** `id=eq.22222222-2222-2222-2222-222222222222&select=id,role,full_name,phone`
- **Success Response (`200 OK`):**
```json
[
  {
    "id": "22222222-2222-2222-2222-222222222222",
    "role": "client",
    "full_name": "Ayesha Khan",
    "phone": "03014445566"
  }
]
```
- **Error Responses:** `400` (Invalid UUID), `401` (Expired/missing JWT), `403` (Attempted reading another user's profile), `404` (Profile row missing), `429`, `500`.

#### A3. Sign Out
- **Method & Path:** `POST /auth/v1/logout`
- **Purpose & PRD Mapping:** Ends current session (`PRD.md` & `DESIGN.md` Client Account / Admin Settings Sign Out).
- **Auth Required:** Yes (`Admin` or `Client`)
- **Headers:** `apikey: <ANON_KEY>`, `Authorization: Bearer <USER_JWT>`
- **Request Body:** `{}`
- **Success Response (`204 No Content`):** Empty body.
- **Error Responses:** `401` (Invalid/already-revoked token), `429`, `500`.

#### A4. Provision Client Login & Customer Record (Edge Function)
- **Method & Path:** `POST /functions/v1/create-client-user`
- **Purpose & PRD Mapping:** Admin adds a subscriber with Client App PIN without interrupting Admin's active session (`PRD.md` Flow 1; `ARCHITECTURE.md` §2 & §3).
- **Auth Required:** Yes (**Admin only** — Edge Function validates caller `profiles.role = 'admin'`)
- **Headers:** `apikey: <ANON_KEY>`, `Authorization: Bearer <ADMIN_JWT>`, `Content-Type: application/json`
- **Request Body:**
```json
{
  "full_name": "Ali Raza",
  "phone": "03001234567",
  "address_area": "House 12, Street 4, Johar Town Block G",
  "package_id": "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa2",
  "connection_status": "active",
  "pin": "482910"
}
```
- **Success Response (`201 Created`):**
```json
{
  "customer": {
    "id": "bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb9",
    "auth_user_id": "44444444-4444-4444-4444-444444444444",
    "package_id": "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa2",
    "full_name": "Ali Raza",
    "phone": "03001234567",
    "address_area": "House 12, Street 4, Johar Town Block G",
    "connection_status": "active",
    "created_at": "2026-11-08T10:00:00Z"
  }
}
```
- **Error Responses:** `400` (Malformed JSON), `401` (Invalid JWT), `403` (Caller is not `admin`), `404` (`package_id` not found), `409` (`phone` already exists among active customers), `422` (Invalid `03xx` phone or PIN < 6 chars), `429`, `500`.

---

### Group B: Dashboard & Billing Cron

#### B1. Automated Monthly Billing & Daily Overdue Cron (Edge Function)
- **Method & Path:** `POST /functions/v1/run-monthly-billing`
- **Purpose & PRD Mapping:** Invoked by GitHub Actions cron on the 1st of every month (`00:05 PKT`) to generate bills and daily (`00:10 PKT`) to mark overdue accounts (`PRD.md` §3 MVP #5; `ARCHITECTURE.md` §3 & §6).
- **Auth Required:** Yes (**`CRON_SECRET` only**)
- **Headers:** `Authorization: Bearer <CRON_SECRET>`, `Content-Type: application/json`
- **Request Body:**
```json
{
  "run_date": "2026-11-01",
  "generate_bills": true,
  "transition_overdue": true
}
```
- **Success Response (`200 OK`):**
```json
{
  "billing_month": "2026-11-01",
  "bills_generated": 542,
  "bills_marked_overdue": 0,
  "executed_at": "2026-11-01T00:05:02+05:00"
}
```
- **Error Responses:** `400` (Invalid `run_date`), `401` (Missing or invalid `CRON_SECRET`), `403` (Unauthorized caller), `422` (Invalid flags), `429`, `500` (RPC failure).

#### B2. Generate Missing Monthly Bills (RPC Fallback)
- **Method & Path:** `POST /rest/v1/rpc/generate_monthly_bills`
- **Purpose & PRD Mapping:** Admin taps `"Generate Missing Bills"` safety button on Dashboard; idempotent via `ON CONFLICT DO NOTHING` (`PRD.md` §3 MVP #5; `DATABASE.md` §7).
- **Auth Required:** Yes (**Admin only** — verified inside `SECURITY DEFINER` RPC)
- **Headers:** `apikey: <ANON_KEY>`, `Authorization: Bearer <ADMIN_JWT>`, `Content-Type: application/json`
- **Request Body:**
```json
{
  "p_billing_month": "2026-11-01"
}
```
- **Success Response (`200 OK`):**
```json
{
  "generated_count": 3
}
```
- **Error Responses:** `400` (Invalid date), `401` (Invalid JWT), `403` (Non-admin caller), `422` (Null billing month), `429`, `500`.

#### B3. Transition Overdue Bills (RPC)
- **Method & Path:** `POST /rest/v1/rpc/transition_overdue_bills`
- **Purpose & PRD Mapping:** Transitions `unpaid` bills past the 10th due date to `overdue` on Admin Dashboard refresh (`PRD.md` §3 MVP #5; `DATABASE.md` §7).
- **Auth Required:** Yes (**Admin only**)
- **Headers:** `apikey: <ANON_KEY>`, `Authorization: Bearer <ADMIN_JWT>`, `Content-Type: application/json`
- **Request Body:**
```json
{
  "p_today": "2026-11-11"
}
```
- **Success Response (`200 OK`):**
```json
{
  "transitioned_count": 18
}
```
- **Error Responses:** `400` (Invalid date), `401`, `403` (Non-admin caller), `429`, `500`.

#### B4. Dashboard KPI Data Slices (Customer Counts & Monthly Bills Summary)
- **Method & Path:** `GET /rest/v1/bills?billing_month=eq.{YYYY-MM-01}&select=id,amount_pkr,status` *(paired with Customer status query `GET /rest/v1/customers?deleted_at=is.null&select=id,connection_status`)*
- **Purpose & PRD Mapping:** Computes Total Billed, Collected, Pending/Overdue, Active, and Suspended KPI cards (`PRD.md` §3 MVP #2; `DESIGN.md` Screen #3).
- **Auth Required:** Yes (**Admin only** for full dataset; RLS limits Clients to own rows)
- **Headers:** `apikey: <ANON_KEY>`, `Authorization: Bearer <ADMIN_JWT>`, `Prefer: count=exact`
- **Query Params:** `billing_month=eq.2026-11-01&select=id,amount_pkr,status`
- **Success Response (`200 OK`):**
```json
[
  { "id": "cccccccc-cccc-cccc-cccc-ccccccccccc1", "amount_pkr": 2500, "status": "paid" },
  { "id": "cccccccc-cccc-cccc-cccc-ccccccccccc2", "amount_pkr": 3500, "status": "unpaid" },
  { "id": "cccccccc-cccc-cccc-cccc-ccccccccccc3", "amount_pkr": 2500, "status": "pending_verification" }
]
```
- **Error Responses:** `400` (Invalid month format), `401`, `403`, `429`, `500`.

---

### Group C: Packages

#### C1. List Internet Packages
- **Method & Path:** `GET /rest/v1/packages?deleted_at=is.null&select=id,name,speed_label,monthly_price_pkr,description,is_archived,created_at&order=monthly_price_pkr.asc`
- **Purpose & PRD Mapping:** Populates Admin Packages Screen (`Active` & `Archived` tabs) and Customer Package dropdown (`PRD.md` §3 MVP #4; `DATABASE.md` `packages`).
- **Auth Required:** Yes (`Admin` or `Client`)
- **Headers:** `apikey: <ANON_KEY>`, `Authorization: Bearer <USER_JWT>`
- **Success Response (`200 OK`):**
```json
[
  {
    "id": "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa1",
    "name": "Basic Home",
    "speed_label": "10 Mbps",
    "monthly_price_pkr": 1800,
    "description": "Unlimited data for light browsing & WhatsApp",
    "is_archived": false,
    "created_at": "2026-10-01T08:00:00Z"
  },
  {
    "id": "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa2",
    "name": "Standard Plus",
    "speed_label": "20 Mbps",
    "monthly_price_pkr": 2500,
    "description": "Ideal for WFH, Zoom & HD streaming",
    "is_archived": false,
    "created_at": "2026-10-01T08:00:00Z"
  }
]
```
- **Error Responses:** `400`, `401`, `429`, `500`.

#### C2. Create Internet Package
- **Method & Path:** `POST /rest/v1/packages`
- **Purpose & PRD Mapping:** Admin creates a new monthly Wi-Fi plan (`PRD.md` §3 MVP #4).
- **Auth Required:** Yes (**Admin only**)
- **Headers:** `apikey: <ANON_KEY>`, `Authorization: Bearer <ADMIN_JWT>`, `Content-Type: application/json`, `Prefer: return=representation`
- **Request Body:**
```json
{
  "name": "Gamer Fiber",
  "speed_label": "40 Mbps",
  "monthly_price_pkr": 4200,
  "description": "Low ping routing for gaming & streaming"
}
```
- **Success Response (`201 Created`):**
```json
[
  {
    "id": "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa9",
    "name": "Gamer Fiber",
    "speed_label": "40 Mbps",
    "monthly_price_pkr": 4200,
    "description": "Low ping routing for gaming & streaming",
    "is_archived": false,
    "deleted_at": null,
    "created_at": "2026-11-08T10:12:00Z",
    "updated_at": "2026-11-08T10:12:00Z"
  }
]
```
- **Error Responses:** `400`, `401`, `403` (Client attempt), `409` (`uq_packages_active_name` duplicate name), `422` (`monthly_price_pkr <= 0` or short name), `429`, `500`.

#### C3. Update, Archive, or Soft-Delete Package
- **Method & Path:** `PATCH /rest/v1/packages?id=eq.{package_id}`
- **Purpose & PRD Mapping:** Edit price/speed (applies next cycle), toggle `is_archived`, or soft-delete via `deleted_at` (`PRD.md` §3 MVP #4; `DATABASE.md` §4.2).
- **Auth Required:** Yes (**Admin only**)
- **Headers:** `apikey: <ANON_KEY>`, `Authorization: Bearer <ADMIN_JWT>`, `Content-Type: application/json`, `Prefer: return=representation`
- **Request Body:**
```json
{
  "monthly_price_pkr": 2600,
  "is_archived": false
}
```
- **Success Response (`200 OK`):** Returns updated package array (same shape as `C2`).
- **Error Responses:** `400`, `401`, `403`, `404` (Empty array if `package_id` missing), `409` (Duplicate name), `422` (`monthly_price_pkr <= 0`), `429`, `500`.

---

### Group D: Customers

#### D1. List & Filter Customers (Directory — 500–600 Subscribers)
- **Method & Path:** `GET /rest/v1/customers?deleted_at=is.null&select=id,full_name,phone,address_area,connection_status,package_id,auth_user_id,packages(id,name,speed_label,monthly_price_pkr)&order=full_name.asc`
- **Purpose & PRD Mapping:** Populates Admin Customer Directory (`PRD.md` §3 MVP #3; `ARCHITECTURE.md` §6 smooth client-side search across 500–600 rows).
- **Auth Required:** Yes (**Admin** sees all; **Client** sees own row only via RLS)
- **Headers:** `apikey: <ANON_KEY>`, `Authorization: Bearer <ADMIN_JWT>`, `Range: 0-599`, `Prefer: count=exact`
- **Success Response (`200 OK` / `206 Partial Content`):**
```json
[
  {
    "id": "bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb1",
    "full_name": "Ayesha Khan",
    "phone": "03014445566",
    "address_area": "House 14, Block G, Johar Town",
    "connection_status": "active",
    "package_id": "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa2",
    "auth_user_id": "22222222-2222-2222-2222-222222222222",
    "packages": {
      "id": "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa2",
      "name": "Standard Plus",
      "speed_label": "20 Mbps",
      "monthly_price_pkr": 2500
    }
  }
]
```
- **Error Responses:** `400`, `401`, `403`, `429`, `500`.

#### D2. Get Customer Detail & Full Billing History
- **Method & Path:** `GET /rest/v1/customers?id=eq.{customer_id}&deleted_at=is.null&select=*,packages(*),bills(*,payments(*))`
- **Purpose & PRD Mapping:** Powers Admin Customer Detail Screen (`PRD.md` §3 MVP #3; `DESIGN.md` Screen #6).
- **Auth Required:** Yes (**Admin** or owning **Client**)
- **Headers:** `apikey: <ANON_KEY>`, `Authorization: Bearer <ADMIN_JWT>`
- **Success Response (`200 OK`):** Returns single-element array containing customer object, nested `packages`, and nested `bills` + `payments` (e.g., `amount_pkr: 2500`).
- **Error Responses:** `400` (Invalid UUID), `401`, `403`, `404` (Empty array if unknown ID), `429`, `500`.

#### D3. Create Customer Without App Login (Cash / WhatsApp-Only Subscriber)
- **Method & Path:** `POST /rest/v1/customers`
- **Purpose & PRD Mapping:** Admin adds a subscriber who does not use the optional Client app (`auth_user_id = null`) (`PRD.md` §1 & §3 MVP #3). *(Use `A4` when provisioning a Client app login simultaneously.)*
- **Auth Required:** Yes (**Admin only**)
- **Headers:** `apikey: <ANON_KEY>`, `Authorization: Bearer <ADMIN_JWT>`, `Content-Type: application/json`, `Prefer: return=representation`
- **Request Body:**
```json
{
  "full_name": "Usman Farooq",
  "phone": "03339990011",
  "address_area": "Street 7, Satellite Town",
  "package_id": "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa1",
  "connection_status": "active"
}
```
- **Success Response (`201 Created`):** Returns created customer row with generated `id` (`PKR 1,800` plan linked).
- **Error Responses:** `400`, `401`, `403`, `409` (`uq_customers_active_phone` duplicate `03xx` phone), `422` (Phone fails `^03[0-9]{9}$` regex or invalid `connection_status`), `429`, `500`.

#### D4. Update Customer, Toggle Connection Status, or Soft-Delete
- **Method & Path:** `PATCH /rest/v1/customers?id=eq.{customer_id}`
- **Purpose & PRD Mapping:** Edit profile/package, `Mark Disconnected` (`suspended`), `Reactivate` (`active`), or soft-delete (`deleted_at`) (`PRD.md` Flow 4; `DATABASE.md` §4.3).
- **Auth Required:** Yes (**Admin only**)
- **Headers:** `apikey: <ANON_KEY>`, `Authorization: Bearer <ADMIN_JWT>`, `Content-Type: application/json`, `Prefer: return=representation`
- **Request Body (e.g., Mark Disconnected):**
```json
{
  "connection_status": "suspended"
}
```
- **Success Response (`200 OK`):** Returns updated customer array.
- **Error Responses:** `400`, `401`, `403`, `404`, `409` (Duplicate phone on edit), `422` (Invalid `03xx` phone or status), `429`, `500`.

---

### Group E: Bills & Reminders

#### E1. List Monthly Bills, Overdue Disconnections & Reminder Queue
- **Method & Path:** `GET /rest/v1/bills?billing_month=eq.{YYYY-MM-01}&select=id,customer_id,billing_month,due_date,package_name_snapshot,amount_pkr,status,last_reminded_at,customers!inner(id,full_name,phone,address_area,connection_status),payments(id,receipt_number,method,verification_status,paid_at)&order=created_at.asc`
- **Purpose & PRD Mapping:** Powers Monthly Bills Screen (add `&status=eq.unpaid`), WhatsApp Reminders Queue (`&status=in.(unpaid,overdue)`), and Due for Disconnection List (`&status=eq.overdue&customers.connection_status=eq.active`) (`PRD.md` §3 MVP #6, #8).
- **Auth Required:** Yes (**Admin** sees all; **Client** sees own via RLS)
- **Headers:** `apikey: <ANON_KEY>`, `Authorization: Bearer <ADMIN_JWT>`, `Range: 0-599`, `Prefer: count=exact`
- **Success Response (`200 OK`):**
```json
[
  {
    "id": "cccccccc-cccc-cccc-cccc-ccccccccccc2",
    "customer_id": "bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb2",
    "billing_month": "2026-11-01",
    "due_date": "2026-11-10",
    "package_name_snapshot": "Family Fiber",
    "amount_pkr": 3500,
    "status": "unpaid",
    "last_reminded_at": "2026-11-07T05:15:00+00:00",
    "customers": {
      "id": "bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb2",
      "full_name": "Bilal Ahmed",
      "phone": "03217778899",
      "address_area": "Flat 3, Main Boulevard, Gulberg III",
      "connection_status": "active"
    },
    "payments": []
  }
]
```
- **Error Responses:** `400`, `401`, `403`, `429`, `500`.

#### E2. Record WhatsApp Reminder Timestamp (`wa.me`)
- **Method & Path:** `PATCH /rest/v1/bills?id=eq.{bill_id}`
- **Purpose & PRD Mapping:** Updates `last_reminded_at` right after `url_launcher` hands off to WhatsApp so Admin sees `"Reminded Today"` (`PRD.md` §3 MVP #6; `ARCHITECTURE.md` §3).
- **Auth Required:** Yes (**Admin only**)
- **Headers:** `apikey: <ANON_KEY>`, `Authorization: Bearer <ADMIN_JWT>`, `Content-Type: application/json`, `Prefer: return=representation`
- **Request Body:**
```json
{
  "last_reminded_at": "2026-11-07T10:20:00+05:00"
}
```
- **Success Response (`200 OK`):** Returns updated bill row with `last_reminded_at`.
- **Error Responses:** `400`, `401`, `403`, `404`, `422` (Invalid timestamp), `429`, `500`.

---

### Group F: Payments & Verification

#### F1. Admin Manually Marks Bill as Paid (RPC)
- **Method & Path:** `POST /rest/v1/rpc/admin_mark_bill_paid`
- **Purpose & PRD Mapping:** Admin records Cash, JazzCash, EasyPaisa, or Bank Transfer directly, locking the bill `paid` and creating a Digital Receipt (`PRD.md` Flow 3A; `DATABASE.md` §7).
- **Auth Required:** Yes (**Admin only**)
- **Headers:** `apikey: <ANON_KEY>`, `Authorization: Bearer <ADMIN_JWT>`, `Content-Type: application/json`
- **Request Body:**
```json
{
  "p_bill_id": "cccccccc-cccc-cccc-cccc-ccccccccccc2",
  "p_method": "cash",
  "p_notes": "Cash Book #4 - collected by Bilal"
}
```
- **Success Response (`200 OK`):**
```json
{
  "payment_id": "dddddddd-dddd-dddd-dddd-ddddddddddd9",
  "bill_id": "cccccccc-cccc-cccc-cccc-ccccccccccc2",
  "receipt_number": "RCP-202611-0003",
  "amount_pkr": 3500,
  "method": "cash",
  "paid_at": "2026-11-08T13:05:00+05:00"
}
```
- **Error Responses:** `400`, `401`, `403` (Non-admin), `404` (`bill_id` not found), `409` (Bill already `paid` or `pending_verification`), `422` (Invalid `p_method`), `429`, `500`.

#### F2. List Pending Screenshot Verifications
- **Method & Path:** `GET /rest/v1/payments?verification_status=eq.pending&select=id,bill_id,customer_id,method,amount_pkr,transaction_ref,screenshot_path,created_at,bills(billing_month,due_date,package_name_snapshot),customers(full_name,phone)&order=created_at.asc`
- **Purpose & PRD Mapping:** Populates Admin Pending Verifications Queue (`PRD.md` Flow 3C; `DESIGN.md` Screen #9).
- **Auth Required:** Yes (**Admin only** — Client sees own pending rows if queried)
- **Headers:** `apikey: <ANON_KEY>`, `Authorization: Bearer <ADMIN_JWT>`
- **Success Response (`200 OK`):**
```json
[
  {
    "id": "dddddddd-dddd-dddd-dddd-ddddddddddd3",
    "bill_id": "cccccccc-cccc-cccc-cccc-ccccccccccc3",
    "customer_id": "bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb4",
    "method": "jazzcash",
    "amount_pkr": 2500,
    "transaction_ref": "TID-9948120",
    "screenshot_path": "bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb4/cccccccc-cccc-cccc-cccc-ccccccccccc3.jpg",
    "created_at": "2026-11-08T08:40:00Z",
    "bills": {
      "billing_month": "2026-11-01",
      "due_date": "2026-11-10",
      "package_name_snapshot": "Standard Plus"
    },
    "customers": {
      "full_name": "Sana Tariq",
      "phone": "03452223344"
    }
  }
]
```
- **Error Responses:** `400`, `401`, `403`, `429`, `500`.

#### F3. Admin Approves or Rejects Payment Proof (RPC)
- **Method & Path:** `POST /rest/v1/rpc/admin_verify_payment`
- **Purpose & PRD Mapping:** Approving locks bill `paid` + generates receipt; Rejecting stores reason and unlocks bill back to `unpaid`/`overdue` (`PRD.md` Flow 3C; `DATABASE.md` §7).
- **Auth Required:** Yes (**Admin only**)
- **Headers:** `apikey: <ANON_KEY>`, `Authorization: Bearer <ADMIN_JWT>`, `Content-Type: application/json`
- **Request Body (Approve):**
```json
{
  "p_payment_id": "dddddddd-dddd-dddd-dddd-ddddddddddd3",
  "p_decision": "approved",
  "p_rejection_reason": null
}
```
- **Request Body (Reject):**
```json
{
  "p_payment_id": "dddddddd-dddd-dddd-dddd-ddddddddddd3",
  "p_decision": "rejected",
  "p_rejection_reason": "Amount cropped out — please upload full JazzCash receipt."
}
```
- **Success Response (`200 OK`):**
```json
{
  "payment_id": "dddddddd-dddd-dddd-dddd-ddddddddddd3",
  "verification_status": "approved",
  "bill_status": "paid",
  "receipt_number": "RCP-202611-0004",
  "paid_at": "2026-11-08T14:00:00+05:00"
}
```
- **Error Responses:** `400`, `401`, `403` (Non-admin), `404` (`payment_id` missing), `409` (Payment already verified), `422` (Rejected without `p_rejection_reason`, or invalid `p_decision`), `429`, `500`.

#### F4. Fetch Digital Receipt Details
- **Method & Path:** `GET /rest/v1/payments?bill_id=eq.{bill_id}&verification_status=eq.approved&select=id,receipt_number,method,amount_pkr,transaction_ref,paid_at,bills(billing_month,package_name_snapshot),customers(full_name,phone)&limit=1`
- **Purpose & PRD Mapping:** Renders shared Digital Receipt Screen (`PRD.md` §3 MVP #7; `DESIGN.md` Screen #2).
- **Auth Required:** Yes (**Admin** or owning **Client**)
- **Headers:** `apikey: <ANON_KEY>`, `Authorization: Bearer <USER_JWT>`
- **Success Response (`200 OK`):**
```json
[
  {
    "id": "dddddddd-dddd-dddd-dddd-ddddddddddd1",
    "receipt_number": "RCP-202611-0001",
    "method": "easypaisa",
    "amount_pkr": 2500,
    "transaction_ref": null,
    "paid_at": "2026-11-05T14:20:00+05:00",
    "bills": {
      "billing_month": "2026-11-01",
      "package_name_snapshot": "Standard Plus"
    },
    "customers": {
      "full_name": "Ayesha Khan",
      "phone": "03014445566"
    }
  }
]
```
- **Error Responses:** `400`, `401`, `403`, `404` (Empty array if unpaid), `429`, `500`.

---

### Group G: Client Portal & Saved Payment Methods

#### G1. Get Logged-In Client Profile & Assigned Package
- **Method & Path:** `GET /rest/v1/customers?auth_user_id=eq.{user_id}&deleted_at=is.null&select=id,full_name,phone,address_area,connection_status,packages(id,name,speed_label,monthly_price_pkr)&limit=1`
- **Purpose & PRD Mapping:** Populates Client Home & Account screens (`PRD.md` §3 MVP #9; `DESIGN.md` Screens #12 & #16).
- **Auth Required:** Yes (**Client** — self-only via RLS)
- **Headers:** `apikey: <ANON_KEY>`, `Authorization: Bearer <CLIENT_JWT>`
- **Success Response (`200 OK`):** Returns single-element array with `Standard Plus (20 Mbps)`, `monthly_price_pkr: 2500`, and `connection_status: "active"`.
- **Error Responses:** `400`, `401`, `403`, `404`, `429`, `500`.

#### G2. Get Client Bills & Payment / Rejection History
- **Method & Path:** `GET /rest/v1/bills?customer_id=eq.{customer_id}&select=id,billing_month,due_date,package_name_snapshot,amount_pkr,status,payments(id,receipt_number,method,submission_type,verification_status,rejection_reason,paid_at,created_at)&order=billing_month.desc`
- **Purpose & PRD Mapping:** Populates Current Month Bill card (including rejection banner if latest attempt was `rejected`) and Payment & Receipt History (`PRD.md` §3 MVP #9; `DESIGN.md` Screens #12 & #15).
- **Auth Required:** Yes (**Client** — self-only via RLS)
- **Headers:** `apikey: <ANON_KEY>`, `Authorization: Bearer <CLIENT_JWT>`
- **Success Response (`200 OK`):** Returns chronological array of bills (`PKR 2,500`) with nested `payments`.
- **Error Responses:** `400`, `401`, `403`, `429`, `500`.

#### G3. Client Simulated Checkout Payment (RPC)
- **Method & Path:** `POST /rest/v1/rpc/client_simulated_checkout`
- **Purpose & PRD Mapping:** Client selects JazzCash, EasyPaisa, Bank, or Card in simulated mode -> immediately locks bill `paid` and generates receipt (`PRD.md` Flow 3B; `DATABASE.md` §7).
- **Auth Required:** Yes (**Client** — RPC validates `bill.customer_id = current_customer_id()`)
- **Headers:** `apikey: <ANON_KEY>`, `Authorization: Bearer <CLIENT_JWT>`, `Content-Type: application/json`
- **Request Body:**
```json
{
  "p_bill_id": "cccccccc-cccc-cccc-cccc-ccccccccccc2",
  "p_method": "easypaisa"
}
```
- **Success Response (`200 OK`):**
```json
{
  "payment_id": "dddddddd-dddd-dddd-dddd-ddddddddddd7",
  "bill_id": "cccccccc-cccc-cccc-cccc-ccccccccccc2",
  "receipt_number": "RCP-202611-0005",
  "amount_pkr": 3500,
  "method": "easypaisa",
  "bill_status": "paid",
  "paid_at": "2026-11-08T15:10:00+05:00"
}
```
- **Error Responses:** `400`, `401`, `403` (Bill belongs to another customer), `404` (`bill_id` missing), `409` (Bill already `paid` or `pending_verification`), `422` (Invalid method; `cash` not allowed here), `429`, `500`.

#### G4. Client Submit Payment Screenshot Proof (RPC)
- **Method & Path:** `POST /rest/v1/rpc/client_submit_payment_proof`
- **Purpose & PRD Mapping:** Called immediately after Storage upload (`H1`); creates `pending` payment record and locks bill `pending_verification` (`PRD.md` Flow 3C; `DATABASE.md` §7).
- **Auth Required:** Yes (**Client** — self-only verified inside RPC)
- **Headers:** `apikey: <ANON_KEY>`, `Authorization: Bearer <CLIENT_JWT>`, `Content-Type: application/json`
- **Request Body:**
```json
{
  "p_bill_id": "cccccccc-cccc-cccc-cccc-ccccccccccc2",
  "p_method": "jazzcash",
  "p_transaction_ref": "TID-8841209",
  "p_screenshot_path": "bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb2/cccccccc-cccc-cccc-cccc-ccccccccccc2_1731060600.jpg"
}
```
- **Success Response (`200 OK`):**
```json
{
  "payment_id": "dddddddd-dddd-dddd-dddd-ddddddddddd8",
  "bill_id": "cccccccc-cccc-cccc-cccc-ccccccccccc2",
  "bill_status": "pending_verification",
  "verification_status": "pending"
}
```
- **Error Responses:** `400`, `401`, `403` (Not bill owner), `404` (`bill_id` missing), `409` (Bill already `paid` or already has a `pending` proof), `422` (Missing `p_screenshot_path` or invalid `p_method`), `429`, `500`.

#### G5. List Client Saved Payment Methods
- **Method & Path:** `GET /rest/v1/saved_payment_methods?customer_id=eq.{customer_id}&deleted_at=is.null&select=id,provider,account_title,masked_label,is_default&order=is_default.desc,created_at.desc`
- **Purpose & PRD Mapping:** Lists saved JazzCash/EasyPaisa/Bank/Card methods on Simulated Checkout & Account screens (`PRD.md` §3 MVP #7; `DATABASE.md` `saved_payment_methods`).
- **Auth Required:** Yes (**Client** — self-only via RLS)
- **Headers:** `apikey: <ANON_KEY>`, `Authorization: Bearer <CLIENT_JWT>`
- **Success Response (`200 OK`):**
```json
[
  {
    "id": "eeeeeeee-eeee-eeee-eeee-eeeeeeeeeee1",
    "provider": "easypaisa",
    "account_title": "Ayesha Khan",
    "masked_label": "EasyPaisa •••• 5566",
    "is_default": true
  }
]
```
- **Error Responses:** `400`, `401`, `403`, `429`, `500`.

#### G6. Add Saved Payment Method
- **Method & Path:** `POST /rest/v1/saved_payment_methods`
- **Purpose & PRD Mapping:** Client saves a preferred method for simulated checkout (`PRD.md` §3 MVP #7).
- **Auth Required:** Yes (**Client** — `customer_id = current_customer_id()`)
- **Headers:** `apikey: <ANON_KEY>`, `Authorization: Bearer <CLIENT_JWT>`, `Content-Type: application/json`, `Prefer: return=representation`
- **Request Body:**
```json
{
  "customer_id": "bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb1",
  "provider": "jazzcash",
  "account_title": "Ayesha Khan",
  "masked_label": "JazzCash •••• 5566",
  "is_default": false
}
```
- **Success Response (`201 Created`):** Returns created saved payment method object.
- **Error Responses:** `400`, `401`, `403` (Mismatching `customer_id`), `409` (Another `is_default = true` method already exists), `422` (Invalid `provider` or short `masked_label`), `429`, `500`.

#### G7. Update or Soft-Delete Saved Payment Method
- **Method & Path:** `PATCH /rest/v1/saved_payment_methods?id=eq.{method_id}`
- **Purpose & PRD Mapping:** Set `is_default` or soft-delete (`deleted_at`) a saved method (`DATABASE.md` §4.6).
- **Auth Required:** Yes (**Client** — self-only via RLS)
- **Headers:** `apikey: <ANON_KEY>`, `Authorization: Bearer <CLIENT_JWT>`, `Content-Type: application/json`, `Prefer: return=representation`
- **Request Body:**
```json
{
  "deleted_at": "2026-11-08T15:30:00Z"
}
```
- **Success Response (`200 OK`):** Returns updated row array.
- **Error Responses:** `400`, `401`, `403`, `404`, `409` (`uq_saved_methods_one_default_per_customer`), `429`, `500`.

---

### Group H: Storage Signed URLs (`payment-proofs` Private Bucket)

#### H1. Upload Compressed Payment Screenshot
- **Method & Path:** `POST /storage/v1/object/payment-proofs/{customer_id}/{bill_id}_{timestamp}.jpg`
- **Purpose & PRD Mapping:** Uploads client-compressed (`<= 200 KB`) screenshot proof prior to calling `G4` (`PRD.md` Flow 3C; `DATABASE.md` §6 Storage Policies).
- **Auth Required:** Yes (**Client** — RLS enforces folder prefix equals `current_customer_id()`)
- **Headers:** `apikey: <ANON_KEY>`, `Authorization: Bearer <CLIENT_JWT>`, `Content-Type: image/jpeg`, `x-upsert: true`
- **Request Body:** Binary JPEG bytes (`<= 512 KB` bucket ceiling).
- **Success Response (`200 OK`):**
```json
{
  "Key": "payment-proofs/bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb2/cccccccc-cccc-cccc-cccc-ccccccccccc2_1731060600.jpg",
  "Id": "f1a2b3c4-d5e6-7890-abcd-ef1234567890"
}
```
- **Error Responses:** `400` (Invalid path), `401`, `403` (Folder prefix mismatch), `409` (Object exists when `x-upsert` false), `422` (Unsupported MIME type or > 512 KB file size), `429`, `500`.

#### H2. Generate Short-Lived Signed URL for Screenshot Review
- **Method & Path:** `POST /storage/v1/object/sign/payment-proofs/{screenshot_path}`
- **Purpose & PRD Mapping:** Admin (or owning Client) generates a 5-minute (`300s`) signed image URL to render inside Screenshot Review Screen (`DESIGN.md` Screen #9; `ARCHITECTURE.md` §3).
- **Auth Required:** Yes (**Admin** or owning **Client**)
- **Headers:** `apikey: <ANON_KEY>`, `Authorization: Bearer <ADMIN_JWT>`, `Content-Type: application/json`
- **Request Body:**
```json
{
  "expiresIn": 300
}
```
- **Success Response (`200 OK`):**
```json
{
  "signedURL": "/object/sign/payment-proofs/bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb4/cccccccc-cccc-cccc-cccc-ccccccccccc3.jpg?token=eyJhbGciOiJIUzI1NiIs..."
}
```
- **Error Responses:** `400` (Invalid `expiresIn`), `401`, `403` (Unauthorized folder access), `404` (Screenshot object not found), `429`, `500`.