# Deal One — Production Infrastructure Audit (Read-Only)

> **Audit Date:** 2026-12-10  
> **Mode:** Strictly Read-Only Discovery (zero source code modified, zero deployments, zero purchases)  
> **Scope:** `backend/`, `admin-web/`, `deal one app/`, `docker-compose.yml`, `backend/docker-compose.yml`, `nginx/`, `railway.json`, `RAILWAY_STAGING_FINAL_CONFIGURATION.md`, `scripts/`, `.github/workflows/`, and `backend_tests/`.

---

## 1. Confirmed Technology & Component Inventory

Every item below is verified directly against the actual source code and manifests (not assumed).

### 1.1 Confirmed Application Stack
- **Mobile Client (`deal one app/`):** Flutter / Dart with Riverpod 2, GoRouter, Dio, and Shorebird OTA (`.github/workflows/shorebird-ota-deploy.yml`). Default API URL hardcoded at `deal one app/lib/core/config/app_config.dart:7` (`https://one-deal-cjjt-production.up.railway.app/api/v1`), overridable at build time via `--dart-define=API_BASE_URL=...` (line 79).
- **Admin Dashboard (`admin-web/`):** **CONFIRMED NOT Next.js.** `admin-web/package.json` confirms it is a **React 18.3.1 + Vite 5.4.11 + TypeScript + Tailwind CSS + React Query + React Router** Single-Page Application (SPA) that compiles to static assets (`dist/`). **Infrastructure impact:** Requires zero Node.js SSR server; can be served for **$0/month** from Cloudflare Pages or Nginx behind Cloudflare CDN.
- **Backend API (`backend/`):** NestJS `10.3.8` + Fastify (`@nestjs/platform-fastify@10.3.8`), Prisma ORM `5.14.0`, PostgreSQL 16 + PostGIS (`postgis/postgis:16-3.4-alpine`), `ioredis@5.4.1`, `bullmq@5.7.12`, `argon2@0.40.1`, `resend@6.39.0`, `zod@3.23.8`. Modular Monolith with 39 feature modules, 9 background processors, and 35 Prisma migrations.
- **Current Hosting (`railway.json` & `Dockerfile`):** Deployed on Railway (`one-deal-cjjt-production.up.railway.app`) via root `Dockerfile`, running `preDeployCommand: ["node scripts/migrate-deploy.js"]` and `startCommand: "node dist/src/main.js"`. Uses a single Railway Redis instance (`REDIS_URL`) in staging (`RAILWAY_STAGING_FINAL_CONFIGURATION.md:103-130`) and runs HTTP API + BullMQ workers inside the same container (`ENABLE_WORKERS` defaults to `true` in `env.config.ts:207`).

### 1.2 Confirmed External API Dependencies in Source Code
| External Service | Verified Code Reference | Required for V1 Production? |
| :--- | :--- | :--- |
| **Cloudflare R2** (S3-compatible object storage) | `backend/src/modules/media/media.service.ts:77-176` | **YES (Critical)** — Listing images, seller verification docs, CMS media |
| **Firebase Cloud Messaging (FCM)** | `backend/src/modules/notifications/notifications.service.ts:119-159` | **YES (Critical)** — Push notifications for chat, viewings, moderation |
| **SMS Misr / Meta WhatsApp Cloud API** | `backend/src/modules/auth/auth.module.ts:48-71`, `env.config.ts` | **YES (Critical if Phone OTP login is enabled)** — `MockSmsAdapter` throws in `NODE_ENV=production` |
| **Resend** (Transactional Email) | `backend/package.json:55`, `backend/src/modules/email/` | **YES (Recommended)** — Email verification, admin password reset, receipts |
| **Cloudflare Stream** (Video hosting/encoding) | `backend/src/modules/video/video.service.ts:70-80` | **OPTIONAL (Only if Video Feed / video listings are enabled at launch)** |
| **Paymob Egypt** (Payments) | `backend/src/modules/payments/payments.service.ts`, `app.module.ts:54` | **NOT REQUIRED FOR V1** — Gated behind `ENABLE_V2_PAYMENTS=false` |
| **Sentry** (Error tracking) | `backend/.env.example:31` (`SENTRY_DSN=`) | **OPTIONAL (Recommended for production)** — Env var exists; SDK integration to be verified |
| **OpenStreetMap Nominatim** | `deal one app/lib/features/locations/data/services/geocoding_service.dart:31` | **Existing (Client-side)** — Subject to Nominatim public rate limits |

---

## 2. Five-Bucket Component Classification

### 2.1 Existing Components (Verified Present)
1. NestJS 10 + Fastify 4 Modular Monolith (`backend/src/main.ts`, `app.module.ts`) with `/api/v1` contract.
2. PostgreSQL 16 + PostGIS schema with 35 migrations, `pg_stat_statements`, normalized `listing_attributes` table, and advisory-locked migration runner (`backend/scripts/migrate-deploy.js`).
3. Dual-client `RedisService` (`redis_cache` + `redis_queue`) with non-blocking `SCAN` (`delByPattern`).
4. BullMQ `WorkerModule` with 9 maintenance/outbox processors + `SecurityAuditService` queue.
5. Prometheus metrics endpoint (`/metrics`) + `backend/infra/prometheus/prometheus.yml` & `alerts.yml`.
6. Nginx reverse proxy baseline (`nginx/nginx.conf`, `nginx/conf.d/api.conf`) and two Docker Compose files (`docker-compose.yml` and `backend/docker-compose.yml`).
7. Backup/restore shell scripts (`scripts/backup-db.sh`, `scripts/restore-db.sh`) and Pytest security/functional test suite (`backend_tests/`).

### 2.2 Missing Components (Must Be Added Before Production Launch)
1. **Unified Production Docker Compose** (root `docker-compose.yml` lacks PgBouncer/workers/monitoring; `backend/docker-compose.yml` lacks Nginx and exposes DB/Redis/Prometheus/Grafana on `0.0.0.0`).
2. **Global Application Rate Limiting** (`RateLimitGuard` is opt-in; `/search`, `/home`, `/listings`, `/media`, `/chat`, `/video-feed`, `/payments`, `/reports` have zero rate limiting).
3. **Database Query & Pool Timeouts** (`directUrl` missing in `schema.prisma`; `pool_timeout`, `connect_timeout`, `statement_timeout`, and `idle_in_transaction_session_timeout` are not configured).
4. **Off-Site Encrypted Backups & Automated Restore Verification** (`scripts/backup-db.sh` writes only to local `./backups/` disk using `docker exec -t`, with no R2 off-site sync or restore test).
5. **External Uptime Monitoring & Alerting** (no external synthetic probe for `/health/ready`, SSL expiry, or disk usage alerts).
6. **Backend CI/CD Pipeline** (`.github/workflows/` currently contains only `shorebird-ota-deploy.yml`; no backend build/test/deploy workflow exists).
7. **Representative k6 Load-Testing Suite** (`backend_tests/performance/locustfile.py` hits outdated routes like `/explore/feed`).

### 2.3 Components Requiring Replacement or Critical Fixes
1. **SSE Chat Pub/Sub (`chat/chat.service.ts:333-386`):** Replace 1-Redis-connection-per-user with 1 shared process-wide Redis subscriber.
2. **Redis Reconnection Strategy (`core/redis/redis.service.ts:243-251, 301-309`):** Replace `times > 5 -> return null` (permanent disconnect after 3s outage) with bounded exponential backoff; fix BullMQ TLS/DB parsing.
3. **BullMQ Error Handling & Retention (`workers/worker.service.ts:96-202`):** Stop swallowing errors (DLQ/retries are currently dead), add `removeOnComplete`/`removeOnFail` (prevents `noeviction` Redis OOM), and move `enqueueNotification()` + `AdminGrowthPlatformService.sendCampaign` to true async BullMQ queues.
4. **Metrics Collection (`core/metrics/metrics.interceptor.ts:35-48`, `prometheus.yml`):** Move status recording to Fastify `onResponse` (currently logs all 4xx/5xx exceptions as HTTP `200`), cap route cardinality, and pass `METRICS_AUTH_TOKEN` in Prometheus config.
5. **Hot-Path Search, Home CMS, Ad Placements, Listing Detail & Seller Center Queries:** Fix `HomeCmsService` uppercase status & location 500 crash; remove `AdPlacementsService` per-GET `UPSERT` write; remove unindexed `description ILIKE` from `SearchService`; replace 1,000-row in-memory attribute sorts and unbounded Seller Center/Admin queries; buffer `views_count` in Redis; fix Paymob webhook `obj.order.id` & amount validation before enabling V2 payments.
6. **Ephemeral Local Disk Upload Fallback (`media/media.service.ts:606-615`, `main.ts:92-102`):** Fail closed in production when R2 credentials are absent; sign `content-length` and verify magic bytes on `confirmUpload`.
7. **Process `uncaughtException` Handler (`main.ts:42-49`):** Replace crash-swallowing handler with bounded graceful shutdown + `process.exit(1)`.

### 2.4 Components That Can Remain Unchanged
1. Core NestJS 10 + Fastify Modular Monolith architecture and `/api/v1` REST API contract (zero rewrite needed; no microservices justified).
2. PostgreSQL 16 + PostGIS as the primary relational, geospatial, and search database (no Elasticsearch needed at <250K listings).
3. `backend/scripts/migrate-deploy.js` advisory-locked migration runner.
4. `TransformInterceptor`, `HttpExceptionFilter` Prisma error sanitization, and `SecurityAuditService` queue design.
5. Flutter Clean Architecture + Riverpod 2 + Dio + Shorebird OTA client architecture.

### 2.5 Components Requiring External Services (Outside Hostinger VPS)
Hostinger VPS excels at compute, RAM, and NVMe Docker hosting, but does **not** provide managed S3 object storage, global anycast CDN/WAF, mobile push delivery, or Egyptian telecom SMS termination. Therefore, the following external services are technically mandatory or strongly justified:
- **Cloudflare (DNS + CDN + WAF + DDoS + R2 Object Storage + Pages for Admin SPA)** — Zero-egress image delivery & off-site backup storage.
- **Firebase Cloud Messaging (FCM)** — Free mobile push delivery (Android/iOS).
- **SMS Misr and/or Meta WhatsApp Cloud API** — Required in Egypt for phone OTP delivery (NTRA corporate docs required for SMS Misr Sender ID).
- **Resend** — Reliable transactional email delivery (DKIM/SPF/DMARC without VPS IP reputation headaches).
- **GitHub Actions** — Automated CI/CD build/test/deploy pipeline.
- **UptimeRobot (or Better Stack) + Sentry** — External uptime checks and application error aggregation.

---

## 3. Existing Deployment Limitations on Railway

1. **Single-Process Coupling:** Railway runs API + BullMQ workers in one container and a single shared Redis instance (`REDIS_URL`), mixing LRU cache with `noeviction` queues.
2. **Usage-Based Billing Unpredictability:** Railway bills per vCPU-minute, GB-RAM-minute, and outbound network egress, which scales unpredictably under high concurrent marketplace browsing/search traffic.
3. **No PgBouncer / Limited OS Control:** Cannot tune Linux kernel (`somaxconn`, `ulimit -n`), Nginx `least_conn` + SSE proxy buffers, or local PgBouncer transaction pooling as cleanly as on a dedicated KVM VPS.
4. **Geographic Latency to Egypt:** Railway's default regions (US / EU-West) lack direct control over closest Mediterranean PoP routing compared to selecting Hostinger **Germany (Frankfurt)** or **France (Paris)** + Cloudflare Egypt edge PoPs (Cairo).
