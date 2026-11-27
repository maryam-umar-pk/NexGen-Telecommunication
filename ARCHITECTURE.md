# System Architecture (`ARCHITECTURE.md`): Wi-Fi Billing & Payment Management App

**Source of Truth:** `PRD.md` (v1.0 MVP) & `DESIGN.md` (v1.0 Android Design System)  
**Target Artifact:** Installable Android APK (`app-release.apk`)  
**Operating Cost Target:** **$0 / month** (100% Free-Tier MVP Architecture)  

---

## 1. Recommended Tech Stack

| Layer | Technology Choice | One-Line Reason |
|---|---|---|
| **Android Mobile Framework** | **Flutter (Dart) with Material 3** | Compiles locally into a standalone, high-performance Android APK (`flutter build apk --release`) at $0 build cost while matching `DESIGN.md` Material 3 tokens 1:1. |
| **State Management & Routing** | **Riverpod (`flutter_riverpod`) + `go_router`** | Provides predictable reactive caching, clean loading/error states, instant theme switching, and declarative Admin vs. Client role-based navigation guards. |
| **Backend & API Layer** | **Supabase (Auto-REST API + Postgres RPC + Edge Functions)** | Eliminates custom server hosting, maintenance, and free-tier cold starts while providing instant APIs, atomic SQL transactions, and 500k free Edge Function runs/month. |
| **Cloud Database** | **Supabase PostgreSQL (Free Tier — 500 MB)** | Enforces strict relational integrity, unique monthly billing constraints, and row-level payment locks so duplicate bills or double payments are impossible. |
| **Authentication** | **Supabase Auth (JWT + Role Metadata)** | Secures Admin and Client sessions via Row Level Security (RLS) without requiring paid SMS OTP gateways. |
| **Image Storage (Proofs)** | **Supabase Storage (Private Bucket, Free Tier — 1 GB)** | Stores client-compressed payment screenshots securely with time-limited signed URLs accessible only to the submitting Client and Admin. |
| **Free-Tier Hosting & Cron** | **Supabase Cloud (Free Tier) + GitHub Actions Cron** | Hosts database, auth, storage, and edge functions at $0/month while GitHub Actions triggers automated 1st-of-month billing reliably without paid cron servers. |
| **WhatsApp & Device Utilities** | **`url_launcher`, `flutter_image_compress`, `shared_preferences`** | Opens pre-filled `wa.me` WhatsApp chats at zero API cost, shrinks screenshots before upload to preserve free storage, and persists Light/Dark/System theme locally. |

---

## 2. Complete Folder & File Structure

The repository keeps the Flutter Android app, Supabase database/edge definitions, and GitHub Actions billing scheduler in a single clean monorepo:

```text
wifi-billing-app/
├── PRD.md
├── DESIGN.md
├── ARCHITECTURE.md
├── .github/
│   └── workflows/
│       ├── monthly_billing_cron.yml        # Runs on 1st of month (bill gen) & daily (overdue check)
│       └── android_apk_build.yml           # Optional CI workflow to build & attach release APK
├── supabase/
│   ├── config.toml                         # Local Supabase project metadata
│   ├── migrations/
│   │   ├── 001_initial_schema.sql          # Tables: profiles, packages, customers, bills, payments, payment_methods
│   │   ├── 002_rls_policies.sql            # Admin full-access & Client self-only Row Level Security rules
│   │   └── 003_billing_rpcs.sql            # Atomic SQL functions: generate_monthly_bills, transition_overdue, settle_bill
│   └── functions/
│       ├── create-client-user/
│       │   └── index.ts                    # Admin-only Edge Function to create Client login without dropping Admin session
│       └── run-monthly-billing/
│           └── index.ts                    # Protected webhook invoked by GitHub Actions cron to trigger billing RPCs
└── mobile_app/
    ├── pubspec.yaml                        # Flutter dependencies (riverpod, go_router, supabase_flutter, url_launcher, etc.)
    ├── analysis_options.yaml               # Strict Dart lint rules
    ├── .env.example                        # Template for SUPABASE_URL and SUPABASE_ANON_KEY
    ├── android/
    │   └── app/
    │       ├── build.gradle.kts            # Android SDK versions, release signing config, app ID
    │       └── src/main/
    │           └── AndroidManifest.xml     # Internet, Gallery/Photo Picker, and WhatsApp (wa.me) query intent permissions
    └── lib/
        ├── main.dart                       # App entry point, Supabase init, ProviderScope, System theme binding
        ├── app.dart                        # MaterialApp.router wired to GoRouter & Design System themes
        ├── core/
        │   ├── config/
        │   │   └── env.dart                # Reads --dart-define environment variables safely
        │   ├── theme/
        │   │   ├── app_colors.dart         # Exact Light & Dark HEX tokens from DESIGN.md
        │   │   ├── app_typography.dart     # Plus Jakarta Sans & Inter mobile scale from DESIGN.md
        │   │   ├── app_spacing.dart        # 4dp spacing, radii, and elevation constants
        │   │   └── app_theme.dart          # Light & Dark ThemeData built strictly from above tokens
        │   ├── routing/
        │   │   ├── app_router.dart         # GoRouter config with Auth & Role (Admin/Client) redirect guards
        │   │   └── route_names.dart        # Strongly typed route constants
        │   ├── network/
        │   │   ├── supabase_client.dart    # Shared Supabase instance accessor
        │   │   └── error_mapper.dart       # Maps network/Auth/PostgREST/Storage errors to user-friendly strings
        │   ├── utils/
        │   │   ├── currency_formatter.dart # PKR tabular formatting helpers
        │   │   ├── date_helpers.dart       # Fixed 1st/10th billing cycle & reminder stage helpers
        │   │   ├── whatsapp_launcher.dart  # Builds URL-encoded wa.me links & launches WhatsApp safely
        │   │   └── image_compressor.dart   # Compresses payment screenshots to <= 200 KB JPEG
        │   └── widgets/
        │       ├── app_button.dart         # Primary, Secondary, Tonal, Outlined, Destructive button states
        │       ├── app_text_input.dart     # Input field with default/focus/error/disabled/loading states
        │       ├── app_dropdown_sheet.dart # Bottom-sheet picker replacing cramped native spinners
        │       ├── status_badge.dart       # Paid, Unpaid, Pending Verification, Overdue, Active, Suspended, Reminded Today
        │       ├── kpi_summary_card.dart   # Dashboard metric card with skeleton & retry states
        │       ├── app_bottom_sheet.dart   # Reusable 24dp-top-radius modal sheet with drag handle
        │       ├── app_toast.dart          # Floating Info/Success/Warning/Error snackbars
        │       ├── empty_state_view.dart   # Friendly empty list placeholder
        │       └── digital_receipt_screen.dart # Shared Admin/Client receipt view + wa.me receipt share
        ├── features/
        │   ├── auth/
        │   │   ├── data/auth_repository.dart
        │   │   ├── providers/auth_provider.dart
        │   │   └── presentation/login_screen.dart
        │   ├── settings/
        │   │   └── providers/theme_provider.dart     # System / Light / Dark persistence via SharedPreferences
        │   ├── admin_dashboard/
        │   │   ├── data/dashboard_repository.dart
        │   │   ├── providers/dashboard_provider.dart
        │   │   └── presentation/
        │   │       ├── admin_shell.dart              # 5-tab Admin Bottom Navigation wrapper
        │   │       └── admin_dashboard_screen.dart
        │   ├── packages/
        │   │   ├── domain/package_model.dart
        │   │   ├── data/packages_repository.dart
        │   │   ├── providers/packages_provider.dart
        │   │   └── presentation/
        │   │       ├── packages_screen.dart
        │   │       └── package_form_sheet.dart
        │   ├── customers/
        │   │   ├── domain/customer_model.dart
        │   │   ├── data/customers_repository.dart
        │   │   ├── providers/customers_provider.dart
        │   │   └── presentation/
        │   │       ├── customers_directory_screen.dart
        │   │       ├── customer_form_screen.dart
        │   │       └── customer_detail_screen.dart
        │   ├── billing/
        │   │   ├── domain/bill_model.dart
        │   │   ├── data/billing_repository.dart
        │   │   ├── providers/billing_provider.dart
        │   │   └── presentation/
        │   │       ├── bills_list_screen.dart
        │   │       ├── bill_mark_paid_sheet.dart
        │   │       ├── pending_verifications_screen.dart
        │   │       ├── screenshot_review_screen.dart
        │   │       └── disconnection_list_screen.dart
        │   ├── reminders/
        │   │   ├── providers/reminders_provider.dart
        │   │   └── presentation/reminders_queue_screen.dart
        │   └── client_portal/
        │       ├── data/client_repository.dart
        │       ├── providers/client_portal_provider.dart
        │       └── presentation/
        │           ├── client_shell.dart             # 3-tab Client Bottom Navigation wrapper
        │           ├── client_home_screen.dart
        │           ├── payment_method_sheet.dart
        │           ├── simulated_checkout_screen.dart
        │           ├── upload_proof_screen.dart
        │           ├── client_history_screen.dart
        │           └── client_account_screen.dart
```

---

## 3. Data Flow Between App, Backend/DB, Storage & WhatsApp

### Core Database Entities (Relational Overview)
- **`packages`**: `id`, `name`, `speed_label`, `monthly_price`, `description`, `is_archived`
- **`customers`**: `id`, `auth_user_id`, `full_name`, `phone`, `address_area`, `package_id`, `connection_status` (`active`, `suspended`, `inactive`), `created_at`
- **`bills`**: `id`, `customer_id`, `billing_month` (e.g., `2026-11-01`), `due_date` (`10th`), `amount`, `status` (`unpaid`, `pending_verification`, `paid`, `overdue`), `last_reminded_at`, `UNIQUE(customer_id, billing_month)`
- **`payments`**: `id`, `bill_id` (`UNIQUE` when settled), `receipt_number`, `method` (`cash`, `jazzcash`, `easypaisa`, `bank`, `card`), `submission_type` (`admin_manual`, `simulated_checkout`, `screenshot_proof`), `transaction_ref`, `screenshot_path`, `verification_status` (`approved`, `pending`, `rejected`), `rejection_reason`, `paid_at`
- **`saved_payment_methods`** (Client simulated checkout): `id`, `customer_id`, `provider` (`jazzcash`, `easypaisa`, `bank`, `card`), `masked_label`, `is_default`

### Flow 1: Authentication & Client Provisioning
1. **Login:** User enters Phone/Admin ID + PIN/Password in the Android app. Client phone numbers are normalized into a deterministic auth identifier (e.g., `923001234567@client.local`) so Supabase Auth validates credentials without SMS OTP costs.
2. **Role Routing:** Supabase returns a JWT containing the user's role (`admin` or `client`). `GoRouter` reads `authProvider` and routes automatically to **Admin Shell** or **Client Shell**.
3. **Admin Creating a Client:** When Admin saves a new customer, the app calls the `create-client-user` Edge Function (using Admin's JWT). The Edge Function verifies the caller is `admin`, creates the Client auth user via `service_role` (without interrupting Admin's active session on the phone), and inserts the `customers` row.

### Flow 2: Automated 1st-of-Month Billing & Overdue Transitions
1. **Scheduled Execution:** On the **1st of every month at 00:05 PKT**, GitHub Actions triggers the `run-monthly-billing` Edge Function (authenticated with a shared `CRON_SECRET`).
2. **Idempotent Generation:** The Edge Function executes the PostgreSQL RPC `generate_monthly_bills(current_month)`, which inserts one `unpaid` bill (due `10th`) for every `active` customer using `ON CONFLICT (customer_id, billing_month) DO NOTHING`.
3. **Manual Fallback:** If Admin taps **Generate Missing Bills** on the Dashboard, the app calls the exact same `generate_monthly_bills` RPC directly—guaranteeing zero duplicates.
4. **Daily Overdue Check:** Starting on the **11th**, the daily cron (and Dashboard refresh RPC) transitions any `unpaid` bill whose `due_date < current_date` to `overdue`.

### Flow 3: WhatsApp Reminders & Receipt Sharing (`wa.me`)
1. **Queue Filtering:** The **Reminders Queue** queries current-month `unpaid` / `overdue` bills (excluding `paid` and `pending_verification`), segmented by date stage: **Due Soon (7th)**, **Due Today (10th)**, and **Overdue (11th+)**.
2. **Deep Link Launch:** Tapping **Send via WhatsApp** formats the customer's phone (`923...`) and URL-encodes the bill template (Customer Name, Month, Package, PKR Amount, Due Date). `url_launcher` opens `https://wa.me/<phone>?text=<encoded_text>` directly in WhatsApp on the Admin's phone.
3. **Tracking:** Once `url_launcher` reports a successful handoff to WhatsApp, the app updates `bills.last_reminded_at = now()` in Supabase so the card immediately displays the `Reminded Today` badge.
4. **Receipt Sharing:** On the **Digital Receipt Screen**, **Share Receipt (WhatsApp)** triggers `wa.me` with a clean text summary (Receipt ID, Amount, Method, Month, Paid Date).

### Flow 4: Payments, Screenshot Storage & State Locking
- **Path A — Admin Marks Paid:** Admin opens `bill_mark_paid_sheet`, picks method (`Cash`, `JazzCash`, `EasyPaisa`, `Bank`), and taps **Confirm Paid**. A Postgres RPC atomically updates `bills.status = 'paid'` (only if currently `unpaid` or `overdue`) and inserts the `payments` receipt record.
- **Path B — Client Simulated Checkout:** Client picks/saves a method on **Simulated Checkout Screen** and taps **Confirm Payment**. The same atomic RPC locks `bills.status = 'paid'` and returns the generated receipt. Subsequent payment attempts are blocked by both UI state and the database RPC (`WHERE status IN ('unpaid', 'overdue')`).
- **Path C — Client Screenshot Upload & Admin Approval:**
  1. Client selects an image from Android Gallery; `flutter_image_compress` shrinks it locally to JPEG (`<= 200 KB`).
  2. App uploads the image to the private Supabase Storage bucket (`payment-proofs/{customer_id}/{bill_id}.jpg`) and calls `submit_payment_proof` RPC, locking `bills.status = 'pending_verification'`.
  3. Admin opens **Pending Verifications**; app requests a short-lived (5-minute) Signed URL from Supabase Storage to display the zoomable proof image.
  4. Admin taps **Approve** (`bills.status` -> `'paid'`, generates receipt) or **Reject** (`bills.status` -> `'unpaid'`/`'overdue'`, saves rejection reason, unlocks Client retry).

---

## 4. State Management, Theme Switching & Error-Handling Strategy

### State Management Approach (Riverpod)
- **Unidirectional Data Flow:** Repositories handle all Supabase SDK calls and return typed domain models (`Customer`, `Package`, `Bill`, `Payment`). `AsyncNotifier` / `FutureProvider` providers expose `AsyncValue` (`loading`, `data`, `error`) to UI screens.
- **Scoped Providers:**
  - `authProvider`: Holds current session, user role, and `signIn` / `signOut` actions.
  - `themeModeProvider`: Holds `ThemeMode` (`system`, `light`, `dark`), reads/writes `SharedPreferences` synchronously at startup so there is zero white-flash on dark-mode devices.
  - `dashboardProvider`, `customersProvider`, `billsProvider`, `remindersProvider`, `packagesProvider`: Hold cached lists in memory while active so navigating between bottom tabs feels instantaneous.
  - `clientPortalProvider`: Holds the logged-in subscriber's profile, active package, current bill, and payment history.

### Offline & Loading Resilience
- **Non-Blocking Cached Views:** If the Admin has already loaded the 550-customer list and briefly enters a weak-signal street, Riverpod keeps the cached list visible for browsing and displays a non-intrusive connectivity banner instead of wiping the screen.
- **Skeletons & Button Locks:** Initial loads render `DESIGN.md` shimmer placeholders on KPI cards and list rows. Write actions (`Save`, `Confirm Paid`, `Approve`, `Submit Proof`) immediately set the button to `Loading` state to block double taps.
- **Idempotency Safeguards:** Bill generation (`UNIQUE(customer_id, billing_month)`) and bill settlement (status guard inside SQL RPC) prevent duplicate mutations if a flaky mobile connection retries a request.
- **WhatsApp App-Missing Guard:** If `canLaunchUrl` / `launchUrl` fails (WhatsApp not installed), `last_reminded_at` is **not** updated and a `Warning` toast alerts the Admin.

### Error-Handling Strategy
- **Centralized `ErrorMapper`:** All Supabase `AuthException`, `PostgrestException`, `StorageException`, and `SocketException` errors pass through a single mapper converting technical codes into plain English messages:
  - *No internet / timeout* → *"No internet connection. Check mobile data and try again."* (renders inline retry on lists or `Error` toast on actions).
  - *Bill already paid / pending (concurrency conflict)* → *"This bill was already updated. Refreshing latest status."* (triggers automatic list refresh).
  - *Invalid credentials* → Inline `Error` state on the Login PIN field (`DESIGN.md` Input Error state).
  - *Image too large / invalid file* → Compressed automatically; if unreadable, `Error` toast prompts picking another screenshot.

---

## 5. Naming Conventions, Code Style & Environment Variables

### Naming Conventions & Code Style
- **Dart / Flutter:**
  - Files & folders: `snake_case` (e.g., `bill_mark_paid_sheet.dart`, `whatsapp_launcher.dart`).
  - Classes, enums, widgets, typedefs: `PascalCase` (e.g., `StatusBadge`, `BillingCycleStatus`).
  - Variables, functions, providers: `camelCase` (e.g., `billListProvider`, `markBillAsPaid`).
  - **Strict Design Token Rule:** Raw `Color(0x...)` literals and hardcoded `fontFamily` strings are **forbidden** outside `lib/core/theme/app_colors.dart` and `app_typography.dart`. All UI widgets must read `Theme.of(context)` or `AppColors` / `AppTypography` tokens.
  - **Linter:** Enforced via `flutter_lints` (`prefer_const_constructors`, `avoid_print`, `require_trailing_commas`).
- **Database & Edge Functions:**
  - PostgreSQL tables, columns, indexes, and RPC functions: `snake_case` (`billing_month`, `connection_status`, `generate_monthly_bills`).
  - Row Level Security (RLS) must remain enabled on **100% of tables**—no unauthenticated public table access.

### Environment Variables List

#### 1. Flutter Android App (`mobile_app/.env` / `--dart-define`)
*Only public, client-safe values may ever be bundled into the Android APK.*

| Variable | Required | Purpose |
|---|---|---|
| `SUPABASE_URL` | Yes | Project REST/Auth/Storage endpoint URL |
| `SUPABASE_ANON_KEY` | Yes | Public anonymous key (safe for APK because RLS enforces all permissions) |
| `ENABLE_SIMULATED_CHECKOUT` | Yes | `true` for MVP demo/testing, `false` to hide simulated checkout in live field use (per `PRD.md` risk mitigation) |
| `DEFAULT_COUNTRY_CODE` | Yes | `92` (auto-formats local `03xx` numbers into `923xx` for `wa.me` links) |

#### 2. Supabase Edge Functions (`supabase secrets`)
*Server-side only — never shipped inside the APK.*

| Variable | Required | Purpose |
|---|---|---|
| `SUPABASE_URL` | Auto-injected | Internal project URL |
| `SUPABASE_ANON_KEY` | Auto-injected | Used to verify caller JWT in `create-client-user` |
| `SUPABASE_SERVICE_ROLE_KEY` | Auto-injected | Privileged key used strictly inside Edge Functions for Admin client creation & cron billing |
| `CRON_SECRET` | Yes | Shared bearer secret validating scheduled GitHub Actions billing calls |

#### 3. GitHub Actions Secrets (`.github/workflows/monthly_billing_cron.yml`)

| Variable | Required | Purpose |
|---|---|---|
| `BILLING_CRON_ENDPOINT` | Yes | Deployed URL of `run-monthly-billing` Edge Function |
| `CRON_SECRET` | Yes | Matches Supabase Edge Function `CRON_SECRET` |

---

## 6. Scalability & Performance Notes

### Smooth Scrolling & Instant Filtering for 500–600 Subscribers
- **Lightweight Payload Size:** 600 customer records (ID, name, phone, area, package ID, status) total roughly **120–180 KB** of JSON—transferred in a single request in `< 400ms` over 4G. Fetching the active directory once into `customersProvider` (with pull-to-refresh) eliminates network lag during rapid scrolling.
- **Instant Client-Side Search & Filter:** Searching by Name, Phone, or Area across 600 in-memory Dart objects takes `< 2 milliseconds`. Applying a `150ms` search debounce and filtering in memory guarantees zero typing stutter and zero extra database reads per keystroke.
- **60/120 FPS List Rendering:** All Customer, Bill, and Reminder lists use Flutter's virtualized `ListView.builder` (only rendering the ~8–10 cards visible on screen) with `const` badge/icon subtrees and `tabular-nums` text styling so Android frames never drop on budget phones.
- **Month-Scoped Queries & DB Indexes:** While subscribers stay around 500–600, historical bills grow by ~7,200 rows/year. The **Bills** and **Reminders** screens always query a single `billing_month` (e.g., `2026-11-01`), backed by composite PostgreSQL indexes on `bills(billing_month, status)` and `bills(customer_id, billing_month)` to keep queries `< 20ms` even after 5+ years of billing history.
- **Image Bandwidth Optimization:** Compressing screenshots client-side to `<= 200 KB` (max `1280px`) keeps 1,000+ monthly proofs around ~200 MB—well inside Supabase's 1 GB storage and 5 GB egress free tier.

### Automated 1st-of-Month Bill Generation & Free-Tier Reliability
- **Timezone-Aligned Scheduling:** GitHub Actions runs on UTC (`cron` schedule adjusted for local PKT `UTC+5`, e.g., `05 19` on the last day of the month UTC = `00:05` on the **1st of the month PKT**). The Edge Function computes the target month in PKT (`Asia/Karachi`) before invoking `generate_monthly_bills`.
- **Batch Set-Based SQL Execution:** `generate_monthly_bills` executes as a **single set-based SQL `INSERT ... SELECT`** joining `customers` (`status = 'active'`) with `packages`—generating all 600 monthly bills in **< 50 milliseconds** inside one atomic transaction.
- **Zero-Duplicate Guarantee:** `UNIQUE(customer_id, billing_month)` ensures that even if GitHub Actions retries or the Admin taps `"Generate Missing Bills"`, existing bills for that month are untouched.
- **Free-Tier Inactivity Protection:** Supabase pauses free-tier projects only after 7 consecutive days of zero database/API activity. Daily Admin usage plus the scheduled GitHub Actions overdue-transition check (`00:10` PKT daily) automatically keep the database active year-round at $0 cost.