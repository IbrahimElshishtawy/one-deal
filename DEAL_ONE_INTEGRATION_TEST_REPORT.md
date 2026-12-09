# Deal One — End-to-End & Cross-Stack Integration Test Report

## 1. Test Scope & Environment
- **Backend**: NestJS 10 + Fastify + Prisma 5 connected to live local PostgreSQL (`marketspace-postgres:5432`) and Redis (`marketspace-redis-cache:6379`).
- **Admin Web**: React 18 + Vite + Vitest + React Testing Library (`jsdom`).
- **Mobile App**: Flutter SDK 3.13.3 (`flutter analyze` + `flutter test`).
- **Database Migration**: `20261209000001_add_onboarding_home_builder_auth_policy` applied cleanly (`npx prisma migrate deploy` + `npx prisma generate`).

## 2. Executed Verification Suites & Actual Results

### A. Backend Build & Unit Tests (`backend/`)
- `npm run build` (`nest build`): **PASS** (0 TypeScript errors).
- `npx jest src/modules/auth-policy/ src/modules/onboarding-cms/ src/modules/home-cms/ src/modules/auth/auth.service.spec.ts`:
  - **4/4 test suites passed, 31/31 tests passed**:
    - `auth-policy.service.spec.ts`: maintenance mode `503`, dynamic password policy validation, `ACCOUNT_BANNED` vs `ACCOUNT_SUSPENDED` vs `ACCOUNT_PENDING_VERIFICATION` separation, block-reason redaction, Redis cache invalidation + audit logging.
    - `onboarding-cms.service.spec.ts`: enabled-slide filtering, Redis caching, atomic publish + cache invalidation, zero-slide rejection, rollback.
    - `home-cms.service.spec.ts`: enabled-widget filtering, disabled independent widget endpoint check, multi-key Redis invalidation on publish, rollback.
    - `auth.service.spec.ts`: existing Deal One auth service suite verified with zero regressions.

### B. Live HTTP Integration Suite (Real NestJS Server + PostgreSQL + Redis)
Executed against compiled `dist/src/main.js` on `http://127.0.0.1:3099/api/v1`:
- `[PASS]` `GET /api/v1/onboarding/published` → `200 OK`, auto-seeded `version=1`, `slides=3`, `ETag="41ac1fbbfca352b933382c95ba0d6f11"`.
- `[PASS]` `GET /api/v1/onboarding/published` with `If-None-Match` → `304 Not Modified`.
- `[PASS]` `GET /api/v1/home/config` → `200 OK`, auto-seeded `version=1`, `widgets=10`, `shortcuts=8`, `banners=2` (verified zero reservation/booking widgets on Home).
- `[PASS]` `GET /api/v1/home/widgets/quick_shortcuts` → `200 OK`, `enabled=true`, `items=8`.
- `[PASS]` `GET /api/v1/auth/policy/public` → `200 OK`, `registrationEnabled=true`, `passwordPolicy.minLength=8`.
- `[PASS]` Unauthenticated requests to `/admin/auth-policy`, `/admin/onboarding/draft`, `/admin/home-builder/draft`, `/admin/home-shortcuts`, `/admin/home-banners`, and `/admin/config-history` → all rejected with `401 Unauthorized`.
- **Issue Caught & Fixed During Live Boot**: Live server boot caught missing `SecurityAuditService` / `AdminAuthModule` imports in the 4 new/updated modules (`AuthPolicyModule`, `OnboardingCmsModule`, `HomeCmsModule`, `MediaModule`), which were fixed, rebuilt, and verified green.

### C. Flutter Static Analysis & Widget/Unit Tests (`deal one app/`)
- `flutter analyze` across all 9 new/modified Flutter modules: **0 issues found**.
- `flutter test test/features/cms_auth_home_overhaul_test.dart`:
  - **8/8 tests passed**:
    - `AnimatedStatusBadge.success` animation lifecycle & completion.
    - `AnimatedStatusBadge.blocked` animation lifecycle & completion.
    - `VerificationSuccessPage` displays animated checkmark **without** `DealOneLogo` (also caught and fixed a 7.3px `Row` overflow on narrow widths by wrapping the status label in `Flexible`).
    - `AccountBlockedPage` displays animated X (`account_blocked_x_animation`), `Account Permanently Banned` badge, authorized reason, support button, and Back to Login button.
    - `AuthErrorMapper` distinguishes `accountBanned`, `accountSuspended`, `accountLocked`, `invalidCredentials`, and `pendingVerification` with structured details extraction.
    - `RemoteOnboardingConfig` parses and sorts backend slides.
    - `HomeCmsConfigModel.fallbackDefault()` includes `quick_shortcuts` and excludes reservations.
    - `HomeQuickShortcutsWidget` renders grid layout and dispatches shortcut taps accurately.

### D. Admin Web Build & Vitest Suite (`admin-web/`)
- `npm run build` (`tsc -b && vite build`): **PASS** (0 TypeScript errors, built in 3.25s).
- `npm test` (`vitest run`): **7/7 test files, 15/15 tests passed** (including all 3 new `cms-builder.test.tsx` tests for 3-pane `HomeScreenBuilderPage`, `AuthSecuritySettingsPage` load/save, and `NativeBrandingPage` native-build limitation notice, plus zero regressions in existing Admin Web tests).

## 3. Remaining Limitations & Recommended Follow-Ups
- Full authenticated Admin browser E2E (Playwright) against a seeded staff account and physical-device visual QA on Android 12+ and iOS simulators are recommended before staging/production release.
- Production `npm audit` findings (19 transitive advisories in `backend/`) should be addressed in a dedicated dependency maintenance PR.
