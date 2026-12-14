# Deal One — WhatsApp Management System Architecture

> **Status:** Implementation Spec (v1.0)
> **Scope:** `backend/` (NestJS 10 + Fastify + Prisma 5 + PostgreSQL + Redis + BullMQ), `admin-web/` (React 18 + Vite + TS + Tailwind + React Query), `deal one app/` (Flutter + Riverpod + GoRouter + Dio)

---

## 1. Repository Discovery Summary

Verified existing components reused (not duplicated):

| Layer | Existing Component | Path | Reuse Strategy |
| --- | --- | --- | --- |
| Backend Auth | `AuthController`, `AuthService`, `OtpService` | `backend/src/modules/auth/` | Preserve `/api/v1/auth/otp/send`, `/resend`, `/verify`; integrate `WhatsAppOtpService` into `OtpService` dispatch + settings. |
| Backend Policy | `AuthPolicyService`, `AuthPolicyConfig` | `backend/src/modules/auth-policy/` | Preserve `phoneOtpLoginEnabled` enforcement. |
| Backend Queue | Dual Redis (`RedisService`) + `BullMQ` (`WorkerService`) | `backend/src/core/redis/`, `backend/src/workers/` | Dedicated `whatsapp-messages` BullMQ queue using `RedisService.getQueueConnectionOptions()` with safe in-process fallback when Redis queue is offline. |
| Backend RBAC | `AdminJwtAuthGuard`, `PermissionsGuard`, `ADMIN_PERMISSION_CATALOG` | `backend/src/modules/admin-auth/` | Add `whatsapp.*` permissions; auto-granted to `super_admin`. |
| Backend Audit | `SecurityAuditService` -> `AuditLog` | `backend/src/core/security/security-audit.service.ts` | Log all admin connection, settings, send, and campaign actions without secrets or OTP values. |
| Prisma Schema | `Otp`, `NotificationTemplate`, `User` | `backend/prisma/schema.prisma` | Reuse `Otp` table for hashed 6-digit challenges; add additive WhatsApp tables only (no destructive migrations). |
| Admin Web | `AppShell`, `apiClient`, `PermissionGate`, `ui.tsx`, `DataTable` | `admin-web/src/` | Add `/whatsapp` route and `features/whatsapp/` tabbed management console. |
| Flutter Mobile | `LoginPage`, `OtpVerificationPage`, `OtpVerificationController`, `WhatsAppDeliveryFailureSheet` | `deal one app/lib/features/auth/` | Preserve existing Riverpod + GoRouter + Dio auth flow; sync `otpExpirySeconds`, `deliveryChannel`, `whatsappAvailable`, and `devOtp` strictly from backend response. |

---

## 2. Backend Module Boundaries (`backend/src/modules/whatsapp/`)

```text
backend/src/modules/whatsapp/
├── whatsapp.module.ts
├── whatsapp.constants.ts
├── interfaces/
│   └── whatsapp-provider.interface.ts       # Replaceable provider contract
├── providers/
│   ├── baileys-whatsapp.provider.ts         # QR-based multi-device WhatsApp Web provider
│   └── meta-cloud-whatsapp.provider.ts      # Official Meta WhatsApp Cloud API provider
├── services/
│   ├── whatsapp-session.service.ts          # AES-256-GCM encrypted session state & QR lifecycle
│   ├── whatsapp-connection.service.ts       # Connect/QR/status/disconnect/reconnect orchestration
│   ├── whatsapp-template.service.ts         # Template CRUD + safe variable interpolation
│   ├── whatsapp-message.service.ts          # Single messages, campaigns, idempotency, delivery logs
│   └── whatsapp-otp.service.ts              # OTP settings, rate-limit policy, queued OTP dispatch
├── processors/
│   └── whatsapp-queue.processor.ts          # BullMQ worker with dedupe, retries, backoff
├── controllers/
│   ├── whatsapp-admin.controller.ts         # Admin RBAC endpoints (/api/v1/admin/whatsapp/*)
│   └── whatsapp-webhook.controller.ts       # Meta Cloud API webhook verification & status updates
└── dto/
    └── whatsapp.dto.ts                      # class-validator DTOs
```

### Provider Abstraction & Safety

- **`WhatsAppProvider` interface** abstracts: `providerType` (`BAILEYS_QR` | `META_CLOUD`), `requestPairingQr()`, `getStatus()`, `disconnect()`, `reconnect()`, `sendTextMessage()`, `sendTemplateMessage()`.
- Switching from QR pairing (`BAILEYS_QR`) to official Meta Cloud API (`META_CLOUD`) requires only changing the active provider setting / env config without changing controllers, queue jobs, Admin UI, or Flutter.

> **Operational & Account-Ban Risk Notice (Unofficial WhatsApp Web / QR Pairing):**
> - QR-based pairing uses the unofficial WhatsApp Web multi-device protocol (`@whiskeysockets/baileys`), which is **not endorsed by Meta**.
> - Accounts sending high-volume OTPs or unsolicited bulk campaigns risk **temporary rate limits, forced session logouts, or permanent phone number bans**.
> - **QR pairing does not guarantee reliable OTP delivery** (sessions may drop if the linked phone loses connectivity, logs out linked devices, or triggers WhatsApp anti-spam heuristics).
> - Production deployments requiring SLA-backed OTP delivery MUST migrate to the official **Meta WhatsApp Business Cloud API** (`META_CLOUD`) and/or enable SMS fallback.

---

## 3. Database Entities & Relationships (Additive Only)

All new models follow existing `UUID` primary keys, `snake_case` `@map`, `Timestamptz`, and composite B-tree indexes:

1. **`WhatsAppConnection`** (`whatsapp_connections`)
   - Singleton (`id = "default"`) or named connection record.
   - Fields: `providerType`, `status` (`DISCONNECTED` | `PAIRING` | `CONNECTED` | `RECONNECTING` | `FAILED`), `connectedPhone`, `displayName`, `deviceJid`, `lastConnectedAt`, `lastDisconnectedAt`, `lastError`, `qrExpiresAt`, `otpEnabled`, `otpExpirySeconds` (60–600, default 300), `otpResendCooldownSeconds` (30–300, default 60), `otpMaxAttempts` (3–10, default 5), `otpPhoneRateLimitPer15m` (default 3), `otpIpRateLimitPer15m` (default 10), `otpAccountRateLimitPer15m` (default 5), `fallbackToSms`, `updatedByStaffId`.
2. **`WhatsAppSessionMetadata`** (`whatsapp_session_metadata`)
   - 1:1 with `WhatsAppConnection`.
   - Stores **AES-256-GCM encrypted** auth credentials blob (`encryptedCreds`, `iv`, `authTag`, `keyVersion`), `sessionFingerprint`, `lastSyncedAt`.
   - **Never returned in any API response or logged.**
3. **`WhatsAppTemplate`** (`whatsapp_templates`)
   - Reusable message templates (`key`, `name`, `category` (`OTP` | `TRANSACTIONAL` | `MARKETING` | `SUPPORT`), `language`, `body`, `variables`, `providerTemplateName`, `isActive`).
4. **`WhatsAppMessageLog`** (`whatsapp_message_logs`)
   - Tracks every outbound message (`idempotencyKey` unique, `recipientPhone`, `userId`, `messageType` (`OTP` | `DIRECT` | `CAMPAIGN`), `templateId`, `campaignId`, `campaignRecipientId`, `bodyPreview` — **redacted for OTP**, `providerType`, `providerMessageId`, `status` (`QUEUED` | `PROCESSING` | `SENT` | `DELIVERED` | `READ` | `FAILED`), `attempts`, `errorMessage`, `queuedAt`, `sentAt`, `deliveredAt`, `failedAt`, `createdByStaffId`).
5. **`WhatsAppCampaign`** (`whatsapp_campaigns`)
   - `name`, `templateId`, `renderedPreview`, `audienceFilter`, `status` (`DRAFT` | `QUEUED` | `SENDING` | `COMPLETED` | `PARTIAL_FAILED` | `FAILED` | `CANCELLED`), `totalRecipients`, `sentCount`, `deliveredCount`, `failedCount`, `createdByStaffId`, `startedAt`, `completedAt`.
6. **`WhatsAppCampaignRecipient`** (`whatsapp_campaign_recipients`)
   - Links `campaignId` + `userId` + `phone`, `status`, `messageLogId`, `errorMessage`, `sentAt`, `deliveredAt`. Unique constraint on `(campaignId, phone)` prevents duplicate sends.

---

## 4. Queue Processing & Duplicate Prevention

- **Queue Name:** `whatsapp-messages` (BullMQ on `RedisService` queue connection).
- **Job Types:**
  - `send-otp` (priority 1 — highest, 3 attempts, exponential backoff 2s)
  - `send-direct` (priority 5, 3 attempts, exponential backoff 5s)
  - `send-campaign-recipient` (priority 10, 3 attempts, exponential backoff 10s, rate-limited pacing)
- **Idempotency & No-Duplicate Guarantee:**
  - Every queued message has a deterministic `idempotencyKey` (unique in `whatsapp_message_logs`) and matching BullMQ `jobId`.
  - Before calling the provider, the processor atomically checks/transitions `WhatsAppMessageLog` from `QUEUED`/`FAILED` to `PROCESSING` (skipping if `SENT`/`DELIVERED`/`READ` or if `providerMessageId` already exists).
  - For OTP jobs, if the `Otp` challenge is already expired or consumed when the retry executes, the processor marks the log `FAILED` (`OTP_EXPIRED_BEFORE_DELIVERY`) and does **not** send a stale code.

---

## 5. OTP Security & Auth Integration

- **Preserved Public Endpoints:**
  - `POST /api/v1/auth/otp/send`
  - `POST /api/v1/auth/otp/resend`
  - `POST /api/v1/auth/otp/verify`
- **Security Controls:**
  - 6-digit CSPRNG (`crypto.randomInt(100000, 1000000)`).
  - Default 5-minute expiry (`300s`), configurable by admin within safe bounds (`60s–600s`).
  - Max 5 verification attempts (`3–10` configurable), enforced atomically in PostgreSQL (`UPDATE ... WHERE attempts < maxAttempts AND is_consumed = false`) to eliminate concurrent attempt-limit bypass.
  - HMAC-SHA256 hashed with server pepper; **never stored in plaintext in DB or logs** (including `WhatsAppMessageLog.bodyPreview` which stores `[REDACTED_OTP_MESSAGE]`).
  - Previous unconsumed OTPs for `(phone, purpose)` invalidated on new request.
  - Rate limits enforced across **IP**, **Phone**, and **Account/User** (if an account exists for that phone) + resend cooldown in Redis.
  - `OtpDispatchResult` returns `{ success, message, cooldownSeconds, otpExpirySeconds, deliveryChannel, whatsappAvailable }` (preserving existing fields and adding optional metadata consumed by Flutter).

---

## 6. Admin API Contracts (`/api/v1/admin/whatsapp/*`)

All endpoints require `AdminJwtAuthGuard` + `PermissionsGuard` + granular `whatsapp.*` permissions:

| Method & Path | Permission | Purpose |
| --- | --- | --- |
| `GET /admin/whatsapp/overview` | `whatsapp.read` | Connection status, message KPIs, OTP stats, recent activity |
| `GET /admin/whatsapp/connection` | `whatsapp.read` | Sanitized connection state + active QR metadata (never session secrets) |
| `POST /admin/whatsapp/connection/qr` | `whatsapp.connect` | Start/refresh QR pairing session; returns QR data URL + expiry |
| `POST /admin/whatsapp/connection/reconnect` | `whatsapp.connect` | Reconnect using stored encrypted session |
| `POST /admin/whatsapp/connection/disconnect` | `whatsapp.connect` | Disconnect device & optionally clear session |
| `GET /admin/whatsapp/otp-settings` | `whatsapp.read` | Get WhatsApp OTP configuration |
| `PUT /admin/whatsapp/otp-settings` | `whatsapp.settings.manage` | Update WhatsApp OTP settings within safe limits |
| `GET /admin/whatsapp/templates` | `whatsapp.read` | List WhatsApp templates |
| `POST /admin/whatsapp/templates` | `whatsapp.templates.manage` | Create template |
| `PUT /admin/whatsapp/templates/:id` | `whatsapp.templates.manage` | Update template |
| `GET /admin/whatsapp/customers` | `whatsapp.read` | Search eligible customers (active users with verified/valid phone) |
| `GET /admin/whatsapp/messages` | `whatsapp.read` | Paginated message delivery log |
| `POST /admin/whatsapp/messages/send` | `whatsapp.messages.send` | Queue single message (free text or template) |
| `GET /admin/whatsapp/campaigns` | `whatsapp.read` | List campaigns with progress stats |
| `POST /admin/whatsapp/campaigns/preview` | `whatsapp.campaigns.manage` | Preview eligible recipient count & rendered message |
| `POST /admin/whatsapp/campaigns` | `whatsapp.campaigns.manage` | Create & optionally launch campaign |
| `POST /admin/whatsapp/campaigns/:id/send` | `whatsapp.campaigns.manage` | Confirm & enqueue campaign recipients |
| `GET /admin/whatsapp/webhook` & `POST /admin/whatsapp/webhook` | Public (HMAC / verify token) | Meta WhatsApp Cloud API verification & delivery status callbacks |
