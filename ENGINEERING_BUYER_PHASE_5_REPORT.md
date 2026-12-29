# Deal One — Engineering Services Buyer Phase 5 Report
## Engineering Project Budget & Engineering Library

**Date:** 2026-12-29  
**Branch:** `main` (base commit `4fdea35`)  
**Scope:** Phase 5 ONLY — Engineering Project Budget (estimated, agreed, paid, pending, approved additional costs, change orders with optimistic concurrency & audit log) and Engineering Library (categorized, versioned, visibility-scoped project files with MIME validation & authorized download).

---

## 1. Prisma Models & Additive Migration

- **Schema:** `backend/prisma/schema.prisma` (validated via `npx prisma validate && npx prisma generate`)
- **Migration:** `backend/prisma/migrations/20261229121000_engineering_project_budget_and_library/migration.sql` (NOT applied to `marketspace` or Production)
- **Models & Enums Added:**
  - `EngineeringProjectBudgetItem` (`engineering_project_budget_items`)
  - `EngineeringProjectChangeOrder` (`engineering_project_change_orders`) with `version` optimistic concurrency
  - `EngineeringProjectFile` (`engineering_project_files`) with `visibility` (`OWNER_ONLY`, `PROJECT_MEMBERS`, `SPECIFIC_TRANSACTION`)
  - `EngineeringProjectFileVersion` (`engineering_project_file_versions`) with `@@unique([fileId, versionNumber])`
- **Reused Without Duplication:** `TransactionAgreement` (Agreed Contracts), `TransactionPaymentIntent` (Paid & Pending Payments), `AuditLog`, and `MediaService` storage keys.

---

## 2. Backend APIs (`/api/v1/engineering-services`)

Implemented in `EngineeringBudgetService` & `EngineeringLibraryService` (guarded by `JwtAuthGuard`):
- `GET /projects/:projectId/budget/summary` — separates `originalEstimatedBudget`, `quotedItemsTotal`, `agreedContractsTotal`, `approvedAdditionalCosts`, `paidAmount`, `pendingPaymentAmount`, `remainingBalance`.
- `POST /projects/:projectId/budget/items` — owner-only budget items.
- `POST /projects/:projectId/budget/change-orders` — request additional cost / variation (audited in `AuditLog`).
- `POST /projects/:projectId/budget/change-orders/:changeOrderId/decide` — owner-only `APPROVE` / `REJECT` with `expectedVersion` (`409` on conflict) and `AuditLog`.
- `GET /projects/:projectId/files` — paginated, categorized, visibility-filtered per user role.
- `POST /projects/:projectId/files` & `POST /projects/:projectId/files/:fileId/versions` — MIME whitelist + 50 MB size limit + atomic version increment.
- `PATCH /projects/:projectId/files/:fileId/visibility` — owner-only visibility updates.
- `GET /projects/:projectId/files/:fileId/download` — strict `OWNER_ONLY`/`SPECIFIC_TRANSACTION` check + `AuditLog`.

---

## 3. Flutter Screens & Router Wiring

- `EngineeringProjectBudgetPage` (`/home-services/buyer/projects/budget` + `?projectId=...`) — replaces Phase 1 foundation stub; displays separated KPIs + change-order Approve/Reject.
- `EngineeringProjectLibraryPage` (`/home-services/buyer/projects/library` + `?projectId=...`) — replaces Phase 1 foundation stub; displays 9 engineering file categories, version badges, and visibility metadata.

---

## 4. Verification Results

- **Prisma:** `npx prisma validate && npx prisma generate` → **Passed**
- **Backend Jest (4 suites):** **23 / 23 passed** (including financial separation, non-owner change-order rejection, concurrency `409`, dangerous MIME rejection, and `OWNER_ONLY` file download blocking)
- **Backend Build (`npm run build`):** **Passed (0 errors)**
- **Flutter Analyze:** **0 issues**
- **Flutter Tests (Phase 1 + Phase 2 + Phase 3 + Phase 4 + Phase 5 + Navigation):** **31 / 31 passed**

---

## 5. Verification Pending & Git Safety

- **Migrations Pending Isolated Test DB Runtime Verification:** Phase 2, Phase 4, and Phase 5 additive migrations (none applied to `marketspace` or Production).
- **Git Hygiene:** All 4 pre-existing local modified files untouched; no Commit or Push executed.

**Stopped after Phase 5 — awaiting approval before Phase 6 (Appointments & Inspections).**
