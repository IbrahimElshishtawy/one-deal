# Deal One — High-Scale Production Architecture Blueprint

> **Design Philosophy:** Pragmatic, horizontally scalable Modular Monolith on **Hostinger VPS + Docker Compose**. Zero unnecessary infrastructure (no Kubernetes, no Kafka, no premature microservices, no premature Elasticsearch, no premature read replicas).

---

## 1. Target System Architecture

```mermaid
flowchart TD
    Clients["Flutter Mobile App & Admin Web SPA"] --> CF["Cloudflare DNS / WAF / CDN"]
    CF -->|"Static Media (R2)"| R2["Cloudflare R2 + Stream"]
    CF -->|"HTTPS / TLS 1.3"| Nginx["Nginx Reverse Proxy & Load Balancer"]

    subgraph VPS["Hostinger VPS (Private Docker Network: dealone-net)"]
        Nginx -->|"least_conn + keepalive"| API1["NestJS Fastify API #1 (ENABLE_WORKERS=false)"]
        Nginx -->|"least_conn + keepalive"| API2["NestJS Fastify API #2 (ENABLE_WORKERS=false)"]
        Nginx -->|"least_conn + keepalive"| APIN["NestJS Fastify API #N (Stateless)"]

        API1 & API2 & APIN --> PgB["PgBouncer (Transaction Pooling)"]
        API1 & API2 & APIN --> RCache["Redis Cache (LRU, Password Auth)"]
        API1 & API2 & APIN --> RQueue["Redis Queue (AOF, noeviction, Auth)"]

        Worker["Dedicated Worker Service (ENABLE_WORKERS=true)"] --> PgB
        Worker --> RCache
        Worker --> RQueue

        PgB --> PG["PostgreSQL 16 + PostGIS (Primary)"]
        PG -.->|"Future Phase 8 (Trigger-Based)"| PGR["PostgreSQL Read Replica"]

        Prom["Prometheus (Bearer Auth)"] --> API1 & API2 & APIN & Worker
        Graf["Grafana (127.0.0.1 / VPN Only)"] --> Prom
    end

    Worker -->|"Async Push / Email / R2 Verify"| Ext["FCM / Resend / R2 / Paymob"]
    PG -->|"pg_dump -Fc + rclone"| Backup["Off-Site Encrypted Backups (R2)"]
```

---

## 2. Core Architectural Layers

### 2.1 Edge & Reverse Proxy (Nginx)
- **Horizontal Load Balancing:** `upstream dealone_api` using `least_conn;` across stateless API replicas (`api` scaled via Docker Compose `--scale api=N` or explicit `api-1`/`api-2` containers — **removing hardcoded `container_name`**).
- **High-Concurrency Tuning (`nginx/nginx.conf`):**
  - `worker_processes auto;`
  - `worker_rlimit_nofile 65535;`
  - `events { worker_connections 8192; multi_accept on; use epoll; }`
  - `keepalive 128;` on `upstream dealone_api` with `proxy_http_version 1.1; proxy_set_header Connection "";`.
- **SSE Chat Location (`/api/v1/conversations/stream`):** Dedicated Nginx location with `proxy_buffering off;`, `proxy_cache off;`, `proxy_read_timeout 3600s;`, and `chunked_transfer_encoding on;` so SSE connections do not buffer or prematurely disconnect.
- **Health Checks & Zero-Downtime Rolling Restarts:** `max_fails=3 fail_timeout=10s` per upstream peer, `proxy_next_upstream error timeout http_502 http_503 http_504;` for idempotent `GET`/`HEAD` requests.
- **Edge Rate Limiting + TLS:** Keep strict zones (`auth_strict`, `search_public`, `api_general`) at Nginx + application-level Redis `RateLimitGuard`, with TLS 1.2/1.3 termination (Let's Encrypt / Cloudflare Origin Cert) and strict `TRUST_PROXY=1` (or exact proxy subnet).

### 2.2 Stateless Multi-Instance NestJS + Fastify API Layer
- **Strictly Stateless Replicas:**
  - `ENABLE_WORKERS=false` on all HTTP API containers so background cron/BullMQ processing never competes with user request latency or event-loop responsiveness.
  - Zero local disk state: remove ephemeral `public/uploads` fallback in `NODE_ENV=production` (fail closed if R2 credentials are missing).
  - Single shared Redis Pub/Sub subscriber per API replica for SSE chat fan-out (`PSUBSCRIBE chat:user:*`), keeping Redis connections at **O(N_replicas)** instead of **O(N_users)**.
- **Process Reliability & Graceful Shutdown:**
  - Remove the `uncaughtException` swallow in `main.ts`; log fatally, trigger `app.close()` (draining in-flight HTTP requests, closing Fastify, Prisma `$disconnect()`, Redis `quit()`, and BullMQ workers), and exit `1` so Docker restarts cleanly.
  - `stop_grace_period: 30s` in Docker Compose to guarantee clean connection draining.
- **Per-Request Auth Fast Path:**
  - Collapse `JwtStrategy` revocation checks into a single Redis `MGET` + 30–60s cached compact user-status record (explicitly invalidated on ban/suspend/delete/seller-status change).
  - Bound Argon2id concurrency via an in-process semaphore (max 4–8 concurrent hashes, OWASP `memoryCost: 19456`, `timeCost: 2`) to protect libuv and native RAM.

### 2.3 PostgreSQL 16 + PostGIS & PgBouncer Connection Pooling
- **Connection Pooling (`PgBouncer` in `transaction` mode):**
  - All API and Worker runtime traffic routes through PgBouncer (`pgbouncer:6432?pgbouncer=true&connection_limit=10&pool_timeout=10&connect_timeout=5`).
  - `DIRECT_DATABASE_URL` (`postgres:5432`) declared as `directUrl` in `schema.prisma` and used exclusively by `scripts/migrate-deploy.js` (advisory locks & DDL).
  - Pool sizing formula for a 4–8 vCPU / 8–16 GB RAM Hostinger VPS:
    - PostgreSQL `max_connections = 150`
    - PgBouncer `max_client_conn = 1000`, `default_pool_size = 40`, `reserve_pool_size = 10`
    - Per API instance Prisma `connection_limit = 10` (3 API instances = 30 logical clients multiplexed over 40 Postgres server connections; Worker = 5).
- **PostgreSQL Engine & Timeout Tuning:**
  - Role-level `ALTER ROLE marketspace_app SET statement_timeout = '10s';` and `idle_in_transaction_session_timeout = '15s';` so runaway queries cannot hold connections even if Fastify aborts HTTP at 30s.
  - Memory tuning (example for 16 GB VPS allocating 4–6 GB to Postgres): `shared_buffers = 2GB`, `effective_cache_size = 6GB`, `work_mem = 16MB`, `maintenance_work_mem = 512MB`, `random_page_cost = 1.1` (NVMe SSD), `effective_io_concurrency = 200`, `checkpoint_completion_target = 0.9`, `log_min_duration_statement = 300`.
- **Future Read Replicas (Phase 8 — Trigger-Based Only):**
  - Do **not** deploy a replica until `pg_stat_statements` + Prometheus show sustained Primary CPU > 65% from read traffic *after* Phases 1–4 (index hygiene + Redis caching).
  - When triggered: introduce a second `PrismaReadService` connected to a streaming-replication hot standby via a read-only PgBouncer pool, routing only tolerance-safe read paths (`/search`, `/home`, `/categories`, `/seller-center/analytics`, `/admin/dashboard/overview`) while keeping auth, writes, checkout, chat, and read-after-write flows strictly on Primary.

### 2.4 Dual Redis Architecture (`redis_cache` & `redis_queue`)
- **Strict Separation of Concerns:**
  - `redis_cache` (`maxmemory 512mb–1gb`, `allkeys-lru`, persistence disabled): Cache-aside payloads, rate-limit counters, auth revocation/status cache, single-flight locks, view/impression `HINCRBY` buffers, and SSE Pub/Sub.
  - `redis_queue` (`maxmemory 512mb–1gb`, `noeviction`, `appendonly yes`, `appendfsync everysec`): BullMQ queues and job state only.
- **Resilience & Reconnection:**
  - Never return `null` from `retryStrategy`; use capped exponential backoff with jitter (`min(times * 250, 5000)` + jitter).
  - Preserve `tls: {}` and `db` index in `getQueueConnectionOptions()`.
  - Remove `inMemoryFallback` in `setIfNotExists()` in production (fail closed for idempotency/locks, fail open for read caches).
  - Decouple `/health/ready` from `redis_cache` (report `cache: degraded` with HTTP `200` while failing `503` only on PostgreSQL or `redis_queue` loss so a cache restart never takes down the entire API fleet).
- **Cache-Aside & Strict Private Data Isolation:**
  - **Public keys only** use versioned namespaces: `home:v{ver}:...`, `listings:v{ver}:...`, `search:v{ver}:...`, `categories:v{ver}:...`, `filters:v{ver}:...`, `adslot:v{ver}:...`.
  - **Private / user-specific keys** (e.g., `auth:user:{userId}`, `seller:stats:{accountId}`) **must** include the owning `userId` or `accountId` in the key, use short TTLs (20–60s), and be explicitly deleted on any state mutation. Never store user-personalized responses (e.g., `isFavorited` flags) inside shared public cache keys—merge user-specific flags in a fast indexed `IN (...)` lookup after fetching the cached public payload.
  - **Stampede Protection:** Use `RedisService.acquireLock()` (or single-flight in-process promise coalescing + short stale-while-revalidate) on hot home/search/category cache keys.
  - **Smart Invalidation:** Only bump `listings:feed:ver` / `home:feed:ver` when a listing enters, exits, or mutates while `publicationStatus === 'published'` — never on unpublished draft creation.

### 2.5 Background Queue Architecture (Dedicated Worker + BullMQ)
- **Dedicated `worker` Container (`ENABLE_WORKERS=true`):** Runs the same compiled backend image with `SKIP_MIGRATIONS=true`, scaled independently from API replicas.
- **Queue Topology:**
  1. `marketspace-maintenance` (repeatable cron jobs: listing expiry, media cleanup, RFQ expiry, viewing reminders, payment reconciliation via Paymob inquiry API, seller verification maintenance, view/impression counter flush).
  2. `marketspace-outbox` (outbox publisher draining `OutboxEvent` into domain/notification jobs).
  3. `marketspace-notifications` (true async push/email delivery for single notifications and paginated campaign broadcasts — replacing synchronous `enqueueNotification` and synchronous `sendCampaign`).
  4. `marketspace-media-verify` (async R2 `HEAD` + magic-byte verification and thumbnail/metadata checks).
  5. `marketspace-audit` (existing `SecurityAuditService` queue).
- **Mandatory Reliability Defaults on Every Queue:**
  - `attempts: 5`, `backoff: { type: 'exponential', delay: 2000 }`
  - `removeOnComplete: { count: 1000, age: 86400 }`, `removeOnFail: { count: 5000, age: 604800 }`
  - Processors **must re-throw errors** so BullMQ retries and DLQ alerting actually work.

### 2.6 Media & CDN Pipeline (Cloudflare R2 + Stream)
- **Direct-to-R2 Signed Uploads:**
  - Require declared `contentLength` (`<= MAX_IMAGE_BYTES`) in `POST /media/images/upload-url` and include `content-length` in `X-Amz-SignedHeaders` (or issue presigned POST policies with `content-length-range`).
  - Record every minted key in a `pending_media_uploads` table (or tag under `staging/` prefix with an R2 24-hour bucket lifecycle expiration rule) so abandoned uploads never leak storage costs.
  - On `confirmUpload`, verify R2 object existence, exact size, and magic bytes (`Range: bytes=0-15`) before marking `processingStatus = 'ready'`.
  - Serve all public media exclusively via Cloudflare CDN (`R2_PUBLIC_DOMAIN`) with immutable cache headers.

---

## 3. Marketplace 6-Category Optimization Blueprint

| Workflow / Vertical | Concrete Optimization Strategy |
| :--- | :--- |
| **Homepage Feed & CMS** | Fix `HomeCmsService` status casing + location relation; move `ensureSeeded` & `ensureDefaultPlacementsAndRanking` to `OnModuleInit`; cache `/home`, `/home/featured`, `/home/latest`, `/home/recommended`, `/home/widgets/:key`, and `/ad-placements/:slotKey` (30–60s TTL + single-flight lock); project card-only columns (drop full `description` & unused `attributes`). |
| **Advanced Search & Filters (All 6 Categories)** | Remove `description ILIKE` from `OR` (search `search_normalized_text` with GIN `pg_trgm`); route legacy params to `listing_attributes`; add `GIN(value_array)` (Fashion sizes/colors), `(attribute_key, LOWER(value_text))` (Brands/Materials/Models), `(attribute_key, value_date)`, and functional GIST `(display_location::geography)` (Real Estate/Services radius); replace 1,000-row in-memory sort (`price_per_sqm_asc`, `year_desc`, `mileage_asc`, `experience_desc`) with SQL `LEFT JOIN listing_attributes` or denormalized sort columns; cache page-1 hot searches, suggestions, and facets (15–30s TTL); cap `page <= 100`. |
| **Category Browsing** | Cache `categoryId -> descendantIds` map in Redis (10m TTL); replace `getHomeShowcaseSections` N+1 loop with 1 window-function query (`ROW_NUMBER() OVER (PARTITION BY root_category_id ...)`); version category caches with `categories:ver` to fix stale country keys. |
| **Listing Details** | Cache public listing detail in Redis (30–60s TTL, invalidated on edit/status/availability change); deduplicate views in Redis (`SET NX EX 86400`) and flush `views_count` / `impressions_count` / `clicks_count` via Redis `HINCRBY` + 60s worker batch `UPDATE` (eliminating per-GET row locks and 30-index write amplification). |
| **Seller Dashboard & Analytics** | Replace all in-memory aggregations (`getDashboard`, `getListingAnalytics`, `getSellerConversations`, `getAnalytics`) with SQL `COUNT(*) FILTER`, `GROUP BY view_day`, `COUNT(DISTINCT viewer_hash)`, and DB-level `LIMIT/OFFSET`; cache seller summary for 30s. |
| **Favorites** | Denormalize `favorites_count` onto `listings` for instant `most_favorited` sort; make `toggleFavorite` idempotent against concurrent `P2002`/`P2025`. |
| **Chat & Notifications** | Single shared Redis Pub/Sub subscriber per API replica for SSE; clamp `getMessages` `limit <= 100`; rate-limit `sendMessage`; move push/campaign broadcasts to BullMQ; prune `404/UNREGISTERED` FCM tokens; deduplicate Google OAuth token refresh promise. |
| **Admin Moderation & Overview** | Consolidate 18 `getOverview` queries into 3 `FILTER` queries + 30s Redis cache; batch `bulkListingDecision`; invalidate `seller:ads:stats:${ownerUserId}` on moderation; enforce strict admin-only JWT boundary. |

---

## 4. Security, Observability, Backups & Hostinger VPS Hardening

- **Network Isolation:** Bind PostgreSQL (`5432`), PgBouncer (`6432`), Redis Cache (`6379`), Redis Queue (`6380`), Prometheus (`9090`), and Grafana (`3002`) strictly to the internal Docker network or `127.0.0.1` (accessed via SSH tunnel/VPN). Only Nginx (`80`/`443`) listens on public interfaces, protected by `ufw`.
- **Secrets Management:** Enforce boot-time production validation for `JWT_ACCESS_SECRET`, `JWT_REFRESH_SECRET`, `ADMIN_JWT_ACCESS_SECRET` (distinct from mobile), `ADMIN_MFA_ENCRYPTION_KEY`, `SELLER_PII_ENCRYPTION_KEY`, `PAYMOB_HMAC_SECRET`, `METRICS_AUTH_TOKEN`, `REDIS_CACHE_PASSWORD`, and `REDIS_QUEUE_PASSWORD`. Never commit `.env` or use fallback dev secrets in `docker-compose.yml`.
- **Monitoring & Alerting:**
  - Fix `MetricsInterceptor` via Fastify `onResponse` hook for accurate `4xx`/`5xx` counts and bounded route cardinality.
  - Authenticate Prometheus scrapes using `METRICS_AUTH_TOKEN`.
  - Add `postgres_exporter`, `redis_exporter`, and `pgbouncer_exporter` to track DB pool utilization, cache hit ratio, slow queries (`pg_stat_statements`), and BullMQ queue lag.
- **Automated Backups & Verified Restores:**
  - Fix `scripts/backup-db.sh`: remove `-t` from `docker exec` (use `docker exec -i` or no TTY), switch to `pg_dump -Fc -Z 6` (custom compressed format for parallel `pg_restore`), compute SHA-256 checksum, encrypt & sync off-site to a dedicated Cloudflare R2 backup bucket via `rclone` / `aws s3 cp`, retain 14 daily + 4 weekly snapshots, and run a weekly automated restore drill into an ephemeral validation container.
