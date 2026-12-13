# Deal One — Backend Refactoring Execution Status

> Allowed statuses: `PENDING` / `IN_PROGRESS` / `BLOCKED` / `PASSED` / `FAILED`

---

## Completed & Active Tasks

### Task `AUTH-001`
- **Task ID**: `AUTH-001`
- **Module**: `auth` (plus `auth-policy` spec & `backend/package.json` toolchain alignment)
- **Status**: `PASSED`
- **Scope**:
  1. Restored `backend/package.json` and `backend/package-lock.json` from commit `95b1af7~1` (NestJS 10 / Prisma 5.22 / TypeScript 5.4) so `nest build` and `ts-jest` execute cleanly, while preserving all source/test changes from `95b1af7`.
  2. Restored `backend/src/modules/auth-policy/auth-policy.service.spec.ts` from `95b1af7~1` (it had been overwritten by `auth-policy.module.ts` content in `95b1af7`).
  3. Hardened `OtpService` (`backend/src/modules/auth/services/otp.service.ts`):
     - Updated OTP expiration window from `180`s to `300`s (5 minutes).
     - Fixed `crypto.randomInt(100000, 1000000)` upper bound so `999999` is reachable.
     - Marked OTP challenge `isConsumed = true` immediately on the 5th failed verification attempt (`attempts + 1 >= 5`) with `MAX_ATTEMPTS_EXCEEDED` audit metadata.
  4. Hardened `SessionService.createSession` (`backend/src/modules/auth/services/session.service.ts`):
     - Guarded `Array.isArray(activeSessions)` before session-limit eviction.
     - Immediately denylisted evicted session IDs in Redis (`auth:revoked:sid:<id>`) alongside DB revocation.
  5. Removed unused dead private methods (`enforcePasswordPolicy`, `dispatchSecurityEmailForUser`) from `AuthService` (`backend/src/modules/auth/auth.service.ts`).
- **Files changed**:
  - `backend/package.json`
  - `backend/package-lock.json`
  - `backend/src/modules/auth-policy/auth-policy.service.spec.ts`
  - `backend/src/modules/auth/services/otp.service.ts`
  - `backend/src/modules/auth/services/otp.service.spec.ts`
  - `backend/src/modules/auth/services/session.service.ts`
  - `backend/src/modules/auth/services/session.service.spec.ts`
  - `backend/src/modules/auth/auth.service.ts`
- **Tests executed**:
  - `cd backend && npm run build`
  - `cd backend && npx jest src/modules/auth src/modules/auth-policy src/modules/admin-auth --no-coverage`
  - `cd backend && npm test -- --no-coverage`
- **Test results**:
  - `npm run build`: `exit code 0`
  - Targeted auth/auth-policy/admin-auth Jest run: **9 suites passed / 9 total, 75 tests passed / 75 total** (`9.574 s`)
  - Full `npm test -- --no-coverage`: **73 suites passed / 74 total, 541 tests passed / 542 total** (`23.283 s`). The single failure is a pre-existing stale migration count assertion in `src/core/database/migrate-deploy.spec.ts` (`Expected length: 17`, `Received length: 35`).
- **Remaining issues**:
  - Pre-existing stale migration count assertion in `backend/src/core/database/migrate-deploy.spec.ts` (outside `AUTH-001` scope).
  - Pre-existing uncommitted edits in `category-hierarchy.util.ts`, `business-context.helper.ts`, and `categories.service.ts` left untouched.
- **Next task**: `AUTH-002`

---

## Backlog Queue

| Task ID | Module(s) | Status | Summary |
| --- | --- | --- | --- |
| `AUTH-002` | `auth` | `PENDING` | Align `AuthPasswordService.loginWithPassword` `activeAccount` filtering with `AuthService.verifyOtp`, enforce ban/suspension checks in `JwtStrategy.validate`, and add missing unit tests for `AuthPasswordService`. |
| `AUTH-003` | `admin-auth` | `PENDING` | Enforce `@RequireMfa()` guard on privileged admin endpoints (`RBAC-001`) and reconcile `operations_manager` verification permissions (`RBAC-002`). |
| `WA-001` | `whatsapp`, `auth` | `PENDING` | Create independent `whatsapp` module with replaceable `IWhatsAppProvider` abstraction, QR pairing session manager, admin RBAC controls, delivery history & templates, and decouple `OtpService` from `auth/adapters/whatsapp-cloud.adapter.ts`. |
