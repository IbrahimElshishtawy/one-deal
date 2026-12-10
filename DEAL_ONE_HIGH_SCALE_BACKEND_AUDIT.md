# Deal One — High-Scale Backend Architecture & Performance Audit

> **Audit Mode:** Read-Only Discovery & Evidence-Based Assessment  
> **Date:** 2026-12-10  
> **Target Environment:** Hostinger VPS (Docker Compose, Multi-Instance Stateless API + PostgreSQL 16/PostGIS + Dual Redis)  
> **Scope:** Entire `backend/` NestJS Modular Monolith (39 feature modules, 9 background processors, 35 Prisma migrations), `docker-compose.yml`, `backend/docker-compose.yml`, `nginx/`, `scripts/`, and `backend_tests/`.

---

## 1. Executive Summary & Verified Stack Inventory

An end-to-end read-only inspection of the Deal One backend confirms a feature-rich **NestJS 10 + Fastify + Prisma 5 + PostgreSQL 16 (PostGIS) + Dual Redis (ioredis) + BullMQ** Modular Monolith serving the Flutter mobile app and React/Vite Admin Dashboard.

### Verified Component Reality Check

| Component | Expected | Verified Actual Implementation | Audit Status |
| :--- | :--- | :--- | :--- |
| **Framework & HTTP** | NestJS + Fastify | `@nestjs/core@10.3.8`, `@nestjs/platform-fastify@10.3.8`, `bodyLimit: 6MB`, `requestTimeout: 30s` (`backend/src/main.ts:53-59`) | Verified — process swallows `uncaughtException` |
| **ORM & Database** | Prisma + PostgreSQL | `@prisma/client@5.14.0`, `postgis/postgis:16-3.4-alpine`, 35 migrations, `pg_stat_statements` enabled | Verified — missing `directUrl`, missing timeouts, 31 indexes on `listings` |
| **Connection Pooling** | PgBouncer | Configured in `backend/docker-compose.yml:24-41`, **missing** in root `docker-compose.yml` | Divergent Compose files; Zod `connection_limit` default bypassed |
| **Redis** | Cache + Queue | Dual clients (`redis_cache:6379` LRU, `redis_queue:6380` AOF `noeviction`) in `RedisService` | Critical reconnect bug (stops forever after ~3s outage); TLS dropped for BullMQ |
| **Background Jobs** | BullMQ | `WorkerModule` with 9 repeatable jobs on `marketspace-maintenance` queue + interval fallback | Critical: errors swallowed (DLQ/retries dead), unbounded completed jobs on `noeviction` Redis, sync notifications |
| **Media & Video** | Object Storage + CDN | Cloudflare R2 presigned PUT URLs + Cloudflare Stream; local disk fallback (`public/uploads`) | High risk: unsigned `Content-Length`, unused checksum/magic-byte validation, ephemeral disk fallback in prod |
| **Reverse Proxy** | Nginx | `nginx/nginx.conf` + `nginx/conf.d/api.conf` | `worker_connections 1024` (too low), single `api:3000` upstream, no TLS config |
| **Observability** | Prometheus + Grafana | `MetricsService`, `MetricsInterceptor`, `backend/infra/prometheus/*` | Critical: all NestJS exceptions recorded as HTTP `200`; Prometheus scrape fails with `401` in prod |
| **Backups** | Automated DB Backups | `scripts/backup-db.sh` + `scripts/restore-db.sh` | Uses `docker exec -t` (TTY corruption risk), no off-site upload, no checksum/restore verification |

### Existing Engineering Strengths (Preserve During Evolution)

Before listing issues, the following verified strengths are already well-engineered and must be preserved:
1. **Safe Migration Runner (`backend/scripts/migrate-deploy.js`)**: Uses PostgreSQL session advisory lock (`MIGRATION_LOCK_ID = 84920173`), explicitly rejects PgBouncer transaction-pooled URLs for migrations, verifies PostGIS, and redacts credentials from logs.
2. **Normalized Attribute Filtering Foundation (`ListingAttribute` table)**: Dual-stores filterable attributes into indexed B-tree columns (`valueText`, `valueNumber`, `valueBoolean`) instead of relying solely on unindexed JSONB casts.
3. **Zero Blocking Redis `KEYS` Calls**: Verified zero `.keys()` calls across `backend/src/`; `RedisService.delByPattern()` uses non-blocking `SCAN` (`COUNT 100`).
4. **Parameterized Spatial SQL**: PostGIS queries in `search.service.ts` and `listings.service.ts` use Prisma tagged-template `$queryRaw` with bound parameters (no SQL injection).
5. **Consistent Error & Response Envelopes**: `HttpExceptionFilter` cleanly maps Prisma `P1xxx`/`P2xxx` errors without leaking SQL/schema details; `TransformInterceptor` enforces a uniform API envelope.
6. **Atomic Claiming in Core Workers**: `OutboxPublisherProcessor` uses `updateMany` (`PENDING -> PROCESSING`) with 5-minute stale-lock recovery; `ViewingRemindersProcessor` uses `$transaction` + `reminderSentAt: null`.

### Severity Summary

| Severity | Confirmed Problems | Potential Risks |
| :--- | :---: | :---: |
| **CRITICAL** | 12 | 0 |
| **HIGH** | 19 | 1 |
| **MEDIUM** | 17 | 7 |
| **LOW** | 5 | 4 |

---

## 2. CRITICAL Findings (Confirmed Problems)

### C-01. Payment Integrity / Price-Swap Bypass via Unsigned `merchant_order_id` & Missing Amount Validation
- **Location:** `backend/src/modules/payments/payments.service.ts:131-143, 250-399, 407-445`
- **Technical Explanation:** Paymob's HMAC (`verifyHmac`, lines 408-429) signs `obj.order.id` (Paymob's integer order ID), **not** `obj.order.merchant_order_id`. `initiateCheckout` never persists Paymob's `orderData.id` on `Payment`; instead, `handlePaymobWebhook` looks up the payment by the **unsigned** `obj.order.merchant_order_id` (line 275) and **never validates** `obj.amount_cents`, `obj.currency`, `obj.pending`, `obj.is_voided`, or `obj.is_refunded`. A legitimately signed 35 EGP (`BUMP_UP`) webhook payload whose unsigned `merchant_order_id` is replaced with a pending 200 EGP (`FEATURED_14_DAYS`) payment UUID passes HMAC verification and activates the 200 EGP package.
- **Verification / Reproduction:** Unit-test `handlePaymobWebhook` with a valid HMAC computed over a 3,500-cent transaction while passing a pending 20,000-cent `payment.id` in `obj.order.merchant_order_id` → returns `{ success: true, processed: true }`.
- **Impact Severity:** **CRITICAL** (Direct financial loss & promotion fraud when `ENABLE_V2_PAYMENTS=true`).
- **Recommended Solution:** Persist `paymobOrderId` (`orderData.id`) during `initiateCheckout`, look up payments strictly by the HMAC-signed `obj.order.id`, and enforce `Number(obj.amount_cents) === Math.round(Number(payment.amountEgp) * 100)`, `obj.currency === 'EGP'`, `!obj.pending`, `!obj.is_voided`, and `!obj.is_refunded`.

### C-02. SSE Chat Stream Opens 1 Dedicated Redis TCP Connection per Connected User + Unbounded Memory Leak
- **Location:** `backend/src/modules/chat/chat.service.ts:18, 333-386`
- **Technical Explanation:** Every mobile client connecting to `GET /api/v1/conversations/stream` calls `this.redis?.createSubscriber?.()`, opening a **dedicated Redis TCP connection** for that single user. At 1,000–5,000 concurrent users, this exhausts Redis `maxclients` and OS file descriptors, collapsing caching and queues. When Redis is unavailable, `this.localStreams.set(userId, subject)` (line 337) never removes entries on disconnect, leaking memory indefinitely.
- **Verification / Reproduction:** Open 50 concurrent SSE connections to `GET /api/v1/conversations/stream` and run `redis-cli CLIENT LIST | wc -l` → client count grows 1:1 with SSE connections.
- **Impact Severity:** **CRITICAL** (Instant cluster-wide outage under moderate concurrent mobile load).
- **Recommended Solution:** Maintain **one shared Redis Pub/Sub subscriber** per NestJS process (`PSUBSCRIBE chat:user:*` or reference-counted `SUBSCRIBE`/`UNSUBSCRIBE`) fanning out to a local `Map<string, Set<Subscriber<MessageEvent>>>` with guaranteed cleanup in the Observable teardown callback.

### C-03. Synchronous Sequential FCM Campaign Broadcast Loop (Up to 5,000 Users) Inside HTTP Handler
- **Location:** `backend/src/modules/admin-operations/services/admin-growth-platform.service.ts:154-226`
- **Technical Explanation:** `sendCampaign` queries up to 5,000 recipients and runs a **sequential `for` loop** calling `await this.notificationsService.sendPushNotification(...)` (DB insert + device lookup + FCM HTTP POST) inside the HTTP request. At ~100ms/user, 5,000 users take ~500s (>8 min), triggering Nginx/Fastify 30s timeouts. Because campaign status flips from `'approved'` to `'sent'` only *after* the loop (line 205), retrying duplicates the entire broadcast, and users past 5,000 are silently dropped.
- **Verification / Reproduction:** Approve a campaign targeting >500 users and call `POST /api/v1/admin/notifications/campaigns/:id/send` → request times out at 30s while status remains `'approved'`.
- **Impact Severity:** **CRITICAL** (Event-loop/worker starvation, 504 timeouts, duplicate push storms).
- **Recommended Solution:** Atomically transition `status` `'approved' -> 'sending'` via `updateMany`, enqueue a BullMQ campaign-dispatch job processing keyset-paginated batches of 200 with bounded concurrency, and return `202 Accepted`.

### C-04. Permanent Redis Disconnect After a 3-Second Network Blip
- **Location:** `backend/src/core/redis/redis.service.ts:243-251, 301-309`
- **Technical Explanation:** Both `initCacheClient()` and `initQueueClient()` configure `retryStrategy: (times) => { if (times > 5) return null; return Math.min(times * 200, 2000); }`. Total retry budget is `200+400+600+800+1000 = 3.0s`. Returning `null` **permanently terminates ioredis reconnection** until the API process is manually restarted, permanently leaving `isCacheHealthy = false` / `isQueueHealthy = false` and failing `/health/ready`.
- **Verification / Reproduction:** Stop `redis_cache` for 5 seconds, then restart it; inspect `/health/ready` → stays `503` permanently until the NestJS container restarts.
- **Impact Severity:** **CRITICAL** (Total loss of caching, distributed rate limiting, queues, and readiness after any brief Redis restart/failover).
- **Recommended Solution:** Replace the `times > 5` cutoff with bounded exponential backoff with jitter (`Math.min(times * 250, 5000)` — never returning `null`), and update `isCacheHealthy`/`isQueueHealthy` on `'ready'` rather than `'connect'`.

### C-05. Unbounded BullMQ Completed Job Accumulation on `noeviction` Redis Queue (Guaranteed OOM)
- **Location:** `backend/src/workers/worker.service.ts:138-202`, `docker-compose.yml:103`, `backend/docker-compose.yml:51`
- **Technical Explanation:** None of the 9 `maintenanceQueue.add(...)` calls specify `removeOnComplete` or `removeOnFail`. `outbox-publisher` runs every 10 seconds (**8,640 jobs/day = ~3.15M jobs/year**). Because `redis_queue` runs with `--maxmemory-policy noeviction` (512MB limit in `docker-compose.yml:103`), completed job hashes accumulate forever until Redis hits OOM and rejects all writes.
- **Verification / Reproduction:** Run `redis-cli -p 6380 ZCARD bull:marketspace-maintenance:completed` over 10 minutes → monotonic unbounded growth.
- **Impact Severity:** **CRITICAL** (Guaranteed Redis Queue OOM crash in production).
- **Recommended Solution:** Set default job options on `Queue` and every `.add()` call: `removeOnComplete: { count: 1000, age: 86400 }`, `removeOnFail: { count: 5000, age: 604800 }`.

### C-06. BullMQ Worker Swallows All Exceptions — Retries, Backoff & DLQ Are Completely Dead
- **Location:** `backend/src/workers/worker.service.ts:96-126`, plus individual processors (`listing-expiry`, `media-cleanup`, `outbox-publisher`, `payment-reconciliation`, `rfq-expiry`, `seller-verification-maintenance`)
- **Technical Explanation:** `maintenanceWorker` wraps its entire `switch (job.name)` in `try { ... } catch (err) { this.logger.error(...); return null; }`. Returning `null` signals **success** to BullMQ, so `attempts`, exponential backoff, `failed` events, and DLQ inspection never fire. Furthermore, `WorkerService.enqueueNotification()` (`worker.service.ts:384-386`) is **synchronous**—it awaits `notificationProcessor.processNotificationJob(job)` inline instead of enqueuing to BullMQ.
- **Verification / Reproduction:** Force a DB error during a scheduled job and inspect `bull:marketspace-maintenance:failed` → count remains `0`; job appears in `completed`.
- **Impact Severity:** **CRITICAL** (Silent data/notification/reconciliation loss with zero retry or alerting).
- **Recommended Solution:** Re-throw errors from processors and `maintenanceWorker`, configure `attempts: 5` + exponential backoff, add a dedicated BullMQ `notifications` queue for `enqueueNotification()`, and expose failed-job metrics to Prometheus.

### C-07. Uncached & Unthrottled `GET /search` with Unindexed `description ILIKE` Defeating Both Trigram Indexes + Unbounded `OFFSET`
- **Location:** `backend/src/modules/search/search.controller.ts:11-36`, `backend/src/modules/search/search.service.ts:200-216, 528-537, 835-927`, `backend/src/modules/search/dto/search-query.dto.ts:393-398`
- **Technical Explanation:**
  1. Keyword search builds up to **9 `OR` branches** including `description ILIKE` across 4 Arabic variants. Migration `20261117000002` creates GIN `pg_trgm` indexes on `search_normalized_text` and `title`, **not** `description`. A single unindexed branch inside `OR` forces PostgreSQL into a **full sequential scan** of `listings`, completely bypassing both GIN indexes.
  2. Executes exact `prisma.listing.count({ where })` on every page and unbounded `OFFSET` (`page` has `@Min(1)` with no `@Max`).
  3. Zero Redis caching and zero `RateLimitGuard` on `/search`, `/listings/search`, and `/search/suggestions`.
- **Verification / Reproduction:** Run `EXPLAIN (ANALYZE, BUFFERS)` on `GET /api/v1/search?q=شقة` → `Seq Scan on listings`. Call `?page=50000&limit=50` → high DB CPU and buffer reads.
- **Impact Severity:** **CRITICAL** (Primary marketplace discovery endpoint collapses DB CPU under concurrent search traffic).
- **Recommended Solution:** Query `search_normalized_text` exclusively (which already indexes normalized title + description on write at `listings.service.ts:219-221`), cap `page` (`@Max(100)`) or add keyset cursor pagination, cache hot search/suggestion queries in Redis (15–30s TTL keyed by `listings:feed:ver`), and apply `RateLimitGuard`.

### C-08. `HomeCmsService.getPublicWidgetData()` Always Returns 0 Rows (Uppercase Status Bug) & Crashes with 500 on Location Params
- **Location:** `backend/src/modules/home-cms/home-cms.service.ts:337-348`
- **Technical Explanation:** Filters `listings` using uppercase `'APPROVED'`, `'PUBLISHED'`, `'AVAILABLE'` while the DB stores lowercase `'approved'`, `'published'`, `'available'` (`schema.prisma:630-632`), causing listing widgets to always return `[]`. Worse, lines 343-344 spread `{ governorateId }` and `{ cityId }` directly onto `ListingWhereInput`, which do not exist on `Listing`, throwing a **Prisma runtime 500**. Endpoint is also uncached and unthrottled.
- **Verification / Reproduction:** `GET /api/v1/home/widgets/featured_listings` → `items: []`; `GET /api/v1/home/widgets/featured_listings?governorateId=1` → HTTP 500.
- **Impact Severity:** **CRITICAL** (Broken homepage CMS widgets & guaranteed 500 errors on location-filtered requests).
- **Recommended Solution:** Use lowercase enum constants, filter location via `area: { cityId }` / `area: { city: { governorateId } }`, add 30–60s Redis caching keyed by `home:feed:ver`, and add `RateLimitGuard`.

### C-09. `AdPlacementsService.resolveSlot()` Executes a Synchronous DB `UPSERT` Write + 6 Sequential Queries on EVERY Public `GET`
- **Location:** `backend/src/modules/ad-placements/ad-placements.service.ts:33-50, 57-167, 371-374`
- **Technical Explanation:** Every public `GET /api/v1/ad-placements/:slotKey` calls `getRankingRule()` → `ensureDefaultPlacementsAndRanking()`, executing `SELECT COUNT(*) FROM ad_placements` and **`INSERT INTO ad_ranking_rules ... ON CONFLICT DO UPDATE`** (a DB write!) plus 4 more sequential `SELECT`s—with **zero caching**. Additionally, lines 110-114 omit `deletedAt: null` and `isAdminSuspended: false`, leaking deleted/suspended listings into public ad slots.
- **Verification / Reproduction:** Call `GET /api/v1/ad-placements/home_feed_inline` with Prisma query logging → observe `adRankingRule.upsert` write on every GET.
- **Impact Severity:** **CRITICAL** (Write lock contention on `ad_ranking_rules` under read load + deleted/suspended data leak).
- **Recommended Solution:** Move default seeding to `OnModuleInit` / seed scripts, cache `resolveSlot` in Redis (30–60s TTL), parallelize reads with `Promise.all`, and add `deletedAt: null, isAdminSuspended: false`.

### C-10. `MetricsInterceptor` Records All NestJS Exceptions as HTTP `200` + Prometheus Scrape Fails with `401` in Production
- **Location:** `backend/src/core/metrics/metrics.interceptor.ts:35-48`, `backend/infra/prometheus/prometheus.yml:8-17`, `backend/infra/prometheus/alerts.yml:4-14, 29-36`, `backend/src/core/metrics/metrics-auth.guard.ts:37-44`
- **Technical Explanation:**
  1. `MetricsInterceptor.finalize()` runs *before* `HttpExceptionFilter` sets `res.statusCode`, recording `status_code="200"` for every `4xx`/`5xx` NestJS exception. This completely blinds `HighHttpErrorRate5xx` alerts.
  2. `prometheus.yml` scrapes `api:3000/metrics` without `METRICS_AUTH_TOKEN` while `MetricsAuthGuard` rejects non-loopback requests in production (`401`), permanently tripping `ApiInstanceDown`.
  3. `MetricsService` (`metrics.service.ts:22-23`) has unbounded `Map` cardinality on unmatched routes/404s and missing `\n` escaping in `escapeLabel()`.
- **Verification / Reproduction:** Trigger a 500 error and inspect `GET /metrics` → `http_requests_total{...,status_code="200"}` increments instead of `500`.
- **Impact Severity:** **CRITICAL** (Complete blindness to production 5xx outages + unbounded memory leak on 404 scans).
- **Recommended Solution:** Hook Fastify's `onResponse` lifecycle (after `HttpExceptionFilter`) for accurate status-code recording, cap/bucket unmatched routes to `/__unmatched__`, configure Bearer token in `prometheus.yml` (via `authorization.credentials_file`), and escape newlines.

### C-11. Process Swallows `uncaughtException` Without Exiting
- **Location:** `backend/src/main.ts:42-49`
- **Technical Explanation:** `process.on('uncaughtException', ...)` logs the error and continues execution. In Node.js, continuing after an uncaught exception leaves V8/libuv in an undefined state, causing silent memory/socket leaks and corrupted transactions.
- **Verification / Reproduction:** Code inspection at `backend/src/main.ts:42-49`.
- **Impact Severity:** **CRITICAL** (Zombie API containers serving corrupted responses under failure).
- **Recommended Solution:** On `uncaughtException`, log fatally, initiate a bounded graceful shutdown (`app.close()` with 5s forced timeout), and call `process.exit(1)` so Docker/orchestrator restarts a clean instance.

### C-12. No Global Rate Limit — High-Cost Public & Authenticated Endpoints Completely Unprotected
- **Location:** `backend/src/main.ts`, `backend/src/app.module.ts`, `backend/src/core/guards/rate-limit.guard.ts`, plus controllers: `search`, `home`, `listings`, `media`, `chat`, `video`, `payments`, `seller-center`, `business-center`, `moderation` (`POST /reports`)
- **Technical Explanation:** `RateLimitGuard` is opt-in per-route, not registered globally. Every major high-cost endpoint (`/search`, `/home`, `/listings`, `/media/images/upload-url`, `/conversations/:id/messages`, `/video-feed`, `/payments/checkout`, `/seller-center/dashboard`, `/reports`) has **zero** application-level rate limiting.
- **Verification / Reproduction:** Send 500 concurrent requests to `GET /api/v1/search?q=test` or `POST /api/v1/media/images/upload-url` directly against the API → all 500 execute with no `429`.
- **Impact Severity:** **CRITICAL** (Trivial DoS, scraping, DB pool exhaustion, and R2 storage abuse).
- **Recommended Solution:** Register a global default rate limit (e.g., 120 req/min authenticated, 60 req/min anonymous) with stricter route overrides on `/search`, `/auth/*`, `/media/*`, `/chat`, `/payments`, and `/reports`, backed by Nginx edge limits.

---

## 3. HIGH Findings (Confirmed Problems & Potential Risks)

### Database, Schema & Connection Pooling

| ID | Status | Finding & Exact Location | Technical Impact & Remediation |
| :--- | :--- | :--- | :--- |
| **H-01** | **CONFIRMED** | **31 Indexes on `listings` + 8 Strictly Redundant Indexes + Missing Partial Predicates**<br>`backend/prisma/schema.prisma:686-702`, `migrations/20261117000002:14-64` | Every `UPDATE listings` (including view counts) amplifies writes across 30 secondary indexes. `idx_listings_search`, `idx_listings_cat_price`, `idx_listings_pub_price` index drafts/deleted/suspended rows. 8 redundant indexes exist (`Listing(accountId)`, `ListingAttribute(listingId)`, `SupportTicket(referenceNumber)`, `Category(parentId)`, `SellerApplicationDocument`, `ActivityPermission`, `AppConfigSnapshot`, `Otp`). **Fix:** Drop redundant indexes, retire unused JSONB expression indexes once legacy filters migrate to `listing_attributes`, and convert public search/feed indexes to partial indexes (`WHERE publication_status='published' AND moderation_status='approved' AND is_admin_suspended=false AND deleted_at IS NULL`). |
| **H-02** | **CONFIRMED** | **Missing `directUrl`, Missing DB Timeouts (`pool_timeout`, `statement_timeout`), Bypassed `connection_limit` Default, & Fail-Open Startup**<br>`schema.prisma:1-8`, `core/database/prisma.service.ts:30-72, 112-130` | `PrismaService` reads `process.env.DATABASE_CONNECTION_LIMIT` directly (bypassing Zod default `10`). No `pool_timeout`, `connect_timeout`, or Postgres `statement_timeout` (Fastify's 30s `requestTimeout` does **not** cancel running SQL). `onModuleInit` swallows `$connect()` errors. **Fix:** Add `directUrl = env("DIRECT_DATABASE_URL")` in `schema.prisma`, inject `ConfigService`, enforce `connection_limit`, `pool_timeout=10`, `connect_timeout=5`, set DB role `statement_timeout = '10s'`, and fail fast on boot if DB is unreachable. |
| **H-03** | **CONFIRMED** | **Missing Critical Indexes: `Listing.areaId`, `ListingAttribute.valueArray` (GIN) & `(attributeKey, LOWER(valueText))`, `most_viewed`/`most_favorited`/`recommended` Sorts, & 13+ Unindexed FKs**<br>`schema.prisma:621, 656-657, 745-764, 799, 2608-2629`, `search.service.ts:473-507` | Filtering by `areaId`, `valueArray` (`@>`/`&&`), case-insensitive `valueText`, or sorting by `recommended`/`most_viewed`/`most_favorited` triggers seq scans or full-join `GROUP BY` sorts. Deleting parent rows on `reports`/`messages`/`bookings` causes FK seq scans. **Fix:** Add `CONCURRENTLY` indexes for `listings(area_id)`, partial composite sort indexes, `GIN(value_array)`, `(attribute_key, LOWER(value_text))`, `(attribute_key, value_date)`, and denormalize `favorites_count` on `listings`. |
| **H-04** | **CONFIRMED** | **Expression Index Cast Crash Hazard (`22P02`) & Risky `ON DELETE CASCADE` on Commerce/Moderation Tables**<br>`migrations/20261117000002:21-31`, `schema.prisma:760-762, 785, 1910-1912` | `((attributes->>'rooms')::int)` crashes Postgres writes if any non-integer/empty string is stored. `PurchaseRequest`, `Report`, and `Conversation` use `onDelete: Cascade`, risking accidental wipe of financial/moderation/chat history. **Fix:** Drop unsafe JSONB cast indexes (use `listing_attributes.value_number`) and switch commerce/moderation FKs to `Restrict` (use soft deletes). |

### Marketplace Hot Paths & Search

| ID | Status | Finding & Exact Location | Technical Impact & Remediation |
| :--- | :--- | :--- | :--- |
| **H-05** | **CONFIRMED** | **Uncached `GET /listings/:id` + Per-View Postgres `INSERT`/`UPDATE` + Broken Auth Dedup + Missing Suspension Check**<br>`listings/listings.controller.ts:80-96`, `listings/listings.service.ts:755-857, 1536-1572` | Every detail view hits Postgres with deep includes + `INSERT listing_view_events` + `UPDATE listings SET views_count = views_count + 1` (30-index write amplification + hot-row lock contention). No optional JWT guard so `userId` is always `undefined`. Missing `isAdminSuspended` check. **Fix:** Cache detail response in Redis (30–60s), deduplicate views in Redis (`SET NX EX 86400`), buffer increments via Redis `HINCRBY` + periodic worker flush. |
| **H-06** | **CONFIRMED** | **In-Memory Sorting of 1,000 Candidates in `SearchService.executeAttributeSortedQuery()`**<br>`search/search.service.ts:594-668` | Attribute sorts (`price_per_sqm_asc`, `year_desc`, `mileage_asc`, `experience_desc`) execute 3 DB round trips, load up to 1,000 rows + attributes into Node.js memory without `ORDER BY`, silently truncating results beyond 1,000 matches. **Fix:** Execute parameterized SQL `LEFT JOIN listing_attributes` with `ORDER BY ... LIMIT/OFFSET` (or denormalize top sort attributes). |
| **H-07** | **CONFIRMED** | **Legacy Search Params Bypass Expression Indexes & `hasImages`+`hasVideo` Overwrite Bug**<br>`search/search.service.ts:160-170, 351-434` | Legacy params (`rooms`, `brand`, `year`, etc.) use Prisma JSONB `path` (`#>`), which does not use B-tree `->>` indexes or `listing_attributes`. Passing both `hasImages=true&hasVideo=true` overwrites `where.media`. **Fix:** Route legacy params to `normalizedAttributes` (`listing_attributes`) and combine media predicates with `AND`. |
| **H-08** | **CONFIRMED** | **Uncached Home Sub-Endpoints + 6x Redundant Category Scans + Cache Stampede Risk**<br>`home/home.service.ts:46-94, 239-323`, `core/utils/category-hierarchy.util.ts:8-49` | `/home/featured`, `/home/latest`, `/home/recommended` are uncached. `getHomeFeed` misses run 3 parallel `category.findFirst` + 3 full-table `category.findMany` scans. No single-flight lock on 30s TTL cache. Full `description` & `attributes` returned per card. **Fix:** Cache category-descendant map in Redis (10m), resolve once per request, add single-flight locking, project card-only fields, add `isAdminSuspended: false`. |
| **H-09** | **CONFIRMED** | **N+1 Full Category Scans & Listing Queries in `CategoriesService.getHomeShowcaseSections()` + Stale Country Cache Keys**<br>`categories/categories.service.ts:149-174, 253-522, 1030-1054` | Runs `1 + 2N` queries (including `N` identical full `categories` table scans) on cold cache. `/categories/:id/products` is uncached with unindexed `description ILIKE` and unvalidated JSONB keys. `invalidateCategoryCaches()` only deletes empty-country keys, leaving `:EG:` keys stale for 10m. **Fix:** Load category tree once, fetch top-K per section via single SQL `ROW_NUMBER()` query, and use versioned `categories:ver` cache keys. |
| **H-10** | **CONFIRMED** | **`ListingsService.getListingsFeed()` Broken Cursor on Non-Default Sorts + Redis I/O Inside `$transaction`**<br>`listings/listings.service.ts:311, 389-665, 1258` | `cursor` always filters `refreshedAt < new Date(cursor)` even when sorting by `price_asc`/`price_desc`/`most_viewed`; malformed cursor throws 500; `governorateId` overwrites `cityId`; `invalidateFeedCache()` runs *inside* `$transaction` (holding DB connection during Redis I/O). **Fix:** Encode `(sortValue, id)` base64 cursor per sort mode, validate cursor, fix location filter, move cache invalidation *after* `$transaction` commits. |

### Auth, Security, Media, Seller Center, Admin & Transactions

| ID | Status | Finding & Exact Location | Technical Impact & Remediation |
| :--- | :--- | :--- | :--- |
| **H-11** | **CONFIRMED** | **Per-Request Mobile Auth Overhead: 3 Sequential Redis GETs + Uncached DB Lookup**<br>`auth/strategies/jwt.strategy.ts:42-67`, `auth/services/session.service.ts:583-618` | Every authenticated mobile request performs 3 sequential Redis `GET`s + 1 uncached `prisma.user.findUnique`. Under 5,000 VUs this adds thousands of redundant DB queries/sec. **Fix:** Combine revocation checks into 1 `MGET` and cache compact user status in Redis (30–60s TTL, invalidated on ban/delete/status change). |
| **H-12** | **CONFIRMED** | **OTP Brute-Force Lockout Race Condition & Non-Atomic Admin Password Reset / MFA Gaps**<br>`auth/services/otp.service.ts:280-360`, `admin-auth/admin-auth.service.ts:221-301, 618-650` | Concurrent OTP requests all read `attempts = 0` before increment commits. Admin `resetPassword` checks `usedAt` outside `$transaction`. Admin MFA lacks per-challenge attempt lockout and non-atomically consumes recovery codes. **Fix:** Use atomic `UPDATE ... WHERE attempts < 5 RETURNING *` for OTP, `updateMany({ where: { id, usedAt: null } })` for reset tokens, and per-`jti` Redis lockout + `FOR UPDATE` for MFA recovery codes. |
| **H-13** | **CONFIRMED** | **`AdminJwtAuthGuard` Accepts Regular Mobile User JWTs as Fallback + Production Secret Validation Gaps**<br>`admin-auth/guards/admin-jwt-auth.guard.ts:114-189`, `core/config/env.config.ts:438-476`, `staff-session.service.ts:37-43` | On admin routes lacking `@RequirePermissions` (7 handlers in `admin-auth.controller.ts`), mobile JWTs pass `AdminJwtAuthGuard`. `ADMIN_JWT_ACCESS_SECRET` silently falls back to `JWT_ACCESS_SECRET`; `ADMIN_MFA_ENCRYPTION_KEY`, `SELLER_PII_ENCRYPTION_KEY`, `PAYMOB_HMAC_SECRET`, `METRICS_AUTH_TOKEN` are not validated in production. **Fix:** Reject mobile tokens in `AdminJwtAuthGuard` in production and enforce strict secret validation at boot. |
| **H-14** | **CONFIRMED** | **Presigned R2 PUT URLs Lack `Content-Length` Signing + `confirmUpload` Never Verifies Existence/Size/Magic Bytes**<br>`media/media.controller.ts:33-70`, `media/media.service.ts:77-176, 435-526` | Any authenticated buyer can mint unlimited presigned URLs and upload gigabytes of arbitrary non-image payloads (HTML/SVG/executables) to R2; abandoned uploads are invisible to `MediaCleanupProcessor`. `confirmUpload` never calls `verifyUploadChecksum` or `checkMagicBytes`. **Fix:** Sign `content-length` (or presigned POST with `content-length-range`), rate-limit & track pending uploads, and verify object existence + magic bytes via R2 `HEAD`/`Range` (or async worker) before marking `ready`. |
| **H-15** | **CONFIRMED** | **Unauthenticated DoS on `GET /video-feed`: Unclamped `limit`, Unvalidated `cursor`, Off-by-One Skip Bug**<br>`video/video.controller.ts:62-70`, `video/video.service.ts:298-359` | `?limit=100000` loads 100k listings with 4 nested joins unauthenticated; omits `deletedAt: null`; cursor uses the `(limit+1)`-th item and permanently skips it on the next page. **Fix:** Add validated DTO (`@Min(1) @Max(50)`, `@IsISO8601`), add `deletedAt: null`, fix cursor to `results[results.length - 1]`. |
| **H-16** | **CONFIRMED** | **Unbounded Queries & In-Memory Aggregations Across `SellerCenterService` (OOM Risk)**<br>`seller-center/seller-center.service.ts:95-149, 668-679, 801-811, 1367-1447, 1718-1760` | `getDashboard`, `getListingAnalytics` (loads *all* 30-day `ListingViewEvent` rows into Node memory!), `getSellerConversations`, `getAnalytics`, and `getSellerListingsStats` load unbounded tables into JS memory. `getDashboard` also reports inaccurate capped totals (max 10 conversations / 20 deals). **Fix:** Push all counts, sums, `COUNT(DISTINCT viewer_hash)`, `GROUP BY view_day`, and pagination into PostgreSQL. |
| **H-17** | **CONFIRMED** | **Unclamped `GET /conversations/:id/messages` `limit`/`page` & Unthrottled `sendMessage`**<br>`chat/chat.controller.ts:76-113`, `chat/chat.service.ts:123-184` | `?limit=1000000` dumps full chat history; `?page=0` throws 500; `sendMessage` has no rate limit, enabling outbox/push flood. **Fix:** Validate pagination DTO (`limit <= 100`, `page >= 1`) and apply `@RateLimit(30, 60)` on `sendMessage`. |
| **H-18** | **CONFIRMED** | **Admin Overview Fires 18 Concurrent Uncached Prisma Queries in One `Promise.all` (Pool Saturation)**<br>`admin-operations/services/admin-dashboard-analytics.service.ts:25-117` | Single admin dashboard load fires 18 simultaneous DB queries (saturating a 10-connection Prisma pool and queueing mobile traffic). **Fix:** Consolidate into 3 single-pass `COUNT(*) FILTER (WHERE ...)` SQL queries and cache in Redis (30–60s). |
| **H-19** | **CONFIRMED** | **`RfqService.submitQuotation` vs `cancelRfq` Race Condition + `PaymentsService` Missing Timeouts/Idempotency/Eligibility**<br>`rfq/rfq.service.ts:827-996`, `payments/payments.service.ts:98-244, 366-372` | Concurrent `submitQuotation` can overwrite a `CANCELLED` RFQ back to `QUOTATIONS_RECEIVED`. Paymob `fetch()` calls have no `AbortSignal.timeout`, checkout lacks idempotency key & published-listing check, and webhook skips feed cache invalidation. **Fix:** Lock RFQ row (`FOR UPDATE`) inside transaction; add 10s fetch timeouts, checkout `idempotencyKey`, active-listing validation, and feed cache invalidation. |
| **H-20** | **POTENTIAL RISK** | **Divergent Docker Compose Files & Publicly Exposed Internal Ports (`0.0.0.0`) on Hostinger VPS**<br>`docker-compose.yml`, `backend/docker-compose.yml`, `nginx/nginx.conf:7` | `backend/docker-compose.yml` binds Postgres (`5432`), PgBouncer (`6432`), Redis (`6379`/`6380`), Prometheus (`9090`), and Grafana (`3002`) to `0.0.0.0` with no Redis passwords. Root `docker-compose.yml` lacks PgBouncer, hardcodes `container_name` (blocking horizontal scaling), and sets Nginx `worker_connections 1024`. **Fix:** Unify into a single production-hardened Compose stack binding internal services only to the private Docker network (or `127.0.0.1`), require Redis AUTH, and tune Nginx for high concurrency. |

---

## 4. MEDIUM & LOW Findings (Confirmed Problems & Potential Risks)

### Confirmed Medium Issues
- **M-01. PostGIS `geometry`→`geography` Cast Bypasses GIST Index + Premature `LIMIT 300`** (`search/search.service.ts:441-467`, `listings/listings.service.ts:563-588`): `ST_DWithin(display_location, ...::geography, radius)` casts `geometry(Point,4326)` to `geography`, bypassing `idx_listings_display_loc`, and `LIMIT 300` runs *before* category/price filters.
- **M-02. Global Feed & Home Cache Thrashing on Draft Listing Creation** (`listings/listings.service.ts:210, 311, 1613-1618`): Creating an `'unpublished'` draft unconditionally bumps `listings:feed:ver` and `home:feed:ver`, invalidating public caches on every seller submission.
- **M-03. `HomeCmsService.ensureSeeded()` Runs 12 Redundant `COUNT(*)` Queries on Cold Cache + Double JSON Stringify** (`home-cms/home-cms.service.ts:54-120, 138, 193, 206, 224, 237, 255`).
- **M-04. `FiltersService.getPublishedFilterConfig()` Hits DB Before Redis + Sequential N+1 Upserts in `syncListingAttributes()`** (`filters/filters.service.ts:125-178, 269-357`).
- **M-05. Uncached `computeFacets` `GROUP BY` Join** (`search/search.service.ts:670-708`).
- **M-06. Synchronous DB Writes on Ad Impressions/Clicks + Unbounded `listPromotionalAds`** (`ad-placements/ad-placements.service.ts:190-204, 287-294`).
- **M-07. BullMQ `getQueueConnectionOptions()` Drops `tls` (`rediss://`) and `db` Index** (`core/redis/redis.service.ts:385-408`) + **`setIfNotExists()` Unbounded `inMemoryFallback` in Production** (`redis.service.ts:554-581`).
- **M-08. Payment Reconciliation Blindly Marks >60m Pending Payments as `failed` Without Querying Paymob** (`workers/payment-reconciliation.processor.ts:27-35`).
- **M-09. Outbox Domain Event Logger Logs Raw Unredacted Payloads** (`workers/outbox-publisher.processor.ts:218-221`).
- **M-10. Admin CMS Image Upload Proxies 15MB Through Node Without Timeout & Silently Writes to Ephemeral Disk in Production** (`media/media.service.ts:533-624`).
- **M-11. Unbounded Queries in `PurchaseRequestsService`, `RfqService`, and `ViewingsService` + Sequential Outbox Inserts Inside Locks** (`purchase-requests.service.ts:260-319`, `viewings.service.ts:986-1014, 1416-1429`, `rfq.service.ts:443-461, 791-809`).
- **M-12. Missing Feed Cache Invalidation in `PurchaseRequestsService` & Missing Seller Stats Cache Invalidation in `ModerationService`** (`purchase-requests.service.ts:119-140`, `moderation.service.ts:237-240`).
- **M-13. Password Policy Bypassed in `changePassword`/`resetPassword`, AuthPolicy Bypassed in `resendOtp`, and Hardcoded 900s Denylist TTL** (`auth.service.ts:80-93, 693-738, 836-864`, `session.service.ts:502-543`).
- **M-14. `NotificationsService`: No Dead FCM Token Pruning on `404/UNREGISTERED`, No Per-User Device Cap, & OAuth Token Stampede** (`notifications/notifications.service.ts:51-83, 119-159, 257-311`).
- **M-15. `toggleFavorite` Race Condition Returns HTTP 500 on Rapid Double-Tap** (`favorites/favorites.service.ts:324-352`).
- **M-16. Sequential N+1 Updates in `SellerCenterService.bulkListingAction` & `AdminMarketplaceService.bulkListingDecision`** (`seller-center.service.ts:993-1090`, `admin-marketplace.service.ts:1055-1080`).
- **M-17. Backup Script Uses `docker exec -t` (TTY Stream Corruption Risk), Plain SQL Dump, No Off-Site Sync or Checksum Verification** (`scripts/backup-db.sh:23`).

### Potential Risks (Medium & Low)
- **PR-01 (MEDIUM):** Unbounded concurrent `argon2.hash` (64 MiB native RAM each) can starve libuv threadpool or trigger OOM under distributed credential-stuffing (`auth.service.ts:374`, `admin-auth.service.ts:114`).
- **PR-02 (MEDIUM):** Check-then-act race on daily contact reveal quota (`listings.service.ts:1005-1050`).
- **PR-03 (MEDIUM):** `/health/ready` has no per-dependency timeout and returns `503` when `redis_cache` is down (`core/health/health.controller.ts:41-66`), pulling healthy API pods out of Nginx rotation even though cache is fail-open.
- **PR-04 (MEDIUM):** Non-partial `OutboxEvent` indexes (`schema.prisma:1096-1097`) and unbounded append-only JSONB arrays (`SupportTicket.statusHistory`/`responses`, `User.internalNotes`, `Report.internalNotes`) will bloat over time.
- **PR-05 (MEDIUM):** Soft-delete `@unique` lockout on `User.phone`/`email` and `Account.slug` (`schema.prisma:65-66, 185`).
- **PR-06 (MEDIUM):** Missing `CONCURRENTLY` on historical/future `CREATE INDEX` migrations risks write-locking `listings` in production.
- **PR-07 (MEDIUM):** Token revocation check (`AdminJwtAuthGuard.isMobileTokenRevoked`) fails open when Redis is unreachable; `RateLimitGuard` degrades to per-instance in-memory Map multiplying limits by replica count.
- **L-01 (CONFIRMED LOW):** `LocationsService` missing `Cache-Control`/`ETag` headers and runs 2 sequential queries in `getAreasByCity()` (`locations.service.ts:17-64`).
- **L-02 (CONFIRMED LOW):** `ViewingsService.getViewingById` exposes `SUSPENDED` viewings to public callers (`viewings.service.ts:836-875`).
- **L-03 (CONFIRMED LOW):** Lost-update race on JSON array `internalNotes` in `addReportNote`/`addUserNote` (`moderation.service.ts:519-541`).
- **L-04 (CONFIRMED LOW):** 10 dead/unused Prisma enums (`schema.prisma:1312-1381`), stale unit test asserting 17 migrations instead of 35 (`migrate-deploy.spec.ts:43`), and deprecated Prisma `$use()` middleware (`prisma.service.ts:78-110`).
- **L-05 (CONFIRMED LOW):** Unvalidated `x-request-id` header echoed into logs/responses (`request-id.middleware.ts:21-28`) and `ValidationPipe` `enableImplicitConversion: true` boolean string coercion footgun (`main.ts:110`).

---

## 5. Marketplace 6-Category Audit Summary

| Deal One Vertical | Primary Hot Queries & Sorts | Confirmed Bottlenecks Affecting This Vertical |
| :--- | :--- | :--- |
| **1. Real Estate** (`real-estate`) | `area_sqm`, `rooms`, `baths`, `finishing`, `furnished`, PostGIS radius, `price_per_sqm_asc`, Live Property Viewings | **C-07** (`description ILIKE` seq scan), **H-06** (`price_per_sqm_asc` 1,000-row in-memory sort & truncation), **M-01** (PostGIS `geography` cast bypasses GIST + premature `LIMIT 300`), **H-04** (`rooms`/`baths` cast index crash hazard), **L-02** (suspended viewing leak) |
| **2. Services & Engineering** (`services`) | `experience_years`, `emergency_service`, `service_mode`, `experience_desc`, RFQ quotations | **H-06** (`experience_desc` in-memory sort), **H-19** (`submitQuotation` vs `cancelRfq` race), **M-11** (unbounded RFQ quotation eager loading) |
| **3. Building & Electrical Materials** (`building-materials`) | `unit_of_measure` unit-aware price filter, `brand`, `grade`, `wholesale_available`, RFQ & bulk Purchase Requests | **H-03** (missing case-insensitive `LOWER(value_text)` index on `listing_attributes`), **M-11** (unbounded `listBuyerRequests`/`listSellerRequests`), **M-12** (stale feed after stock reservation/sale) |
| **4. Appliances & Home Decor** (`home-appliances`) | `brand`, `energy_efficiency`, `capacity_liters`, `color`, `style`, multi-branch category hierarchy | **H-08 / H-09** (redundant full `categories` table scans for deep hierarchy resolution), **H-07** (legacy JSONB filter bypass) |
| **5. Cars & Maintenance** (`cars`) | `brand` → `model` dependent select, `year >=`, `mileage_km`, `fuel_type`, `transmission`, `year_desc`, `mileage_asc` | **H-06** (`year_desc` and `mileage_asc` 1,000-row in-memory sort & truncation), **H-07** (legacy `brand`/`year`/`transmission` JSONB path bypass), **M-05** (uncached `fuel_type`/`transmission` facet `GROUP BY`) |
| **6. Fashion & Accessories** (`fashion`) | Multi-select `size`, `shoe_size`, `color` (`valueArray`), `gender`, `most_viewed`, `most_favorited` | **H-03** (missing GIN index on `listing_attributes.value_array` — seq scan on size/color filters; unindexed `most_viewed` & `LEFT JOIN GROUP BY` on `most_favorited`), **M-15** (`toggleFavorite` 500 race) |
