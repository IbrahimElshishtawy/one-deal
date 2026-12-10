# Deal One — High-Load Capacity Plan & Progressive k6 Testing Strategy

> **Important Distinction:** **Virtual Users (VUs) ≠ Real Concurrent Human Users.** A k6 VU with a 1–3s think time generates ~0.3–0.5 RPS, whereas a real mobile user reading listings, viewing photos, and scrolling typically generates ~0.03–0.08 RPS (1 request every 12–30s). Thus, **1,000 active k6 VUs (~350–500 RPS)** approximates **6,000–12,000 concurrent human app users** actively browsing.  
> **Evidence Policy:** The previous local benchmark (**P95 = 154 ms at 100 VUs**) is a historical local baseline—**not** proof of production capacity. No capacity claim (especially 5,000–10,000 VUs) may be asserted until measured on cloud staging hardware.

---

## 1. Confirmed Bottleneck-to-Infrastructure Justification Matrix

Every infrastructure component below is justified strictly by confirmed bottlenecks from our read-only codebase audit:

| Confirmed Bottleneck (Code Evidence) | Required Remedy | Measurable Benefit |
| :--- | :--- | :--- |
| `SearchService` unindexed `description ILIKE` in `OR`, 1,000-row in-memory attribute sorts, missing `GIN(value_array)` & `LOWER(value_text)` indexes, 31 indexes on `listings` | **Database Optimization (Phase 2)** | Eliminates full table scans on Arabic/Fashion/Cars/Real Estate searches; cuts write amplification by ~40% |
| Uncached `/search`, `/listings/:id`, `/home/*`, `/ad-placements/*`; per-request 3× Redis + DB auth lookup; 18-query uncached Admin Overview | **Redis Cache-Aside + Single-Flight (Phase 3)** | Targets ≥85% cache hit ratio; cuts DB read QPS by 60–80% under concurrent browsing |
| Zero global rate limiting on `/search`, `/home`, `/listings`, `/media`, `/chat`, `/payments`, `/reports` | **Redis Atomic Lua Rate Limiting + Nginx Edge Zones (Phase 1 & 5)** | Prevents scraping/DoS from exhausting DB pools or R2 storage quotas |
| Synchronous 5,000-user FCM campaign loop (`AdminGrowthPlatformService`), sync `enqueueNotification()`, per-GET Postgres `views_count` writes, swallowed BullMQ errors | **Dedicated BullMQ Worker + Redis Counter Buffering (Phase 4)** | Drops campaign send latency from >8 min timeout to <200ms `202 Accepted`; removes per-view DB row locks |
| Single-process Node.js event-loop saturation under Argon2 hashing + JSON serialization; `uncaughtException` & zero-downtime restarts | **2+ Stateless API Replicas Behind Nginx `least_conn` (Phase 5)** | Multi-core CPU utilization, bounded Argon2 concurrency, zero-downtime rolling deploys |
| Multi-replica Prisma pools + 18-query bursts saturating PostgreSQL connections | **PgBouncer Transaction Pooling + `statement_timeout=10s` (Phase 2 & 5)** | Multiplexes 1,000 client connections over 40 Postgres backends; eliminates connection exhaustion |
| Marketplace image uploads & egress across 6 visual categories | **Cloudflare R2 + Cloudflare CDN (Direct Presigned Uploads)** | Offloads 100% of binary media traffic from VPS CPU/disk/bandwidth at $0 egress |
| *Future:* Primary Postgres read CPU > 65% despite >85% Redis hit ratio | **PostgreSQL Read Replica (Phase 8 — Trigger-Based Only)** | Offloads read-tolerant search/analytics only when proven necessary by telemetry |

---

## 2. Realistic Hardware Capacity Envelope (Estimates — To Be Verified by k6)

> **Label:** All figures below are **engineering estimates** based on NestJS/Fastify + PgBouncer + Redis + PostgreSQL 16 characteristics **after Phases 1–5 optimizations are applied**. They are **not** guaranteed benchmarks until verified by cloud k6 runs.

| Target Scenario | k6 VUs | Est. RPS (with 2s think time) | Approx. Concurrent Human Users | Minimum Realistic Infrastructure | Primary Bottleneck to Watch |
| :--- | :---: | :---: | :---: | :--- | :--- |
| **Initial** | **100 VUs** | ~35–50 RPS | ~600–1,200 | Single **KVM 4** (2 API replicas) | Cold-cache query plans (`EXPLAIN ANALYZE`) |
| **Growth** | **500 VUs** | ~175–250 RPS | ~3,000–6,000 | Single **KVM 4** (2–3 API replicas) | Search filter CPU, PgBouncer pool wait, Argon2 auth bursts |
| **Production Target** | **1,000 VUs** | ~350–500 RPS | ~6,000–12,000 | Single **KVM 4** (tight) or **KVM 8** (comfortable, 4 API replicas) | Postgres CPU on cache misses, Nginx `worker_connections`, Redis Pub/Sub fan-out |
| **High Traffic** | **5,000 VUs** | ~1,500–2,500 RPS | ~30,000–60,000 | **Multi-Node (Topology C):** Nginx LB + 2–3 × KVM 4 App + KVM 8 Dedicated DB/Redis | Single-VPS is **NOT sufficient**; requires dedicated DB + multi-app nodes + >90% cache hit ratio |
| **Extreme Stress** | **10,000 VUs** | ~3,000–5,000 RPS | ~60,000–120,000 | **Multi-Node HA (Topology D):** Cloudflare LB + 3–4 × KVM 4 App + KVM 8 Primary + KVM 8 Read Replica + Dedicated Redis/Worker | **Cannot run on a single VPS.** Requires distributed k6 generators (4–8 VMs) and horizontal DB read scaling |

---

## 3. Progressive k6 Load-Testing Suite Design

Replace the outdated `backend_tests/performance/locustfile.py` with a version-controlled k6 suite (`load-tests/k6/`) executing against an **isolated staging environment** seeded with **50,000–100,000 synthetic listings** across all 6 verticals and 1,000 synthetic user accounts (with SMS/FCM/Resend/Paymob stubbed).

### 3.1 Ten Mandatory Test Modules
1. **Normal Load (`100 / 500 / 1,000 / 5,000 / 10,000 VUs`):** 2m ramp → 10m steady → 1m ramp-down; mixed 6-category browse, search, detail, and auth writes.
2. **Stress Test:** Step-ladder `100 → 500 → 1,000 → 2,500 → 5,000 → 10,000 VUs` (3m per step) until error rate > 1% or P95 > 1,500ms to find exact saturation knee.
3. **Spike Test:** Baseline `200 VUs (2m)` → sudden 10x surge to `2,000 VUs (15s ramp, 3m hold)` → return to `200 VUs (3m)` (tests single-flight cache stampede & PgBouncer reserve pool).
4. **Soak Test:** `500–1,000 VUs` sustained for **6–24 hours** (detects V8/Argon2 memory leaks, BullMQ `noeviction` growth, metric cardinality leaks, and Postgres bloat).
5. **Database Saturation Test:** Cache-bypassed search + complex multi-attribute filters + PostGIS radius queries to measure raw PostgreSQL + PgBouncer throughput ceiling.
6. **Authentication Load:** Concurrent OTP verify, password login (Argon2 semaphore check), and JWT refresh rotation.
7. **Search & Filtering Load (All 6 Categories):** Arabic trigram queries + `real-estate` (`rooms`, `area_sqm`, `price_per_sqm_asc`), `cars` (`brand`, `year_desc`, `mileage_asc`, facets), `building-materials` (`unit_of_measure`), `home-appliances` (branch isolation), `fashion` (`size`/`color` array filters, `most_favorited`), `services` (`experience_desc`).
8. **Listing Creation & Updates:** Concurrent `POST /listings`, `PATCH /listings/:id`, and `syncListingAttributes` batched upserts (validates lock contention & draft non-invalidation).
9. **Image Upload Traffic:** Concurrent `POST /media/images/upload-url` + mock R2 `PUT` + `POST /media/confirm-upload` (validates presigned URL throughput, rate limits, and magic-byte check latency).
10. **Concurrent Read/Write Mix + SSE Chat:** 85% reads + 15% writes (favorites toggle, chat `sendMessage`, listing edits) alongside 500–1,000 open `GET /conversations/stream` SSE connections.

### 3.2 Mandatory Metrics & Acceptance Thresholds

| Metric | Target Acceptance Threshold (Normal Load) | Rationale |
| :--- | :--- | :--- |
| **P50 Latency** | `< 80 ms` (cached reads), `< 150 ms` (writes) | Keeps Flutter UI feeling instantaneous on 4G Egyptian mobile networks (+50ms RTT) |
| **P95 Latency** | `< 250 ms` (home/detail), `< 400 ms` (filtered search) | Prevents noticeable scroll/filter jank; compares directly against historical local `154 ms @ 100 VUs` |
| **P99 Latency** | `< 600 ms` (reads), `< 1,000 ms` (writes) | Ensures tail latency does not trigger Dio client retries |
| **Error Rate (5xx / non-429)** | `< 0.1%` (Normal), `< 1.0%` (Spike) | Marketplace reliability standard; zero unhandled exceptions |
| **Timeout Rate** | `0.0%` (Normal), `< 0.2%` (Spike) | Guarantees Fastify 30s & Postgres 10s `statement_timeout` are not tripping |
| **CPU Utilization** | `< 75%` sustained | Preserves 25% headroom for burst traffic and background compaction/backups |
| **RAM Utilization** | `< 80%` sustained, **flat slope during 6–24h soak** | Prevents Linux OOM killer from terminating PostgreSQL or Redis |
| **Disk I/O (`iowait`)** | `< 15%` | Confirms working set fits in PostgreSQL `shared_buffers` + OS page cache |
| **DB Active Connections / PgBouncer** | `< 75%` of `default_pool_size`, `cl_waiting = 0` | Proves zero connection pool starvation |
| **Slow Queries (> 300ms)** | `< 0.5%` of total SQL calls (`pg_stat_statements`) | Confirms index coverage across all 6 categories |
| **Redis Hit Ratio** | `>= 85%` on browse/search workloads | Validates cache-aside effectiveness and non-thrashing invalidation |
| **BullMQ Queue Backlog** | `< 500` waiting jobs, P95 wait `< 2s`, `failed = 0` | Proves workers keep pace with write/notification volume |
| **Network Throughput** | `< 60%` of 1 Gbps Hostinger port (~600 Mbps) | Confirms media egress is properly offloaded to Cloudflare R2/CDN |
