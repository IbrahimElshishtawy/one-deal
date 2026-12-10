# Deal One — Production Architecture & Hostinger VPS Evaluation

> **Design Priority:** Production reliability, performance, scalability, security, data integrity, and operational stability first; cost second.  
> **Primary Hosting Provider:** Hostinger KVM VPS (wherever technically appropriate) paired with Cloudflare (DNS/CDN/WAF/R2/Pages) and Egypt-capable messaging providers.

---

## 1. Hostinger VPS Plan Evaluation (Verified 2026-12-10)

All Hostinger KVM VPS tiers run on **AMD EPYC CPUs**, **NVMe SSD storage**, **1 Gbps network port**, full KVM virtualization (Docker & Docker Compose fully supported on Ubuntu 24.04 LTS), dedicated IPv4, built-in network DDoS protection, free weekly automated backups, and 1 free manual snapshot (auto-expires after 24 hours).

| Plan | vCPU | RAM | NVMe | Transfer | Best Data Centers for Egypt | Verdict for Deal One |
| :--- | :---: | :---: | :---: | :---: | :--- | :--- |
| **KVM 2** | 2 | 8 GB | 100 GB | 8 TB | Frankfurt (DE) / Paris (FR) / Netherlands (NL) | **Insufficient for production all-in-one.** 2 vCPUs bottleneck under concurrent Argon2 auth + Postgres queries + BullMQ workers + Nginx TLS. Acceptable only for **Staging** or a dedicated **Nginx/API edge node**. |
| **KVM 4** | 4 | 16 GB | 200 GB | 16 TB | Frankfurt (DE) / Paris (FR) / Netherlands (NL) | **Recommended Launch Baseline (Early Production & Growing Marketplace).** Cleanly runs 2 stateless NestJS API containers, 1 Worker, Nginx, PgBouncer, PostgreSQL 16 + PostGIS, Dual Redis, and lightweight Prometheus/Grafana with headroom. |
| **KVM 8** | 8 | 32 GB | 400 GB | 32 TB | Frankfurt (DE) / Paris (FR) / Netherlands (NL) | **Recommended for High-Traffic Single-Node (Scenario 3)** or as a **Dedicated PostgreSQL Primary** in Multi-Node (Scenarios 4–5). |

### Critical Hostinger Operational Policies to Account For
- **Data Center Selection for Egypt:** Hostinger does not have a Cairo data center. **Germany (Frankfurt)** or **France (Paris)** provides the lowest latency to Egypt (~45–65 ms RTT over Mediterranean subsea cables), while **Cloudflare's Cairo PoP** terminates TLS and serves all R2 images/static assets locally in Egypt (<15 ms).
- **Billing Model:** Promotional pricing requires 12- or 24-month prepayment; 1-month billing is available at higher renewal-equivalent rates.
- **Snapshots & Backups:** Free manual snapshots hold only **1 snapshot at a time** and **expire after 24 hours**—never rely on snapshots as a backup strategy. Weekly backups have a 7-day RPO (unacceptable for a live marketplace); off-site automated daily `pg_dump -Fc` backups to Cloudflare R2 are mandatory.
- **Upgrades:** Hostinger allows upward VPS plan upgrades (e.g., KVM 4 → KVM 8) via hPanel with brief reboot downtime (~2–5 minutes). Downgrades are not seamless and require migration.
- **No Native Cloud Load Balancer or Managed DB:** Multi-node architectures (Scenarios 4–5) use Cloudflare Load Balancing or a dedicated Nginx/HAProxy edge VPS.

---

## 2. Service-by-Service Resource Consumption Estimate (KVM 4: 4 vCPU / 16 GB RAM)

| Docker Service | RAM Limit | Typical Active RAM | CPU Allocation | Why Needed (Evidence-Backed) |
| :--- | :---: | :---: | :---: | :--- |
| **Nginx Reverse Proxy** | 256 MB | 60–120 MB | 0.25 vCPU | TLS termination, `least_conn` load balancing, unbuffered SSE proxy, edge rate limiting |
| **NestJS API × 2 replicas** (`ENABLE_WORKERS=false`) | 2 × 1.5 GB = 3.0 GB | 700 MB – 1.4 GB | 1.5 vCPU | Stateless horizontal concurrency + zero-downtime rolling restarts + Argon2 native RAM headroom |
| **Dedicated Worker × 1** (`ENABLE_WORKERS=true`) | 1.0 GB | 250–500 MB | 0.5 vCPU | Isolates BullMQ cron jobs, push campaigns, outbox publishing, and view-counter flushes from HTTP latency |
| **PgBouncer** (`transaction` mode) | 128 MB | 20–40 MB | 0.1 vCPU | Multiplexes API/Worker Prisma pools onto bounded Postgres backend connections (prevents pool exhaustion) |
| **PostgreSQL 16 + PostGIS** | 6.0 GB | 3.5–5.5 GB (`shared_buffers=2GB`, OS page cache) | 1.25 vCPU | Primary relational, PostGIS spatial, and normalized attribute search engine |
| **Redis Cache** (`allkeys-lru`) | 768 MB (`maxmemory 512mb`) | 200–512 MB | 0.15 vCPU | Hot home/search/detail cache-aside, auth `MGET`, rate limits, shared SSE Pub/Sub, view counter buffer |
| **Redis Queue** (`AOF`, `noeviction`) | 768 MB (`maxmemory 512mb`) | 50–200 MB | 0.1 vCPU | Isolated durable BullMQ queue storage (never evicted by cache pressure) |
| **Prometheus + Grafana + Exporters** | 1.0 GB | 400–700 MB | 0.15 vCPU | Metrics scraping (15d retention), DB/PgBouncer/Redis/Queue dashboards & alerting |
| **Ubuntu OS + Docker Overhead** | ~1.5 GB | ~800 MB | — | Kernel, page cache, `ufw`, `fail2ban`, backup scripts |
| **Total Allocated / Headroom** | **~14.4 GB** | **~6.2 – 9.8 GB** | **~4.0 vCPU** | Leaves ~6 GB free OS buffer/cache + burst headroom on **KVM 4 (16 GB)** |

---

## 3. Architecture Topologies Comparison (A, B, C, D)

| Topology | Hostinger Composition | Pros | Cons / Failure Domains | When to Adopt |
| :--- | :--- | :--- | :--- | :--- |
| **A. Single VPS (All-in-One)** | 1 × **KVM 4** (or **KVM 8** for high traffic) | Simplest operations, lowest latency (loopback Docker network), lowest cost, supports 2–4 API replicas via Nginx | **Single Point of Failure (SPOF):** VPS host failure or reboot takes down API + DB simultaneously; DB and API share CPU/NVMe | **Launch & Growth (Scenarios 1–3)** — optimal until sustained CPU > 70% or HA SLA is required |
| **B. Separate App & DB Servers** | 1 × **KVM 4** (Nginx + API + Worker + Redis) + 1 × **KVM 4/8** (Postgres + PgBouncer) | Isolates database RAM/NVMe I/O from API/Argon2 CPU spikes; independent DB scaling | Two SPOFs (App VPS or DB VPS outage still causes downtime); adds ~1–2 ms private/WireGuard network hop | **Transition step** when Postgres NVMe/RAM saturates on single KVM 8 |
| **C. Multi-App + Dedicated DB & Redis** | 1 × **KVM 2** (Nginx LB) + 2 × **KVM 4** (API + Worker) + 1 × **KVM 8** (Postgres + PgBouncer + Dual Redis) | Eliminates API single-node failure; horizontal API scaling for 2,000–5,000+ VUs; zero-downtime app host maintenance | DB VPS and Nginx LB VPS remain SPOFs; requires WireGuard private mesh + CI multi-host deploy | **Large Scale (Scenario 4)** when single-node API CPU saturates |
| **D. Multi-Node HA + Replication** | Cloudflare Load Balancer + 2 × **KVM 4** (Nginx + API) + 2 × **KVM 8** (Postgres Primary + Streaming Hot Standby Replica) + 1 × **KVM 4** (Redis + Dedicated Workers + Monitoring) | Survives any single API node failure; read replica offloads heavy search/analytics; fast manual/automated DB failover (RTO < 15 min) | Higher operational complexity (replication lag monitoring, failover runbooks, split-brain prevention) and higher monthly cost | **High Availability (Scenario 5)** once revenue & SLA justify multi-node redundancy |

---

## 4. Recommended Production Architecture (Launch → Growth)

```mermaid
flowchart LR
    Flutter["Flutter Mobile App (Egypt)"] --> CF["Cloudflare (DNS / WAF / CDN / Cairo PoP)"]
    Admin["Admin Web SPA (React 18 + Vite)"] --> CFPages["Cloudflare Pages ($0/mo)"]
    CFPages --> CF
    CF -->|"Images / Media ($0 Egress)"| R2["Cloudflare R2 + Stream"]
    CF -->|"HTTPS / TLS 1.3"| Nginx["Nginx (Hostinger KVM 4 — Frankfurt)"]

    subgraph VPS["Hostinger KVM 4 (Ubuntu 24.04 + Docker Compose, Internal dealone-net)"]
        Nginx -->|"least_conn + keepalive"| API1["NestJS API #1"]
        Nginx -->|"least_conn + keepalive"| API2["NestJS API #2"]
        API1 & API2 --> PgB["PgBouncer (Transaction Mode)"]
        API1 & API2 --> RC["Redis Cache (LRU, Auth)"]
        API1 & API2 --> RQ["Redis Queue (AOF, noeviction)"]
        Worker["Dedicated Worker (BullMQ)"] --> PgB & RC & RQ
        PgB --> PG["PostgreSQL 16 + PostGIS"]
        Prom["Prometheus + Exporters"] --> API1 & API2 & Worker & PgB & PG & RC & RQ
        Graf["Grafana (127.0.0.1 SSH Tunnel)"] --> Prom
    end

    Worker -->|"Push / Email / OTP"| Ext["FCM / Resend / SMS Misr / WhatsApp"]
    PG -->|"Daily pg_dump -Fc + SHA256"| R2B["Cloudflare R2 Backup Bucket (Encrypted)"]
```

### Key Architectural Decisions & Justifications
1. **Why Cloudflare R2 Instead of Local VPS Disk for Images:** Storing marketplace images on Hostinger NVMe breaks horizontal scaling across multiple API containers, fills the 200 GB VPS disk quickly (100k listings × 6 images × 500 KB ≈ 300 GB), burns VPS bandwidth, and loses media on disk failure. R2 provides S3-compatible presigned uploads, **10 GB free**, **$0.015/GB-mo** ($0.0185/GB-mo from Jan 2027), and **$0 egress** behind Cloudflare's Cairo PoP.
2. **Why Dual Redis Is Justified:** Verified in the audit: (a) `SearchService`, `HomeService`, and `ListingsService` repeatedly execute expensive relational/trigram/PostGIS queries that cache cleanly for 15–60s; (b) `RateLimitGuard` requires atomic cross-replica counters; (c) SSE chat requires a single shared Pub/Sub channel across API replicas; (d) BullMQ requires `noeviction` + AOF persistence that must never share memory policy with an LRU cache.
3. **Why PgBouncer Is Justified:** Multiple NestJS API containers + Worker + Prisma pools can easily exceed PostgreSQL's optimal active backend count during traffic spikes; PgBouncer in `transaction` mode caps active Postgres backends at 40 while accepting 1,000 client connections.
4. **Why Admin Web Belongs on Cloudflare Pages ($0/mo):** `admin-web/` is a static Vite/React 18 SPA. Hosting it on Cloudflare Pages removes static asset load from the VPS and gives automatic Git-based deploys and global CDN caching at zero cost.
5. **Security Boundaries:**
   - Only Nginx ports `80` and `443` (restricted to Cloudflare IP ranges via `ufw` once proxied) + hardened SSH (key-only, non-root, `fail2ban`) are exposed on the VPS.
   - PostgreSQL (`5432`), PgBouncer (`6432`), Redis (`6379`/`6380`), Prometheus (`9090`), and Grafana (`3002`) bind strictly to the private Docker network or `127.0.0.1`.
   - All secrets live in a root-owned `0600` `.env.production` file (never in git or `docker-compose.yml`).
   - All uploaded images require signed `content-length`, magic-byte verification, and strict MIME allowlist (`image/jpeg`, `image/png`, `image/webp`); SVG/HTML uploads are blocked.
