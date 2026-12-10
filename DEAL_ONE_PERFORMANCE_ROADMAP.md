# Deal One — Phased High-Scale Performance & Reliability Roadmap

> **Execution Gate:** Phase 0 (Read-Only Audit) is complete. **No source code has been modified.** Implementation of Phase 1 begins only after explicit approval of this roadmap and its accompanying architecture blueprint.

---

## Global Verification & Backward-Compatibility Gate (Every Phase)

Before any phase is marked complete, ALL of the following must pass with fresh command output:
1. **Backend Unit Tests & Build:** `cd backend && npm test && npm run build && npm run lint`
2. **Backend Security & Functional Pytest Suite:** `cd backend_tests && .venv/bin/pytest security/ && .venv/bin/pytest functional/`
3. **Admin Web Regression Check (when any admin endpoint changes):** `cd admin-web && npm test && npm run build`
4. **Flutter API Contract Compatibility Check:** Verify zero breaking changes to `/api/v1` response envelopes (`{ success, data, meta }`), field names, status codes, or pagination shapes consumed by `deal one app/lib/**`. Any new fields are strictly additive and optional.

---

## Phase 0: Read-Only Architecture Audit *(Completed)*
- **Deliverables Produced:**
  - `DEAL_ONE_HIGH_SCALE_BACKEND_AUDIT.md`
  - `DEAL_ONE_SCALABLE_ARCHITECTURE.md`
  - `DEAL_ONE_PERFORMANCE_ROADMAP.md`
  - `DEAL_ONE_LOAD_TESTING_STRATEGY.md`
- **Status:** Complete. Zero source files modified. Awaiting approval to begin Phase 1.

---

## Phase 1: Critical Bottleneck, Security & Data-Integrity Fixes
**Goal:** Eliminate all production-breaking security flaws, runtime 500s, connection leaks, and synchronous HTTP hangs.

- **Scope & Target Files:**
  1. **Paymob Webhook Integrity (`C-01`, `H-19`):** Persist `paymobOrderId`, verify HMAC-signed `obj.order.id`, validate `amount_cents`, `currency === 'EGP'`, `!pending`, `!is_voided`, `!is_refunded`, add 10s `AbortSignal.timeout`, checkout `idempotencyKey`, active-listing check, and feed cache invalidation (`modules/payments/payments.service.ts`, `payments.controller.ts`, additive migration for `paymob_order_id`).
  2. **SSE Shared Redis Subscriber (`C-02`):** Replace 1-connection-per-user `createSubscriber()` with 1 shared process-wide subscriber + cleaned-up local subscriber map (`modules/chat/chat.service.ts`).
  3. **Home CMS & Ad Placement Bugs (`C-08`, `C-09`):** Fix uppercase status filter + `area.city.governorateId` in `HomeCmsService.getPublicWidgetData`; remove per-GET `adRankingRule.upsert` write and add `deletedAt: null, isAdminSuspended: false` in `AdPlacementsService.resolveSlot`.
  4. **Global Rate Limiting & Input Clamping (`C-12`, `H-15`, `H-17`):** Register global default `RateLimitGuard` + strict route overrides on `/search`, `/home`, `/listings`, `/media`, `/chat`, `/video-feed`, `/payments`, `/reports`; clamp `limit`/`page`/`cursor` on `GET /video-feed` and `GET /conversations/:id/messages`, fix `video-feed` off-by-one cursor skip and missing `deletedAt: null`.
  5. **Auth & RBAC Hardening (`H-12`, `H-13`, `M-13`):** Atomic OTP attempt increment; atomic admin password reset token consumption; per-`jti` MFA lockout & atomic recovery code consumption; block mobile JWT fallback in `AdminJwtAuthGuard` in production; enforce boot-time validation for all production secrets; align denylist TTL with configured access token TTL; enforce `authPolicy` in `changePassword`/`resetPassword`/`resendOtp`.
  6. **R2 Upload Security (`H-14`, `M-10`):** Sign `content-length` on presigned PUT URLs, verify existence + magic bytes on `confirmUpload`, fail closed when R2 creds are missing in production, add `AbortSignal.timeout`.
  7. **Concurrency & State-Machine Integrity (`H-19`, `M-15`, `PR-02`):** Row-lock `RfqRequest` inside `submitQuotation`; handle `P2002`/`P2025` in `toggleFavorite`; atomic daily contact reveal quota increment; fix `ViewingsService.getViewingById` suspended visibility.
  8. **Process Fail-Fast (`C-11`):** Replace `uncaughtException` swallow in `main.ts` with bounded graceful shutdown + `process.exit(1)`.
- **Acceptance Criteria:**
  - Zero 500s on `GET /home/widgets/:key?governorateId=...`, `GET /video-feed?cursor=bad`, `GET /conversations/:id/messages?page=0`, or double-tap `POST /listings/:id/favorite`.
  - 100 concurrent SSE connections consume **1** Redis Pub/Sub connection per API instance.
  - Price-swap webhook payload with forged `merchant_order_id` is rejected with `400/403`.
  - Unauthenticated flood against `/search` and `/media/images/upload-url` returns `429 Too Many Requests`.
- **Automated Tests to Add:** Jest specs for Paymob price-swap rejection, SSE shared subscriber fan-out/teardown, atomic OTP/reset/MFA concurrency, `HomeCmsService` widget queries, `AdPlacementsService` zero-write GET, `video-feed` cursor continuity, and `RfqService` cancel-vs-quote race.
- **Flutter Compatibility:** Verify Flutter handles `429` gracefully and receives valid listing items from `/home/widgets/:key` and `/video-feed` with unchanged JSON schema.

---

## Phase 2: Database Optimization & Index Hygiene
**Goal:** Eliminate sequential scans, write amplification, in-memory aggregations, and unbounded queries across PostgreSQL.

- **Scope & Target Files:**
  1. **Connection & Timeout Governance (`H-02`):** Add `directUrl = env("DIRECT_DATABASE_URL")` in `schema.prisma`; inject `ConfigService` in `PrismaService` so `connection_limit`, `pool_timeout=10`, `connect_timeout=5` are always enforced; configure `statement_timeout = '10s'` and `idle_in_transaction_session_timeout = '15s'`; fail fast on DB boot failure.
  2. **Index Cleanup & Targeted `CONCURRENTLY` Indexes (`H-01`, `H-03`, `H-04`, `M-01`):**
     - Drop the 8 strictly redundant indexes and unsafe `::int` JSONB cast indexes (`idx_listings_attr_rooms`/`baths`/`year`).
     - Add partial indexes on `listings` (`WHERE publication_status='published' AND moderation_status='approved' AND is_admin_suspended=false AND deleted_at IS NULL`) for `recommended`, `most_viewed`, `most_favorited`, and `(category_id, price)`.
     - Add `listings(area_id)`, functional GIST `((display_location::geography))`, `listing_attributes` `GIN(value_array)`, `(attribute_key, LOWER(value_text))`, `(attribute_key, value_date)` with `WHERE value_* IS NOT NULL`, partial `OutboxEvent` polling index, and missing FK indexes (`reports`, `messages.sender_user_id`, etc.).
     - Add denormalized `favorites_count` column on `listings` (backfilled & atomically maintained).
  3. **Search & Category Query Optimization (`C-07`, `H-06`, `H-07`, `H-09`, `H-10`, `M-04`):**
     - Remove unindexed `description ILIKE` from `SearchService` `OR` clause (use `search_normalized_text` GIN `pg_trgm`).
     - Route legacy search params to `listing_attributes`; fix `hasImages`+`hasVideo` overwrite.
     - Replace 1,000-row in-memory sort (`price_per_sqm_asc`, `year_desc`, `mileage_asc`, `experience_desc`) with SQL `LEFT JOIN listing_attributes` + `ORDER BY ... LIMIT/OFFSET`.
     - Push `categoryId`/price filters into PostGIS spatial query (remove premature `LIMIT 300`).
     - Fix `ListingsService.getListingsFeed()` sort-aware cursor pagination & move `invalidateFeedCache()` outside `$transaction`.
     - Replace `syncListingAttributes()` N+1 upsert loop with single batched upsert.
  4. **Eliminate Unbounded Queries & In-Memory Aggregations (`H-16`, `H-18`, `M-11`, `M-16`):**
     - Rewrite `SellerCenterService` (`getDashboard`, `getListingAnalytics`, `getSellerConversations`, `getAnalytics`, `getSellerListingsStats`) using SQL aggregates and DB pagination.
     - Consolidate `AdminDashboardAnalyticsService.getOverview` 18 queries into 3 `COUNT(*) FILTER` queries.
     - Add pagination to `listBuyerRequests`, `listSellerRequests`, `getViewingBookings`, `listPromotionalAds`; remove eager quotation loading from `getRfqs` list.
     - Batch `bulkListingAction`, `bulkListingDecision`, and `outboxEvent.createMany` inside transactions.
- **Migration Safety:** Every new index migration uses `CREATE INDEX CONCURRENTLY` (outside transaction block) with a documented rollback SQL (`DROP INDEX CONCURRENTLY`) and requires explicit user approval before execution.
- **Acceptance Criteria:**
  - `EXPLAIN (ANALYZE, BUFFERS)` confirms **zero `Seq Scan` on `listings`** for Arabic keyword search, Fashion `value_array` filters, Cars `year_desc`/`mileage_asc`, Real Estate `price_per_sqm_asc` & PostGIS radius, and `most_favorited`.
  - Secondary index count on `listings` reduced from 30 to ≤ 18 targeted indexes.
  - `GET /seller-center/listings/:id/analytics` executes in O(1) memory regardless of view-event count.
- **Automated Tests to Add:** Query-plan regression script + Jest tests covering all 6 marketplace categories' filters/sorts, cursor pagination across all sort modes, and SQL-aggregated Seller Center stats.
- **Flutter Compatibility:** Existing query parameter names (`rooms`, `brand`, `year`, `sort`, `cursor`, `page`, `limit`) remain 100% supported.

---

## Phase 3: Redis Caching, Single-Flight & Resilience
**Goal:** Achieve >85% cache hit ratio on read-heavy marketplace endpoints while making Redis resilient to restarts and traffic spikes.

- **Scope & Target Files:**
  1. **Redis Client Resilience (`C-04`, `M-07`):** Infinite capped exponential backoff with jitter in `RedisService`; preserve `tls` & `db` in `getQueueConnectionOptions()`; set healthy flags on `'ready'`; remove production `inMemoryFallback` from `setIfNotExists()`.
  2. **Per-Request Mobile Auth Fast Path (`H-11`):** Collapse 3 sequential Redis revocation `GET`s into 1 `MGET` + 30–60s cached compact user status with explicit invalidation on ban/suspend/delete/seller-approval.
  3. **Hot-Path Cache-Aside + Single-Flight Protection (`C-07`, `C-08`, `C-09`, `H-05`, `H-08`, `H-09`, `M-02`, `M-03`, `M-04`, `M-05`, `M-12`):**
     - Cache `GET /listings/:id` (30–60s), `/home/featured|latest|recommended|widgets/:key` (30–60s), `/ad-placements/:slotKey` (30–60s), hot `/search` page-1 & `/search/suggestions` & facets (15–30s), `/categories/:id/products` & category-descendant map (5–10m), `/admin/dashboard/overview` (30s).
     - Add single-flight lock / request coalescing to prevent cache stampedes on `home:feed:ver` / `listings:feed:ver` bumps.
     - Stop busting public feed caches on unpublished draft creation (`M-02`); fix `CategoriesService` versioned invalidation (`categories:ver`) so country-scoped keys never go stale; add missing invalidations in `PurchaseRequestsService` and `ModerationService`.
     - Check Redis *before* DB in `FiltersService.getPublishedFilterConfig()`; remove double `JSON.stringify` in `HomeCmsService`; add `Cache-Control`/`ETag` on `LocationsService`.
  4. **Strict Private-Data Isolation:** Audit every cache key to guarantee zero user-private fields (`isFavorited`, buyer phone, private notes) are ever written to shared public keys.
- **Acceptance Criteria:**
  - Restarting `redis_cache` for 15 seconds automatically reconnects within 5 seconds of recovery with zero API restarts.
  - Redis cache hit ratio ≥ 85% under normal browse/search load; DB QPS drops ≥ 60% on `/home`, `/search`, and `/listings/:id`.
  - Authenticated `/auth/me` performs 1 Redis `MGET` + 0 DB queries on warm cache.
- **Automated Tests to Add:** Jest unit tests for Redis reconnect backoff, single-flight coalescing, cache-key isolation (two different users never see each other's private flags), and draft-creation non-invalidation.
- **Flutter Compatibility:** Zero payload changes; optional `ETag`/`Cache-Control` headers improve mobile bandwidth efficiency transparently.

---

## Phase 4: Background Job Processing & Async Offloading
**Goal:** Move all slow I/O, counter writes, and broadcast loops off the HTTP request path onto reliable BullMQ workers.

- **Scope & Target Files:**
  1. **BullMQ Reliability Overhaul (`C-05`, `C-06`, `M-08`, `M-09`):**
     - Re-throw errors from all processors and `maintenanceWorker` so retries (`attempts: 5`, exponential backoff) and failed-job tracking work.
     - Enforce `removeOnComplete: { count: 1000, age: 86400 }` and `removeOnFail: { count: 5000, age: 604800 }` on every queue/job to eliminate `noeviction` Redis OOM.
     - Redact `OutboxPublisherProcessor` payload logs; add Paymob transaction inquiry verification before marking pending payments `failed`; add atomic claims to `MediaCleanupProcessor` and `SellerVerificationMaintenanceProcessor`.
  2. **Async Notification & Campaign Queues (`C-03`, `C-06`, `M-14`):**
     - Convert `WorkerService.enqueueNotification()` from synchronous execution to a real BullMQ `marketspace-notifications` queue.
     - Convert `AdminGrowthPlatformService.sendCampaign` to atomic `'approved' -> 'sending'` + paginated BullMQ batch job returning `202 Accepted`.
     - Prune `404/UNREGISTERED` FCM tokens, cap devices/user at 10, and deduplicate Google OAuth token refresh promises.
  3. **Buffered View, Impression & Click Counters (`H-05`, `M-06`):**
     - Deduplicate listing views in Redis (`SET NX EX 86400`) and buffer `views_count`, `impressions_count`, and `clicks_count` via Redis `HINCRBY`.
     - Add a 60-second repeatable worker job to flush batched increments into PostgreSQL in a single bulk `UPDATE ... FROM (VALUES ...)`.
- **Acceptance Criteria:**
  - `POST /admin/notifications/campaigns/:id/send` responds in < 200ms (`202 Accepted`) for 5,000+ recipients with zero duplicate sends on retry.
  - `GET /listings/:id` performs **0 PostgreSQL writes** on hot views.
  - `bull:marketspace-maintenance:completed` stays strictly bounded `<= 1,000` over 24 hours.
- **Automated Tests to Add:** Jest specs for BullMQ retry/DLQ error propagation, campaign batching idempotency, Redis view-counter dedup & bulk DB flush, and FCM `404` token pruning.
- **Flutter Compatibility:** `GET /listings/:id` still returns `viewsCount` (eventually consistent within ≤ 60s); Admin Web campaign send handles `202 Accepted` / `'sending'` status cleanly.

---

## Phase 5: API Horizontal Scaling & Hostinger VPS Docker/Nginx Hardening
**Goal:** Unify deployment configuration for multi-instance stateless API scaling behind Nginx on Hostinger VPS.

- **Scope & Target Files:**
  1. **Unified Production Docker Compose (`H-20`):** Merge divergent root `docker-compose.yml` and `backend/docker-compose.yml` into a single hardened production Compose stack with:
     - Stateless `api` service (`ENABLE_WORKERS=false`, no `container_name`, `deploy.replicas: 2+`, `stop_grace_period: 30s`, CPU/RAM limits).
     - Dedicated `worker` service (`ENABLE_WORKERS=true`, `SKIP_MIGRATIONS=true`).
     - PgBouncer (`transaction` pooling), tuned PostgreSQL 16 + PostGIS, password-protected `redis_cache` and `redis_queue` bound strictly to internal Docker network (zero public `0.0.0.0` DB/Redis/Prometheus/Grafana ports).
  2. **Nginx High-Concurrency & SSE Config (`nginx/nginx.conf`, `nginx/conf.d/api.conf`):**
     - Increase `worker_connections 8192`, `worker_rlimit_nofile 65535`, upstream `least_conn` + `keepalive 128`, dedicated unbuffered `/api/v1/conversations/stream` SSE location, TLS 1.3 config, and health-aware upstream failover.
  3. **Argon2 Concurrency Guard (`PR-01`):** Bound concurrent Argon2id hashes per replica to protect native memory & libuv under high auth concurrency.
- **Acceptance Criteria:**
  - `docker compose up -d --scale api=3` runs cleanly with zero port conflicts, zero duplicate cron executions, and Nginx distributing traffic evenly across all 3 replicas.
  - Rolling restart of 1 API replica causes 0% dropped requests on `GET` endpoints.
  - External port scan of Hostinger VPS confirms only ports `80`/`443` (and SSH) are reachable publicly.
- **Automated Tests to Add:** Multi-replica smoke test verifying SSE chat message delivery across two different API replicas via Redis Pub/Sub, plus distributed rate-limit consistency across replicas.
- **Flutter Compatibility:** Transparent — mobile client connects to the same HTTPS domain and `/api/v1` paths.

---

## Phase 6: Monitoring, Alerting, Graceful Shutdown & Backup Reliability
**Goal:** Establish accurate real-time observability, actionable alerts, and verified disaster recovery.

- **Scope & Target Files:**
  1. **Accurate Prometheus Metrics (`C-10`):** Move HTTP metric recording to Fastify `onResponse` hook (capturing true `4xx`/`5xx` codes), bucket unmatched routes to `/__unmatched__`, escape newlines, add BullMQ queue depth/latency and Redis hit-ratio gauges, and authenticate `prometheus.yml` scrapes with `METRICS_AUTH_TOKEN`.
  2. **Readiness & Liveness Refinement (`PR-03`):** Add 2s per-dependency timeouts in `HealthController.getReadiness()`; report `redis_cache` outage as degraded (`200`) rather than `503` so cache blips never eject healthy API replicas.
  3. **Database, PgBouncer & Redis Exporters:** Add `postgres_exporter`, `pgbouncer_exporter`, and `redis_exporter` to Prometheus + prebuilt Grafana dashboards (RPS, P50/P95/P99, 5xx %, CPU/RAM, PgBouncer active/waiting clients, `pg_stat_statements` top slow queries, Redis hit ratio & memory, BullMQ lag).
  4. **Hardened Backups & Restore Drills (`M-17`):** Fix `scripts/backup-db.sh` (remove `-t`, switch to `pg_dump -Fc -Z 6`, add SHA-256 verification + off-site R2 upload) and add a non-destructive automated restore verification script (`scripts/verify-backup-restore.sh`).
- **Acceptance Criteria:**
  - Triggering a test 500 increments `http_requests_total{status_code="500"}` and fires `HighHttpErrorRate5xx` in Prometheus.
  - Prometheus scrapes all API & exporter targets with `UP` status (`0` 401 errors).
  - Automated backup → R2 upload → ephemeral container `pg_restore` drill succeeds end-to-end with verified row counts.
- **Automated Tests to Add:** Jest spec verifying `MetricsInterceptor`/`onResponse` records `400`, `401`, `404`, and `500` accurately and caps unmatched route cardinality.
- **Flutter Compatibility:** Zero client impact.

---

## Phase 7: Progressive Load, Stress, Spike & Soak Testing (k6)
**Goal:** Measure real, evidence-backed throughput and latency limits across 100 → 500 → 1,000 → 5,000 → 10,000 VUs on a staging/perf environment.

- **Scope:** Implement the reproducible k6 suite defined in `DEAL_ONE_LOAD_TESTING_STRATEGY.md` (`load-tests/k6/`), execute progressive tiers, capture full telemetry (RPS, P50/P95/P99, error %, CPU/RAM, DB pool %, Redis hit ratio, queue latency), tune bottlenecks discovered at each tier, and publish a measured Capacity & Bottleneck Report.
- **Acceptance Criteria:**
  - All SLO gates met for target VPS hardware tier with raw k6 + Prometheus/Grafana evidence attached (zero fabricated numbers).
  - 6–24h soak test confirms flat Node.js RSS/heap, flat Redis memory, zero connection leaks, and 0% error drift.

---

## Phase 8: Multi-Server Architecture & Future PostgreSQL Read Replicas *(Trigger-Based)*
**Goal:** Scale beyond a single Hostinger VPS only when measured telemetry justifies it.

- **Strict Activation Triggers (Do NOT implement prematurely):**
  - Single VPS sustained CPU > 70% during peak traffic *after* Phases 1–7, OR
  - PostgreSQL Primary read CPU > 65% despite >85% Redis hit ratio and optimized indexes, OR
  - Business SLA requires zero-downtime host-level HA across 2+ VPS nodes.
- **Architecture When Triggered:**
  - **Node 1 (Edge + Stateless API):** Nginx / Cloudflare Load Balancer + API replicas.
  - **Node 2 (Data Primary):** PostgreSQL Primary + PgBouncer + Redis Cache/Queue + Worker.
  - **Node 3 (Optional Read Replica):** PostgreSQL Streaming Hot Standby + Read-Only PgBouncer wired to `PrismaReadService` for read-tolerant endpoints (`/search`, `/home`, `/categories`, `/seller-center/analytics`, `/admin/dashboard/overview`).
- **Acceptance Criteria:** Replication lag monitored (< 500ms alert threshold), automatic fallback to Primary if replica lags or fails, and verified zero stale read-after-write bugs on listing creation, chat, favorites, or checkout.
