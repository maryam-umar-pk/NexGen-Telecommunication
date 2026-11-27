# AGENTS.md — AI Coding Assistant Rulebook

## Project Summary
Build an installable Android APK using Flutter, Riverpod, and GoRouter for a local Pakistani Wi-Fi provider managing 500–600 subscribers.
Run the backend on a $0/month Supabase Free-Tier stack (PostgreSQL, Auth, Storage, Edge Functions) paired with GitHub Actions cron jobs.
Deliver one role-based Android app serving a single Admin and optional Client users with Light, Dark, and System theme switching.
Automate fixed monthly PKR billing (generated on the 1st, due on the 10th), zero-cost `wa.me` WhatsApp reminders, and overdue disconnection tracking.
Enforce atomic bill and payment locking (`paid`, `pending_verification`) across manual cash entry, simulated checkout, and screenshot proof verification.

## Source-of-Truth Priority Order
1. `PRD.md` — Product scope, MVP vs. V2 boundaries, user roles, flows, and acceptance criteria.
2. `DESIGN.md` — Android UI wireframes, Light/Dark color tokens, typography, spacing, and component states.
3. `ARCHITECTURE.md` — Tech stack, folder tree, Riverpod state management, `wa.me` flow, and `ErrorMapper`.
4. `DATABASE.md` — PostgreSQL tables, constraints, indexes, RLS policies, and atomic billing RPCs.
5. `API.md` — Exact Supabase REST, RPC, Edge Function, and Storage contracts and error codes.

## DO
- Follow the exact folder and file structure defined in `ARCHITECTURE.md`.
- Reuse existing components in `lib/core/widgets/` before creating any new UI widget.
- Use only `DESIGN.md` color, typography, spacing, and radius tokens (`AppColors`, `AppTypography`); never use raw hex colors or unapproved fonts.
- Write small, focused, single-purpose functions and widgets.
- Add concise comments explaining complex business rules, date calculations, or payment-locking logic.
- Handle every `loading`, `empty`, and `error` state explicitly, mapping all failures through `ErrorMapper` to `AppToast` or inline retry states.
- Use integer `PKR` formatting with `tabular-nums`, `03xx` phone validation, and `48dp` minimum touch targets.

## DO NOT
- Do not change the tech stack (`Flutter`, `Riverpod`, `GoRouter`, `Supabase`).
- Do not add new packages to `pubspec.yaml` or Edge Functions without asking first.
- Do not modify the database schema, constraints, or RPCs without updating `DATABASE.md` (and `API.md` when contracts change).
- Do not bypass Supabase RLS, place `service_role` or `CRON_SECRET` in client code, or call privileged operations directly from the client.
- Do not delete or rewrite existing working code unless explicitly asked.
- Do not hardcode API keys, URLs, passwords, or secrets anywhere in the codebase; read them from environment variables.
- Do not implement V2 or Later features (WhatsApp Business API, live payment gateways, iOS, multi-staff RBAC, MikroTik automation) unless asked.

## Workflow
1. **Plan First:** List the exact files you will create or modify and confirm alignment with the source-of-truth docs before writing code.
2. **Code One Vertical Slice:** Implement one small, complete feature or screen slice at a time (repository → provider → UI → loading/empty/error states).
3. **Summarize Changes:** End with a short summary explaining what changed, which requirements it covers, and how to verify it.

## Conflict Rule
- If any instruction conflicts with `PRD.md`, `DESIGN.md`, `ARCHITECTURE.md`, `DATABASE.md`, or `API.md`, stop immediately and ask me before proceeding.