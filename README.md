# Wi-Fi Billing & Payment Management App

An Android-first Flutter and $0/month Supabase mobile application for local Pakistani Wi-Fi providers to automate fixed monthly billing, zero-cost WhatsApp (`wa.me`) reminders, payment tracking, and overdue disconnection management for 500–600 subscribers.

---

## Mobile Screenshots

| Admin Dashboard | WhatsApp Reminders (`wa.me`) | Client Home | Digital Receipt |
|---|---|---|---|
| ![Admin Dashboard](docs/screenshots/admin-dashboard.png) | ![WhatsApp Reminders](docs/screenshots/whatsapp-reminders.png) | ![Client Home](docs/screenshots/client-home.png) | ![Digital Receipt](docs/screenshots/digital-receipt.png) |
| *KPIs, monthly cycle & action queues* | *3-stage `wa.me` queue & daily tracking* | *Package info, bill status & Pay Now* | *Verified PKR receipt & WhatsApp share* |

*(Place captured Android screenshots at `docs/screenshots/` once UI implementation begins.)*

---

## Key Features (MVP Scope)

### Admin Capabilities
- **Centralized Dashboard:** View Active/Suspended subscriber counts, Total Billed, Collected, Pending/Overdue PKR totals, Pending Verifications, and Due for Disconnection queues.
- **Customer & Package Management:** Manage 500–600 subscribers (`Active`, `Suspended`, `Inactive`) and monthly internet packages (`PKR`) with instant in-memory search and filtering.
- **Automated Fixed Monthly Billing:** Generates `Unpaid` bills on the **1st of every month** (due **10th**) via scheduled cron + idempotent `Generate Missing Bills` fallback, transitioning unpaid bills to `Overdue` after the 10th.
- **Zero-Cost WhatsApp Reminders (`wa.me`):** Segmented daily queues (**Due Soon** on 7th, **Due Today** on 10th, **Overdue** 11th+) opening pre-filled `wa.me` messages with `Reminded Today` tracking.
- **Payments, Verification & Receipts:** Record Cash/Direct payments (`Mark as Paid`), inspect Client-uploaded proof screenshots (`Approve` / `Reject` with reason), and share Digital Receipts via WhatsApp.
- **Disconnection Task List:** Track overdue subscribers for manual router shutoff (`Suspended`) and reactivate accounts (`Active`) once settled.

### Client Capabilities (Optional Role-Based Login)
- **Subscription & Bill Overview:** View assigned package/speed, connection status, current month bill, due date (`10th`), and due/overdue/rejection banners.
- **Duplicate-Locked Payments:** Pay via **Simulated Checkout** (saved `JazzCash`, `EasyPaisa`, `Bank`, `Card`) or **Upload Payment Proof** (compressed screenshot `<= 200 KB`), immediately locking the bill (`Paid` or `Pending Verification`).
- **Receipt History & Theme Switching:** Browse past bills/receipts and switch between `System Default`, `Light`, and `Dark` modes.

---

## Tech Stack Summary

- **Android Mobile App:** Flutter (Dart) + Material 3 (`DESIGN.md` Light & Dark tokens)
- **State & Navigation:** `flutter_riverpod` + `go_router` (role-based Admin/Client guards)
- **Backend & Database ($0/month):** Supabase Free Tier (PostgreSQL with RLS & atomic RPCs, Auth, Private Storage for screenshots, Edge Functions)
- **Automation & Hosting:** GitHub Actions scheduled cron (`run-monthly-billing`) + local `flutter build apk --release`

---

## Quick Start (5 Steps)

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (with Android SDK / Android Studio configured)
- [Supabase CLI](https://supabase.com/docs/guides/cli/getting-started) and a free [Supabase](https://supabase.com/) project

### Setup & Run
1. **Clone the repository and link your Supabase project:**
   ```bash
   git clone <YOUR_REPO_URL>
   cd wifi-billing-app
   supabase link --project-ref <YOUR_PROJECT_REF>
   ```
2. **Push PostgreSQL schema, RLS policies, and billing RPCs:**
   ```bash
   supabase db push
   ```
3. **Set Edge Function secrets and deploy functions:**
   ```bash
   supabase secrets set CRON_SECRET=<YOUR_RANDOM_SECRET>
   supabase functions deploy create-client-user
   supabase functions deploy run-monthly-billing
   ```
4. **Configure mobile app environment variables:**
   Copy `mobile_app/.env.example` to `mobile_app/.env` and fill in your Supabase URL and Anon Key.
5. **Install dependencies and run on an Android device/emulator:**
   ```bash
   cd mobile_app
   flutter pub get
   flutter run --dart-define-from-file=.env
   ```

---

## Environment Variables

### 1. Flutter App (`mobile_app/.env` — Client-Safe Only)
| Name | Purpose | Example Value |
|---|---|---|
| `SUPABASE_URL` | Supabase project REST/Auth/Storage URL | `https://abcdefghijkl.supabase.co` |
| `SUPABASE_ANON_KEY` | Public Supabase anonymous key (enforced by RLS) | `eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...` |
| `ENABLE_SIMULATED_CHECKOUT` | Toggles simulated online checkout (`true` for demo, `false` for field cash/proof only) | `true` |
| `DEFAULT_COUNTRY_CODE` | Auto-formats `03xx` numbers into international `wa.me` format | `92` |

### 2. Supabase Edge Functions (`supabase secrets`)
| Name | Purpose | Example Value |
|---|---|---|
| `CRON_SECRET` | Validates scheduled GitHub Actions requests to `run-monthly-billing` | `whsec_9f8a7b6c5d4e3f2a1b` |
| `SUPABASE_URL` | *(Auto-injected by Supabase)* Internal project endpoint | `https://abcdefghijkl.supabase.co` |
| `SUPABASE_ANON_KEY` | *(Auto-injected by Supabase)* Verifies caller JWT in `create-client-user` | `eyJhbGciOiJIUzI1NiIs...` |
| `SUPABASE_SERVICE_ROLE_KEY` | *(Auto-injected by Supabase)* Privileged server-only key; never put in APK | `eyJhbGciOiJIUzI1NiIs...` |

### 3. GitHub Actions Repository Secrets (`.github/workflows/monthly_billing_cron.yml`)
| Name | Purpose | Example Value |
|---|---|---|
| `BILLING_CRON_ENDPOINT` | Deployed URL of `run-monthly-billing` Edge Function | `https://abcdefghijkl.supabase.co/functions/v1/run-monthly-billing` |
| `CRON_SECRET` | Bearer secret matching Supabase `CRON_SECRET` | `whsec_9f8a7b6c5d4e3f2a1b` |

---

## Folder Structure Overview

```text
wifi-billing-app/
├── PRD.md                       # Product requirements & MVP/V2 scope
├── DESIGN.md                    # Android Material 3 design system & wireframes
├── ARCHITECTURE.md              # Tech stack, data flow & full file tree
├── DATABASE.md                  # PostgreSQL schema, indexes, RLS & RPC specs
├── API.md                       # REST, RPC, Edge Function & Storage contracts
├── AGENTS.md                    # AI coding assistant rules & source-of-truth order
├── .github/workflows/           # Monthly billing cron & Android APK CI workflows
├── supabase/
│   ├── migrations/              # 001_initial_schema.sql, 002_rls_policies.sql, 003_billing_rpcs.sql
│   └── functions/               # create-client-user & run-monthly-billing Edge Functions
└── mobile_app/
    ├── android/                 # AndroidManifest.xml (Internet, Gallery, wa.me intents) & Gradle config
    └── lib/
        ├── core/                # Theme tokens, GoRouter, ErrorMapper, wa.me launcher, shared widgets
        └── features/            # auth, settings, admin_dashboard, packages, customers, billing, reminders, client_portal
```

---

## Available Commands (Flutter & Supabase CLI)

Run Flutter commands inside `mobile_app/` and Supabase commands from the repository root:

```bash
# Development run on connected Android device or emulator
flutter run --dart-define-from-file=.env

# Build installable release Android APK (outputs build/app/outputs/flutter-apk/app-release.apk)
flutter build apk --release --dart-define-from-file=.env

# Run unit and widget tests
flutter test

# Run Dart static analyzer / linter
dart analyze

# Push database migrations to linked Supabase project
supabase db push

# Deploy Supabase Edge Functions
supabase functions deploy create-client-user
supabase functions deploy run-monthly-billing
```

---

## How to Contribute

1. Read the source-of-truth documents in priority order before making changes: `PRD.md` → `DESIGN.md` → `ARCHITECTURE.md` → `DATABASE.md` → `API.md`.
2. Strictly follow `AGENTS.md` rules (no raw hex colors outside `app_colors.dart`, reuse `lib/core/widgets/`, route errors through `ErrorMapper`, and keep MVP scope free of V2 features).
3. Plan changes first, build one small vertical slice at a time, and run `dart analyze` and `flutter test` before opening a pull request.

---

## License

This project is licensed under the **MIT License**. See the `LICENSE` file for details.