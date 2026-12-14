# Deal One — WhatsApp Staging Deployment Architecture & Live Verification Runbook

> **Task ID:** `WA-P3`
> **Scope:** Staging deployment separation, worker reliability, secret/migration/RBAC/rollback checklists, and reproducible live verification plan.
> **Constraint:** No production migrations, no real WhatsApp pairing, and no customer messaging without explicit operator approval.

---

## 1. Deployment Architecture (Service Separation)

Baileys (`BAILEYS_QR`) maintains a **stateful single-device WebSocket**; WhatsApp disconnects competing sockets (`440 connectionReplaced`). Therefore, deployment is strictly separated into four roles using the same Docker image (`Dockerfile`):

| Service | Replicas | `ENABLE_WORKERS` | `ENABLE_WHATSAPP_WORKER` | Responsibilities |
| --- | --- | --- | --- | --- |
| **Backend API (`api`)** | `1..N` (stateless) | `false` | `false` | HTTP/Fastify API (`/api/v1/*`), Auth/OTP endpoints, Admin API. Enqueues outbound messages to BullMQ `whatsapp-messages` and routes QR/reconnect/disconnect control commands via BullMQ `whatsapp-control`. Never opens a Baileys socket. |
| **General Background Workers (`general_worker`)** | `1..N` | `true` | `false` | Runs `WorkerService` maintenance jobs (`listing-expiry`, `outbox-publisher`, `viewing-reminders`, `media-cleanup`, etc.). Never touches Baileys or `whatsapp-messages`. |
| **WhatsApp Session Worker (`whatsapp_worker`)** | **Strictly `1`** | `false` | `true` | Sole owner of the Baileys WebSocket lease (`whatsapp:owner:default` in Redis), consumes `whatsapp-messages` (OTP/Direct/Campaign) and `whatsapp-control` (`qr`/`reconnect`/`disconnect`), runs startup auto-restore and stuck `PROCESSING` sweeper. |
| **Data Infrastructure** | Managed / Dedicated | — | — | **PostgreSQL 16 + PostGIS** (encrypted `whatsapp_session_metadata`, `whatsapp_connections`, logs, campaigns, OTPs), **Redis Cache** (`allkeys-lru`, rate limits, OTP cooldowns, QR cache, ownership lease), **Redis Queue** (`noeviction` + AOF, BullMQ `whatsapp-messages` & `whatsapp-control`). |

> **Scaling Note:** If horizontal scaling of WhatsApp outbound workers is required in production, switch `WHATSAPP_PROVIDER=META_CLOUD` (stateless Graph API) — multiple workers can then safely consume `whatsapp-messages` concurrently.

See [docker-compose.staging.yml](../../docker-compose.staging.yml) for the reference 4-service staging topology.

---

## 2. Worker Reliability Controls (Verified in Code)

| Control | Implementation |
| --- | --- |
| **Queue Routing** | API pods (`ENABLE_WHATSAPP_WORKER=false`) instantiate BullMQ `Queue` producers for `whatsapp-messages` and `whatsapp-control` + `QueueEvents`, never a `Worker`. Only `whatsapp_worker` (`ENABLE_WHATSAPP_WORKER=true`) instantiates the `Worker` consumers. |
| **Distributed Ownership Lease** | `WhatsAppSessionService.acquireOwnershipLease()` stores `whatsapp:owner:default = <instanceId>` (60s TTL, renewed every 20s). A second instance cannot hijack an active lease. |
| **Session Persistence & Restart Recovery** | Credentials are serialized sequentially (`writeQueue`) and stored AES-256-GCM encrypted in PostgreSQL (`whatsapp_session_metadata`). On restart, `BaileysWhatsAppProvider.onModuleInit()` acquires the lease and restores the session automatically. |
| **Graceful Shutdown** | `app.enableShutdownHooks()` in `backend/src/main.ts` invokes `onModuleDestroy()` on `SIGTERM`: drains BullMQ workers, closes the Baileys socket cleanly without logging out, and releases the Redis ownership lease immediately so a replacement container can take over without waiting 60s. |
| **Stuck `PROCESSING` Recovery** | `WhatsAppQueueProcessor.recoverStuckProcessingLogs()` runs on worker startup and every 2 minutes under a Redis lock, marking crashed `PROCESSING` rows (>5m, `providerMessageId: null`) as `FAILED` and recalculating campaign progress. |
| **No Duplicate Sessions / Messages** | BullMQ `jobId` is sanitized (`:` -> `_`) from unique `idempotencyKey`; atomic DB claim checks `providerMessageId: null`; OTP delivery aborts if the `Otp` record expired or was consumed. |

---

## 3. Staging Configuration & Checklists

### 3.1 Required Environment Variables (Never Commit Real Values)

| Variable | Required In | Purpose / Validation |
| --- | --- | --- |
| `NODE_ENV` | All | `production` (staging runs production build/guards) |
| `DATABASE_URL` | All | Staging PostgreSQL connection string |
| `REDIS_CACHE_URL` | All | Dedicated cache Redis (`allkeys-lru`) |
| `REDIS_QUEUE_URL` | All | Dedicated queue Redis (`noeviction`, AOF enabled) |
| `ENABLE_WORKERS` | Per service | `false` on `api` & `whatsapp_worker`; `true` on `general_worker` |
| `ENABLE_WHATSAPP_WORKER` | Per service | `false` on `api` & `general_worker`; `true` ONLY on `whatsapp_worker` |
| `WHATSAPP_PROVIDER` | All | `BAILEYS_QR` (initial staging) or `META_CLOUD` |
| `WHATSAPP_SESSION_ENCRYPTION_KEY` | All | **Mandatory 32+ char high-entropy secret** (validated by `validateEnv()` + fail-closed in `WhatsAppSessionService`) |
| `WHATSAPP_QR_EXPIRY_SECONDS` | `whatsapp_worker` | `60` (bounds: 20–180) |
| `WHATSAPP_WEBHOOK_VERIFY_TOKEN` | `api` (Meta only) | Random 32+ char token for Meta webhook `GET` challenge |
| `WHATSAPP_WEBHOOK_APP_SECRET` | `api` (Meta only) | Meta App Secret for `X-Hub-Signature-256` HMAC verification (fails closed if unset) |

### 3.2 Migration & RBAC Seed Checklist (Staging Only)

1. Take a pre-deployment staging DB backup (`pg_dump`).
2. Verify pending migration is strictly additive (`backend/prisma/migrations/20261214000001_add_whatsapp_management_system/migration.sql` contains only `CREATE TABLE IF NOT EXISTS` and `CREATE INDEX IF NOT EXISTS`).
3. Run `cd backend && npm run prisma:migrate:deploy`.
4. Run `cd backend && npm run prisma:seed:admin` to register `whatsapp.read`, `whatsapp.connect`, `whatsapp.settings.manage`, `whatsapp.templates.manage`, `whatsapp.messages.send`, and `whatsapp.campaigns.manage` on `super_admin`.
5. Confirm via `GET /health/ready` that `database: "up"`, `redis_cache: "up"`, `redis_queue: "up"`, and `whatsapp.workerEnabled` / `whatsapp.status` report accurately.

### 3.3 Health Checks

- **Liveness:** `GET /health/live` → HTTP 200 (`uptimeSeconds`, `memoryRssMb`).
- **Readiness:** `GET /health/ready` → HTTP 200 when DB, PostGIS, Redis Cache, and (if workers enabled) Redis Queue are up. Returns non-blocking `checks.whatsapp`:
  ```json
  {
    "workerEnabled": true,
    "provider": "BAILEYS_QR",
    "status": "CONNECTED",
    "leaseOwnerActive": true,
    "hasStoredSession": true
  }
  ```

### 3.4 Safe Rollback Procedure

1. Disable WhatsApp OTP immediately via Admin Dashboard (`/whatsapp` → **OTP Settings** → uncheck **Enable WhatsApp OTP**, ensure **Fallback to SMS** is enabled).
2. Scale `whatsapp_worker` to `0` replicas (or set `ENABLE_WHATSAPP_WORKER=false`).
3. Roll back API/Admin Dashboard containers to the previous release image.
4. **Do NOT drop** the additive `whatsapp_*` tables during rollback—leaving them intact preserves audit logs and avoids destructive DDL.

---

## 4. Reproducible Live Staging Verification Plan (Requires Explicit Approval)

> **Prerequisites:** Dedicated staging test WhatsApp number + dedicated staging test customer phone number. Never use production numbers.

| Step | Action | Expected Verified Result |
| --- | --- | --- |
| **1. QR Pairing** | Log into Staging Admin Dashboard as `super_admin` → `/whatsapp` → **Connect Device** → click **Generate / Refresh QR**. Scan with dedicated test WhatsApp device. | QR renders with live 60s countdown. After scan (including Baileys `515` stream restart), status transitions `PAIRING` → `CONNECTED`, `connectedPhone` displays, and `whatsapp_session_metadata` stores encrypted ciphertext (`encrypted_creds`, `iv`, `auth_tag`). |
| **2. Worker Restart** | Restart ONLY the `whatsapp_worker` container (`SIGTERM` → start). | `SIGTERM` releases Redis lease cleanly; on startup `BaileysWhatsAppProvider.onModuleInit()` restores encrypted session automatically without requiring a new QR scan. |
| **3. Session Restoration Check** | Poll `GET /health/ready` on `whatsapp_worker` and `GET /api/v1/admin/whatsapp/connection` via `api`. | Both report `status: "CONNECTED"`, `leaseOwnerActive: true`, `hasStoredSession: true`, and zero session secrets in response payload. |
| **4. Request OTP from Flutter** | Point Flutter staging build to staging API; enter dedicated test customer phone on `LoginPage` and tap Continue. | `POST /api/v1/auth/otp/send` returns `200` with `deliveryChannel: "WHATSAPP"`, `otpExpirySeconds: 300`, `cooldownSeconds: 60`. `whatsapp_message_logs` shows `body_preview = "[REDACTED_OTP_MESSAGE]"`. |
| **5. Receive Real WhatsApp Message** | Observe test customer's WhatsApp app. | Single 6-digit OTP message arrives via WhatsApp; `whatsapp_message_logs.status` transitions `QUEUED` → `PROCESSING` → `SENT` with `provider_message_id` populated. |
| **6. Verify OTP** | Enter the 6-digit code in Flutter `OtpVerificationPage`. | `POST /api/v1/auth/otp/verify` returns `200` with JWT session pair; Flutter scrubs OTP from state and navigates to `VerificationSuccessPage` → Home; re-submitting same code returns `400`. |
| **7. Disconnect & Reconnect** | In Admin Dashboard `/whatsapp` → **Connect Device**: test **Disconnect** (with `clearSession: false` then **Reconnect**, then **Disconnect** with `clearSession: true`). | Soft disconnect + reconnect restores session; hard disconnect wipes `whatsapp_session_metadata`, sets `status: "DISCONNECTED"`, and logs `WHATSAPP_DISCONNECTED` in `audit_logs`. |
