# Deal One — Phase 2.1: Production Readiness & Integration Audit Report

**Date:** 2026-12-17  
**Final Phase 2.1 Status:** `ACCEPTED_WITH_RISK`  
**Reason for `ACCEPTED_WITH_RISK`:** All critical/high defects (D-1 through D-6), security checks, isolated PostgreSQL 10k/100k/1M benchmarks, authenticated local k6 load tests (50/100/250 VUs), reliability tests, and cross-stack builds/tests **PASS**. Live staging/production-like load testing and physical Flutter mobile device E2E remain `BLOCKED` by this headless local Linux development environment.

---

## 1. Executive Summary

| Verification Area | Status | Summary |
| --- | --- | --- |
| D-1..D-6 Defect Fixes | **PASS** | 1 Critical, 3 High, 2 Medium defects fixed with zero schema breaks |
| Backend Security & Authorization | **PASS** | Ownership/BOLA, RBAC (`analytics.read`), private note isolation, rate-limit fix verified |
| PostgreSQL 10k / 100k / 1M Benchmark | **PASS** | Isolated DB `deal_one_phase2_1_bench` completed all 3 scales with `EXPLAIN (ANALYZE, BUFFERS)` |
| Authenticated k6 Load Test (50/100/250 VUs) | **PASS** | Local isolated DB `deal_one_phase2_1_k6`: 0.00% errors, 100% checks across all 6 endpoints |
| Redis & Cache Reliability | **PASS** | Disconnection degradation, bounded 5k/10k fallback caps, single-flight & pattern invalidation |
| BullMQ & Retention Reliability | **PASS** | Bounded retries, locked-interval fallback, 180-day UTC boundary & batch cap verified |
| Flutter Integration & Regression | **PASS** | `flutter analyze` 0 issues; 22/22 tests PASS (320–430px + landscape, sync, rollback) |
| Admin Web Integration & Build | **PASS** | 31/31 Vitest PASS; `tsc -b && vite build` PASS; Commercial Operations Demo-Only |
| Staging / Production-Like Load & Mobile Device E2E | **BLOCKED** | Headless local dev machine only — requires staging environment and physical/emulated mobile device |

---

## 2. D-1 Through D-6 Fixes Implemented

| ID | Severity | File(s) Changed | Verified Fix |
| --- | --- | --- | --- |
| **D-1** | CRITICAL | `backend/src/modules/favorites/buyer-comparison.service.ts`, `buyer-journey.service.spec.ts` | Fixed `RedisService.checkRateLimit()` handling (`if (!rateResult.allowed)` instead of `if (!allowed)` on object return), restoring `429 Too Many Requests` with `retryAfterSeconds`. |
| **D-2** | HIGH | `backend/src/core/redis/redis.service.ts`, `backend/src/modules/admin-operations/services/admin-intelligence.service.ts` | Capped `inMemoryFallback` at `5,000` keys (expired-first eviction); bypassed cache on free-text `search` in `getProductsIntelligence`; added 60s Redis cache to `getProductDetailIntelligence`. |
| **D-3** | HIGH | `backend/src/modules/admin-operations/services/admin-intelligence.service.ts` | Replaced 3 correlated subqueries in `getProductDetailIntelligence` category rank with pre-aggregated CTEs + `LEFT JOIN`. |
| **D-4** | HIGH | `backend/src/workers/worker.service.ts` | Added bounded BullMQ retry options (`attempts: 3`, exponential backoff, `removeOnComplete: 50`, `removeOnFail: 100`) and registered `worker:comparison-events-retention` in `initLockedIntervals()` fallback. |
| **D-5** | MEDIUM | `deal one app/lib/features/buyer_journey/application/providers/buyer_journey_provider.dart` | Upgraded `favoriteIdsProvider` sync listener to full set equality check + `_isSyncingFromSelf` guard. |
| **D-6** | MEDIUM | `admin-web/src/features/intelligence/pages/MarketOverviewPage.tsx` | Added category filter selector wired directly to `useMarketOverview({ timeframe, categorySlug })`. |

---

## 3. Security Verification (`PASS`)

- **Buyer Ownership / BOLA:** Every route in `FavoritesController` uses `@UseGuards(JwtAuthGuard)` and scopes queries to `@CurrentUser() user.id`. Foreign `collectionId` returns `404`; foreign `buyer_listing_notes` read returns `{ privateNote: null }`.
- **Private Note Isolation:** Dedicated `buyer_listing_notes` table + explicit `select:` on `SellerCenterService.getInteractions`. Real PostgreSQL serialization test asserts zero note text or `"privateNote":` field in Seller Center or any of the 4 Admin Intelligence endpoints.
- **Admin RBAC:** `@UseGuards(AdminJwtAuthGuard, PermissionsGuard)` + `@Permissions('analytics.read')` verified on all 4 `AdminIntelligenceController` routes; unauthenticated and stateless/invalid-issuer JWTs return `401 Unauthorized`.
- **Comparison Rate Limit & HMAC Privacy:** `30 req/min/user` enforced via `rateResult.allowed`; keyed HMAC-SHA256 pseudonymization (`ANALYTICS_HMAC_SECRET`, never `JWT_SECRET`) stores zero raw `userId` values.

---

## 4. PostgreSQL Benchmark Results (`PASS` — Isolated Local Dev DB)

**Test Environment:** Local PostgreSQL (`localhost:5432`), isolated temporary database `deal_one_phase2_1_bench` (all 44 migrations applied in `7,494 ms`, cleanly dropped after run). *Local development measurement — not production hardware.*

**Root Cause of Earlier Benchmark Exit Code 1:** Prisma `$executeRawUnsafe("ANALYZE listings; ANALYZE favorites; ANALYZE listing_view_events;")` failed with PostgreSQL `42601: cannot insert multiple commands into a prepared statement`. Splitting into 3 separate `ANALYZE` calls resolved it cleanly.

| Scale (Listings) | Data Gen Duration | DB Size | Buyer Favorites (`LIMIT 20`) | Market Views Agg (`30d`) | Product Category Rank CTE (`30d`) |
| ---: | ---: | ---: | --- | --- | --- |
| **10,000** | 522 ms | 33 MB | **0.066 ms** (plan 0.60 ms, rows=20, hit=62, read=0) | **1.090 ms** (plan 0.30 ms, rows=1, hit=27, read=0) | **10.716 ms** (plan 0.38 ms, rows=1, hit=414, read=0) |
| **100,000** | 6,706 ms | 98 MB | **0.071 ms** (plan 0.34 ms, rows=20, hit=82, read=0) | **1.043 ms** (plan 0.13 ms, rows=1, hit=27, read=0) | **117.664 ms** (plan 0.30 ms, rows=1, hit=3,875, disk sort 2.9 MB) |
| **1,000,000** | 58,742 ms | 687 MB | **1.309 ms** (plan 0.76 ms, rows=20, hit=48, read=34) | **5.248 ms** (plan 0.13 ms, rows=1, hit=1, read=26, Heap Fetches=0) | **1,709.282 ms** (plan 0.35 ms, rows=1, hit=15,965, read=22,526, disk sort 29.4 MB; 60s Redis cached) |

---

## 5. `EXPLAIN (ANALYZE, BUFFERS)` Evidence (1,000,000 Listings Scale)

### Buyer Paginated Favorites (`LIMIT 20`) — `1.309 ms`
```text
Limit  (cost=0.57..169.63 rows=20 width=44) (actual time=0.187..1.291 rows=20 loops=1)
  Buffers: shared hit=48 read=34
  ->  Nested Loop  (cost=0.57..1691.15 rows=200 width=44) (actual time=0.187..1.289 rows=20 loops=1)
        ->  Index Scan using idx_favorites_created_at on favorites f (actual time=0.171..0.173 rows=20)
        ->  Index Scan using listings_pkey on listings l (actual time=0.056..0.056 rows=1 loops=20)
```

### Market Views Aggregation (`30d`) — `5.248 ms`
```text
Aggregate  (cost=170.28..170.30 rows=1 width=8) (actual time=5.225..5.226 rows=1 loops=1)
  Buffers: shared hit=1 read=26
  ->  GroupAggregate  (actual time=0.361..5.210 rows=400 loops=1)
        ->  Index Only Scan using uq_listing_view_daily_viewer on listing_view_events (actual time=0.356..5.002 rows=2000)
              Index Cond: (view_day >= (CURRENT_DATE - '30 days'::interval))
              Heap Fetches: 0
```

### Product Category Rank CTE (`30d`, 1,000,000 Listings in Single Category) — `1,709.282 ms`
```text
Subquery Scan on ranked  (actual time=1553.221..1691.992 rows=1 loops=1)
  Rows Removed by Filter: 999999
  Buffers: shared hit=15965 read=22526 dirtied=7634 written=4400, temp read=17336 written=12494
  ->  WindowAgg (rows=1000000)
        ->  Sort (Sort Method: external merge Disk: 29432kB)
```
*Note: Mitigated in runtime by 60s Redis single-flight cache (`intel:v1:product:${listingId}:${timeframe}`). For >500k active listings within a single category in production, schedule a daily summary rollup table.*

---

## 6. Authenticated k6 Performance Results (`PASS` — Local Dev Environment)

**Test Environment:** `k6 v0.56.0` on local Ubuntu dev machine against single-process `node dist/src/main.js` (`PORT=3099`, `ENABLE_WORKERS=false`, `THROTTLE_LIMIT=100000`, `sleep(0.1)` per VU) backed by isolated temporary DB `deal_one_phase2_1_k6` with dedicated test buyer & test analyst accounts (zero real customer data).

**Verified Pre-Run Authenticated HTTP Statuses:**
`favorites=200`, `collections=200`, `compare=200` (and `429` after 30 req/min rate limit), `market-overview=200`, `products=200`, `audience=200`.

| Concurrency (VUs) | Total Reqs (8s) | RPS | p50 Latency | p95 Latency | p99 Latency | HTTP Error Rate | Timeout Rate | PG Active Conns | Backend CPU | Backend RSS |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **50 VUs** | 12,600 | 1,549.8/s | 13.61 ms | 31.18 ms | 37.74 ms | **0.00%** | **0.00%** | 11 | 166% | 538.1 MB |
| **100 VUs** | 18,558 | 2,240.8/s | 23.84 ms | 57.21 ms | 67.83 ms | **0.00%** | **0.00%** | 11 | 200% | 784.1 MB |
| **250 VUs** | 23,718 | 2,907.3/s | 57.41 ms | 132.93 ms | 159.07 ms | **0.00%** | **0.00%** | 11 | 233% | 975.9 MB |

- **Redis Telemetry (via `ioredis` `INFO memory` / `INFO cpu`):** `used_memory_human: 1.15M`, `used_memory_peak_human: 1.42M`, `used_cpu_sys: 4.26s`.
- **Environment Caveat:** Local single-host loopback measurements only; do not extrapolate directly to production multi-AZ capacity.

---

## 7. Redis Reliability Results (`PASS`)

Verified via `backend/src/modules/favorites/phase2-reliability.spec.ts` (4/4 Redis tests PASS):
- Temporary Redis disconnection degrades `checkRateLimit` cleanly to bounded `inMemoryRateLimits` (`max 10,000` keys) and recovers after reset/reconnection.
- `inMemoryFallback` strictly capped at `5,000` keys with expired-first eviction (and disabled completely in `NODE_ENV=production`).
- `getOrSet` single-flight coalescing (`1` factory call for parallel misses) and `delByPattern` cache invalidation verified.

---

## 8. BullMQ & Retention Reliability Results (`PASS`)

Verified via `phase2-reliability.spec.ts` + `worker.service.spec.ts` + `phase2-buyer-journey-intelligence.e2e-spec.ts`:
- BullMQ repeatable job uses deterministic `jobId: 'repeat:comparison-events-retention'` (prevents duplicates), `attempts: 3`, exponential backoff (`5000ms`), `removeOnComplete: 50`, `removeOnFail: 100`.
- Locked-interval fallback (`initLockedIntervals`) registers `worker:comparison-events-retention` with Redis lock (`600s` TTL) when BullMQ is offline; `onModuleDestroy()` clears all timers cleanly.
- Explicit UTC 180-day boundary verified (`2026-06-20` retained, `2026-06-19` deleted) in bounded `500`-row batches with `hasMore` backlog signaling.
- PostgreSQL lock timeout / DB failure on optional comparison analytics never fails buyer `POST /favorites/compare` responses.

---

## 9. Flutter Verification (`PASS`)

- `flutter analyze lib/features/buyer_journey/ lib/core/network/api_endpoints.dart`: **0 issues**.
- `flutter test test/features/buyer_journey/ test/features/favorites/ test/features/orders/`: **22/22 PASS** (Option A1 `null` unclassified mapping, optimistic rollback on API error, bidirectional `favoritesProvider` sync + `_isSyncingFromSelf` guard, 320–430px + 844x390 landscape responsive matrix, Seller Center nav regression, zero Demo Data badge).

---

## 10. Admin Web Verification (`PASS`)

- `npm test` (`vitest run`): **31/31 PASS** (11/11 test files).
- `npm run build` (`tsc -b && vite build`): **PASS** (exit 0, 2.66s).
- Verified live API integration + timeframe/category filters, explicit disclaimers (`listingViewerReach`, `PURCHASED`), unavailable metric cards (`ageCohorts`, `crossListingUniqueViewers`, viewer geo), and Commercial Operations strictly Demo-Only.

---

## 11. Hardware & Environment Limitations

- All benchmarks and k6 runs were executed on a single local Ubuntu development machine (shared CPU/RAM for Node.js, PostgreSQL, Redis, and k6).
- `redis-cli` binary is not installed on host (Redis metrics collected directly via `ioredis`).
- Staging / production-like multi-replica load tests and physical Android/iOS Flutter device E2E are `BLOCKED` in this environment.

---

## 12. Remaining Risks

1. `ANALYTICS_HMAC_SECRET` and `ANALYTICS_HMAC_KEY_VERSION` must be provisioned in staging/production secrets prior to deployment.
2. Pre-existing schema drift (`listings.moderation_notes` missing in older historical migrations) and 2 pre-existing unrelated backend unit tests (`migrate-deploy.spec.ts`, `support.service.spec.ts`) remain outside Phase 2 scope.
3. Single-category product rank CTE reaches `1.7s` cold at 1,000,000 listings in one category (cached 60s in Redis; add a daily rollup table if any single category approaches 500k active listings).

---

## 13. Production Deployment Recommendations

1. Take a verified `pg_dump -Fc` backup and confirm PITR before running `npx prisma migrate deploy`.
2. Provision dedicated `ANALYTICS_HMAC_SECRET` (32+ random bytes, separate from `JWT_ACCESS_SECRET`) and `ANALYTICS_HMAC_KEY_VERSION=1`.
3. Run separate `REDIS_CACHE_URL` and `REDIS_QUEUE_URL` instances in production so cache eviction never interferes with BullMQ queues.
4. Execute authenticated staging k6 load tests and physical mobile device E2E before full production cutover.
5. Keep Commercial Operations in Demo-Only mode until Phase 3 / commercial billing is explicitly approved.
