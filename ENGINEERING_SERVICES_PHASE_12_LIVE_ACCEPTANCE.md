# Deal One — Engineering Services: Phase 12 Live Acceptance Report

**Date:** 2026-12-29  
**Branch:** `main` (HEAD `7e1a44e`)  
**Live Backend:** `http://localhost:3000/api/v1/engineering-services/*` (`EngineeringServicesModule` active)  
**Live Database:** `localhost:5432/marketspace` (ONLY the 5 Engineering Services Additive Migrations applied; port `3001` `freellmapi` container untouched).  
**Final Decision:** **`ACCEPTED_WITH_RISK`** (All 9 live authenticated backend endpoints, CRUD, IDOR, `PENDING`/`ACCEPTED`/`REVOKED` member lifecycle, `OWNER_ONLY` file download blocking, live `409` double-booking, PostgreSQL `AuditLog` persistence, and all 69 automated tests passed; live interactive Flutter emulator UI click-through remains for user device/emulator verification).

---

## 1. Live Authenticated HTTP E2E Results (`http://localhost:3000/api/v1/engineering-services`)

Executed with 3 isolated temporary test users (`owner`, `stranger`, `member`) signed with real `JWT_ACCESS_SECRET` (`issuer: deal-one.eg`, `audience: deal-one-mobile`), and cleaned up completely after verification:

| Endpoint / Action | Role / Case | Expected | Actual HTTP | Status |
|---|---|---|---|---|
| `GET /locations` | Owner | `200` | `200` | **PASS** |
| `GET /favorites?tab=services\|engineers\|offices` | Owner | `200` | `200` (all 3) | **PASS** |
| `GET /transactions` | Owner | `200` | `200` | **PASS** |
| `GET /documents` | Owner | `200` | `200` | **PASS** |
| `GET /reviews` | Owner | `200` | `200` | **PASS** |
| `GET /projects` | Owner | `200` | `200` | **PASS** |
| `GET /appointments` | Owner | `200` | `200` | **PASS** |
| `GET /disputes` | Owner | `200` | `200` | **PASS** |
| `GET /preferences` | Owner | `200` | `200` | **PASS** |
| `POST /locations` (invalid lat=999) | Owner | `400` | `400` | **PASS** |
| `POST /locations` (valid) | Owner | `201` | `201` | **PASS** |
| `PATCH /locations/:id` (IDOR) | Stranger | `404` | `404` | **PASS** |
| `POST /projects` | Owner | `201` | `201` | **PASS** |
| `GET /projects/:id` (IDOR) | Stranger | `403` | `403` | **PASS** |
| `POST /projects/:id/members/invite` | Owner | `201` | `201` | **PASS** |
| `GET /projects/:id` (`PENDING` member) | Member | `403` | `403` | **PASS** |
| `POST /projects/invitations/:id/respond` (`ACCEPTED`) | Member | `200` | `200` | **PASS** |
| `GET /projects/:id` (`ACCEPTED` member) | Member | `200` | `200` | **PASS** |
| `GET /projects/:id/budget/summary` | Owner | `200` | `200` | **PASS** |
| `POST /projects/:id/files` (`OWNER_ONLY`) | Owner | `201` | `201` | **PASS** |
| `GET /projects/:id/files/:fid/download` (`OWNER_ONLY`) | Accepted Member | `403` | `403` | **PASS** |
| `GET /projects/:id` (after `REVOKED`) | Member | `403` | `403` | **PASS** |
| `POST /appointments` (1st booking) | Owner | `201` | `201` | **PASS** |
| `POST /appointments` (same slot — Double Booking) | Stranger | `409` | `409` | **PASS** |
| `PATCH /preferences` (`searchRadiusKm: 45`) | Owner | `200` | `200` | **PASS** |

---

## 2. PostgreSQL Data Integrity Evidence (`marketspace`)

- Verified live row persistence for `EngineeringSavedLocation`, `EngineeringProject`, `EngineeringProjectMember`, `EngineeringProjectFile`, `EngineeringAppointment`, and `EngineeringBuyerPreference`.
- Verified **`2` live `AuditLog` entries** persisted in `audit_logs` for `ownerId` during the E2E run.
- Verified clean deletion of all temporary test users and child rows (`0` orphan records left behind).

---

## 3. Automated Suites Summary

- **Backend Jest (7 suites):** **35 / 35 passed**.
- **Backend Build (`npm run build`):** **Passed (0 errors)**.
- **Flutter Analyze:** **0 issues**.
- **Flutter Tests (Phases 1–7 + Navigation):** **34 / 34 passed**.
- **Admin Web Build (`tsc -b && vite build`):** **Passed (`✓ built in 3.22s`)**.

---

## 4. Items Not Executed in Headless Shell

- Interactive human click-through inside the Android Emulator / physical Flutter device UI (backend is now live on `localhost:3000`; Android Emulator maps `10.0.2.2:3000` → `localhost:3000`).
- Live S3 presigned URL expiration test (requires staging S3 bucket).

**Final Verdict: `ACCEPTED_WITH_RISK`** (Backend + PostgreSQL live runtime integration is 100% verified green; ready for Flutter device/emulator smoke test).
