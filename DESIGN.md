# Design System (`DESIGN.md`): Wi-Fi Billing & Payment Management App

**Source of Truth:** `PRD.md` (v1.0 MVP Scope)  
**Target Platform:** Android Mobile Application (Portrait-first, Material 3 Ergonomics)  
**Theme Support:** Light Mode, Dark Mode, and System Default Switching  

> **Strict Governance Rule:** Every UI screen, component, and asset built for this application must strictly use ONLY the color tokens, font families, spacing, radii, and component specifications defined in this document. Do not invent new colors, ad-hoc hex values, or external font families.

---

## 1. Brand Feel & Design Principles

### Brand Feel
**Clean, Trustworthy, Modern Utility App.**  
Managing 500–600 monthly internet bills and subscriber payments involves real money, neighborhood trust, and fast daily follow-ups. The visual personality balances **fintech clarity** (sharp typography, unmistakable payment statuses, calm blues/neutrals) with **field-ready Android ergonomics** (one-handed reachability, high legibility outdoors, zero visual clutter).

### Core Design Principles
1. **Zero-Ambiguity Financial Clarity:** Currency values (`PKR`), due dates (`10th`), and payment states (`Paid`, `Unpaid`, `Pending Verification`, `Overdue`) must be scannable in under one second using consistent tabular numbers and semantic color + text/icon badges (never color alone).
2. **Thumb-First Speed for High-Volume Operations:** An Admin managing 500–600 subscribers needs rapid search, filter chips, bottom-sheet pickers, and one-tap `wa.me` actions placed within natural lower-screen thumb zones.
3. **Trust Through Explicit State Locking:** When a bill is `Paid` or `Pending Verification`, the UI must visibly lock payment actions and present clear confirmation receipts or verification banners so neither Admin nor Client ever submits or requests a duplicate payment.

---

## 2. Color Palette (Light Mode & Dark Mode)

All semantic UI surfaces, text, borders, and states map strictly to the tokens below. System theme switching (`Follow System`, `Light`, `Dark`) swaps the active token set automatically.

| Token Name | Role & Usage | Light Mode HEX | Dark Mode HEX |
|---|---|---|---|
| `Primary` | Primary CTAs (`Pay Now`, `Save`, `Approve`), active tab indicator, links, focus rings | `#1D4ED8` | `#60A5FA` |
| `Primary Pressed` | Active press/ripple fill on `Primary` buttons | `#1E40AF` | `#3B82F6` |
| `Primary Surface` | Active filter chips, info banners, selected row tint | `#DBEAFE` | `#172554` |
| `Secondary` | Operational & WhatsApp (`wa.me`) action buttons, secondary highlights | `#0F766E` | `#2DD4BF` |
| `Secondary Pressed` | Active press/ripple fill on `Secondary` buttons | `#115E59` | `#14B8A6` |
| `Secondary Surface` | Reminder sent badges, secondary tonal buttons | `#CCFBF1` | `#134E4A` |
| `Background` | Root screen canvas behind cards and lists | `#F8FAFC` | `#0B1120` |
| `Surface` | Bottom navigation bar, bottom sheets, text input fills, top app bar | `#F1F5F9` | `#1E293B` |
| `Card` | Elevated list items, KPI cards, receipt cards | `#FFFFFF` | `#162032` |
| `Border` | Hairline dividers, card outlines, modal separators | `#CBD5E1` | `#334155` |
| `Input Border` | Default outline on text fields & dropdowns (WCAG 3:1 UI contrast) | `#64748B` | `#64748B` |
| `Text Primary` | Headings, customer names, currency totals, primary labels | `#0F172A` | `#F8FAFC` |
| `Text Secondary` | Phone numbers, timestamps, helper text, inactive tab labels | `#475569` | `#94A3B8` |
| `Text On Accent` | Text & icons placed directly inside solid `Primary`, `Secondary`, `Success`, `Warning`, or `Error` filled buttons | `#FFFFFF` | `#0B1120` |
| `Success` | `Paid` badge text/icon, `Active` connection status, verification approved | `#15803D` | `#4ADE80` |
| `Success Surface` | `Paid` / `Active` badge background & success toast surface | `#DCFCE7` | `#14532D` |
| `Warning` | `Unpaid` (approaching due) / `Pending Verification` badge text/icon, 3-day reminder indicators | `#B45309` | `#FBBF24` |
| `Warning Surface` | `Unpaid` / `Pending Verification` badge background & warning banners | `#FFFBEB` | `#451A03` |
| `Error` | `Overdue` / `Suspended (Overdue)` / `Rejected` states, destructive actions (`Reject`, `Mark Disconnected`), input errors | `#B91C1C` | `#F87171` |
| `Error Surface` | `Overdue` / `Suspended` badge background & error alert banners | `#FEE2E2` | `#450A0A` |
| `Disabled Surface` | Disabled button fills & locked/read-only input backgrounds | `#E2E8F0` | `#1E293B` |
| `Disabled Text` | Disabled button labels, locked placeholders, `Inactive (Left)` badge text | `#64748B` | `#64748B` |

*(Overlay Scrim for Bottom Sheets/Modals: `Text Primary` at 50% opacity in Light Mode; `Background` at 75% opacity in Dark Mode.)*

---

## 3. Typography

### Google Font Families
- **Display & Headings:** `Plus Jakarta Sans` (clean geometric legibility for screen titles, KPI figures, and receipt headers)
- **UI Body, Labels & Data:** `Inter` (optimized for small mobile viewports, crisp phone numbers, and tabular currency alignment via `tnum` / `tabular-nums`)

### Android Mobile Type Scale (`sp`)

| Style Token | Font Family | Size | Weight | Line Height | Letter Spacing | Usage |
|---|---|---|---|---|---|---|
| `Display KPI` | `Plus Jakarta Sans` | `26sp` | `700` (Bold) | `32sp` | `-0.4px` | Total Collected / Billed KPI amounts, Hero Bill Amount |
| `Headline Screen` | `Plus Jakarta Sans` | `22sp` | `700` (Bold) | `28sp` | `-0.2px` | Top App Bar titles, Receipt header, Onboarding headings |
| `Title Section` | `Plus Jakarta Sans` | `18sp` | `600` (SemiBold) | `24sp` | `0px` | Bottom sheet titles, Dashboard section headers |
| `Title Card` | `Inter` | `16sp` | `600` (SemiBold) | `22sp` | `0px` | Customer Name, Package Name, Bill Month title |
| `Body Primary` | `Inter` | `14sp` | `400` (Regular) | `20sp` | `0.1px` | Addresses, descriptions, modal copy, notes |
| `Body Emphasized` | `Inter` | `14sp` | `600` (SemiBold) | `20sp` | `0.1px` | Currency figures in rows (`tabular-nums`), dates, inline links |
| `Button Label` | `Inter` | `14sp` | `600` (SemiBold) | `20sp` | `0.2px` | All button text (sentence case, never all-caps) |
| `Caption / Meta` | `Inter` | `12sp` | `500` (Medium) | `16sp` | `0.2px` | Phone numbers, `Last Reminded At`, input helper/error text, nav labels |
| `Badge Label` | `Inter` | `11sp` | `600` (SemiBold) | `14sp` | `0.3px` | Status pills (`Paid`, `Unpaid`, `Pending Verification`, `Overdue`) |

---

## 4. Spacing, Radii, Elevation & Mobile Breakpoints

### Spacing Scale (`4dp` Grid)
| Token | Value | Primary Usage |
|---|---|---|
| `space-1` | `4dp` | Icon-to-label gap inside badges, tight vertical label spacing |
| `space-2` | `8dp` | Gap between adjacent chips/buttons, inline icon padding, list card internal row spacing |
| `space-3` | `12dp` | Internal padding of compact cards, gap between stacked form fields |
| `space-4` | `16dp` | **Standard screen horizontal margin**, standard card padding, bottom nav internal spacing |
| `space-5` | `20dp` | Section-to-section spacing within forms and dashboards |
| `space-6` | `24dp` | Bottom sheet top/bottom padding, major layout section breaks |
| `space-8` | `32dp` | Empty-state icon padding, login header spacing |

### Border Radius Scale
| Token | Value | Usage |
|---|---|---|
| `radius-xs` | `4dp` | Checkbox, simulated card badge |
| `radius-sm` | `8dp` | Text inputs, dropdowns, compact action buttons, snackbars |
| `radius-md` | `12dp` | Primary/Secondary buttons, KPI cards, Customer/Bill list cards |
| `radius-lg` | `16dp` | Hero Bill Card, Receipt Card, Screenshot preview container |
| `radius-sheet` | `24dp` | Top-left & top-right corners of Bottom Sheets |
| `radius-pill` | `9999dp` | Status badges, filter chips, FABs, search bar |

### Elevation & Surface Depth
- **Light Mode:** Uses subtle ambient elevation (`Card` `#FFFFFF` over `Background` `#F8FAFC` + `1dp` `Border`).
  - `elevation-0`: Flat surfaces (`0dp`)
  - `elevation-1`: List cards & KPI cards (`1dp` shadow, `Border` `1dp`)
  - `elevation-2`: Bottom Navigation Bar & Sticky Action Bars (`4dp` shadow)
  - `elevation-3`: FAB & Toasts/Snackbars (`6dp` shadow)
  - `elevation-4`: Bottom Sheets & Modals (`12dp` shadow)
- **Dark Mode:** Drop shadows are suppressed; hierarchy relies on tonal contrast (`Background` `#0B1120` < `Card` `#162032` < `Surface` `#1E293B`) paired with `1dp` `Border` (`#334155`).

### Android Mobile Screen Breakpoints
*Strictly Android portrait-optimized. No wide desktop multi-column layouts.*
- **Small Compact Phone (`320dp – 359dp`):** `12dp` horizontal screen padding; KPI summary grid stacks or tightens internal padding (`12dp`); secondary row actions wrap cleanly below text.
- **Standard Phone (`360dp – 411dp`, Primary Baseline):** `16dp` horizontal screen padding; 2-column KPI grid; full-width sticky CTAs.
- **Large Phone (`412dp – 599dp`):** `16dp – 20dp` horizontal screen padding; 2-column KPI grid with generous whitespace.
- **Foldable / Tablet Guardrail (`≥ 600dp`):** Content container is centered with a `max-width: 480dp` constraint on `Background` so the mobile UI never stretches awkwardly across wide screens.

---

## 5. Mobile Component Specifications (All States)

Every interactive component below specifies **Default**, **Pressed / Hover**, **Focus**, **Disabled**, **Loading**, and **Error** states.

### 5.1 Buttons
**Dimensions:** Minimum height `48dp` (compact row action buttons minimum `48dp` touch wrapper around `36dp` visual pill); horizontal padding `16dp`; `radius-md` (`12dp`).
- **Variants:**
  - *Primary Filled:* Fill `Primary`, Text `Text On Accent`.
  - *Secondary / WhatsApp Action:* Fill `Secondary`, Text `Text On Accent` (used for `Send via WhatsApp` / `Share Receipt`).
  - *Tonal Action:* Fill `Primary Surface`, Text `Primary` (used for secondary actions like `Upload Proof`).
  - *Outlined:* Transparent fill, `1.5dp` `Border`, Text `Text Primary`.
  - *Destructive:* Fill `Error`, Text `Text On Accent` (or Outlined `Error` border + `Error` text for `Reject` / `Mark Disconnected`).
  - *FAB (`+ Add Customer` / `+ Add Package`):* `56dp x 56dp` (`radius-pill`), Fill `Primary`, Icon `Text On Accent`, `elevation-3`.
- **States:**
  - `Default`: Base variant tokens.
  - `Pressed / Hover`: Fill shifts to `Primary Pressed` / `Secondary Pressed` (or `Primary Surface` at 100% on Outlined/Tonal) + Android ripple overlay.
  - `Focus`: `2dp` outer ring in `Primary` (or `Text Primary` on dark surfaces) with `2dp` offset.
  - `Disabled`: Fill `Disabled Surface`, Text/Icon `Disabled Text`, elevation `0dp`, non-clickable.
  - `Loading`: Label replaced or paired with `18dp` circular progress indicator in `Text On Accent` (or `Primary` on Outlined); taps locked to prevent double-submission.
  - `Error`: Destructive actions use `Error` fill; failed submission displays inline helper text below button or triggers an Error Toast.

### 5.2 Text Inputs & Search Bars
**Dimensions:** Height `52dp` (Search bar `48dp` `radius-pill`), `radius-sm` (`8dp`), horizontal padding `14dp`, label above field (`Caption / Meta` `12sp`).
- **States:**
  - `Default`: Fill `Surface`, `1dp` `Input Border`, Placeholder `Text Secondary`, Value `Text Primary`.
  - `Pressed / Hover`: `Input Border` darkens/brightens toward `Text Primary`.
  - `Focus`: `2dp` `Primary` border, active cursor in `Primary`, floating/top label highlighted in `Primary`.
  - `Disabled`: Fill `Disabled Surface`, `1dp` `Border`, Text `Disabled Text` (e.g., locked billing month or locked phone ID).
  - `Loading`: Trailing `18dp` spinner inside right end of field (e.g., during async search/lookup).
  - `Error`: `2dp` `Error` border, trailing `Error` alert icon, `12sp` `Error` helper message directly below input (e.g., *"Enter a valid 11-digit phone number"*).

### 5.3 Dropdowns & Selectors (Android Bottom-Sheet Picker)
**Dimensions:** Trigger height `52dp`, `radius-sm` (`8dp`), trailing chevron-down icon (`24dp`). Tapping opens an Android Bottom Sheet list (instead of cramped native spinners) for fast thumb selection of Packages, Payment Methods (`Cash`, `JazzCash`, `EasyPaisa`, `Bank Transfer`, `Card`), or Months.
- **States:**
  - `Default`: Matches Text Input default + trailing `Text Secondary` chevron.
  - `Pressed / Hover`: Surface ripple highlight.
  - `Focus`: `2dp` `Primary` border + bottom sheet open state (chevron rotates 180°).
  - `Disabled`: Fill `Disabled Surface`, Text & chevron `Disabled Text`.
  - `Loading`: Skeleton bar or trailing spinner while packages load.
  - `Error`: `2dp` `Error` border + `12sp` `Error` message below (e.g., *"Please select a payment method"*).

### 5.4 KPI Summary Cards
**Dimensions:** 2-column grid (`8dp` gap), minimum height `96dp`, padding `12dp – 16dp`, `radius-md` (`12dp`), `Card` background, `1dp` `Border`, `elevation-1`.
- **Content:** Top row = Metric Label (`12sp` `Text Secondary`) + optional `20dp` status icon; Bottom row = `Display KPI` (`22sp–26sp` `tabular-nums` `Text Primary`) + optional sub-meta (`12sp`).
- **States:**
  - `Default`: `Card` fill, `1dp` `Border`.
  - `Pressed / Hover`: Android ripple + `Primary Surface` tint (tapping KPI navigates to filtered list, e.g., tapping *Pending Verifications* opens Verification Queue).
  - `Focus`: `2dp` `Primary` outline.
  - `Disabled`: Dimmed opacity (`Disabled Text`) when no billing cycle exists yet.
  - `Loading`: Animated shimmer placeholder blocks (`Surface` / `Border` pulse) matching text height.
  - `Error`: Inline `Error` icon + `"Tap to retry"` caption in `Error` text.

### 5.5 Bill & Customer List Cards
**Dimensions:** Full width minus `32dp` margins, min height `76dp`, padding `12dp – 16dp`, `radius-md` (`12dp`), `Card` fill, `1dp` `Border`, `8dp` vertical gap between cards. Designed to scroll smoothly for 500–600 items.
- **Structure:**
  - **Left/Top:** Customer Name (`Title Card`), Phone/Area or Package + Month (`Caption / Meta`).
  - **Right/Top:** Amount (`Body Emphasized` `tabular-nums`) + Status Badge.
  - **Bottom Action Strip (when applicable):** e.g., `Send via WhatsApp` (`Secondary` button), `Reminded Today` pill, or `Mark Disconnected` / `Pay Now`.
- **States:**
  - `Default`: `Card` fill, `1dp` `Border`.
  - `Pressed / Hover`: Subtle ripple toward `Surface`.
  - `Focus`: `2dp` `Primary` border.
  - `Disabled`: Locked card state (`Disabled Surface` action strip) for `Inactive (Left)` or locked `Paid` bills.
  - `Loading`: Skeleton list rows (4–6 stacked card skeletons).
  - `Error`: Card-level error banner inside list (`Error Surface` + `Error` text + Retry button).

### 5.6 Bottom Sheets & Modals
**Dimensions:** Width `100%` (capped at `480dp`), `radius-sheet` (`24dp` top corners), max height `85%` of screen height, scrollable body + sticky bottom CTA bar (`16dp` padding). Includes top center drag handle (`36dp x 4dp`, `Border` color).
- **Used For:** Payment Method Selection, Bill Detail & Mark Paid, Add/Edit Package, Screenshot Rejection Reason, Disconnection Confirmation.
- **States:**
  - `Default`: `Card` (Light) / `Surface` (Dark) background over dimmed scrim.
  - `Pressed / Hover`: Drag handle & close button ripple feedback.
  - `Focus`: Focus trapped inside modal; first interactive element or sheet header receives TalkBack focus on open.
  - `Disabled`: Primary CTA inside sheet disabled until required selection/input is valid.
  - `Loading`: Sheet CTA enters spinner state and backdrop dismiss is temporarily locked during API save.
  - `Error`: Inline `Error Surface` alert banner pinned at top of sheet body.

### 5.7 Bottom Navigation Bar
**Dimensions:** Height `64dp` + Android system navigation bar inset, `Surface` fill, top `1dp` `Border`, `elevation-2`.
- **Admin Tabs (5 items):** `Dashboard`, `Customers`, `Bills`, `Reminders`, `Packages`
- **Client Tabs (3 items):** `Home`, `History`, `Account`
- **States:**
  - `Default (Inactive)`: `24dp` outline icon + `12sp` label in `Text Secondary`.
  - `Selected (Active)`: Filled icon inside `64dp x 32dp` `Primary Surface` pill indicator, icon & label in `Primary` (`600` weight).
  - `Pressed / Hover`: Circular/pill ripple in `Primary Surface`.
  - `Focus`: `2dp` `Primary` focus ring around tab hit target (`>= 48dp`).
  - `Disabled`: Not used (all primary nav tabs remain accessible).
  - `Loading`: Optional subtle badge dot (`Error` or `Warning`) showing count of Pending Verifications or Overdue bills; never blocks tab switching.
  - `Error`: Badge count remains visible if a sub-tab fails to load; screen displays inline retry state.

### 5.8 Status Badges
**Dimensions:** `radius-pill` (`9999dp`), horizontal padding `10dp`, vertical padding `4dp`, `Badge Label` (`11sp` SemiBold) + `12dp` leading icon/dot (ensures color-blind accessibility).
- **Bill Payment Statuses (Required by PRD):**
  - `Paid`: Fill `Success Surface`, Text/Icon `Success` (Checkmark icon) — *"Paid"*
  - `Unpaid`: Fill `Warning Surface`, Text/Icon `Warning` (Clock icon) — *"Unpaid"*
  - `Pending Verification`: Fill `Primary Surface`, Text/Icon `Primary` (Hourglass icon) — *"Pending Verification"*
  - `Overdue`: Fill `Error Surface`, Text/Icon `Error` (Alert-circle icon) — *"Overdue"*
- **Connection & Reminder Statuses (Required by PRD):**
  - `Active`: Fill `Success Surface`, Text/Icon `Success` — *"Active"*
  - `Suspended (Overdue)`: Fill `Error Surface`, Text/Icon `Error` — *"Suspended"*
  - `Inactive (Left)`: Fill `Disabled Surface`, Text/Icon `Disabled Text` — *"Inactive"*
  - `Reminded Today`: Fill `Secondary Surface`, Text/Icon `Secondary` — *"Reminded Today"*
- **States:** Non-interactive informational pills (`Default`); when placed inside clickable filters (`Filter Chips`), they adopt `48dp` touch wrapper, `Pressed` ripple, `Focus` ring, and `Disabled` opacity.

### 5.9 Toasts / Snackbars
**Dimensions:** Floating `16dp` above Bottom Navigation Bar (or `16dp` from bottom on non-tabbed screens), `16dp` horizontal margins, min height `48dp`, `radius-sm` (`8dp`), `elevation-3`, auto-dismiss `3.5 seconds`.
- **States / Variants:**
  - `Default (Info)`: Fill `Text Primary` (Light) / `Surface` + `Border` (Dark), Text `Text On Accent` (Light) / `Text Primary` (Dark).
  - `Success`: Fill `Success Surface`, `1dp` `Success` border, Text/Icon `Success` (e.g., *"Bill marked as Paid"*).
  - `Warning`: Fill `Warning Surface`, `1dp` `Warning` border, Text/Icon `Warning` (e.g., *"WhatsApp not installed on device"*).
  - `Error`: Fill `Error Surface`, `1dp` `Error` border, Text/Icon `Error` + optional `Retry` text button.
  - `Pressed / Focus`: Optional action button (`Undo` / `Retry`) supports `48dp` tap target, ripple, and focus ring.
  - `Loading / Disabled`: Not applicable (use persistent loading indicator or inline progress bar instead of transient toasts).

---

## 6. Page Layouts & Component Hierarchy (All PRD Screens)

Every screen below maps directly to `PRD.md` and follows a `360dp` portrait mobile wireframe structure.

### A. Shared Screens

#### 1. Unified Role-Based Login Screen
```text
+-----------------------------------+
|            [App Logo]             |
|        Wi-Fi Billing Manager      |
|     Sign in to manage account     |
|                                   |
|  Phone / Admin ID                 |
|  [ +92 300 1234567              ] |
|                                   |
|  PIN / Password                   |
|  [ ••••••                  (Eye)] |
|                                   |
|  [           Sign In            ] |
|                                   |
|  Need help? Contact your ISP      |
+-----------------------------------+
```
- **Component Hierarchy:** Centered Brand Header → Phone/ID Text Input → PIN/Password Text Input (with visibility toggle) → Primary Full-Width `Sign In` Button (with Loading state) → Helper caption (`Text Secondary`). Automatically routes to **Admin Dashboard** or **Client Home** by user role.

#### 2. Digital Receipt Screen (Shared Admin & Client)
```text
+-----------------------------------+
| <-  Payment Receipt               |
+-----------------------------------+
|  +-----------------------------+  |
|  |   [✓] PAYMENT CONFIRMED     |  |  <- Success Surface header
|  |       PKR 2,500             |  |  <- Display KPI
|  |   Receipt #RCP-202611-0142  |  |
|  +-----------------------------+  |
|  | Customer    Ayesha Khan     |  |
|  | Phone       0300-1234567    |  |
|  | Package     Standard 20Mbps |  |
|  | Bill Month  November 2026   |  |
|  | Method      EasyPaisa       |  |
|  | Paid On     08 Nov, 2:14 PM |  |
|  +-----------------------------+  |
|                                   |
|  [   Share Receipt (WhatsApp)   ] |  <- Secondary (wa.me) CTA
|  [     Save Receipt Image       ] |  <- Outlined CTA
+-----------------------------------+
```
- **Component Hierarchy:** Top App Bar (Back) → Receipt `Card` (`Success Surface` confirmation banner + `Display KPI` amount + key-value ledger rows in `tabular-nums`) → Sticky Bottom Action Bar (`Secondary` `Share via WhatsApp` + `Outlined` `Save`).

---

### B. Admin Screens

#### 3. Admin Dashboard Screen
```text
+-----------------------------------+
|  ISP Billing Hub      [Theme] [⚙] |
+-----------------------------------+
|  Billing Cycle: November 2026  v  |  <- Month Dropdown
|                                   |
|  +-------------+ +-------------+  |
|  | Active      | | Suspended   |  |  <- 2-col KPI Grid
|  | 542         | | 18          |  |
|  +-------------+ +-------------+  |
|  +-------------+ +-------------+  |
|  | Collected   | | Pending     |  |
|  | PKR 980,000 | | PKR 245,000 |  |
|  +-------------+ +-------------+  |
|                                   |
|  Action Queues                    |
|  +-----------------------------+  |
|  | [!] Pending Verifications 7 >| |  <- Primary Surface alert card
|  +-----------------------------+  |
|  +-----------------------------+  |
|  | [!] Due for Disconnection 18>| |  <- Error Surface alert card
|  +-----------------------------+  |
|  +-----------------------------+  |
|  | [WA] Today's Reminders   42 >| |  <- Secondary Surface card
|  +-----------------------------+  |
|                                   |
|  [   Generate Missing Bills     ] |  <- Tonal fallback button
+-----------------------------------+
| [Dash] [Cust] [Bills] [Rem] [Pkg] |  <- Bottom Nav (5 tabs)
+-----------------------------------+
```
- **Component Hierarchy:** Top App Bar (Title + Theme Quick-Switch/Logout menu) → Month Selector Dropdown → 2×2 KPI Summary Grid (`Active`, `Suspended`, `Total Billed/Collected`, `Pending/Overdue`) → Tappable Action Queue Cards (**Pending Verifications**, **Due for Disconnection**, **Reminder Queue**) → Fallback `Generate Missing Bills` Tonal Button → Persistent Bottom Navigation Bar.

#### 4. Customer Directory Screen
```text
+-----------------------------------+
|  Customers (560)                  |
+-----------------------------------+
|  ( Q Search name, phone, area... )|  <- Search Bar
|  [All] [Active] [Suspended] [Ina] |  <- Scrollable Filter Chips
|                                   |
|  +-----------------------------+  |
|  | Ayesha Khan        [Active] |  |  <- Customer List Card
|  | 0300-1234567 • Block B      |  |
|  | Standard 20 Mbps • PKR 2,500|  |
|  +-----------------------------+  |
|  +-----------------------------+  |
|  | Usman Tariq     [Suspended] |  |
|  | 0321-7654321 • Main Bazaar  |  |
|  | Basic 10 Mbps • PKR 1,800   |  |
|  +-----------------------------+  |
|                         ( + )     |  <- FAB: Add Customer
+-----------------------------------+
| [Dash] [Cust] [Bills] [Rem] [Pkg] |
+-----------------------------------+
```
- **Component Hierarchy:** Top App Bar with total count → Search Bar (`48dp` pill) → Horizontal Filter Chip Strip (`All`, `Active`, `Suspended`, `Inactive`, plus Package filter) → Virtualized Customer List Cards → Floating Action Button (`+ Add Customer`) → Bottom Navigation Bar.

#### 5. Add / Edit Customer Screen
```text
+-----------------------------------+
| <-  Add Customer                  |
+-----------------------------------+
|  Full Name *                      |
|  [ Ali Raza                     ] |
|  WhatsApp Phone Number *          |
|  [ 03001234567                  ] |
|  Address / Area *                 |
|  [ House 12, Street 4, Block B  ] |
|  Internet Package *               |
|  [ Standard 20 Mbps (PKR 2,500) v]|  <- Bottom-Sheet Dropdown
|  Connection Status                |
|  [ Active                       v]|
|  Client App PIN                   |
|  [ 4829              [Generate] ] |
|                                   |
|  [         Save Customer        ] |
+-----------------------------------+
```
- **Component Hierarchy:** Top App Bar (Back) → Scrollable Form Container (`Text Input` fields, Package & Status `Dropdowns`, PIN input with inline `Generate` button) → Sticky Bottom `Save Customer` Primary Button.

#### 6. Customer Detail Screen
```text
+-----------------------------------+
| <-  Customer Profile       [Edit] |
+-----------------------------------+
|  +-----------------------------+  |
|  | Usman Tariq     [Suspended] |  |
|  | 0321-7654321 • Main Bazaar  |  |
|  | Package: Basic 10 Mbps      |  |
|  +-----------------------------+  |
|  +-----------------------------+  |
|  | [✓] Bill Paid!              |  |  <- Shown when suspended
|  | Ready to Reactivate         |  |     user settles overdue bill
|  | [    Reactivate (Active)   ] |  |
|  +-----------------------------+  |
|                                   |
|  Quick Actions                    |
|  [WA Message]  [Status Toggle]    |
|                                   |
|  Billing & Payment History        |
|  +-----------------------------+  |
|  | Nov 2026 • PKR 1,800 [Paid] |  |
|  | Oct 2026 • PKR 1,800 [Paid] |  |
|  +-----------------------------+  |
+-----------------------------------+
```
- **Component Hierarchy:** Top App Bar (Back + Edit) → Profile Summary Card → Conditional `Ready to Reactivate` Banner (`Success Surface`) → 2-Button Quick Action Row (`wa.me` + Connection Status Bottom-Sheet Trigger) → Customer Bill History List Cards (tappable to open Bill Detail / Receipt).

#### 7. Internet Packages Screen (+ Add/Edit Bottom Sheet)
```text
+-----------------------------------+
|  Internet Packages                |
+-----------------------------------+
|  [Active (4)]    [Archived (1)]   |  <- Segmented Tabs
|                                   |
|  +-----------------------------+  |
|  | Basic 10 Mbps    PKR 1,800  |  |
|  | 10 Mbps Unlimited • Monthly |  |
|  | 210 subscribers    [Edit]   |  |
|  +-----------------------------+  |
|  +-----------------------------+  |
|  | Standard 20 Mbps PKR 2,500  |  |
|  | 20 Mbps Unlimited • Monthly |  |
|  | 295 subscribers    [Edit]   |  |
|  +-----------------------------+  |
|                         ( + )     |  <- FAB: Add Package
+-----------------------------------+
| [Dash] [Cust] [Bills] [Rem] [Pkg] |
+-----------------------------------+
```
- **Component Hierarchy:** Top App Bar → Segmented Tabs (`Active` / `Archived`) → Package List Cards (Name, Price, Speed Label, Subscriber Count, Edit/Archive trigger) → FAB (`+`) opening **Add/Edit Package Bottom Sheet** (Package Name, Speed Label, Monthly Price, Description, Save/Archive CTAs) → Bottom Nav.

#### 8. Monthly Bills & Payments Screen (+ Bill Detail / Mark Paid Bottom Sheet)
```text
+-----------------------------------+
|  Monthly Bills        [Nov 2026 v]|
+-----------------------------------+
|  ( Q Search customer...         ) |
|  [All] [Unpaid] [Pending] [Overd] |
|                                   |
|  +-----------------------------+  |
|  | Bilal Ahmed       [Unpaid]  |  |
|  | Standard 20 Mbps • Due 10th |  |
|  | PKR 2,500     [Mark Paid]   |  |
|  +-----------------------------+  |
|  +-----------------------------+  |
|  | Sana Mir     [Pending Verif]|  |
|  | Basic 10 Mbps • Proof Sent  |  |
|  | PKR 1,800     [Review]      |  |
|  +-----------------------------+  |
+-----------------------------------+
| [Dash] [Cust] [Bills] [Rem] [Pkg] |
+-----------------------------------+
```
- **Component Hierarchy:** Top App Bar + Month Dropdown → Search Bar → Status Filter Chips (`All`, `Unpaid`, `Pending Verification`, `Paid`, `Overdue`) → Bill List Cards with contextual CTA (`Mark Paid`, `Review`, or `Receipt`).
- **Bill Detail / Mark Paid Bottom Sheet:** Shows Customer, Month, Amount (`Display KPI`), Status Badge → Payment Method Dropdown (`Cash`, `JazzCash`, `EasyPaisa`, `Bank Transfer`) → Optional Note Input → `Confirm Paid` Primary Button (locks bill and opens Receipt).

#### 9. Pending Screenshot Verifications Queue & Review Modal
```text
+-----------------------------------+
| <-  Pending Verifications (7)     |
+-----------------------------------+
|  +-----------------------------+  |
|  | Sana Mir  [Pending Verif]   |  |
|  | Nov 2026 • PKR 1,800        |  |
|  | EasyPaisa • Ref: 9948120    |  |
|  | [Tap to Inspect Proof >]    |  |
|  +-----------------------------+  |
+-----------------------------------+

--- Review Modal / Screen ---
+-----------------------------------+
| <-  Verify Payment Proof          |
+-----------------------------------+
|  Sana Mir • Nov 2026 • PKR 1,800  |
|  Method: EasyPaisa • Ref: 9948120 |
|  +-----------------------------+  |
|  |                             |  |
|  |   [Zoomable Payment         |  |
|  |    Screenshot Image]        |  |
|  |                             |  |
|  +-----------------------------+  |
|  [   Reject   ]  [   Approve   ]  |
+-----------------------------------+
```
- **Component Hierarchy:** Queue List of `Pending Verification` Cards → Tapping opens **Verify Payment Proof Screen**: Header Summary Card → Interactive Zoomable Screenshot Container (`radius-lg`) → Sticky Bottom Dual Action Bar (`Reject` Outlined `Error` button + `Approve` Primary/Success button). Tapping `Reject` opens a **Rejection Reason Bottom Sheet** (Reason text input + `Confirm Rejection`).

#### 10. WhatsApp Reminders Queue Screen (`wa.me`)
```text
+-----------------------------------+
|  WhatsApp Reminders               |
+-----------------------------------+
|  [Due Soon] [Due Today] [Overdue] |  <- 3 Stage Tabs
|                                   |
|  42 customers remaining today     |
|  +-----------------------------+  |
|  | Hamza Ali          [Unpaid] |  |
|  | PKR 2,500 • Due 10 Nov      |  |
|  | [  Send via WhatsApp (wa) ] |  |  <- Secondary CTA
|  +-----------------------------+  |
|  +-----------------------------+  |
|  | Zara Sheikh   [Reminded Today] |
|  | PKR 1,800 • Sent 10:15 AM   |  |
|  | [    Send Again (wa.me)   ] |  |  <- Outlined fallback
|  +-----------------------------+  |
+-----------------------------------+
| [Dash] [Cust] [Bills] [Rem] [Pkg] |
+-----------------------------------+
```
- **Component Hierarchy:** Top App Bar → 3-Stage Segmented Tab Bar (`Due Soon (7th)`, `Due Today (10th)`, `Overdue (11th+)`) → Remaining Count Banner → Reminder Bill Cards with `Reminded Today` badge (`Last Reminded At`) and one-tap `Secondary` `Send via WhatsApp` CTA → Bottom Nav.

#### 11. Due for Disconnection Task List Screen
```text
+-----------------------------------+
| <-  Due for Disconnection (18)    |
+-----------------------------------+
|  [Share List to Technician (wa)]  |  <- Secondary Tonal/Outlined
|                                   |
|  +-----------------------------+  |
|  | Kamran Khan       [Overdue] |  |
|  | 0312-9988776 • Street 7     |  |
|  | PKR 2,500 • Overdue 4 days  |  |
|  | [    Mark Disconnected    ] |  |  <- Destructive Outlined
|  +-----------------------------+  |
+-----------------------------------+
```
- **Component Hierarchy:** Top App Bar (Back) → Top Utility Button (`Share List via WhatsApp` to coordinate with technician Bilal) → Overdue Task Cards showing Address/Area, Overdue Days, Amount, and `Mark Disconnected` button (opens brief confirmation Bottom Sheet -> sets status to `Suspended (Overdue)`).

---

### C. Client Screens

#### 12. Client Home Screen (+ Payment Method Bottom Sheet)
```text
+-----------------------------------+
|  My Internet          [Active]    |
+-----------------------------------+
|  +-----------------------------+  |
|  | [!] Bill due in 3 days      |  |  <- Warning Surface Banner
|  | Pay by 10 Nov to avoid cut  |  |     (or Error if Overdue/Rej)
|  +-----------------------------+  |
|                                   |
|  +-----------------------------+  |
|  | Standard 20 Mbps            |  |  <- Package Card
|  | Unlimited Monthly Plan      |  |
|  +-----------------------------+  |
|                                   |
|  +-----------------------------+  |
|  | November 2026 Bill [Unpaid] |  |  <- Hero Bill Card
|  | PKR 2,500                   |  |
|  | Due Date: 10 Nov 2026       |  |
|  | [         Pay Now         ] |  |  <- Primary CTA (locks if Paid
|  +-----------------------------+  |     or Pending Verification)
+-----------------------------------+
|   [Home]    [History]   [Account] |  <- Bottom Nav (3 tabs)
+-----------------------------------+
```
- **Component Hierarchy:** Top App Bar + Connection Status Badge → Conditional Reminder/Rejection Alert Banner → Package Info Card → Hero Current Bill Card (`Display KPI` amount, due date, Status Badge, sticky `Pay Now` button — replaced by `View Receipt` when `Paid`, or locked `Pending Admin Review` banner when `Pending Verification`) → 3-Tab Bottom Navigation.
- **Payment Method Selection Bottom Sheet (on `Pay Now`):** Two large selectable option cards:
  1. **Pay Online (Simulated Checkout)** — *"Instant confirmation using saved JazzCash, EasyPaisa, Bank, or Card"*
  2. **Upload Payment Proof** — *"Transfer manually and upload screenshot for Admin approval"*

#### 13. Client Simulated Checkout Screen
```text
+-----------------------------------+
| <-  Online Checkout               |
+-----------------------------------+
|  [SIMULATED CHECKOUT MODE]        |  <- Warning Surface pill
|                                   |
|  Paying: Nov 2026 • PKR 2,500     |
|                                   |
|  Select Saved Payment Method      |
|  +-----------------------------+  |
|  | (•) EasyPaisa •••• 4567     |  |
|  +-----------------------------+  |
|  +-----------------------------+  |
|  | ( ) JazzCash  •••• 8910     |  |
|  +-----------------------------+  |
|  [ + Add / Save New Method ]      |  <- Opens Bank/Card/Wallet add
|                                   |
|  [    Confirm Payment PKR 2,500 ] |  <- Primary CTA -> Digital Receipt
+-----------------------------------+
```
- **Component Hierarchy:** Top App Bar (Back) → Explicit `Simulated Checkout` Indicator Badge → Bill Summary Row → Radio List of Saved Payment Methods (`JazzCash`, `EasyPaisa`, `Bank`, `Card`) + `+ Add New Method` trigger → Sticky `Confirm Payment` Primary Button (Loading spinner → locks bill `Paid` → navigates to Digital Receipt Screen).

#### 14. Client Upload Payment Proof Screen
```text
+-----------------------------------+
| <-  Upload Payment Proof          |
+-----------------------------------+
|  Bill: Nov 2026 • PKR 2,500       |
|                                   |
|  Transfer Method Used *           |
|  [ EasyPaisa                   v] |
|  Transaction Reference (Optional) |
|  [ e.g. TID 9948120             ] |
|  Payment Screenshot *             |
|  +-----------------------------+  |
|  |   [Upload Icon]             |  |
|  |   Tap to attach screenshot  |  |
|  |   from gallery              |  |
|  +-----------------------------+  |
|                                   |
|  [         Submit Proof         ] |
+-----------------------------------+
```
- **Component Hierarchy:** Top App Bar (Back) → Bill Summary Banner → Payment Method Dropdown → Optional Transaction Reference Input → Dashed `Input Border` Gallery Image Picker / Preview Card (with Replace/Remove action) → Sticky `Submit Proof` Primary Button (locks bill as `Pending Verification`).

#### 15. Client Payment & Receipt History Screen
```text
+-----------------------------------+
|  Payment History                  |
+-----------------------------------+
|  +-----------------------------+  |
|  | Nov 2026 • PKR 2,500 [Paid] |  |
|  | EasyPaisa • 08 Nov   [View >]| |
|  +-----------------------------+  |
|  +-----------------------------+  |
|  | Oct 2026 • PKR 2,500 [Paid] |  |
|  | Cash • 09 Oct        [View >]| |
|  +-----------------------------+  |
+-----------------------------------+
|   [Home]    [History]   [Account] |
+-----------------------------------+
```
- **Component Hierarchy:** Top App Bar → Chronological List of Monthly Bill & Receipt Cards (Status badge, method, date; tapping any `Paid` card opens **Digital Receipt Screen**) → 3-Tab Bottom Navigation.

#### 16. Client Account & Package Details Screen
```text
+-----------------------------------+
|  My Account                       |
+-----------------------------------+
|  +-----------------------------+  |
|  | Ayesha Khan                 |  |
|  | 0300-1234567 • Block B      |  |
|  +-----------------------------+  |
|  Package: Standard 20 Mbps        |
|  Saved Methods (2)              > |
|  App Theme: System Default      > |  <- System / Light / Dark sheet
|                                   |
|  [          Sign Out            ] |  <- Outlined Error CTA
+-----------------------------------+
|   [Home]    [History]   [Account] |
+-----------------------------------+
```
- **Component Hierarchy:** Top App Bar → Profile Card → Settings List (`Assigned Package Summary`, `Saved Payment Methods`, `App Theme` Bottom-Sheet Selector) → `Sign Out` Outlined Button → 3-Tab Bottom Navigation.

---

## 7. Mobile Accessibility Rules (Android WCAG AA Compliance)

1. **Contrast Ratios (WCAG 2.1 AA):**
   - All normal text (`< 18sp`) maintains **≥ 4.5:1** contrast against its background (`Text Primary` and `Text Secondary` against `Background`, `Surface`, `Card`, and all semantic `*Surface` tokens).
   - Large KPI headings (`≥ 22sp` bold) and active UI borders (`Input Border` `#64748B`, focus outlines, icons) maintain **≥ 3:1** contrast.
   - Status is never communicated by color alone: every status badge pairs a semantic hue with explicit text and a leading icon (`Paid ✓`, `Unpaid 🕒`, `Pending Verification ⏳`, `Overdue !`).

2. **Minimum Touch Targets (`48dp × 48dp`):**
   - Every button, dropdown trigger, filter chip, bottom nav tab, list card action, and icon button must have a minimum clickable hit area of **`48dp × 48dp`**, with at least **`8dp`** spacing between adjacent interactive targets to prevent accidental mis-taps (especially between `Approve` and `Reject`, or `Mark Paid` and `Send via WhatsApp`).

3. **Focus Rings & Navigation Order:**
   - All interactive controls must render a visible **`2dp` `Primary` focus ring** (`2dp` offset) for Android TalkBack, Switch Access, and hardware keyboard navigation.
   - Focus order flows strictly top-to-bottom, left-to-right, and traps cleanly inside open Bottom Sheets/Modals until dismissed.

4. **Android Screen Reader (TalkBack) Labels & Announcements:**
   - Every icon-only control (e.g., `+` FAB, password eye toggle, back arrow, zoomable screenshot viewer) must define explicit `contentDescription` strings (e.g., *"Add new customer"*, *"Show PIN"*, *"Send November bill reminder to Ayesha Khan on WhatsApp"*).
   - List cards group customer name, amount, and status into a single coherent TalkBack announcement before exposing child action buttons.
   - Dynamic state transitions (bill marked `Paid`, screenshot `Pending Verification`, toast notifications) use polite/assertive accessibility live-region announcements so visually impaired users receive immediate confirmation.

5. **Dynamic Font Scaling:**
   - All typography uses `sp` units and flexible wrapping containers (no fixed-height text clipping), supporting Android system font scaling up to **200%** without truncating currency amounts or overlapping badges.