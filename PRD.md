# Product Requirements Document (PRD): Wi-Fi Billing & Payment Management App

**Document Status:** Draft v1.0 (MVP Scope Locked)  
**Target Platform:** Android (MVP)  
**Target Scale:** Local Wi-Fi / Neighborhood ISP managing 500–600 subscribers  

---

## 1. Problem Statement & Target Users

### Problem Statement
Local neighborhood Wi-Fi and cable-internet providers managing 500–600 subscribers typically rely on paper registers, spreadsheets, and ad-hoc WhatsApp chats to track packages, generate monthly bills, follow up on overdue accounts, and verify cash or mobile-wallet transfers. At 500+ subscribers, this manual workflow causes:
- **High administrative overhead:** Hours spent every month calculating bills, sending individual reminders, and reconciling cash/bank screenshots.
- **Revenue leakage & missed payments:** Overdue subscribers continue using internet for days or weeks because staff lack an organized follow-up and disconnection list.
- **Billing errors & disputes:** Duplicate payment requests, lost cash receipts, and confusion over whether a customer paid via cash, JazzCash, EasyPaisa, or bank transfer.
- **Poor customer visibility:** Subscribers have no single place to view their current package, due date, payment history, or verified receipts.

We need a lightweight, zero-API-cost Android application (with role-based Admin and Client logins) that automates monthly bill generation, streamlines WhatsApp reminders via `wa.me` deep links, centralizes payment verification and receipts, and tracks overdue disconnections.

### Target Users (Personas)

#### Persona 1: Tariq — ISP Owner & Operations Admin (Primary User)
- **Context:** Runs a local Wi-Fi business serving ~550 households and small shops. Handles billing, customer onboarding, and payment reconciliation from his Android phone.
- **Pain Points:** Spends the 1st–15th of every month copying data across spreadsheets and WhatsApp; frequently loses track of who was already reminded today or which bank screenshot belongs to which customer.
- **Goals:** Generate all monthly bills accurately in one tap, send pre-filled WhatsApp reminders quickly without paying for expensive messaging APIs, see collected vs. pending revenue at a glance, and maintain a clean disconnection list.

#### Persona 2: Bilal — Field Recovery Collector & Line Technician (Operational Stakeholder)
- **Context:** Works for Tariq’s office; visits homes to collect cash payments, installs routers, and physically/manually disables overdue connections in MikroTik/router panels.
- **Pain Points:** Gets inconsistent instructions via phone calls about which overdue customers should be disconnected or who already paid directly via bank transfer an hour ago.
- **Goals:** Rely on an accurate, up-to-date "Due for Disconnection" list shared by Tariq so he never cuts off a customer who just paid. *(Note: Bilal operates through Tariq’s coordination in MVP and receives his own dedicated staff login in V2.)*

#### Persona 3: Ayesha — Household / Work-From-Home Subscriber (Optional Client User)
- **Context:** Pays PKR 2,500/month for a 20 Mbps connection. Prefers paying via EasyPaisa, JazzCash, or bank transfer rather than waiting for a cash collector.
- **Pain Points:** Forgets the 10th due date until her internet is cut off; hates sending WhatsApp screenshots and waiting days to know if her payment was recorded.
- **Goals:** Optionally log into the app to check her current bill and due date, pay or submit payment proof in under a minute, and keep an organized history of digital receipts.

---

## 2. Goals & Non-Goals

### Goals (MVP)
1. **Automate Monthly Billing:** Eliminate manual bill calculation by automatically generating fixed monthly bills on the 1st of every month (due on the 10th) for all active customers.
2. **Streamline Zero-Cost Reminders:** Enable the Admin to trigger pre-filled WhatsApp reminders (`wa.me`) for 3-day-prior notices (7th), due-date notices (10th), and daily overdue follow-ups with tracking of who was reminded today.
3. **Prevent Duplicate & Unverified Payments:** Provide clear payment states (`Unpaid`, `Pending Verification`, `Paid`, `Overdue`) with immediate locking on paid/pending bills and instant digital receipt generation.
4. **Centralize Overdue Management:** Surface a dedicated "Due for Disconnection" list so the office can manage manual shutoffs and post-payment reactivations accurately.
5. **Ship Fast & Lean:** Deliver a single Android app supporting both Admin and Client roles with zero recurring third-party gateway or messaging API fees.

### Non-Goals (Strictly Out of Scope for MVP)
- **No Prorated or Anniversary Billing:** All customers share a fixed 1st-to-10th monthly cycle; mid-month joiners are billed full package price or handled outside automated proration in MVP.
- **No Official WhatsApp Business API:** No background bulk automated WhatsApp blasts or Meta business verification in MVP.
- **No Live Payment Gateway Integrations:** No live JazzCash/EasyPaisa/Card merchant APIs or automated bank webhooks in MVP (Client checkout uses a simulated/mock payment flow or manual screenshot upload for Admin approval).
- **No Automated Router/MikroTik Integration:** Disconnecting or reconnecting a subscriber in-app updates status tracking only; actual network cut-off remains manual.
- **No Multi-Staff RBAC or iOS App:** Only one Admin account plus Client accounts on Android in MVP.

---

## 3. Core Features (MVP vs. V2 vs. Later)

### MVP (Must-Have — Shippable Lean Release)
1. **Role-Based Authentication (Single App, Android)**
   - Unified login screen routing to either the **Admin Dashboard** or **Client Portal** based on account role.
   - Single Admin credential set; Client credentials created/managed by Admin (phone number / Customer ID + PIN/password).
2. **Admin Centralized Dashboard**
   - At-a-glance KPI cards for the current billing month: Total Active Customers, Suspended Customers, Total Billed Amount, Total Collected, Total Pending/Overdue, and Pending Screenshot Verifications count.
   - Quick shortcuts to Unpaid Bills, Reminder Queue, Verification Queue, and Due for Disconnection list.
3. **Customer & Connection Status Management**
   - Add, edit, search, and filter 500–600 customers (by Name, Phone Number, Area/Street, Package, Connection Status).
   - Connection statuses: `Active`, `Suspended (Overdue)`, `Inactive (Left)`.
4. **Internet Package Management**
   - Create, edit, and archive packages (Package Name, Speed Label, Monthly Price, Description).
   - Assign or change a customer’s package (takes effect on the next billing cycle).
5. **Automated Fixed Monthly Bill Generation**
   - Automatically generates one bill per `Active` customer on the **1st of every month** with a **Due Date of the 10th** (with a manual "Generate Missing Bills" fallback button for safety).
   - Idempotency safeguard: prevents generating duplicate bills for the same customer and billing month.
   - Auto-transitions unpaid bills to `Overdue` after the 10th.
6. **WhatsApp Reminders via `wa.me` Deep Links**
   - Daily Reminder Queue segmented by stage:
     - **3-Day Prior Reminder (7th of month)**
     - **Due Today Reminder (10th of month)**
     - **Daily Overdue Follow-up (11th onward until Paid)**
   - One-tap "Send via WhatsApp" opens `wa.me/<phone>?text=<url-encoded-message>` populated with Customer Name, Billing Month, Package, Amount Due, and Due Date.
   - Records a `Last Reminded At` timestamp on tap so Admin avoids messaging the same customer twice in one day.
7. **Payment Recording, Verification & Digital Receipts**
   - **Admin Manual Entry:** Mark any unpaid/overdue bill as `Paid` (selecting method: Cash, JazzCash, EasyPaisa, Bank Transfer) with optional note.
   - **Client Simulated Checkout:** Client selects/saves a preferred method (JazzCash, EasyPaisa, Bank, or Card) and completes a simulated checkout flow that immediately sets the bill to `Paid` and locks it against duplicate payments.
   - **Client Payment Screenshot Upload:** Client uploads transfer proof screenshot -> bill enters `Pending Verification` (locked against duplicate submission) -> Admin reviews screenshot and clicks **Approve** (marks `Paid`, generates receipt) or **Reject** (reverts to `Unpaid`/`Overdue` with rejection reason).
   - **Digital Receipts:** Auto-generated receipt view (Receipt ID, Customer, Package, Month, Amount, Payment Method, Date/Time) shareable via WhatsApp or saved by Client.
8. **Overdue & "Due for Disconnection" Task List**
   - Dedicated queue of customers with `Overdue` bills past the 10th.
   - Admin marks a customer as `Suspended (Overdue)` once staff manually disables their connection on the router; paying the overdue bill prompts/allows quick reactivation back to `Active`.
9. **Client Portal (Optional Customer View)**
   - Displays current package & speed, active connection status, current month bill & due date, in-app reminder banner when due/overdue, payment action buttons (Simulated Checkout or Screenshot Upload), and full payment & receipt history.

### V2 (Should-Have)
- **Official WhatsApp Business API Integration:** Automated scheduled background sending of bill notices, daily overdue reminders, and PDF receipts without manual tapping.
- **Live Payment Gateway Integrations:** Real-time checkout and webhook reconciliation via JazzCash, EasyPaisa, Raast, and Card gateways.
- **Multi-Staff Roles & Permissions (RBAC):** Dedicated **Field Collector** login (log cash collections on the road, synced to Admin) and **Technician** login (view/complete disconnection tasks).
- **Push Notifications (FCM):** Native Android alerts to Clients for new bill generation, 3-day due reminders, payment approval/rejection, and disconnection warnings.
- **Bulk CSV/Excel Onboarding & Export:** Import 500–600 existing subscribers in minutes; export monthly collection ledgers.
- **iOS Client & Admin Support:** Cross-platform availability.

### Later (Nice-to-Have)
- **Automated MikroTik / RouterOS / RADIUS Integration:** Automatically disable PPPoE/Hotspot access on overdue threshold and auto-restore immediately upon payment.
- **Prorated & Rolling Anniversary Billing:** Custom billing dates per customer and partial-month calculations.
- **Ticketing & Outage Alerts:** Clients report slow internet/outages in-app; Admin broadcasts area maintenance notices.
- **Multi-Branch / SaaS Mode:** Support multiple local ISPs or sub-franchises on one platform.

---

## 4. User Stories

### Primary User Stories
- **As an Admin**, I want to log in to my admin panel and manage customers, internet packages, monthly bills, payments, notifications, and connection statuses from a centralized dashboard, so that I can automate billing operations, reduce manual workload, and efficiently manage the entire Wi-Fi service.
- **As a Client**, I want to log in to my personal account to view my internet package, monthly bills, due dates, and payment history, receive bill reminders, and pay through supported payment methods, so that I can conveniently manage my internet subscription and stay updated on my payments.

### Supporting MVP User Stories & Acceptance Criteria

1. **Automated Monthly Bill Generation (Admin)**
   - *Story:* As an Admin, I want monthly bills to be automatically generated on the 1st of each month with a due date of the 10th for all active customers, so that I never have to calculate or create 500+ bills manually.
   - *Acceptance Criteria:*
     - Every `Active` customer receives exactly one bill per calendar month matching their assigned package price.
     - `Suspended` or `Inactive` customers do not receive new monthly bills automatically.
     - Re-running or retrying generation for the same month never creates duplicate bills.

2. **WhatsApp Reminder Queue via `wa.me` (Admin)**
   - *Story:* As an Admin, I want a filtered daily list of customers who need a 3-day-prior, due-date, or overdue reminder with a one-tap WhatsApp button, so that I can follow up quickly at zero API cost.
   - *Acceptance Criteria:*
     - Tapping "Remind on WhatsApp" opens WhatsApp (`wa.me`) pre-filled with the customer's name, month, amount, and due date.
     - The app records a "Reminded Today" indicator immediately upon tap so Admin knows who has already been contacted.
     - Customers whose bill is `Paid` or `Pending Verification` automatically drop out of the reminder queue.

3. **Manual Payment & Screenshot Approval (Admin)**
   - *Story:* As an Admin, I want to record cash payments directly and review customer-uploaded payment screenshots, so that all payment channels stay unified in one ledger.
   - *Acceptance Criteria:*
     - Marking a bill `Paid` records the payment method, timestamp, and generates a unique receipt ID.
     - Approving a screenshot changes status from `Pending Verification` to `Paid` and unlocks receipt viewing for the Client.
     - Rejecting a screenshot reverts the bill to `Unpaid`/`Overdue`, logs an optional reason visible to the Client, and unlocks re-submission.

4. **Overdue Disconnection Task List (Admin)**
   - *Story:* As an Admin, I want a dedicated list of overdue accounts due for disconnection and a toggle to mark them disconnected, so that staff only cut off verified defaulters.
   - *Acceptance Criteria:*
     - Any customer with an `Unpaid` bill past the 10th appears in the "Due for Disconnection" list.
     - Admin can change a customer's status to `Suspended (Overdue)` after manual shutoff.
     - Once overdue bills are paid, the Admin sees a clear prompt to restore the customer status to `Active`.

5. **Client Bill Viewing & Payment Submission (Client)**
   - *Story:* As a Client, I want to pay my monthly bill using a saved payment method (simulated checkout) or upload a transfer screenshot, so that my payment is recorded without visiting the office.
   - *Acceptance Criteria:*
     - Once a bill is paid via simulated checkout, it immediately locks as `Paid` and prevents any second payment attempt on that bill.
     - Once a screenshot is uploaded, the bill shows `Pending Verification` and disables duplicate payment actions until reviewed.
     - Client can view and share/save receipts for all `Paid` bills in Payment History.

---

## 5. Key User Flows (Step-by-Step)

### Flow 1: Initial Setup & Customer Onboarding (Admin)
1. Admin opens the Android app and logs in with Admin credentials.
2. Admin navigates to **Packages** and creates internet plans (e.g., *Basic 10 Mbps — PKR 1,800*, *Standard 20 Mbps — PKR 2,500*).
3. Admin navigates to **Customers → Add Customer** and enters Full Name, Phone Number (WhatsApp number), Address/Area, Assigned Package, Connection Status (`Active`), and Client App PIN/Password.
4. Customer appears in the searchable Customer Directory and is included in the next monthly billing run.

### Flow 2: Automated Monthly Billing & WhatsApp Reminder Cycle
1. **1st of the Month:** System automatically generates `Unpaid` bills (Due Date: 10th) for all `Active` customers. Admin sees updated totals on the Dashboard.
2. **7th of the Month (3 Days Prior):** Admin opens **Reminders → Due Soon**. App lists all `Unpaid` bills. Admin taps **Send WhatsApp** on a row → WhatsApp opens with pre-filled 3-day reminder text → Admin taps Send in WhatsApp and returns to the app (row is marked *Reminded Today*).
3. **10th of the Month (Due Date):** Admin repeats the process from **Reminders → Due Today** for remaining unpaid accounts.
4. **11th Onward (Daily Overdue Follow-up):** Unpaid bills auto-transition to `Overdue`. Admin uses **Reminders → Overdue** daily; as bills get paid, they automatically leave the queue.

### Flow 3: Payment Flows (Admin & Client)

#### Flow 3A: Admin Records Cash / Direct Payment
1. Customer hands cash to collector or sends bank transfer directly to office.
2. Admin searches the customer on the Dashboard/Bills tab and opens their `Unpaid`/`Overdue` bill.
3. Admin taps **Mark as Paid**, selects Payment Method (`Cash`, `JazzCash`, `EasyPaisa`, `Bank Transfer`), and confirms.
4. Bill status locks to `Paid`, Dashboard collection totals update immediately, and a Digital Receipt is generated (with a one-tap option to share receipt via `wa.me`).

#### Flow 3B: Client Simulated In-App Checkout
1. Client logs into the app with their Phone Number/ID and PIN.
2. On the Home screen, Client sees their `Unpaid` / `Overdue` bill banner and taps **Pay Now**.
3. Client chooses **Pay Online (Simulated Checkout)**, selects or adds a saved payment method (`JazzCash`, `EasyPaisa`, `Bank`, or `Card`), and taps **Confirm Payment**.
4. System processes the simulated payment, immediately marks and locks the bill as `Paid`, displays the Digital Receipt, and removes the bill from the Admin's reminder/overdue lists.

#### Flow 3C: Client Payment Screenshot Upload & Verification
1. Client taps **Pay Now → Upload Payment Proof** on their open bill.
2. Client selects transfer method, enters optional Transaction Reference, attaches a gallery screenshot, and taps **Submit Proof**.
3. Bill status immediately locks as `Pending Verification` (Client cannot pay again while pending).
4. Admin opens **Dashboard → Pending Verifications**, inspects the uploaded screenshot, and taps:
   - **Approve:** Bill locks as `Paid`, Digital Receipt is generated, and Client history updates.
   - **Reject:** Admin enters a brief reason (e.g., *"Unclear amount"*); bill unlocks back to `Unpaid`/`Overdue` so Client can retry.

### Flow 4: Overdue Disconnection & Reactivation
1. After the 10th (or Admin's grace threshold), Admin opens **Overdue → Due for Disconnection**.
2. Admin reviews the list of `Overdue` customers and shares/coordinates the shutoff list with field staff.
3. Once a customer's Wi-Fi is physically/manually disabled on the router, Admin taps **Mark Disconnected** → Customer status updates to `Suspended (Overdue)`.
4. When the customer later pays the overdue bill (via Admin or Client flow), the Admin sees a **Ready to Reactivate** indicator, has staff restore the router connection, and taps **Reactivate Customer** (`Active`).

---

## 6. Success Metrics (KPIs)

| Category | Metric | Target (First 90 Days Post-Launch) |
|---|---|---|
| **Operational Efficiency** | Time spent by Admin on monthly bill generation & tracking | **≥ 75% reduction** (from ~10+ hours/month to < 2 hours/month) |
| **Billing Accuracy** | Duplicate bill or duplicate payment incidents | **0%** (enforced by system locks & idempotency) |
| **Collections Performance** | % of monthly billed revenue collected by the 12th of the month | **≥ 85%** (vs. typical manual baseline of ~60–70%) |
| **Reminder Execution** | % of unpaid customers receiving 3-day-prior or overdue follow-up | **≥ 90%** of due accounts contacted via `wa.me` queue |
| **Overdue Leakage** | Average days an overdue account remains active past grace period | **≤ 2 days** after due date / shutoff trigger |
| **Client Adoption (Optional App)** | % of total subscribers using Client login or submitting proof in-app | **≥ 25–30%** active adoption within 3 months |

---

## 7. Risks, Assumptions & Open Questions

### Risks & Mitigations
1. **WhatsApp Rate-Limiting / Spam Risk on Personal Number**
   - *Risk:* Sending 200+ rapid `wa.me` messages from a personal WhatsApp number could trigger temporary WhatsApp spam warnings.
   - *Mitigation:* Encourage staggered sending (e.g., batches of 30–50), use personalized templates (with customer name & month), and prioritize Official WhatsApp Business API in V2.
2. **Confusion Around Simulated Checkout in MVP**
   - *Risk:* If real customers see a simulated checkout button in production without clear labeling, they might think real money was debited when it was not.
   - *Mitigation:* Clearly label the simulated mode in test/demo builds (or provide a config flag for live operations to hide simulated checkout and keep Screenshot Upload + Cash active until V2 gateways launch).
3. **Fake or Duplicate Payment Screenshots**
   - *Risk:* A client uploads an old or edited transfer screenshot.
   - *Mitigation:* Mandatory Admin visual verification before marking `Paid`, plus optional Transaction ID entry and rejection reason tracking.
4. **Device Loss / Local Data Loss**
   - *Risk:* Single Admin phone breaks or is lost, jeopardizing 500–600 customer records.
   - *Mitigation:* Store all customer, bill, and receipt data in a cloud-backed backend database (not local-only device storage) so Admin can log in seamlessly on a replacement Android phone.
5. **Client Forgetfulness / Low App Install Rate**
   - *Risk:* Older or non-tech-savvy subscribers refuse to install an Android app.
   - *Mitigation:* Designed as *optional* for Clients—Admin can manage 100% of subscribers via Admin tools + `wa.me` receipts even if a subscriber never installs the app.

### Key Assumptions
- All 500–600 subscribers operate on a unified calendar-month billing cycle (generated 1st, due 10th) with no proration required in MVP.
- The Admin uses an Android smartphone with an active WhatsApp account and stable mobile data/Wi-Fi.
- Customers have valid mobile phone numbers suitable as unique identifiers and WhatsApp targets.
- Manual router/MikroTik disconnection by staff remains acceptable until V2/Later automation.

### Open Questions for Engineering & Design Kickoff
1. **Simulated Checkout Toggle:** Should the simulated checkout flow have an Admin-panel toggle (e.g., *"Demo/Test Mode ON/OFF"*) so the ISP can safely demo the full online payment experience without accidentally letting live subscribers bypass real payments?
2. **Grace Period Configuration:** Should customers appear in "Due for Disconnection" immediately on the 11th, or after a configurable grace period (e.g., 13th/15th of the month)?
3. **Partial Payments:** In MVP, must bills only be settled in full, or do local ISPs ever accept partial cash payments/advance multi-month payments?
4. **Client Onboarding Flow:** Will Clients self-register using a phone number matched against Admin records, or will the Admin generate/share their login PIN via WhatsApp when adding the customer?
5. **Receipt Format:** Is an in-app receipt card + shareable image/text summary via WhatsApp sufficient for MVP, or is downloadable PDF generation required on day one?