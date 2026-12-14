# Deal One — WhatsApp Management UI Specification

## 1. Admin Dashboard (`/whatsapp`)

Integrated into the existing `AppShell` sidebar under **Communications & Notifications** with permission guard `whatsapp.read`. Uses existing Tailwind tokens, `Card`, `Button`, `Input`, `Select`, `Textarea`, `StatusBadge`, `DataTable`, `Modal`, `LoadingState`, and `useI18n` (Arabic RTL + English LTR).

### Navigation & Tabs

Single cohesive workspace page (`WhatsAppManagementPage`) with 5 top-level tabs:

1. **Overview (`overview`)**
   - **Connection Banner:** Live status badge (`CONNECTED`, `PAIRING`, `RECONNECTING`, `DISCONNECTED`, `FAILED`), connected phone number, display name, provider badge (`Baileys QR` / `Meta Cloud API`), and quick CTA to Connect Device tab.
   - **KPI Grid:** Messages Sent, Delivered, Failed, Delivery Rate %, OTP Sent (24h/Total), OTP Verified / Failed.
   - **Recent Activity Table:** Latest outbound messages (`recipientPhone`, `messageType`, `status`, `providerType`, `queuedAt`, `sentAt`, `errorMessage`) with OTP content strictly masked.

2. **Connect Device (`connection`)**
   - **Operational Risk Warning:** Explicit callout explaining unofficial WhatsApp Web QR pairing risks (session drops, account bans) and recommending Meta Cloud API for SLA-critical OTPs.
   - **QR Pairing Card:**
     - "Generate / Refresh QR" button (`whatsapp.connect`).
     - High-contrast QR image rendered from backend data URL.
     - Live countdown indicator until `qrExpiresAt` with explicit **Expired** state and one-click refresh.
     - Polling every 3 seconds while `PAIRING` or `RECONNECTING`.
   - **Connected Account Card:** Connected phone number, account display name, last connected timestamp, **Reconnect** button, and **Disconnect** button (with confirmation modal).
   - **Security Guarantee:** Zero session credentials, keys, or raw auth tokens ever rendered or fetched.

3. **OTP Settings (`otp-settings`)**
   - Form guarded by `whatsapp.settings.manage`:
     - Enable / Disable WhatsApp OTP toggle.
     - OTP Expiration (seconds, safe bounds `60–600`, default `300`).
     - Resend Cooldown (seconds, safe bounds `30–300`, default `60`).
     - Max Verification Attempts (`3–10`, default `5`).
     - Rate Limits per 15 min: by Phone (`1–20`), by IP (`1–100`), by Account (`1–20`).
     - Delivery Configuration: Provider selector (`BAILEYS_QR` / `META_CLOUD`), SMS Fallback toggle.
   - Inline validation errors + success toast + audit-logged save.

4. **Messages (`messages`)**
   - **Composer Panel (`whatsapp.messages.send`):**
     - Searchable customer selector (fetches `/admin/whatsapp/customers`) or direct Egyptian phone input.
     - Optional template selector (auto-fills body & variable fields).
     - Message textarea with live character count.
     - Send button -> queues job and refreshes delivery log.
   - **Delivery Status Table:** Filterable by status (`QUEUED`, `PROCESSING`, `SENT`, `DELIVERED`, `FAILED`) and type (`OTP`, `DIRECT`, `CAMPAIGN`) with manual refresh.

5. **Campaigns (`campaigns`)**
   - **Campaign Builder (`whatsapp.campaigns.manage`):**
     - Campaign name, audience filter (`all`, `verified_phone`, `sellers`, `buyers`), template selector (or custom template creation modal), and template variable values.
     - **Preview Step:** Calls `/admin/whatsapp/campaigns/preview` to display exact eligible recipient count, sample recipients, and rendered message body.
     - **Confirm & Send:** Confirmation modal before enqueuing recipients.
   - **Campaigns Tracker Table:** Shows campaign status, progress bar (`sent + failed / total`), delivered count, failed count, and timestamps.

### States Covered
- **Loading:** Skeleton / `LoadingState` on initial fetch and button spinners during mutations.
- **Disconnected:** Clear amber/red warning banner in Overview, Messages, and Campaigns when WhatsApp session is not connected.
- **Error:** Dismissible inline alert banner showing `ApiClientError.message` + retry button.
- **Permission Denied:** Action buttons hidden/disabled via `PermissionGate`.

---

## 2. Flutter Mobile App (`deal one app/lib/features/auth/`)

Preserves the existing Deal One Figma-aligned auth flow without duplicating controllers or routes:

1. **Phone Input (`LoginPage` / `SignUpPage`):**
   - Egyptian mobile validation (`EgyptianPhoneValidator`), country prefix (`+20`), loading button state, and `WhatsAppDeliveryFailureSheet` when WhatsApp delivery is unavailable.
2. **OTP Verification (`OtpVerificationPage` + `OtpVerificationController`):**
   - 6-digit PIN boxes (`OtpPinBoxes`), auto-paste & Arabic/English digit normalization.
   - Delivery channel indicator badge (WhatsApp vs SMS) driven by `PendingAuthContext.deliveryChannel`.
   - Live expiry countdown timer synced with backend `otpExpirySeconds` (default 300s / 5 min) and resend cooldown timer synced with `cooldownSeconds` (default 60s).
   - Remaining attempts pill (`OtpAttemptsPill`), invalid code state, expired code alert card (`OtpExpiredAlertCard`), locked state, and delivery failure recovery sheet.
   - **Zero local persistence of OTP values** (memory-only in `AutoDisposeFamilyNotifier`, cleared on verify/dispose).
   - **Navigation:** On verification success, navigates to `VerificationSuccessPage` -> target route (`redirectTo` or home) using existing `GoRouter` conventions.
