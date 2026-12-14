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

### Task `AUTH-002`
- **Task ID**: `AUTH-002`
- **Module**: `auth` (with shared helpers in `auth-policy`)
- **Status**: `PASSED`
- **Scope**:
  1. Extracted pure `isUserBanned` and `isUserSuspended` helpers in `backend/src/modules/auth-policy/auth-policy.service.ts` and reused them in `AuthPolicyService.assertAccountCanAuthenticate` (zero duplicate status logic).
  2. Aligned `AuthPasswordService.loginWithPassword` (`backend/src/modules/auth/services/auth-password.service.ts`) `activeAccount` filtering with `AuthService.verifyOtp`: queries `accountMember` only when `sellerStatus === 'APPROVED'` and filters by `role: 'owner'`, `account.isActive: true`, `account.deletedAt: null`, `account.verificationStatus: 'approved'`.
  3. Updated `JwtStrategy.validate` (`backend/src/modules/auth/strategies/jwt.strategy.ts`) to select `moderationStatus`, `bannedAt`, and `suspendedUntil`, and enforce `ForbiddenException` (`ACCOUNT_BANNED` / `ACCOUNT_SUSPENDED`) via `isUserBanned` / `isUserSuspended` alongside `UnauthorizedException` for inactive/deleted/missing users.
  4. Created comprehensive unit test suite `backend/src/modules/auth/services/auth-password.service.spec.ts` (22 tests) and expanded `backend/src/modules/auth/strategies/jwt.strategy.spec.ts` (+6 tests for banned, suspended, expired suspension, inactive, deleted, and missing users).
- **Files changed**:
  - `backend/src/modules/auth-policy/auth-policy.service.ts`
  - `backend/src/modules/auth/services/auth-password.service.ts`
  - `backend/src/modules/auth/strategies/jwt.strategy.ts`
  - `backend/src/modules/auth/services/auth-password.service.spec.ts` (new)
  - `backend/src/modules/auth/strategies/jwt.strategy.spec.ts`
- **Tests executed**:
  - `cd backend && npx jest src/modules/auth src/modules/auth-policy src/modules/admin-auth --no-coverage`
  - `cd backend && npm run build`
  - `cd backend && npm test -- --no-coverage`
- **Test results**:
  - Targeted auth/auth-policy/admin-auth Jest run: **10 suites passed / 10 total, 103 tests passed / 103 total** (`142.778 s`)
  - `npm run build`: `exit code 0`
  - Full `npm test -- --no-coverage`: **74 suites passed / 75 total, 569 tests passed / 570 total** (`44.312 s`). The single failure is the pre-existing stale migration count assertion in `src/core/database/migrate-deploy.spec.ts` (`Expected length: 17`, `Received length: 35`).
- **Remaining issues**:
  - Pre-existing stale migration count assertion in `backend/src/core/database/migrate-deploy.spec.ts` (outside `AUTH-002` scope).
  - Pre-existing uncommitted edits in `category-hierarchy.util.ts`, `business-context.helper.ts`, and `categories.service.ts` left untouched.
- **Next task**: `AUTH-003`

### Task `AUTH-003`
- **Task ID**: `AUTH-003`
- **Module**: `auth` (`SessionService`)
- **Status**: `PASSED`
- **Scope**:
  1. Enforced ban (`isUserBanned`) and suspension (`isUserSuspended`) checks in `SessionService.rotateRefreshToken` (`backend/src/modules/auth/services/session.service.ts`), immediately revoking the session in DB, denylisting `sid` in Redis, auditing `REFRESH_TOKEN_REJECTED_BLOCKED_USER`, and rejecting with `ForbiddenException` (`ACCOUNT_BANNED` / `ACCOUNT_SUSPENDED`); also denylisting `sid` in Redis for inactive/deleted users.
  2. Added policy-aware `resolveAccessTokenTtlSeconds()` in `SessionService` and wired `denylistSessionId`, `denylistJti`, `denylistUserTokensBeforeNow`, and `denylistRawAccessToken` (fallback) to use `AuthPolicyConfig.accessTokenTtlMinutes * 60` when `ttlSeconds` is omitted so revoked tokens never outlive their Redis denylist TTL.
  3. Added 5 regression tests in `backend/src/modules/auth/services/session.service.spec.ts` covering banned/suspended/inactive refresh rotation rejection and policy-aware 60-minute denylist TTLs.
- **Files changed**:
  - `backend/src/modules/auth/services/session.service.ts`
  - `backend/src/modules/auth/services/session.service.spec.ts`
- **Tests executed**:
  - `cd backend && npx jest src/modules/auth src/modules/auth-policy src/modules/admin-auth --no-coverage`
  - `cd backend && npm run build`
  - `cd backend && npm test -- --no-coverage --maxWorkers=2`
- **Test results**:
  - Targeted auth/auth-policy/admin-auth Jest run: **10 suites passed / 10 total, 108 tests passed / 108 total** (`7.557 s`)
  - `npm run build`: `exit code 0`
  - Full `npm test -- --no-coverage --maxWorkers=2`: **74 suites passed / 75 total, 574 tests passed / 575 total** (`13.261 s`). The single failure is the pre-existing stale migration count assertion in `src/core/database/migrate-deploy.spec.ts` (`Expected length: 17`, `Received length: 35`).
- **Remaining issues**:
  - `OtpService.verifyOtp` still has a non-atomic attempt increment / consumption guard (`updateMany` does not guard `attempts < maxAttempts` and `expiresAt > now`) and `forgotPassword`/`resetPassword` do not check ban/suspension or maintenance policy (`AUTH-004`).
  - Pre-existing stale migration count assertion in `backend/src/core/database/migrate-deploy.spec.ts` (outside `AUTH-003` scope).
- **Next task**: `AUTH-004`

---

## Backlog Queue

| Task ID | Module(s) | Status | Summary |
| --- | --- | --- | --- |
| `AUTH-002` | `auth`, `auth-policy` | `PASSED` | Align `AuthPasswordService.loginWithPassword` `activeAccount` filtering with `AuthService.verifyOtp`, enforce ban/suspension checks in `JwtStrategy.validate`, and add unit tests for `AuthPasswordService`. |
| `AUTH-003` | `auth` | `PASSED` | Enforce ban/suspension checks and Redis denylisting in `SessionService.rotateRefreshToken` and make revocation denylist TTLs policy-aware (`accessTokenTtlMinutes`). |
| `AUTH-004` | `auth` | `PENDING` | Harden `OtpService.verifyOtp` atomic attempt/consumption race guards (`attempts < maxAttempts`, `expiresAt > now`) and align `forgotPassword`/`resetPassword` with ban/suspension and maintenance policy checks. |
| `ADMIN-AUTH-001` | `admin-auth` | `PENDING` | Enforce `@RequireMfa()` guard on privileged admin endpoints (`RBAC-001`) and reconcile `operations_manager` verification permissions (`RBAC-002`). |
| `WA-001` | `whatsapp`, `auth` | `PENDING` | Create independent `whatsapp` module with replaceable `IWhatsAppProvider` abstraction, QR pairing session manager, admin RBAC controls, delivery history & templates, and decouple `OtpService` from `auth/adapters/whatsapp-cloud.adapter.ts`. |
