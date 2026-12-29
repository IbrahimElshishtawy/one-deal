# Deal One — Engineering Services Buyer Phase 6 Report
## Appointments & Inspections

**Date:** 2026-12-29  
**Branch:** `main` (base commit `4fdea35`)  
**Scope:** Phase 6 ONLY — `EngineeringAppointment` Prisma model with DB-level Double-Booking Guard, Backend Appointments Service & APIs, Flutter `EngineeringAppointmentsPage`, and Automated Tests.

---

## 1. Prisma Model & Additive Migration

- **Schema:** `backend/prisma/schema.prisma` (`npx prisma validate && npx prisma generate` passed)
- **Migration:** `backend/prisma/migrations/20261229122000_engineering_appointments/migration.sql` (NOT applied to `marketspace` or Production)
- **Double-Booking Guard:** Partial unique index `uq_eng_appointments_provider_slot_active` on `(provider_account_id, scheduled_at) WHERE status IN ('PENDING_CONFIRMATION', 'CONFIRMED', 'RESCHEDULED')` + Prisma `$transaction` conflict check.
- **Report Linkage:** `reportFileId` links completed inspection reports directly to `EngineeringProjectFile` in the Project Library.

---

## 2. Backend APIs (`/api/v1/engineering-services/appointments`)

- `GET /appointments` — paginated, status-filtered, strictly `buyerUserId === user.id` & `sectionSlug = 'services'`.
- `POST /appointments` — validates future date, prevents double-booking (`409 ConflictException`), logs `AuditLog`.
- `POST /appointments/:id/reschedule` — ownership check, new slot conflict check, `expectedVersion` concurrency guard, logs `AuditLog`.
- `POST /appointments/:id/cancel` — ownership check, requires reason, blocks cancelling `COMPLETED` appointments, logs `AuditLog`.
- `POST /appointments/:id/complete` — marks completed & optionally links `reportFileId`, logs `AuditLog`.

---

## 3. Flutter Screen & Router Wiring

- `EngineeringAppointmentsPage` wired to `RouteNames.engineeringAppointments` (`/home-services/buyer/appointments`) in `app_router.dart` with 6 status filter chips, cancel action, RTL Dark M3.

---

## 4. Verification Results

- **Backend Jest (5 suites):** **27 / 27 passed**
- **Backend Build (`npm run build`):** **Passed (0 errors)**
- **Flutter Analyze:** **0 issues**
- **Flutter Tests (Phases 1–6 + Navigation):** **32 / 32 passed**

**Stopped after Phase 6 — awaiting approval before Phase 7 (Support, Disputes & Section Settings).**
