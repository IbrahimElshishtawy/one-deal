# Deal One — Complete Hostinger & Infrastructure Purchase Checklist

> **Mode:** Pre-Purchase Planning Checklist (Nothing purchased or deployed yet).  
> **Domain:** Already purchased (excluded from new purchase list).  
> **Admin Web:** Verified as React 18 + Vite static SPA — **do NOT buy a separate Node.js/Next.js hosting plan**; deploy on Cloudflare Pages for **$0/month**.

---

## 1. Mandatory Purchases & Account Setup (Launch — Scenario 1/2)

### A. Core Compute (Hostinger)
- [ ] **Production VPS:** **1 × Hostinger KVM 4** (4 vCPU, 16 GB RAM, 200 GB NVMe, 16 TB bandwidth)
  - **OS Template:** Ubuntu 24.04 LTS (64-bit, clean OS — do not install cPanel/CyberPanel).
  - **Data Center Region:** **Germany (Frankfurt)** or **France (Paris)** (lowest latency to Egypt).
  - **Billing Option:** 24-month promo (~$12.99/mo, ~$311.76 upfront) for lowest TCO, OR 1-month (~$28.99/mo) if you prefer validating load tests before committing.
- [ ] **Staging / Load-Testing VPS:** **1 × Hostinger KVM 2** (2 vCPU, 8 GB RAM, 100 GB NVMe, 8 TB bandwidth)
  - Same region (Frankfurt/Paris), Ubuntu 24.04 LTS.
  - Used for pre-cutover Railway migration rehearsal, schema migration validation, and CI/CD staging.

### B. Edge, CDN, Object Storage & Admin SPA Hosting (Cloudflare)
- [ ] **Cloudflare Account & DNS Onboarding** (`Free` $0/mo at launch; upgrade to `Pro` $20–$25/mo in Scenario 2 for Managed WAF).
  - Point existing domain's nameservers to Cloudflare.
  - Create records: `api.<domain>` (proxied → Hostinger KVM 4 IP), `staging-api.<domain>` (proxied → KVM 2 IP), `cdn.<domain>` (R2 custom domain), `admin.<domain>` (Cloudflare Pages).
- [ ] **Cloudflare R2 Buckets** (add payment method to activate R2; 10 GB/mo free):
  - `dealone-media-prod` (public read via `cdn.<domain>`, private S3 API write, 24h lifecycle rule on `staging/` prefix).
  - `dealone-media-staging` (isolated staging media).
  - `dealone-db-backups` (**strictly private**, no public domain, versioning/retention policy for encrypted `pg_dump -Fc` backups).
- [ ] **Cloudflare Pages Project** ($0/mo): Connect `admin-web/` (`npm run build`, output `dist/`), set `VITE_API_BASE_URL=https://api.<domain>/api/v1`.

### C. Messaging, Email & Push (Egypt Production)
- [ ] **Firebase Project (FCM)** ($0/mo): Generate production service account JSON for `FIREBASE_PROJECT_ID`, `FIREBASE_CLIENT_EMAIL`, `FIREBASE_PRIVATE_KEY`.
- [ ] **Resend Account** (`Free` $0/mo at launch → `Pro` $20/mo > 3,000 emails/mo or > 100/day): Verify sending domain (`mail.<domain>`) with SPF, DKIM, and DMARC DNS records in Cloudflare.
- [ ] **Egypt Phone OTP Provider** (choose at least one before enabling Phone OTP in `NODE_ENV=production`):
  - **Meta WhatsApp Cloud API** ($0.0036/auth msg in Egypt): Complete Meta Business Verification, register WhatsApp Business number, submit `auth_otp` authentication template.
  - **SMS Misr** (~$0.0035–$0.005/SMS): Submit Egypt Commercial Register & Tax Card for Sender ID approval, purchase initial prepaid SMS bundle.

### D. Monitoring, Error Tracking & CI/CD
- [ ] **UptimeRobot** (`Free` $0/mo at launch → `Solo` $7–$9/mo for 60s checks): Monitor `https://api.<domain>/health/ready`, `https://admin.<domain>`, and SSL certificate expiry.
- [ ] **Sentry** (`Developer` $0/mo at launch → `Team` $26–$29/mo): Create projects for `deal-one-backend` and `deal-one-flutter`.
- [ ] **GitHub Actions** ($0/mo free tier): Configure repository secrets for automated testing and SSH Docker Compose deployments.

---

## 2. Software Installed on Hostinger VPS (Free / Open Source via Docker)

- [ ] Ubuntu 24.04 LTS + `ufw` firewall + `fail2ban` + unattended security upgrades + SSH key-only auth (`PasswordAuthentication no`, `PermitRootLogin no`).
- [ ] Docker Engine + Docker Compose v2 plugin.
- [ ] Nginx (`nginx:1.25-alpine`) with Cloudflare Origin TLS certificate (15-year validity, Strict SSL mode).
- [ ] PostgreSQL 16 + PostGIS (`postgis/postgis:16-3.4-alpine`) + PgBouncer (`edoburu/pgbouncer`).
- [ ] Dual Redis (`redis:7.2-alpine` — separate `redis_cache` LRU and `redis_queue` AOF `noeviction` with strong passwords).
- [ ] Prometheus + Grafana + `postgres_exporter` + `pgbouncer_exporter` + `redis_exporter` (bound strictly to `127.0.0.1`).
- [ ] `rclone` (or AWS CLI v2) + `age`/`gpg` for automated daily encrypted `pg_dump -Fc` uploads to `dealone-db-backups` on Cloudflare R2.

---

## 3. What You Do NOT Need to Buy (Explicitly Avoid)

- ❌ **Do NOT buy Kubernetes / managed K8s** — unnecessary complexity for a NestJS Modular Monolith.
- ❌ **Do NOT buy Apache Kafka / Confluent** — BullMQ on dedicated `redis_queue` covers all async workloads cleanly.
- ❌ **Do NOT buy Elasticsearch / Algolia** — PostgreSQL 16 + `pg_trgm` + PostGIS + `listing_attributes` handles <250K listings cleanly once Phase 2 fixes land.
- ❌ **Do NOT buy a separate Next.js / Vercel Pro plan for `admin-web`** — `admin-web` is a static Vite SPA that runs for **$0/mo** on Cloudflare Pages.
- ❌ **Do NOT buy Hostinger Shared Hosting or cPanel/CyberPanel licenses** — Docker Compose requires clean Ubuntu KVM VPS.
- ❌ **Do NOT buy a PostgreSQL Read Replica or multi-VPS Load Balancer at launch** — defer until measured Prometheus/k6 triggers are met (Phase 8).
- ❌ **Do NOT pay for Cloudflare Stream** unless video listings/Video Feed are actively enabled in V1.
- ❌ **Do NOT activate Paymob live credentials** until V2 payments are enabled *and* Critical Finding `C-01` is fixed.
