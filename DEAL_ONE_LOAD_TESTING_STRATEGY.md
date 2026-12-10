# Deal One — Reproducible k6 Load, Stress, Spike & Soak Testing Strategy

> **Evidence Rule:** Never claim a traffic capacity (e.g., "supports 10,000 VUs") without actual measured k6 runs and correlated Prometheus/PostgreSQL/Redis telemetry on the target hardware.  
> **Production Safety Rule:** **NEVER** execute load, stress, spike, or soak tests against the production database, production Redis, production R2 bucket, or live SMS/FCM/Paymob gateways.

---

## 1. Current Baseline Assessment

An audit of `backend_tests/performance/locustfile.py` (26 lines) reveals that the existing Locust script is **outdated and non-representative**:
- Targets legacy/non-existent paths (`/explore/feed` instead of `/api/v1/home`).
- Uses snake_case query params (`category_slug`, `radius_km`, `sort_by=nearest`) instead of the actual camelCase API contract (`categorySlug`, `radiusKm`, `sort=nearest`).
- Uses an outdated slug (`appliances-decor` instead of `home-appliances`).
- Lacks authenticated flows, listing details, dynamic filters, seller dashboards, favorites, chat/SSE, and listing creation.

**Decision:** Replace it with a reproducible, version-controlled **k6** suite under `load-tests/k6/` (keeping `backend_tests/` Pytest functional/security suites intact).

---

## 2. Proposed k6 Suite Structure (`load-tests/k6/`)

```text
load-tests/k6/
├── config/
│   ├── env.js                 # BASE_URL, TEST_USERS_CSV, SLA thresholds
│   └── categories.js          # All 6 Deal One verticals + realistic Arabic/English filter payloads
├── lib/
│   ├── auth.js                # Pre-seeded test user pool login & JWT token cache
│   └── checks.js              # Envelope assertions ({ success: true, data }) + custom Trend metrics
├── workloads/
│   ├── browse_home.js         # /home, /home/config, /home/widgets/:key, /ad-placements/:slotKey
│   ├── search_filter.js       # 6-category search, Arabic keyword, dynamic filters, facets, geo radius
│   ├── listing_detail.js      # /listings/:id, /categories/:id/products, /locations/governorates
│   ├── authenticated_user.js  # /favorites toggle, /seller-center/dashboard, /chat send & poll
│   └── sse_chat.js            # Long-lived SSE connection test for /conversations/stream
├── scenarios/
│   ├── normal.js              # Tiered steady-state load (100 / 500 / 1,000 / 5,000 / 10,000 VUs)
│   ├── stress.js              # Ramp until breaking point to find saturation knee
│   ├── spike.js               # Sudden 10x burst (e.g., Ramadan / push-campaign traffic spike)
│   └── soak.js                # 6–24h sustained load to expose memory/connection/Redis leaks
└── run-tier.sh                # Wrapper exporting Prometheus remote-write / JSON summary
```

---

## 3. Realistic Deal One Marketplace Traffic Mix

Weights mirror an active classifieds marketplace across all **6 Deal One verticals**:

| Flow | Traffic Weight | Target Endpoints | Categories / Parameters Exercised |
| :--- | :---: | :--- | :--- |
| **Homepage & CMS Feed** | 25% | `GET /api/v1/home`, `/home/config`, `/home/widgets/featured_listings`, `/ad-placements/home_feed_inline` | Egypt governorates (Cairo, Giza, Alexandria), Arabic & English |
| **Advanced Search & Filters** | 30% | `GET /api/v1/search`, `/search/suggestions`, `/filters/config` | **All 6 verticals:**<br>1. `real-estate` (`rooms`, `area_sqm`, `price_per_sqm_asc`, PostGIS radius)<br>2. `cars` (`brand`, `year>=2018`, `year_desc`, `mileage_asc`, facets)<br>3. `building-materials` (`unit_of_measure`, `wholesale_available`, `price_asc`)<br>4. `home-appliances` (`brand`, `energy_efficiency`, `furniture` vs `refrigerators-freezers`)<br>5. `fashion` (`size`, `color` array filters, `most_favorited`, `most_viewed`)<br>6. `services` (`experience_years`, `emergency_service`, `experience_desc`) |
| **Category Browsing** | 15% | `GET /api/v1/categories`, `/categories/home-sections`, `/categories/:id/products` | Deep category hierarchy + pagination (`page=1..5`) |
| **Listing Details** | 18% | `GET /api/v1/listings/:id` | Mix of hot/viral listings (Zipf distribution: 20% of listings get 80% of views) + long-tail |
| **Authenticated Buyer/Seller** | 10% | `POST /listings/:id/favorite`, `GET /seller-center/dashboard`, `GET /conversations`, `POST /conversations/:id/messages`, `POST /listings` (draft) | Pre-seeded pool of 1,000+ test users with rotated JWTs (rate-limit aware) |
| **SSE Chat Connections** | 2% | `GET /api/v1/conversations/stream` | Long-lived concurrent streams verifying shared Redis Pub/Sub scalability |

---

## 4. Progressive Concurrency Tiers & Test Profiles

### 4.1 Progressive VU Ladder

| Tier | Target VUs | Purpose | Load Generator Requirements |
| :--- | :---: | :--- | :--- |
| **Tier 1** | **100 VUs** | Baseline sanity check & single-instance profiling | Single local or staging runner (2 vCPU, 2 GB RAM) |
| **Tier 2** | **500 VUs** | Normal daytime production load validation | Dedicated load-gen VM (4 vCPU, 4 GB RAM, `ulimit -n 65535`) |
| **Tier 3** | **1,000 VUs** | Peak evening / campaign load on single Hostinger VPS | Dedicated load-gen VM (4–8 vCPU, 8 GB RAM, ephemeral ports `1024–65535`) |
| **Tier 4** | **5,000 VUs** | High-scale marketplace stress & multi-replica validation | **Distributed k6** (2–4 load-gen VMs) to avoid client-side TCP port/CPU saturation |
| **Tier 5** | **10,000 VUs** | Upper-bound architectural capacity & multi-server trigger validation | **Distributed k6** (4–8 load-gen VMs) + multi-node target cluster (Phase 8) |

> **Important Note on 5,000–10,000 VUs:** Running 5K–10K VUs from a single machine or from the *same* Hostinger VPS hosting the backend will invalidate results due to client-side CPU contention and TCP ephemeral port exhaustion. Always run k6 from separate load-generator host(s) on a low-latency network.

### 4.2 Four Mandatory Test Profiles (k6 `stages` Templates)

1. **Normal Load (`scenarios/normal.js`):**
   - Parameterized by `TARGET_VUS` (`100`, `500`, `1000`, `5000`, `10000`).
   - Ramp up `2m` → Steady state `10m` → Ramp down `1m`.
   - Realistic user think time (`sleep(1 + Math.random() * 3)`).
2. **Stress Test (`scenarios/stress.js`):**
   - Step-ladder ramp: `100 → 500 → 1,000 → 2,500 → 5,000 → 10,000` VUs (each step held `3m`) to identify the exact saturation knee (CPU, PgBouncer pool wait, Redis latency, or Nginx worker limit) and verify graceful degradation + recovery after ramp-down.
3. **Spike Test (`scenarios/spike.js`):**
   - Baseline `200 VUs (2m)` → Sudden 10x surge to `2,000 VUs (15s ramp, hold 3m)` → Drop back to `200 VUs (3m)`.
   - Validates cache stampede protection (single-flight locking), Nginx burst handling, PgBouncer reserve pool, and zero cascading crashes.
4. **Soak / Endurance Test (`scenarios/soak.js`):**
   - Sustained `500–1,000 VUs` for **6 to 24 hours**.
   - Specifically detects: Node.js V8/native (Argon2) memory leaks, unbounded `MetricsService` cardinality growth, `redis_queue` BullMQ completed-job accumulation, PostgreSQL table/index bloat, and stale DB/Redis connections.

---

## 5. Telemetry & SLO Acceptance Gates

Every test run must record **all 8 metrics** from k6 + Prometheus/Grafana into a timestamped report (`load-tests/reports/<date>_<tier>_<profile>.md`):

| Metric | Collection Source | Target SLO (Normal Load) | Red Flag / Fail Threshold |
| :--- | :--- | :--- | :--- |
| **Requests/sec (RPS)** | k6 `http_reqs` & Nginx access logs | Recorded per tier (no fabricated target) | Unexpected drop > 15% under steady VUs |
| **P50 Latency** | k6 `http_req_duration{p(50)}` | `< 80 ms` (cached reads), `< 150 ms` (writes) | `> 200 ms` |
| **P95 Latency** | k6 `http_req_duration{p(95)}` | `< 250 ms` (home/detail), `< 400 ms` (complex search) | `> 800 ms` |
| **P99 Latency** | k6 `http_req_duration{p(99)}` | `< 600 ms` | `> 1,500 ms` |
| **Error Rate (%)** | k6 `http_req_failed` (excl. intentional `429` tests) | `< 0.1%` (Normal), `< 1.0%` (Spike) | `>= 1.0%` (Normal) or any `5xx` storm |
| **CPU & RAM** | Host `node_exporter` / `docker stats` | `< 75%` CPU, flat RSS over soak | `> 90%` sustained CPU or monotonic RAM growth |
| **DB Connection Utilization** | `pgbouncer_exporter` (`cl_waiting`, `sv_active`) + `pg_stat_activity` | `< 75%` pool utilization, `cl_waiting = 0` | Sustained `cl_waiting > 0` or `pool_timeout` errors |
| **Redis Hit Ratio & Clients** | `redis_exporter` (`keyspace_hits / (hits + misses)`) | `>= 85%` hit ratio on browse/search; `connected_clients` flat | `< 60%` hit ratio or linear client growth with SSE VUs |
| **Queue Processing Latency** | BullMQ worker Prometheus histogram & waiting count | `< 2s` P95 job wait time; `failed = 0` | Monotonically growing waiting queue or `OOM` |

---

## 6. Isolated Staging Environment & Data Hygiene Checklist

Before running any k6 tier:
1. **Isolated Infrastructure:** Dedicated staging/perf Hostinger VPS (or Docker Compose staging host) with its own PostgreSQL, Redis Cache, and Redis Queue instances—zero shared credentials with production.
2. **Realistic Dataset Scale:** Seed at least **50,000–100,000 synthetic listings** distributed across all 6 Deal One categories, 105 subcategories, and 27 Egypt governorates (plus ~300,000 `listing_attributes` rows and 1,000 synthetic test accounts) so PostgreSQL query plans reflect real production cardinality—not 1,000-row toy tables.
3. **External Gateway Stubbing:** Point SMS/WhatsApp OTP, FCM Push, Resend Email, and Paymob to mock/no-op adapters (`ENABLE_MOCK_GATEWAYS=true` in staging) so load tests never send real SMS/emails/pushes or hit external rate limits.
4. **Rate-Limit Test Mode:** Use a dedicated load-test IP allowlist or test-header bypass *only* in the isolated staging environment when measuring raw backend throughput; run a separate rate-limit validation test with limits enabled to verify `429` enforcement.
5. **Post-Run Cleanup:** Reset synthetic write artifacts (draft listings, test messages, favorites) between tiers so every tier starts from an identical baseline state.
