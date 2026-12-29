# Deal One — Engineering Services Staging Deployment Report (Hostinger VPS)

**Date:** 2026-12-29  
**Target:** Hostinger Staging VPS (`deploy@191.45.18.113`, `/opt/deal-one/app`)  
**Public API:** `http://191.45.18.113/api/v1/engineering-services/*`  
**Local Git Branch / HEAD:** `main` @ `7e1a44e` (no Commit, Push, Reset, or Stash executed; Railway & Production untouched).

---

## 1. Server Preflight & Backup Evidence

- **Hostname:** `srv2310739` | **Disk:** `86G` free (`12%` used).
- **Database Confirmed:** `dealone_staging` (PostgreSQL 16 + PostGIS in `app-postgres-1`, healthy).
- **Pre-Deployment Backups Created:**
  - PostgreSQL Dump: `/opt/deal-one/backups/pre-eng-services-20261229.sql.gz` (`9.2M`)
  - Rollback Docker Image: `app-api:pre-eng-services-backup`
  - Config Backups: `/opt/deal-one/backups/docker-compose.staging.yml.bak` & `nginx.bak`

---

## 2. Deployment & Migrations

- **Synced Backend Source:** `rsync` transferred all new `backend/src/modules/engineering-services/`, updated `app.module.ts`, `admin-permissions.constant.ts`, `prisma/schema.prisma`, and the 5 additive migrations while excluding `.env*`, `node_modules`, and `dist`.
- **Docker Build & Restart:** `docker compose --env-file /opt/deal-one/.env.staging -f docker-compose.staging.yml build api && up -d --no-deps api` succeeded cleanly (Prisma Client generated + `nest build` 0 errors; `postgres`, `redis`, and workers untouched).
- **Applied Migrations (5 Engineering Services Additive Migrations — `72/72` up to date):**
  1. `20261229114000_engineering_buyer_locations_and_provider_favorites`
  2. `20261229120000_engineering_projects_members_milestones`
  3. `20261229121000_engineering_project_budget_and_library`
  4. `20261229122000_engineering_appointments`
  5. `20261229123000_engineering_buyer_preferences`

---

## 3. Live Public HTTP Verification (`http://191.45.18.113/api/v1/engineering-services/*`)

All 9 endpoints are live behind Nginx Reverse Proxy and guarded by `JwtAuthGuard` (`HTTP 401` without Bearer token; zero `404`/`500` errors):
- `/locations`, `/favorites`, `/transactions`, `/documents`, `/reviews`, `/projects`, `/appointments`, `/disputes`, `/preferences` → **LIVE (`HTTP 401` unauthenticated, ready for Flutter Bearer JWT)**.

---

## 4. Rollback Instructions (If Ever Needed)

```bash
ssh deploy@191.45.18.113
docker tag app-api:pre-eng-services-backup app-api:latest
cd /opt/deal-one/app && docker compose --env-file /opt/deal-one/.env.staging -f docker-compose.staging.yml up -d --no-deps --no-build api
```
(Database backup available at `/opt/deal-one/backups/pre-eng-services-20261229.sql.gz`.)
