# Deal One — Engineering Services Buyer Phase 4 Report
## Comparison Carry-over + Engineering Projects Center, Members & Milestones

**Date:** 2026-12-29  
**Branch:** `main` (base commit `4fdea35`)  
**Scope:** Phase 4 ONLY — Closed Phase 3 Carry-over (`EngineeringComparisonPage`), Independent Engineering Projects Domain (`EngineeringProject`, `EngineeringProjectTransaction`, `EngineeringProjectMember`, `EngineeringProjectMilestone`, `EngineeringProjectMilestoneUpdate`), Backend APIs, Flutter Screens, and Automated Security & Widget Tests.

---

## 1. Carry-over Closed: Engineering Comparison

- Created `EngineeringComparisonPage` (`deal one app/lib/features/services_engineering/presentation/pages/buyer/engineering_comparison_page.dart`) wired to `RouteNames.engineeringComparison` in `app_router.dart` and `POST /api/v1/engineering-services/comparisons`.
- Supports `services`, `providers` (Engineers/Offices), and same-request `offers` with add/remove chips, compatibility error + retry, empty state, RTL Dark M3, and widget tests.

---

## 2. Prisma Models & Additive Migration (Independent from Real Estate `Project` & `SpaceProject`)

- **Schema:** `backend/prisma/schema.prisma` (validated via `npx prisma validate && npx prisma generate`)
- **Migration:** `backend/prisma/migrations/20261229120000_engineering_projects_members_milestones/migration.sql` (NOT applied to `marketspace` or Production)
- **Models & Enums Added:**
  1. `EngineeringProjectStatus` (`DRAFT`, `PLANNING`, `ACTIVE`, `ON_HOLD`, `COMPLETED`, `CANCELLED`)
  2. `EngineeringMemberStatus` (`PENDING`, `ACCEPTED`, `REJECTED`, `REVOKED`)
  3. `EngineeringMilestoneStatus` (`PENDING`, `IN_PROGRESS`, `SUBMITTED`, `UNDER_REVIEW`, `APPROVED`, `REJECTED`, `BLOCKED`, `CANCELLED`)
  4. `EngineeringProject` (`engineering_projects`) — uses extensible `projectTypeKey` & `specialtyKey`, optimistic concurrency `version`.
  5. `EngineeringProjectTransaction` (`engineering_project_transactions`) — N:M link to existing `CommerceTransaction` (`@@unique([projectId, transactionId])`).
  6. `EngineeringProjectMember` (`engineering_project_members`) — unified invitation + membership lifecycle (`PENDING -> ACCEPTED | REJECTED | REVOKED`) with `role` & `permissionsJson`.
  7. `EngineeringProjectMilestone` (`engineering_project_milestones`) — ordered milestones with `version` optimistic concurrency.
  8. `EngineeringProjectMilestoneUpdate` (`engineering_project_milestone_updates`) — immutable audit history of every milestone transition.

---

## 3. Backend API Endpoints (`/api/v1/engineering-services/projects`)

Implemented in `EngineeringProjectsService` (`backend/src/modules/engineering-services/engineering-projects.service.ts`):
- `GET /projects` — paginated (`limit <= 50`) owned or `ACCEPTED`-member engineering projects.
- `POST /projects` — create project (`sectionSlug = 'services'`).
- `GET /projects/:projectId` — owner or `ACCEPTED` member only (blocks strangers & `PENDING`/`REJECTED`/`REVOKED` invitations with `403`).
- `PATCH /projects/:projectId` — owner only, optimistic concurrency `expectedVersion` (`409` on conflict).
- `POST /projects/:projectId/transactions` — links owned `CommerceTransaction` strictly where `sectionSlug = 'services'` (blocks cross-section transactions with `400`).
- `POST /projects/:projectId/members/invite`, `POST /projects/invitations/:memberId/respond`, `DELETE /projects/:projectId/members/:memberId`.
- `POST /projects/:projectId/milestones`, `PATCH /projects/:projectId/milestones/:milestoneId/progress` (accepted member only; blocks owner direct mutation & blocks editing `APPROVED` milestones), `POST /projects/:projectId/milestones/:milestoneId/review` (owner `APPROVE`/`REJECT` with mandatory reason on reject, audit logged, does NOT auto-disburse funds).

---

## 4. Flutter Screens & Router Wiring

- `EngineeringComparisonPage` → `/home-services/buyer/comparison`
- `EngineeringProjectsPage` → `/home-services/buyer/projects` (list + create project sheet)
- `EngineeringProjectDetailPage` → project dashboard with overall progress bar, deep-links to Project Budget & Project Library, and Milestone Approve/Reject review workflow.

---

## 5. Verification Results

- **Prisma:** `npx prisma validate && npx prisma generate` → **Passed**
- **Backend Jest (`engineering-buyer.service.spec.ts` + `engineering-commerce.service.spec.ts` + `engineering-projects.service.spec.ts`):** **19 / 19 passed**
- **Backend Build (`npm run build`):** **Passed (0 errors)**
- **Flutter Analyze:** **0 issues**
- **Flutter Tests (Phase 1 + Phase 2 + Phase 3 + Phase 4 + Navigation):** **29 / 29 passed**

---

## 6. Verification Pending & Git Safety

- **Migrations Pending Isolated Test DB Runtime Verification:**
  - `20261229114000_engineering_buyer_locations_and_provider_favorites` (Phase 2)
  - `20261229120000_engineering_projects_members_milestones` (Phase 4)
  - Neither applied to `marketspace` or Production.
- **Admin RBAC (`engineering.projects.*`):** Scheduled for full Admin UI + RBAC integration in Phase 9.
- **Git Hygiene:** All 4 pre-existing local modified files remain untouched; no Commit or Push executed.

**Stopped after Phase 4 — awaiting approval before Phase 5 (Project Budget & Engineering Library).**
