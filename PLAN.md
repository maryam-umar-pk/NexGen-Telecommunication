# Implementation Plan (`PLAN.md`): Wi-Fi Billing & Payment Management App

**Sources of Truth:** `PRD.md`, `DESIGN.md`, `ARCHITECTURE.md`, `DATABASE.md`, `API.md`, `AGENTS.md`  
**Execution Strategy:** Vertical slices (SQL/RPC → Repository → Riverpod Provider → Flutter UI → Loading/Empty/Error States). The Android app must compile and run after **every** phase.  
**Estimated Task Size:** ~45–90 minutes per checkbox task (`< 2 hours` each).  

---

## Phase 1: Foundation, Project Scaffold & Design System Theme

**Goal:** Initialize the Flutter Android project, environment loader, `DESIGN.md` Light/Dark token system, theme switching, and reusable core UI components so the app boots into a themed component preview shell.

- [x] **Task 1.1 — Initialize Flutter Android Project & Lints** *(Depends on: None)*
  - **What to build:** Create the Flutter project inside `mobile_app/`, configure approved dependencies (`flutter_riverpod`, `go_router`, `supabase_flutter`, `google_fonts`, `shared_preferences`, `url_launcher`, `image_picker`, `flutter_image_compress`, `connectivity_plus`), set strict `flutter_lints` rules, configure `AndroidManifest.xml` (Internet, gallery photo picker, `wa.me` `<queries>` intent), and add `.env.example` + `env.dart` (`--dart-define` loader).
  - **Files touched:** `mobile_app/pubspec.yaml`, `mobile_app/analysis_options.yaml`, `mobile_app/.env.example`, `mobile_app/android/app/build.gradle.kts`, `mobile_app/android/app/src/main/AndroidManifest.xml`, `mobile_app/lib/core/config/env.dart`.
  - **How to verify:** Run `flutter pub get`, `dart analyze`, and `flutter run --dart-define-from-file=.env` on an Android emulator; confirm zero analyzer errors and clean app launch.
`
- [x] **Task 1.2 — Implement `DESIGN.md` Color, Typography, Spacing & Theme Tokens** *(Depends on: Task 1.1)*
  - **What to build:** Encode every Light & Dark HEX token from `DESIGN.md` §2 (`AppColors`), `Plus Jakarta Sans` & `Inter` mobile type scale with `tabular-nums` (`AppTypography`), `4dp` spacing/radii/elevation constants (`AppSpacing`), and complete Light/Dark `ThemeData` (`AppTheme`). Add `currency_formatter.dart` (`PKR`) and `date_helpers.dart` (1st/10th cycle helpers).
  - **Files touched:** `mobile_app/lib/core/theme/app_colors.dart`, `mobile_app/lib/core/theme/app_typography.dart`, `mobile_app/lib/core/theme/app_spacing.dart`, `mobile_app/lib/core/theme/app_theme.dart`, `mobile_app/lib/core/utils/currency_formatter.dart`, `mobile_app/lib/core/utils/date_helpers.dart`.
  - **How to verify:** Run `dart analyze` and verify via a temporary preview widget that no raw `Color(0x...)` exists outside `app_colors.dart` and `PKR 2,500` renders with aligned tabular numerals.

- [x] **Task 1.3 — Wire Persistent System / Light / Dark Theme Switching** *(Depends on: Task 1.2)*
  - **What to build:** Implement `themeModeProvider` backed by `SharedPreferences` (loading saved theme before `runApp` to avoid light/dark startup flash) and connect `MaterialApp` in `app.dart` and `main.dart`.
  - **Files touched:** `mobile_app/lib/features/settings/providers/theme_provider.dart`, `mobile_app/lib/app.dart`, `mobile_app/lib/main.dart`.
  - **How to verify:** Toggle Android system dark mode and switch `themeModeProvider` between `system`, `light`, and `dark`; restart the app and confirm the chosen theme persists immediately on launch.

- [x] **Task 1.4 — Build Core Reusable UI Primitives (Buttons, Inputs, Badges, Pickers)** *(Depends on: Task 1.2)*
  - **What to build:** Implement `AppButton` (all variants + default/pressed/focus/disabled/loading/error states, `48dp` min height), `AppTextInput` (validation error & PIN toggle support), `AppDropdownSheet` (bottom-sheet picker), and `StatusBadge` (`Paid`, `Unpaid`, `Pending Verification`, `Overdue`, `Active`, `Suspended`, `Inactive`, `Reminded Today`).
  - **Files touched:** `mobile_app/lib/core/widgets/app_button.dart`, `mobile_app/lib/core/widgets/app_text_input.dart`, `mobile_app/lib/core/widgets/app_dropdown_sheet.dart`, `mobile_app/lib/core/widgets/status_badge.dart`.
  - **How to verify:** Render all states in a widget test / temporary showcase and verify `>= 48dp` hit targets, TalkBack semantics labels, and Light/Dark contrast compliance.

- [x] **Task 1.5 — Build Core Layout & Feedback Widgets (KPI Card, Bottom Sheet, Toast, Empty State)** *(Depends on: Task 1.4)*
  - **What to build:** Implement `KpiSummaryCard` (data, loading shimmer, error retry), `AppBottomSheet` (`24dp` top radius, drag handle, sticky CTA footer), `AppToast` (Info, Success, Warning, Error snackbars), and `EmptyStateView`.
  - **Files touched:** `mobile_app/lib/core/widgets/kpi_summary_card.dart`, `mobile_app/lib/core/widgets/app_bottom_sheet.dart`, `mobile_app/lib/core/widgets/app_toast.dart`, `mobile_app/lib/core/widgets/empty_state_view.dart`.
  - **How to verify:** Trigger each toast variant, open/close `AppBottomSheet`, and inspect `KpiSummaryCard` loading/error states in both Light and Dark modes on Android.

**Phase 1 Definition of Done:**
- Android app compiles and boots cleanly into a themed scaffold.
- All `DESIGN.md` tokens and core reusable widgets exist with Light/Dark/System switching persisted locally.
- `dart analyze` and Phase 1 widget checks pass with zero warnings.

---

## Phase 2: Supabase Database Migrations, Auth & Role-Based Routing

**Goal:** Provision the PostgreSQL schema and RLS security foundation, build `ErrorMapper`, and ship the full **Login → Role-Based Routing → Admin/Client Shell** vertical slice.

- [x] **Task 2.1 — Apply Schema, Indexes & Auto-Update Triggers (`001_initial_schema.sql`)** *(Depends on: Task 1.1)*
  - **What to build:** Configure `supabase/config.toml` and write `001_initial_schema.sql` with `set_updated_at()`, all 6 tables (`profiles`, `packages`, `customers`, `bills`, `payments`, `saved_payment_methods`), `CHECK`/`UNIQUE` constraints, partial unique payment/phone/package guards, and all 10 performance indexes from `DATABASE.md`.
  - **Files touched:** `supabase/config.toml`, `supabase/migrations/001_initial_schema.sql`.
  - **How to verify:** Run `supabase db push`; inspect Supabase Table Editor to verify all 6 tables, constraints, triggers, and indexes exist.

- [x] **Task 2.2 — Apply RLS Helpers, Table Policies & Storage Bucket (`002_rls_policies.sql`)** *(Depends on: Task 2.1)*
  - **What to build:** Write `002_rls_policies.sql` enabling RLS on all tables, creating `is_admin()` and `current_customer_id()`, applying Admin vs. Client self-only policies, and creating the private `payment-proofs` bucket (`512 KB` limit) with folder-scoped storage policies. Load `DATABASE.md` sample seed data (`seed.sql` / SQL Editor) for an Admin user and 2 Client users.
  - **Files touched:** `supabase/migrations/002_rls_policies.sql`, `supabase/seed.sql`.
  - **How to verify:** Run `supabase db push`; test via Supabase SQL/API with a Client JWT that reading another customer's bill returns empty/403 and direct `INSERT` into `bills`/`payments` is blocked.

- [x] **Task 2.3 — Implement Supabase Client & Centralized `ErrorMapper`** *(Depends on: Task 1.5, Task 2.2)*
  - **What to build:** Initialize `supabase_flutter` in `main.dart` using `Env`, expose shared accessor in `supabase_client.dart`, and build `ErrorMapper` mapping `AuthException`, `PostgrestException` (`409`, `422`, `403`, `404`), `StorageException`, and offline `SocketException` into `API.md` normalized user-friendly messages.
  - **Files touched:** `mobile_app/lib/core/network/supabase_client.dart`, `mobile_app/lib/core/network/error_mapper.dart`, `mobile_app/lib/main.dart`.
  - **How to verify:** Unit-test `ErrorMapper` against simulated `401`, `403`, `409`, `422`, `429`, and offline network errors; verify readable English messages return for every case.

- [x] **Task 2.4 — Build Auth Vertical Slice (Repository, Provider & Login Screen)** *(Depends on: Task 2.3)*
  - **What to build:** Implement `AuthRepository` (normalizing `03xx` Client phone to synthetic email for `POST /auth/v1/token?grant_type=password`, fetching `profiles` role, signing out via `POST /auth/v1/logout`), `authProvider`, and `LoginScreen` (`DESIGN.md` Screen #1 with loading button, inline PIN error, and `ErrorMapper` toast).
  - **Files touched:** `mobile_app/lib/features/auth/data/auth_repository.dart`, `mobile_app/lib/features/auth/providers/auth_provider.dart`, `mobile_app/lib/features/auth/presentation/login_screen.dart`.
  - **How to verify:** Log in with seeded Admin credentials and seeded Client (`03014445566`) credentials on Android; verify wrong PIN shows inline error and valid login resolves role accurately.

- [x] **Task 2.5 — Implement `GoRouter` Role Guards & Admin/Client Navigation Shells** *(Depends on: Task 2.4)*
  - **What to build:** Create `route_names.dart`, `app_router.dart` (redirecting unauthenticated users to Login, `admin` to Admin Shell, `client` to Client Shell), 5-tab `AdminShell`, and 3-tab `ClientShell` (`DESIGN.md` §5.7) with placeholder screens and Sign Out support.
  - **Files touched:** `mobile_app/lib/core/routing/route_names.dart`, `mobile_app/lib/core/routing/app_router.dart`, `mobile_app/lib/features/admin_dashboard/presentation/admin_shell.dart`, `mobile_app/lib/features/client_portal/presentation/client_shell.dart`, `mobile_app/lib/app.dart`.
  - **How to verify:** Log in as Admin → confirm 5-tab Admin Shell opens and Client routes are blocked; sign out and log in as Client → confirm 3-tab Client Shell opens and Admin routes redirect back to Client Home.

**Phase 2 Definition of Done:**
- Supabase database schema, RLS policies, and `payment-proofs` bucket are live in the cloud.
- Users can log in on Android as either Admin or Client, persist sessions across restarts, and route strictly to their role-guarded shell.

---

## Phase 3: Admin Packages & Customer Directory Management

**Goal:** Deliver complete end-to-end CRUD for Internet Packages and 500–600 Subscribers (including Admin provisioning Client logins via Edge Function without losing the Admin session).

- [x] **Task 3.1 — Build Packages Vertical Slice (Model, Repo, Provider, Screen & Sheet)** *(Depends on: Task 2.5)*
  - **What to build:** Implement `PackageModel`, `PackagesRepository` (`API.md` C1–C3), `packagesProvider` (with cached state & error handling), `PackagesScreen` (`Active` / `Archived` segmented tabs, subscriber counts, FAB), and `PackageFormSheet` (create, edit PKR price/speed, archive/restore).
  - **Files touched:** `mobile_app/lib/features/packages/domain/package_model.dart`, `mobile_app/lib/features/packages/data/packages_repository.dart`, `mobile_app/lib/features/packages/providers/packages_provider.dart`, `mobile_app/lib/features/packages/presentation/packages_screen.dart`, `mobile_app/lib/features/packages/presentation/package_form_sheet.dart`, `mobile_app/lib/features/admin_dashboard/presentation/admin_shell.dart`.
  - **How to verify:** Create, edit, and archive a package in the Android app; confirm duplicate active names show an `ErrorMapper` `409` toast and changes persist in Supabase `packages`.

- [x] **Task 3.2 — Deploy `create-client-user` Edge Function** *(Depends on: Task 2.2)*
  - **What to build:** Implement `supabase/functions/create-client-user/index.ts` verifying caller JWT has `role = 'admin'`, validating `03xx` phone + PIN + `package_id`, creating the auth user + `profiles` + `customers` row atomically via `service_role`, and returning `API.md` A4 JSON / error codes (`401`, `403`, `409`, `422`).
  - **Files touched:** `supabase/functions/create-client-user/index.ts`.
  - **How to verify:** Deploy with `supabase functions deploy create-client-user`; invoke via `curl`/HTTP with Admin JWT and confirm Client user is created in `auth.users`, `profiles`, and `customers`, while a Client JWT call returns `403`.

- [x] **Task 3.3 — Build Customer Directory Slice (500–600 Subscriber Search & Filters)** *(Depends on: Task 3.1)*
  - **What to build:** Implement `CustomerModel`, `CustomersRepository` (`API.md` D1, D3, D4), `customersProvider` (loading 500–600 records cleanly with pull-to-refresh + instant `150ms`-debounced in-memory search by Name/Phone/Area and filter chips for `All`/`Active`/`Suspended`/`Inactive`/Package), and virtualized `CustomersDirectoryScreen`.
  - **Files touched:** `mobile_app/lib/features/customers/domain/customer_model.dart`, `mobile_app/lib/features/customers/data/customers_repository.dart`, `mobile_app/lib/features/customers/providers/customers_provider.dart`, `mobile_app/lib/features/customers/presentation/customers_directory_screen.dart`, `mobile_app/lib/features/admin_dashboard/presentation/admin_shell.dart`.
  - **How to verify:** Test scrolling and searching across 500+ test/seeded rows; confirm smooth 60fps scrolling, instant search results, loading skeletons, and empty-state rendering.

- [x] **Task 3.4 — Build Add / Edit Customer Form & Customer Detail Screen** *(Depends on: Task 3.2, Task 3.3)*
  - **What to build:** Implement `CustomerFormScreen` (supporting both cash-only subscribers via `POST /rest/v1/customers` and optional Client-app subscribers via `create-client-user` with PIN generator + `03xx` validation) and `CustomerDetailScreen` (profile card, package info, status toggle, quick `wa.me` button, and billing history placeholder/list).
  - **Files touched:** `mobile_app/lib/features/customers/presentation/customer_form_screen.dart`, `mobile_app/lib/features/customers/presentation/customer_detail_screen.dart`, `mobile_app/lib/core/routing/app_router.dart`.
  - **How to verify:** Add a new subscriber with a Client PIN as Admin; verify Admin stays logged in, new subscriber appears in Directory, and signing out allows the new subscriber to log into Client Shell.

**Phase 3 Definition of Done:**
- Admin can create, edit, and archive packages and manage 500–600 customers with fast search/filtering.
- Admin can provision Client login accounts seamlessly without session interruption.

---

## Phase 4: Automated Monthly Billing & WhatsApp Reminders (`wa.me`)

**Goal:** Automate 1st-of-month bill generation and daily overdue checks via PostgreSQL RPCs + Edge Function + GitHub Actions, ship the Admin Dashboard & Bills List, and enable zero-cost `wa.me` reminder queues.

- [x] **Task 4.1 — Create Billing Generation & Overdue RPCs (`003_billing_rpcs.sql` Part 1)** *(Depends on: Task 2.2)*
  - **What to build:** Write `generate_monthly_bills(p_billing_month)` (`1st` bill date, `10th` due date, active customers only, `ON CONFLICT DO NOTHING`) and `transition_overdue_bills(p_today)` in `003_billing_rpcs.sql`, enforcing `is_admin()` (or `service_role` for cron).
  - **Files touched:** `supabase/migrations/003_billing_rpcs.sql`.
  - **How to verify:** Push migration via `supabase db push`; run `generate_monthly_bills` twice for the same month and confirm the second run inserts `0` duplicate bills.

- [x] **Task 4.2 — Deploy `run-monthly-billing` Edge Function & GitHub Actions Cron** *(Depends on: Task 4.1)*
  - **What to build:** Implement `supabase/functions/run-monthly-billing/index.ts` (validating `CRON_SECRET`, computing `Asia/Karachi` current date, invoking `generate_monthly_bills` on the 1st and `transition_overdue_bills` daily) and create `.github/workflows/monthly_billing_cron.yml`.
  - **Files touched:** `supabase/functions/run-monthly-billing/index.ts`, `.github/workflows/monthly_billing_cron.yml`.
  - **How to verify:** Deploy function and set `CRON_SECRET`; trigger GitHub Actions manually (`workflow_dispatch`) and confirm `200 OK` JSON response with `bills_generated` and `bills_marked_overdue`.

- [x] **Task 4.3 — Build Monthly Bills Repository, Provider & Admin Bills List Screen** *(Depends on: Task 3.3, Task 4.1)*
  - **What to build:** Implement `BillModel`, `BillingRepository` (`API.md` B2, B3, E1), `billingProvider` (month-scoped queries + filter tabs: `All`, `Unpaid`, `Pending Verification`, `Paid`, `Overdue`), and `BillsListScreen` with customer search, month dropdown, and status badges.
  - **Files touched:** `mobile_app/lib/features/billing/domain/bill_model.dart`, `mobile_app/lib/features/billing/data/billing_repository.dart`, `mobile_app/lib/features/billing/providers/billing_provider.dart`, `mobile_app/lib/features/billing/presentation/bills_list_screen.dart`, `mobile_app/lib/features/admin_dashboard/presentation/admin_shell.dart`.
  - **How to verify:** Switch months and filter chips on `BillsListScreen`; confirm seeded `paid`, `unpaid`, `pending_verification`, and `overdue` bills render accurately with `PKR` formatting.

- [x] **Task 4.4 — Build Admin Dashboard KPIs & Manual Bill Generation Slice** *(Depends on: Task 4.3)*
  - **What to build:** Implement `DashboardRepository` & `dashboardProvider` (`API.md` B4 KPIs: Active, Suspended, Collected, Pending, Pending Verifications count, Due for Disconnection count) and `AdminDashboardScreen` (`DESIGN.md` Screen #3) including the `Generate Missing Bills` fallback button and tappable queue shortcuts.
  - **Files touched:** `mobile_app/lib/features/admin_dashboard/data/dashboard_repository.dart`, `mobile_app/lib/features/admin_dashboard/providers/dashboard_provider.dart`, `mobile_app/lib/features/admin_dashboard/presentation/admin_dashboard_screen.dart`, `mobile_app/lib/features/admin_dashboard/presentation/admin_shell.dart`.
  - **How to verify:** Tap `Generate Missing Bills` on the Dashboard; verify new bills generate for active subscribers, KPIs update immediately, and tapping again produces `0` duplicates with a Success toast.

- [x] **Task 4.5 — Build WhatsApp Launcher Utility & 3-Stage Reminders Queue (`wa.me`)** *(Depends on: Task 4.3)*
  - **What to build:** Implement `whatsapp_launcher.dart` (formats `03xx` to `923xx`, builds URL-encoded `wa.me` links for 3-day-prior/due-today/overdue templates, catches missing WhatsApp app gracefully), `remindersProvider`, and `RemindersQueueScreen` (`Due Soon`, `Due Today`, `Overdue` tabs + `Reminded Today` badge via `PATCH /rest/v1/bills` `last_reminded_at`).
  - **Files touched:** `mobile_app/lib/core/utils/whatsapp_launcher.dart`, `mobile_app/lib/features/reminders/providers/reminders_provider.dart`, `mobile_app/lib/features/reminders/presentation/reminders_queue_screen.dart`, `mobile_app/lib/features/admin_dashboard/presentation/admin_shell.dart`.
  - **How to verify:** Tap `Send via WhatsApp` on a real Android phone with WhatsApp installed; confirm pre-filled bill message opens, returning to app displays `Reminded Today`, and missing WhatsApp shows a Warning toast without updating `last_reminded_at`.

**Phase 4 Definition of Done:**
- Automated 1st-of-month billing & daily overdue cron runs via GitHub Actions and Supabase RPC.
- Admin Dashboard displays real-time PKR KPIs, Bills List filters cleanly by month/status, and `wa.me` reminders track `Reminded Today`.

---

## Phase 5: Payments, Screenshot Verification & Digital Receipts

**Goal:** Complete Admin payment recording (`Mark as Paid`), shared Digital Receipt viewing & WhatsApp sharing, and the Admin Screenshot Proof Verification queue (`Approve` / `Reject`).

- [x] **Task 5.1 — Add Admin Payment & Verification RPCs (`003_billing_rpcs.sql` Part 2)** *(Depends on: Task 4.1)*
  - **What to build:** Add `admin_mark_bill_paid` (mapping `p_notes` to `payments.transaction_ref` per `API.md` §1.5 Flag 1, generating `RCP-YYYYMM-XXXX`, atomic `FOR UPDATE` bill lock) and `admin_verify_payment` (`approved` vs `rejected` with reason) to `003_billing_rpcs.sql`.
  - **Files touched:** `supabase/migrations/003_billing_rpcs.sql`.
  - **How to verify:** Push migration via `supabase db push`; verify calling `admin_mark_bill_paid` twice on the same bill fails cleanly with a conflict error (`409`).

- [x] **Task 5.2 — Build Shared Digital Receipt Screen & WhatsApp Receipt Share** *(Depends on: Task 4.5, Task 5.1)*
  - **What to build:** Implement `DigitalReceiptScreen` (`DESIGN.md` Screen #2, querying `API.md` F4 approved payment details, `PAID` banner, `tabular-nums` breakdown, `Share Receipt (WhatsApp)` via `whatsapp_launcher.dart`, and receipt save/share helper) and wire routes in `app_router.dart`.
  - **Files touched:** `mobile_app/lib/core/widgets/digital_receipt_screen.dart`, `mobile_app/lib/features/billing/data/billing_repository.dart`, `mobile_app/lib/core/routing/app_router.dart`.
  - **How to verify:** Open a seeded `paid` bill; verify receipt ID, method, timestamp, and PKR amount render cleanly and `Share Receipt (WhatsApp)` opens `wa.me` with formatted receipt text.

- [x] **Task 5.3 — Build Admin "Mark as Paid" Bottom Sheet Flow** *(Depends on: Task 5.1, Task 5.2)*
  - **What to build:** Implement `BillMarkPaidSheet` (Cash, JazzCash, EasyPaisa, Bank Transfer picker + optional note), connect to `admin_mark_bill_paid` via `billingProvider`, lock the bill as `Paid`, refresh Dashboard KPIs & Reminder Queue, and offer instant navigation to `DigitalReceiptScreen`.
  - **Files touched:** `mobile_app/lib/features/billing/presentation/bill_mark_paid_sheet.dart`, `mobile_app/lib/features/billing/providers/billing_provider.dart`, `mobile_app/lib/features/billing/presentation/bills_list_screen.dart`, `mobile_app/lib/features/customers/presentation/customer_detail_screen.dart`.
  - **How to verify:** Mark an `unpaid` bill as `Paid (Cash)` from `BillsListScreen`; confirm bill disappears from Reminders Queue, Dashboard Collected PKR increases, and Digital Receipt opens.

- [x] **Task 5.4 — Build Admin Pending Screenshot Verifications & Review Flow** *(Depends on: Task 5.1, Task 5.2)*
  - **What to build:** Implement `PendingVerificationsScreen` (`API.md` F2 queue), `ScreenshotReviewScreen` (requests 5-min Signed URL via Storage API `H2`, renders zoomable `InteractiveViewer` image, `Approve` and `Reject` buttons with Rejection Reason bottom sheet calling `admin_verify_payment`).
  - **Files touched:** `mobile_app/lib/features/billing/presentation/pending_verifications_screen.dart`, `mobile_app/lib/features/billing/presentation/screenshot_review_screen.dart`, `mobile_app/lib/features/billing/data/billing_repository.dart`, `mobile_app/lib/features/billing/providers/billing_provider.dart`, `mobile_app/lib/core/routing/app_router.dart`.
  - **How to verify:** Open a seeded `pending_verification` proof; verify signed image loads, test `Reject` with reason (bill unlocks to `unpaid`/`overdue`), and test `Approve` (bill locks to `paid` with receipt generated).

**Phase 5 Definition of Done:**
- Admin can mark cash/direct bills paid, verify or reject uploaded payment screenshots using private signed URLs, and share Digital Receipts via WhatsApp.
- Paid bills lock atomically and immediately clear from reminder queues.

---

## Phase 6: Overdue Disconnections & Client Self-Service Portal

**Goal:** Ship the Admin "Due for Disconnection" & reactivation workflow, add Client payment RPCs, and build all Client Portal screens (Home, Simulated Checkout, Proof Upload, History, Account).

- [x] **Task 6.1 — Build Due for Disconnection & Reactivation Flow (Admin)** *(Depends on: Task 5.3)*
  - **What to build:** Implement `DisconnectionListScreen` (filtering `overdue` bills on `active` customers, `Share List to Technician` via `wa.me`, `Mark Disconnected` confirmation bottom sheet updating `connection_status = 'suspended'`) and wire the `Ready to Reactivate` banner on `CustomerDetailScreen` when a suspended customer's bills are paid.
  - **Files touched:** `mobile_app/lib/features/billing/presentation/disconnection_list_screen.dart`, `mobile_app/lib/features/customers/presentation/customer_detail_screen.dart`, `mobile_app/lib/features/customers/data/customers_repository.dart`, `mobile_app/lib/core/routing/app_router.dart`.
  - **How to verify:** Mark an overdue customer as `Suspended`, then mark their overdue bill `Paid`, open `CustomerDetailScreen`, confirm `Ready to Reactivate` banner appears, and tap `Reactivate (Active)`.

- [x] **Task 6.2 — Add Client Payment RPCs (`003_billing_rpcs.sql` Part 3)** *(Depends on: Task 5.1)*
  - **What to build:** Add `client_simulated_checkout` and `client_submit_payment_proof` to `003_billing_rpcs.sql`, validating `bill.customer_id = current_customer_id()` and locking `bills.status` atomically (`paid` or `pending_verification`).
  - **Files touched:** `supabase/migrations/003_billing_rpcs.sql`.
  - **How to verify:** Push migration via `supabase db push`; verify via API/SQL that a Client cannot submit payment for another customer's `bill_id` (`403`) or pay a `paid` bill twice (`409`).

- [x] **Task 6.3 — Build Client Portal Provider & Client Home Screen** *(Depends on: Task 6.2)*
  - **What to build:** Implement `ClientRepository` (`API.md` G1, G2, G5–G7), `clientPortalProvider`, `ClientHomeScreen` (`DESIGN.md` Screen #12: connection status badge, 3-day/overdue/rejection banner, package card, hero current bill card with locked states, and `PaymentMethodSheet` respecting `Env.enableSimulatedCheckout`).
  - **Files touched:** `mobile_app/lib/features/client_portal/data/client_repository.dart`, `mobile_app/lib/features/client_portal/providers/client_portal_provider.dart`, `mobile_app/lib/features/client_portal/presentation/client_home_screen.dart`, `mobile_app/lib/features/client_portal/presentation/payment_method_sheet.dart`, `mobile_app/lib/features/client_portal/presentation/client_shell.dart`.
  - **How to verify:** Log in as seeded Client; confirm current bill, package speed, and connection status match Supabase data, and `Pay Now` hides/locks appropriately on `paid` or `pending_verification` bills.

- [x] **Task 6.4 — Build Client Simulated Checkout Slice** *(Depends on: Task 6.3)*
  - **What to build:** Implement `SimulatedCheckoutScreen` (`DESIGN.md` Screen #13 with explicit `SIMULATED CHECKOUT MODE` pill, radio list of `saved_payment_methods`, `+ Add / Save New Method` bottom sheet for `JazzCash`/`EasyPaisa`/`Bank`/`Card`, and `Confirm Payment` calling `client_simulated_checkout` → navigating to `DigitalReceiptScreen`).
  - **Files touched:** `mobile_app/lib/features/client_portal/presentation/simulated_checkout_screen.dart`, `mobile_app/lib/features/client_portal/providers/client_portal_provider.dart`, `mobile_app/lib/core/routing/app_router.dart`.
  - **How to verify:** Save a new EasyPaisa method and complete simulated checkout on an unpaid Client bill; confirm bill locks as `Paid`, Digital Receipt opens, and Admin Dashboard updates in sync.

- [x] **Task 6.5 — Build Client Image Compressor & Upload Payment Proof Slice** *(Depends on: Task 6.3)*
  - **What to build:** Implement `image_compressor.dart` (compresses gallery JPEG `<= 200 KB`, max `1280px`) and `UploadProofScreen` (`DESIGN.md` Screen #14: transfer method dropdown, optional Transaction Reference, gallery picker + preview, Storage upload `H1` + `client_submit_payment_proof` `G4` locking bill as `Pending Verification`).
  - **Files touched:** `mobile_app/lib/core/utils/image_compressor.dart`, `mobile_app/lib/features/client_portal/presentation/upload_proof_screen.dart`, `mobile_app/lib/features/client_portal/data/client_repository.dart`, `mobile_app/lib/core/routing/app_router.dart`.
  - **How to verify:** Pick a large (> 2 MB) Android screenshot, submit proof, verify uploaded file in Supabase `payment-proofs` is `<= 200 KB`, Client Home locks as `Pending Verification`, and Admin sees it in `PendingVerificationsScreen`.

- [x] **Task 6.6 — Build Client Payment History & Account / Theme Screen** *(Depends on: Task 6.4, Task 6.5)*
  - **What to build:** Implement `ClientHistoryScreen` (chronological bill & receipt cards tapping into `DigitalReceiptScreen`) and `ClientAccountScreen` (profile card, assigned package summary, saved payment methods manager, `System / Light / Dark` theme bottom sheet, and `Sign Out` button).
  - **Files touched:** `mobile_app/lib/features/client_portal/presentation/client_history_screen.dart`, `mobile_app/lib/features/client_portal/presentation/client_account_screen.dart`, `mobile_app/lib/features/client_portal/presentation/client_shell.dart`.
  - **How to verify:** Browse past bills, open a historical receipt, delete a saved method, switch theme to Dark Mode, and sign out cleanly back to `LoginScreen`.

**Phase 6 Definition of Done:**
- Admin manages the full Overdue → Disconnected → Paid → Reactivated lifecycle.
- Clients can view bills, pay via Simulated Checkout or compressed Screenshot Upload, inspect receipts, manage saved methods, and switch themes.

---

## Phase 7: Testing, Polish & Release Android APK Build

**Goal:** Verify automated tests, accessibility compliance, 500–600 subscriber performance, CI build workflow, and produce a signed, installable `app-release.apk`.

- [x] **Task 7.1 — Write Unit Tests for Core Formatters, Date Cycle & `ErrorMapper`** *(Depends on: Phase 6)*
  - **What to build:** Add unit tests covering `PKR` formatting, fixed 1st/10th date & reminder stage logic (`Due Soon`, `Due Today`, `Overdue`), `03xx` → `923xx` `wa.me` formatting, and all `ErrorMapper` HTTP status mappings (`400`, `401`, `403`, `404`, `409`, `422`, `429`, `500`, offline).
  - **Files touched:** `mobile_app/test/core_utils_test.dart`, `mobile_app/test/error_mapper_test.dart`.
  - **How to verify:** Run `flutter test` and confirm 100% pass rate.

- [x] **Task 7.2 — Write Widget & Provider Tests for Key User Flows** *(Depends on: Task 7.1)*
  - **What to build:** Add widget/provider tests verifying `LoginScreen` validation, `StatusBadge` variants, `ClientHomeScreen` locked state when `Paid` / `Pending Verification`, and `CustomersDirectoryScreen` 600-item search/filtering without frame errors.
  - **Files touched:** `mobile_app/test/widget_flows_test.dart`.
  - **How to verify:** Run `flutter test` and `dart analyze` with zero failures or warnings.

- [x] **Task 7.3 — Perform `DESIGN.md` Visual, Accessibility & Offline Resilience Audit** *(Depends on: Task 7.2)*
  - **What to build:** Audit every Admin & Client screen in Light Mode, Dark Mode, and 200% Android font scaling; verify `>= 48dp` touch targets, TalkBack `contentDescription` labels, zero raw hex/font overrides, and graceful offline banner/retry behavior across all tabs.
  - **Files touched:** Targeted fixes across existing files in `mobile_app/lib/core/widgets/` and `mobile_app/lib/features/`.
  - **How to verify:** Walk through every flow from `PRD.md` §5 on an Android device with TalkBack enabled and airplane mode toggled on/off.

- [x] **Task 7.4 — Configure Release Signing, CI APK Workflow & Installable APK Verification** *(Depends on: Task 7.3)*
  - **What to build:** Configure Android release signing (`build.gradle.kts`, ProGuard/R8 rules if needed, non-debug app icon & label), add `.github/workflows/android_apk_build.yml`, and build the production APK (`ENABLE_SIMULATED_CHECKOUT` configured as desired).
  - **Files touched:** `mobile_app/android/app/build.gradle.kts`, `.github/workflows/android_apk_build.yml`.
  - **How to verify:** Run `flutter build apk --release --dart-define-from-file=.env`, sideload `build/app/outputs/flutter-apk/app-release.apk` onto a physical Android phone, and verify end-to-end Admin + Client flows against the live Supabase Free-Tier project.

**Phase 7 Definition of Done:**
- `dart analyze` and `flutter test` pass cleanly.
- All `PRD.md` MVP flows, `DESIGN.md` Light/Dark & accessibility rules, and `API.md` contracts are verified on a physical Android device using the release APK.
- Automated monthly cron and CI APK build workflows are active with **$0/month** recurring server cost.