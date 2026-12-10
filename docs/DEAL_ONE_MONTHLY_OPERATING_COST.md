# Deal One — Complete Monthly Operating Cost & FinOps Assessment

> **Pricing Verification Date:** 2026-12-10  
> **Exchange Rate Used:** **1 USD = 54.19 EGP** (Central Bank of Egypt selling rate, verified 2026-12-10; buying ~54.06 EGP).  
> **Tax & Card Fee Note:** All USD provider prices below are **pre-tax list prices**. Depending on billing country and Egyptian payment card rules, **14% VAT** (where applicable) and Egyptian bank foreign-currency markup (typically 3%–5%) may apply at checkout.  
> **Exclusions (Per Scope):** Already-purchased domain renewal is excluded as a new acquisition cost; one-time engineering/deployment labor is excluded from recurring monthly operating costs.

---

## 1. Official Provider Pricing Catalog (Verified 2026-12-10)

| Service | Provider & Official Pricing URL | Required / Optional | Why Needed | Pricing Model | Promo / Monthly Rate | Initial Prepaid (24-mo / 1-mo) | Renewal Rate (Monthly Equiv.) | Usage Limits & Scaling Cost |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **KVM 2 VPS** (2 vCPU, 8 GB RAM, 100 GB NVMe, 8 TB) | Hostinger (`https://www.hostinger.com/vps-hosting`) | Optional (Staging / LB) | Dedicated Staging or Nginx LB node | Prepaid 12/24-mo or 1-mo | $8.79/mo (24-mo promo) / $14.99/mo (1-mo) | $210.96 (24-mo) or $14.99 (1-mo) | ~$14.99/mo | 8 TB transfer; upgrade to KVM 4 in hPanel |
| **KVM 4 VPS** (4 vCPU, 16 GB RAM, 200 GB NVMe, 16 TB) | Hostinger (`https://www.hostinger.com/vps-hosting`) | **Required (Launch)** | Primary Prod VPS: 2× API + Worker + Postgres + PgBouncer + Dual Redis + Nginx + Prom/Grafana | Prepaid 12/24-mo or 1-mo | $12.99/mo (24-mo promo) / $28.99/mo (1-mo) | $311.76 (24-mo) or $28.99 (1-mo) | ~$28.99/mo | 16 TB transfer; free weekly backups + 1 free 24h snapshot; upgrade to KVM 8 |
| **KVM 8 VPS** (8 vCPU, 32 GB RAM, 400 GB NVMe, 32 TB) | Hostinger (`https://www.hostinger.com/vps-hosting`) | Optional (Scale / DB) | High-traffic single node or Dedicated Postgres Primary/Replica | Prepaid 12/24-mo or 1-mo | $25.99/mo (24-mo promo) / $59.99–$73.99/mo (1-mo) | $623.76 (24-mo) or ~$59.99 (1-mo) | ~$59.99/mo *(range $49.99–$73.99 by region/term)* | 32 TB transfer; scale horizontally beyond KVM 8 |
| **Hostinger Daily Backups Add-on** | Hostinger (`https://www.hostinger.com/vps-hosting`) | Optional (R2 dumps preferred) | Full VM daily image backup (supplements, does NOT replace `pg_dump`) | Add-on per VPS | ~$3–$6/mo *(cart-dependent by tier)* | Billed with VPS term | ~$5–$8/mo | Whole-VM snapshot; does not provide Postgres PITR |
| **Cloudflare DNS / CDN / WAF / Pages** | Cloudflare (`https://www.cloudflare.com/plans/`) | **Required** | DNS, Cairo PoP CDN, DDoS, SSL, Admin Web SPA hosting (`Pages` = $0) | Tiered SaaS | Free: $0<br>Pro: $20/mo (annual) / $25/mo (monthly)<br>Business: $200/mo (annual) / $250/mo (monthly) | $0 (Free) / $240/yr (Pro) | Same as monthly/annual rate | Free = unmetered DDoS & CDN; Pro adds managed WAF & image opt; Business adds 100% SLA & custom WAF |
| **Cloudflare Load Balancing** | Cloudflare (`https://www.cloudflare.com/plans/`) | Optional (Scenario 5 HA) | Active health-checked multi-VPS failover across edge nodes | Usage-based add-on | Starts at $5/mo (2 origins, 60s checks) + $0.50/500k DNS queries | Monthly | Same | Scales per additional origin & check frequency |
| **Cloudflare R2 Object Storage** | Cloudflare (`https://developers.cloudflare.com/r2/pricing/`) | **Required** | Marketplace images, seller docs, encrypted off-site DB backups ($0 egress) | Usage-based (Free tier included) | Free: 10 GB, 1M Class A, 10M Class B.<br>Over free: $0.015/GB-mo (*$0.0185/GB-mo from Jan 1, 2027*), Class A $4.50/M, Class B $0.36/M, **Egress $0** | $0 upfront | Usage-based | Scales linearly with GB stored; zero bandwidth bill |
| **Cloudflare Stream** | Cloudflare (`https://www.cloudflare.com/products/cloudflare-stream/`) | Optional (Video Feed only) | Video listing encoding & HLS playback | Usage-based | $5/1,000 min stored + $1/1,000 min delivered *(Pro includes 100 min stored + 10k min delivered)* | $0 upfront (unless enabled) | Usage-based | Disable video uploads at V1 launch if $0 video budget desired |
| **Resend (Transactional Email)** | Resend (`https://resend.com/pricing`) | **Required** | Email verification, admin password reset, notifications | Tiered SaaS | Free: $0 (3,000/mo, 100/day)<br>Pro: $20/mo (50,000/mo, no daily cap)<br>Scale: $90/mo (100,000/mo) | $0 (Free) or $20/mo | Same | Overages $0.90/1,000 emails |
| **Firebase Cloud Messaging (FCM)** | Google Firebase (`https://firebase.google.com/pricing`) | **Required** | Mobile push notifications (Android & iOS) | Free | **$0/mo** | $0 | **$0/mo** | Unlimited push messages |
| **Egypt OTP: SMS Misr / WhatsApp Cloud API** | SMS Misr (`https://smsmisr.com`) & Meta (`https://developers.facebook.com/docs/whatsapp/pricing`) | **Required if Phone OTP enabled** | Production phone OTP delivery (`MockSmsAdapter` disabled in prod) | Pay-per-message | **WhatsApp Auth (Egypt +20):** $0.0036/msg (0–300k/mo)<br>**SMS Misr (Egypt):** ~$0.0035–$0.005/SMS (~0.20–0.40 EGP) | Prepaid bundle (SMS Misr) or post-paid card (Meta) | Same | WhatsApp drops to $0.0034 >300k/mo; SMS Misr requires Egypt Commercial Register & Tax Card |
| **Sentry (Error Tracking)** | Sentry (`https://sentry.io/pricing/`) | Recommended | Backend/Flutter exception grouping & stack traces | Tiered SaaS | Developer: $0 (5k errors/mo, 1 user)<br>Team: $26/mo (annual) / $29/mo (monthly, 50k errors) | $0 or $29/mo | Same | Metered overages beyond quota |
| **UptimeRobot (External Uptime)** | UptimeRobot (`https://uptimerobot.com/pricing/`) | **Required** | Independent external monitoring of `/health/ready` & SSL expiry | Tiered SaaS | Free: $0 (50 monitors, 5-min)<br>Solo: $7–$9/mo (60s)<br>Team: $29–$35/mo (60s, multi-user) | $0 or $9/mo | Same | Scales by monitor count & check interval |
| **GitHub Actions (CI/CD)** | GitHub (`https://github.com/pricing`) | **Required** | Automated test, build & SSH/Docker deploy | Usage-based | Free: $0 (2,000 min/mo private repos) | $0 | $0 | $0.008/min Linux overage |

---

## 2. Explicit Usage Assumptions for Variable Services (5 Scenarios)

| Parameter | S1: Early Prod | S2: Growing | S3: High Traffic | S4: Large Scale | S5: High Availability |
| :--- | :---: | :---: | :---: | :---: | :---: |
| Active Listings | 2,000 | 15,000 | 60,000 | 150,000 | 300,000 |
| R2 Media + Off-Site DB Backups Stored | 15 GB | 80 GB | 300 GB | 750 GB | 1,500 GB |
| R2 Class A / Class B Ops per Month | 0.2M / 3M | 1.5M / 15M | 5M / 50M | 12M / 120M | 25M / 250M |
| OTP Messages / Month (WhatsApp/SMS @ ~$0.004 avg) | 2,500 | 15,000 | 50,000 | 120,000 | 250,000 |
| Transactional Emails / Month | 1,500 | 10,000 | 35,000 | 80,000 | 150,000 |
| Video Listings (Cloudflare Stream) | Disabled ($0) | Optional ($0) | 1k min stored / 10k delivered | 3k min stored / 50k delivered | 5k min stored / 100k delivered |

---

## 3. Five Operating Budgets — Detailed Monthly Comparison Table

> **Dual Cost Transparency:** Hostinger VPS costs are shown at **both** the *24-Month Promotional Equivalent* AND the *Standard Renewal / 1-Month Rate* so you are never surprised at renewal. R2 storage uses the upcoming **$0.0185/GB-mo** rate (effective Jan 1, 2027) so budgets are conservative and future-proof.

| Cost Category | Scenario 1: Early Production | Scenario 2: Growing Marketplace | Scenario 3: High Traffic | Scenario 4: Large Scale | Scenario 5: High Availability |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Topology** | 1 × KVM 4 (Prod) + 1 × KVM 2 (Staging) | 1 × KVM 4 (Prod) + 1 × KVM 2 (Staging) | 1 × KVM 8 (Prod) + 1 × KVM 2 (Staging) | 1×KVM2 (LB) + 2×KVM4 (App) + 1×KVM8 (DB/Redis) + 1×KVM2 (Staging) | CF LB + 2×KVM4 (App) + 2×KVM8 (DB Pri+Rep) + 1×KVM4 (Redis/Worker) + 1×KVM2 (Staging) |
| **1. Infrastructure Subtotal (Promo / Renewal)** | **$21.78** / *$43.98* | **$21.78** / *$43.98* | **$34.78** / *$74.98* | **$69.55** / *$147.95* | **$104.73** / *$226.94* *(incl. $5 CF LB)* |
| **2. Storage Subtotal (Cloudflare R2 Media)** *(Var)* | **$0.10** *(~5 GB over free)* | **$5.35** *(70 GB + ops)* | **$37.77** *(290 GB + ops)* | **$102.77** *(740 GB + ops)* | **$225.95** *(1,490 GB + ops)* |
| **3. CDN, WAF & Video Subtotal** | **$0.00** *(CF Free)* | **$25.00** *(CF Pro monthly)* | **$35.00** *(CF Pro + Stream $10)* | **$90.00** *(CF Pro + Stream $65)* | **$325.00** *(CF Business $200 + Stream $125)* |
| **4. Email & Notifications (Resend + FCM + OTP)** *(Fixed+Var)* | **$10.00** *(Resend Free + 2.5k OTP)* | **$80.00** *(Resend Pro $20 + 15k OTP)* | **$220.00** *(Resend Pro $20 + 50k OTP)* | **$570.00** *(Resend Scale $90 + 120k OTP)* | **$1,135.00** *(Resend Scale+ $135 + 250k OTP)* |
| **5. Monitoring & Error Tracking** *(Fixed)* | **$0.00** *(Prom/Graf + Sentry Free + Uptime Free)* | **$9.00** *(Uptime Solo $9 + Sentry Free)* | **$38.00** *(Uptime Solo $9 + Sentry Team $29)* | **$64.00** *(Uptime Team $35 + Sentry Team $29)* | **$124.00** *(Uptime Team $35 + Sentry Bus. $89)* |
| **6. Off-Site Backup Subtotal (R2 DB Dumps)** *(Var)* | **$0.20** *(~10 GB encrypted dumps)* | **$0.55** *(~30 GB)* | **$1.85** *(~100 GB)* | **$4.63** *(~250 GB + WAL)* | **$9.25** *(~500 GB + WAL PITR)* |
| **7. Other External Services (CI/CD)** | **$0.00** *(GitHub Actions Free)* | **$0.00** *(GitHub Actions Free)* | **$0.00** *(GitHub Actions Free)* | **$10.00** *(Actions buffer)* | **$20.00** *(Actions buffer)* |
| **Fixed Recurring Subtotal (Promo / Renewal)** | **$21.78** / *$43.98* | **$75.78** / *$97.98* | **$122.78** / *$162.98* | **$288.55** / *$366.95* | **$628.73** / *$750.94* |
| **Variable Usage Subtotal (OTP + R2 + Stream)** | **$10.30** | **$65.90** | **$249.62** | **$652.40** | **$1,360.20** |
| **EST. MONTHLY TOTAL — Promo Equiv. (USD)** | **$32.08 / mo** | **$141.68 / mo** | **$372.40 / mo** | **$940.95 / mo** | **$1,988.93 / mo** |
| **EST. MONTHLY TOTAL — Promo Equiv. (EGP)** | **~1,738 EGP / mo** | **~7,678 EGP / mo** | **~20,180 EGP / mo** | **~50,990 EGP / mo** | **~107,780 EGP / mo** |
| **EST. MONTHLY TOTAL — Renewal Rate (USD)** | **$54.28 / mo** | **$163.88 / mo** | **$412.60 / mo** | **$1,019.35 / mo** | **$2,111.14 / mo** |
| **EST. MONTHLY TOTAL — Renewal Rate (EGP)** | **~2,941 EGP / mo** | **~8,881 EGP / mo** | **~22,359 EGP / mo** | **~55,239 EGP / mo** | **~114,403 EGP / mo** |
| **Estimated Annual Total (Renewal Rate, USD)** | **$651.36 / yr** | **$1,966.56 / yr** | **$4,951.20 / yr** | **$12,232.20 / yr** | **$25,333.68 / yr** |

> **FinOps Insight:** Notice that starting at Scenario 2–3, **Egypt OTP messaging (SMS/WhatsApp)**—not Hostinger VPS hosting—becomes the #1 variable operating cost. Enforcing strict OTP rate limits, fixing the OTP brute-force race (`H-12`), and encouraging password/biometric re-auth after initial phone verification directly saves hundreds of dollars per month.

---

## 4. "If I Pay This Every Month, Can Deal One Actually Operate as a Functioning Production Marketplace?"

| Scenario | Operational Verdict | Explicitly Included | Explicitly Excluded / Known Limitations |
| :--- | :--- | :--- | :--- |
| **Scenario 1 ($32–$54/mo)** | **YES — Fully functional Early Production marketplace.** | 2× NestJS API, Worker, Postgres 16+PostGIS, PgBouncer, Dual Redis, Nginx, Cloudflare DNS/CDN/SSL, R2 images, FCM push, Resend email, Egypt OTP, Staging VPS, Prom/Grafana, daily encrypted R2 DB backups, free uptime checks. | **Not HA (single Prod VPS SPOF);** 5-min uptime check interval; Cloudflare Free WAF only; Resend capped at 100 emails/day; Video Feed (Cloudflare Stream) disabled; RPO up to 24h (daily dump, no WAL PITR). |
| **Scenario 2 ($142–$164/mo)** | **YES — Production-ready Growing Marketplace.** | Everything in S1 + Cloudflare Pro WAF, Resend Pro (50k/mo, no daily cap), 60-second external uptime alerts, 15k OTP/mo, 80 GB R2 media. | Still a single Prod VPS SPOF (2–5 min downtime on host maintenance/upgrade); no read replica; Video Feed optional. |
| **Scenario 3 ($372–$413/mo)** | **YES — High-Traffic single-node marketplace.** | Upgraded KVM 8 (8 vCPU / 32 GB RAM), 4× API replicas, Sentry Team error tracking, Cloudflare Stream video enabled, 50k OTP/mo, 300 GB R2 media. | Single Prod VPS remains a hardware SPOF; cannot absorb 5,000–10,000 k6 VUs without multi-node split. |
| **Scenario 4 ($941–$1,019/mo)** | **YES — Large-Scale multi-node marketplace.** | Dedicated Nginx LB, 2× KVM 4 App servers, dedicated KVM 8 DB/Redis server, WireGuard private mesh, 120k OTP/mo, 750 GB R2 media. | DB VPS and Nginx LB VPS remain SPOFs (no automated DB failover yet). |
| **Scenario 5 ($1,989–$2,111/mo)** | **YES — High-Availability redundant marketplace.** | Cloudflare Load Balancing, 2× App nodes, Postgres Primary + Hot Standby Read Replica, dedicated Redis/Worker node, WAL archiving PITR, Cloudflare Business SLA, Sentry Business. | Requires disciplined DB failover runbook testing and ongoing DevOps maintenance. |

---

## 5. Final Executive Recommendation

- **Exact Hostinger Plan to Purchase Now:**
  - **Production:** **1 × Hostinger KVM 4** (4 vCPU, 16 GB RAM, 200 GB NVMe, 16 TB transfer) in **Frankfurt, Germany** (or **Paris, France**).
  - **Staging (Mandatory for safe Railway migration & k6 testing):** **1 × Hostinger KVM 2** (2 vCPU, 8 GB RAM, 100 GB NVMe) in the same region.
- **Required External Services:** Cloudflare (Free at launch → Pro as traffic grows) + **Cloudflare R2** + **Cloudflare Pages** ($0 for Admin Web SPA) + **Firebase Cloud Messaging ($0)** + **Resend (Free → Pro)** + **Meta WhatsApp Cloud API and/or SMS Misr** (for Egypt OTP) + **UptimeRobot** + **GitHub Actions ($0)**.
- **Expected Initial Upfront Payment (24-Month Promo Prepay):**
  - KVM 4 (`~$311.76`) + KVM 2 (`~$210.96`) = **~$522.72 USD (~28,326 EGP)** pre-tax upfront for 2 full years of compute *(or **~$43.98 USD / ~2,383 EGP** for Month 1 if choosing 1-month no-lock-in billing)*.
- **Recommended Monthly Production Budget:**
  - **Launch (Scenario 1):** **$32–$55 / month (~1,740–2,980 EGP/mo)**
  - **Growing (Scenario 2 — recommended steady-state operating budget once active users grow):** **$142–$165 / month (~7,680–8,940 EGP/mo)**
- **Renewal Budget (After 24-Month Term):** Budget **+$22.20/mo** (+1,203 EGP/mo) for KVM 4 + KVM 2 renewal rates.
- **Upgrade Triggers (Evidence-Driven):**
  - Upgrade KVM 4 → **KVM 8** when sustained CPU > 70% or Postgres RAM > 80% *after* Phases 1–5 backend optimizations.
  - Upgrade to **Multi-Node (Scenario 4)** when KVM 8 sustained CPU > 70% or zero-downtime host maintenance is required.
  - Add **Postgres Read Replica (Scenario 5)** only when Primary read CPU > 65% despite ≥85% Redis hit ratio.
- **Known Limitations & Remaining Uncertainties:**
  - Single production VPS (KVM 4) is **not** High Availability (host outage = downtime until restore/rebuild).
  - Final Egyptian VAT (14%) and exact Hostinger checkout promo/add-on pricing vary slightly at cart checkout.
  - SMS Misr requires Egypt Commercial Register & Tax Card approval (lead time: 1–2 weeks); Meta WhatsApp Cloud API requires Meta Business verification.
  - Exact max VU capacity on KVM 4 can only be certified after running the k6 suite in Phase 7.
