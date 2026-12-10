# Deal One — Safe Railway-to-Hostinger Migration Plan

> **Safety Rule:** Do **NOT** delete, scale down, or cancel Railway (`one-deal-cjjt-production.up.railway.app`) until Hostinger production has passed 100% of verification checks and operated stably for at least **14 days** post-cutover.

---

## 1. Pre-Migration Hard Prerequisites

Before migrating traffic to Hostinger:
1. Complete **Phase 1–5** critical backend fixes (SSE shared Redis subscriber, Redis infinite backoff, BullMQ `removeOnComplete`/error propagation, Home CMS & Ad Placement fixes, global rate limiting, unified production `docker-compose.yml`, Nginx tuning).
2. Confirm Egypt OTP provider (Meta WhatsApp Cloud API or SMS Misr) and Resend sending domain are verified, because `NODE_ENV=production` disables `MockSmsAdapter` (`auth.module.ts:44-47`).
3. Keep `NODE_ENV=production` on Hostinger (`NODE_ENV=staging` crashes Zod validation in `env.config.ts`).

---

## 2. Step-by-Step 15-Stage Migration Roadmap

### Stage 1 — Hostinger Infrastructure Preparation
- Provision **KVM 4 (Prod)** and **KVM 2 (Staging)** in Frankfurt/Paris with Ubuntu 24.04 LTS.
- Harden OS: create non-root deploy user, SSH key-only login, disable root SSH password, enable `ufw` (allow `22`, `80`, `443` only), install `fail2ban`, configure swap (2 GB safety buffer) and kernel limits (`fs.file-max`, `net.core.somaxconn=4096`).
- Install Docker Engine + Docker Compose v2 plugin and `rclone` + `age` for encrypted R2 backups.

### Stage 2 — Staging Environment Rehearsal (KVM 2)
- Deploy the unified Docker Compose stack (Nginx, 2× API, Worker, PgBouncer, Postgres 16+PostGIS, Dual Redis, Prometheus/Grafana) to KVM 2 (`staging-api.<domain>`).
- Run a full dry-run of Stages 3–13 against KVM 2 using a scrubbed copy of the Railway database. Fix any environment or migration drift before touching Production.

### Stage 3 — Railway Database Backup (Pre-Migration Snapshot)
- Take a full, consistent custom-format dump from Railway PostgreSQL using `pg_dump` (with matching PostgreSQL 16 client):
  ```bash
  pg_dump "$RAILWAY_DIRECT_DATABASE_URL" --format=custom --compress=6 --no-owner --no-privileges -f railway_pre_cutover.dump
  sha256sum railway_pre_cutover.dump > railway_pre_cutover.dump.sha256
  ```
- Upload an encrypted copy immediately to the private `dealone-db-backups` Cloudflare R2 bucket.

### Stage 4 — Database Migration to Hostinger PostgreSQL
- Ensure PostGIS (`CREATE EXTENSION IF NOT EXISTS postgis;`) and `pg_stat_statements` are enabled on Hostinger PostgreSQL.
- Restore `railway_pre_cutover.dump` into Hostinger PostgreSQL via `pg_restore --no-owner --no-privileges -j 4 -d marketspace railway_pre_cutover.dump`.
- Run `node scripts/migrate-deploy.js` (pointing `DIRECT_DATABASE_URL` directly to `postgres:5432`, **not** PgBouncer) to verify `_prisma_migrations` integrity and apply any pending migrations.
- Run `ANALYZE;` on all tables and verify row counts (`users`, `accounts`, `listings`, `listing_media`, `listing_attributes`, `conversations`, `messages`, `favorites`) match Railway 1:1.

### Stage 5 — Media Migration (Zero Broken Images)
- If Railway already stores media on **Cloudflare R2**: point Hostinger's `R2_*` env vars to the same production R2 bucket (zero file copy needed).
- If any CMS or listing files were stored on Railway's ephemeral local disk (`public/uploads`): export them before cutover, upload to `dealone-media-prod` on R2, and update any relative `/uploads/...` URLs in `listing_media` / `home_promo_banners` to `https://cdn.<domain>/...`.

### Stage 6 — Environment Variable & Secret Migration
- Populate `/opt/dealone/.env.production` (`chmod 600`, root-owned, never in Git).
- **Critical Session Continuity Rule:** Decide whether to preserve existing `JWT_ACCESS_SECRET` and `JWT_REFRESH_SECRET` from Railway so currently logged-in Flutter users are **not** forced to log out during cutover (note: `otp.service.ts` also uses `JWT_ACCESS_SECRET` as OTP pepper). Generate fresh, distinct production secrets for `ADMIN_JWT_ACCESS_SECRET`, `ADMIN_MFA_ENCRYPTION_KEY`, `SELLER_PII_ENCRYPTION_KEY`, `METRICS_AUTH_TOKEN`, `REDIS_CACHE_PASSWORD`, and `REDIS_QUEUE_PASSWORD`.
- Verify `CORS_ORIGIN` includes `https://admin.<domain>`, `TRUST_PROXY=1`, `PGBOUNCER_ENABLED=true`, `ENABLE_WORKERS=false` (API) / `true` (Worker), `ENABLE_SWAGGER=false`, `ENABLE_DEV_AUTH_BYPASS=false`.

### Stage 7 — Domain & DNS Configuration (Cloudflare)
- Lower DNS TTL on `api.<domain>` to `60s` (or Proxied Auto) 24 hours before cutover.
- Point `api.<domain>` (Cloudflare Proxied) to Hostinger KVM 4 IPv4, `cdn.<domain>` to Cloudflare R2 bucket, and `admin.<domain>` to Cloudflare Pages.

### Stage 8 — SSL / TLS Hardening
- Generate a **Cloudflare Origin Certificate** (15-year validity) for `api.<domain>` and install it in Nginx (`/etc/nginx/certs/`).
- Set Cloudflare SSL/TLS mode to **Full (Strict)**, enable **Always Use HTTPS**, TLS 1.2 minimum (TLS 1.3 enabled), and HSTS.

### Stage 9 — API & Worker Deployment on Hostinger
- Start `postgres`, `pgbouncer`, `redis_cache`, `redis_queue`, `worker`, `api` (2 replicas), `nginx`, and monitoring containers via `docker compose up -d`.
- Verify `curl -fsS https://api.<domain>/health/ready` returns `200 OK` with `database: up`, `postgis: up`, `redis_cache: up`, `redis_queue: up`.
- Verify Nginx load balances across both API replicas and Prometheus scrapes `/metrics` with HTTP `200`.

### Stage 10 — Flutter & Admin Web API Endpoint Update
- **Admin Web (`admin-web/`):** Update `VITE_API_BASE_URL=https://api.<domain>/api/v1` in Cloudflare Pages and deploy.
- **Flutter Mobile App (`deal one app/`):**
  - Update default `apiBaseUrl` in `deal one app/lib/core/config/app_config.dart:7` from `https://one-deal-cjjt-production.up.railway.app/api/v1` to `https://api.<domain>/api/v1` (and pass `--dart-define=API_BASE_URL=https://api.<domain>/api/v1` in CI builds).
  - Publish the updated Flutter build via App Store / Google Play (and/or Shorebird OTA if Dart-only change is compatible with existing binary release).
  - **Backward Compatibility Bridge:** While older Flutter installs still point to `one-deal-cjjt-production.up.railway.app`, either keep Railway running as a temporary reverse-proxy/redirect or enforce an App Update prompt (`AppUpdateModule`) once the new mobile build is live on stores.

### Stage 11 — Regression Testing
- Run full `backend_tests/` functional suite (`.venv/bin/pytest functional/`) against `https://staging-api.<domain>` and smoke-test all 6 marketplace verticals, search, filters, favorites, chat SSE, image uploads, and admin moderation.

### Stage 12 — Load Testing (Staging Only)
- Execute k6 Normal (100 / 500 / 1,000 VUs), Spike, and 6h Soak suites against Staging (`KVM 2`) and pre-cutover Production (`KVM 4` before live users switch) using synthetic test data, then wipe synthetic data before final DB sync.

### Stage 13 — Security Testing
- Run `.venv/bin/pytest security/` (BOLA/IDOR, RBAC, token reuse, OTP abuse, rate limiting, upload auth).
- Run external port scan (`nmap`) on KVM 4 IP confirming **only** `80`/`443` (and SSH) are reachable publicly; verify `5432`, `6432`, `6379`, `6380`, `9090`, `3002` are completely unreachable from the internet.

### Stage 14 — Production Cutover (Low-Traffic Window: 03:00–05:00 Cairo Time)
1. Enable short maintenance mode (`AuthPolicy` / Nginx `503` maintenance page) on Railway so no new writes occur during final DB sync (target window: **10–20 minutes**).
2. Perform final `pg_dump -Fc` from Railway → restore to Hostinger PostgreSQL → verify row counts & run `ANALYZE`.
3. Flush Hostinger `redis_cache`, start `api` + `worker`, verify `/health/ready` and critical endpoints (`/home`, `/search`, `/listings/:id`, `/auth/me`, `/admin/dashboard/overview`).
4. Switch DNS / release mobile config to `https://api.<domain>/api/v1`.
5. Monitor Grafana dashboards, Sentry errors, Nginx access logs, and UptimeRobot continuously for 2 hours, then daily for 14 days.

### Stage 15 — Rollback Plan (If Any Critical Issue Occurs Within Cutover Window)
- **Trigger Conditions:** Sustained 5xx rate > 1%, DB corruption, broken auth/OTP delivery, or broken mobile compatibility.
- **Immediate Rollback (< 5 minutes):**
  1. Keep Railway intact and warm during the entire cutover window.
  2. Disable maintenance mode on Railway; revert DNS / mobile remote endpoint back to Railway.
  3. Any writes committed on Hostinger during the brief live window are exported via `pg_dump` before decommissioning Hostinger containers for post-mortem analysis.
- **Decommissioning Railway:** Only archive and shut down Railway after **14 consecutive days** of healthy Hostinger operation, verified daily off-site R2 backups, and >95% mobile traffic migrated off the Railway hostname.
