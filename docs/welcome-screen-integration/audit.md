# Deal One — Welcome Screen Integration Audit

**Date:** 2026-12-14  
**Scope:** Full-stack audit of `backend/` (NestJS 10 + Fastify + Prisma 5 + PostgreSQL + Redis), `admin-web/` (React 18 + Vite + TypeScript + Tailwind + React Query), and `deal one app/` (Flutter + Riverpod + GoRouter + Dio).

---

## 1. Existing Architecture Overview

| System | Root Directory | Core Stack | Entrypoints |
| --- | --- | --- | --- |
| **Backend API** | `backend/` | NestJS 10, FastifyAdapter, Prisma 5, PostgreSQL 15+, Redis (cache + queue), BullMQ, Zod, class-validator | `src/main.ts`, `src/app.module.ts` |
| **Admin Dashboard** | `admin-web/` | React 18.3, Vite 5.4, TypeScript 5.6, Tailwind CSS 3.4, TanStack React Query 5, React Router 6, React Hook Form + Zod | `src/main.tsx`, `src/App.tsx`, `src/components/AppShell.tsx` |
| **Mobile App** | `deal one app/` | Flutter (Dart 3.13+), `flutter_riverpod`, `go_router`, `dio`, `flutter_secure_storage`, `shared_preferences` | `lib/main.dart`, `lib/bootstrap/bootstrap.dart`, `lib/app/app.dart`, `lib/app/app_router.dart` |

### API Conventions & Error Handling
- **Global Prefix:** `/api/v1` (excluding health/metrics probes).
- **Success Envelope:** `TransformInterceptor` (`backend/src/core/interceptors/transform.interceptor.ts`) wraps responses in `{ "success": true, "data": <payload>, "meta"?: <pagination> }`.
- **Error Envelope:** `HttpExceptionFilter` (`backend/src/core/filters/http-exception.filter.ts`) returns `{ "success": false, "error": { "code", "message", "details", "trace_id" } }`.
- **Validation:** Global `ValidationPipe` (`whitelist: true`, `forbidNonWhitelisted: true`, `transform: true`).
- **Admin Web Client:** `admin-web/src/core/api/client.ts` unwraps `{ success: true, data }` automatically and throws `ApiClientError` on non-2xx.
- **Flutter Client:** `deal one app/lib/core/network/api_client.dart` (`DioApiClient`) maps errors via `ErrorMapper.map(error)` to typed `AppFailure` subclasses.

---

## 2. Relevant Existing Files & Modules

### Backend (`backend/`)
- **Onboarding CMS (closest existing pre-auth CMS):**
  - `src/modules/onboarding-cms/onboarding-cms.module.ts`
  - `src/modules/onboarding-cms/onboarding-cms.controller.ts`
  - `src/modules/onboarding-cms/onboarding-cms.service.ts`
  - `src/modules/onboarding-cms/dto/onboarding-cms.dto.ts`
- **Home CMS & Banners:**
  - `src/modules/home-cms/home-cms.controller.ts` & `home-cms.service.ts`
  - `src/modules/mobile-config/mobile-config.controller.ts`
- **Admin Authentication & RBAC:**
  - `src/modules/admin-auth/admin-auth.controller.ts`
  - `src/modules/admin-auth/guards/admin-jwt-auth.guard.ts`
  - `src/modules/admin-auth/guards/permissions.guard.ts`
  - `src/modules/admin-auth/decorators/permissions.decorator.ts`
  - `src/modules/admin-auth/constants/admin-permissions.constant.ts`
  - `src/modules/admin-auth/services/staff-session.service.ts`
- **Marketplace User Auth & Multi-Tenant Guards:**
  - `src/modules/auth/guards/jwt-auth.guard.ts`
  - `src/modules/auth/services/session.service.ts`
  - `src/modules/auth/guards/account-tenant.guard.ts`
- **Media & Uploads:**
  - `src/modules/media/admin-media.controller.ts`
  - `src/modules/media/media.service.ts`
  - `src/modules/media/media-integrity.util.ts`
- **Rate Limiting & Audit:**
  - `src/core/guards/rate-limit.guard.ts`
  - `src/core/security/security-audit.service.ts`

### Admin Dashboard (`admin-web/`)
- `src/App.tsx` (routes & `PagePermissionGuard`)
- `src/components/AppShell.tsx` (sidebar navigation & permission filtering)
- `src/core/api/client.ts` (fetch client, in-memory token, single-flight refresh, `uploadImage`)
- `src/core/auth/AuthContext.tsx` & `PermissionGate.tsx`
- `src/components/ui.tsx`, `DataTable.tsx`, `ImageUploadField.tsx`, `ToastContext.tsx`
- `src/features/cms-builder/OnboardingManagementPage.tsx` (existing onboarding slides editor)
- `src/features/cms-builder/HomeScreenBuilderPage.tsx` (existing home widget builder)
- `src/features/cms-builder/HomeBannersPage.tsx` (existing promo banners editor)

### Flutter Mobile App (`deal one app/`)
- `lib/bootstrap/bootstrap.dart` & `lib/app/app.dart` (startup & initial route resolution)
- `lib/app/app_router.dart` & `lib/core/routing/route_names.dart` & `route_guards.dart`
- `lib/features/auth/presentation/pages/onboarding/onboarding_page.dart` (current pre-auth screen)
- `lib/features/auth/data/repositories/onboarding_remote_repository.dart`
- `lib/core/network/api_client.dart` & `interceptors/auth_interceptor.dart`
- `lib/core/security/secure_token_provider.dart` & `lib/core/providers/core_providers.dart`
- `lib/core/cache/hybrid_cache_manager.dart` & `crash_cache_recovery_service.dart`
- `lib/shared/widgets/app_network_image.dart`

---

## 3. Existing Database Entities & Media Storage

### Relevant Prisma Models (`backend/prisma/schema.prisma`)
- `OnboardingVersion` & `OnboardingSlide` (`onboarding_versions`, `onboarding_slides`) — versioned carousel slides only (`AppConfigStatus`: `DRAFT`, `PUBLISHED`, `ARCHIVED`, `ROLLED_BACK`).
- `HomePageConfig`, `HomeWidgetDefinition`, `HomeWidgetConfig`, `HomeShortcut`, `HomePromoBanner` — home screen layout & banners.
- `AppConfigSnapshot`, `CmsItem`, `PlatformSetting`, `FeatureFlag`, `AuthPolicyConfig`.
- `Account`, `AccountMember`, `Branch` — multi-tenant seller/organization entities.
- `StaffUser`, `StaffRole`, `StaffSession`, `User`, `UserSession`, `AuditLog`.

### Media Storage
- Admin CMS uploads use `POST /api/v1/admin/media/upload?folder=<folder>` accepting raw binary `image/jpeg`, `image/png`, or `image/webp` (max 6 MB Fastify `bodyLimit`), verified with binary magic-byte inspection (`verifyMagicBytes`) and SHA-256 hashing.
- Stored in Cloudflare R2 (SigV4) in production, or local disk `public/uploads/cms/<folder>/<YYYY-MM>/<uuid>.<ext>` served at `/uploads/` in development.

---

## 4. Existing Token Lifecycle & Security Posture

### Admin Dashboard Auth (Staff)
1. **Login:** `POST /api/v1/admin/auth/login` (with optional MFA via `POST /api/v1/admin/auth/mfa/verify`).
2. **Access Token:** HS256 JWT (`aud: deal-one-admin`, 15m TTL), stored **strictly in-memory** (`inMemoryAccessToken` in `admin-web/src/core/api/client.ts`).
3. **Refresh Token:** 40-byte random hex stored as SHA-256 hash in `StaffSession` with family rotation & reuse detection; delivered via `HttpOnly`, `SameSite=Strict` cookie (`dealone_admin_rt`, path `/api/v1/admin/auth`).
4. **CSRF:** `X-Requested-With: dealone-admin-web` header enforced by `assertCsrfHeaderIfCookieUsed`.
5. **Refresh Interceptor:** Single-flight `refreshAdminAccessToken()` in `client.ts` deduplicates concurrent 401s, retries once, and triggers `onUnauthorizedCallback` → redirect to `/login` on failure.
6. **RBAC:** `AdminJwtAuthGuard` + `PermissionsGuard` (`@Permissions(...)` / `@AnyPermissions(...)`) backed by `StaffRole.permissions` (60s Redis cache + instant denylist on revocation).

### Flutter Mobile Auth (Marketplace Users)
1. **Storage:** `FlutterSecureStorage` via `SecureTokenProvider` (`secure_access_token`, `secure_refresh_token`, `secure_user_id`).
2. **Access Token:** HS256 JWT (`aud: deal-one-mobile`, 15m default TTL, dynamic via `AuthPolicyConfig`).
3. **Refresh Token:** 40-byte random hex stored hashed in `UserSession` with atomic family rotation & reuse detection (revokes full family + Redis denylist on reuse).
4. **Interceptor:** `AuthInterceptor` (`lib/core/network/interceptors/auth_interceptor.dart`) attaches Bearer token only to `trustedOrigin`, implements single-flight `_performTokenRefresh` via `Completer<String?>` using a raw `Dio` instance, enforces single retry (`extra['is_retry'] = true`), and calls `onSessionExpired` on 400/401/403 refresh failures.
5. **Public vs Protected:** No global backend auth guard — public endpoints work without Bearer tokens. `SessionRouteGuard` protects authenticated Flutter routes while keeping pre-auth and browsing routes accessible to guests.

---

## 5. Missing Functionality & Confirmed Problems

1. **No Modular Welcome Screen System:**
   - The mobile pre-auth screen (`OnboardingPage`) only renders a fixed-structure slide carousel (`OnboardingSlide`).
   - There is no normalized backend model or API for independent Welcome Screen components (Header/Logo, Hero Banner, Announcement, Promo Cards, Categories Preview, Featured Items, CTA Buttons [Login / Register / Guest], Footer, Custom Sections).
2. **No Independent Component Management in Dashboard:**
   - Administrators cannot independently create, toggle, reorder, schedule, attach media to, preview, or publish individual Welcome Screen components.
3. **Confirmed Bug — `AdminMediaController` Permissions & Folder Whitelist:**
   - `backend/src/modules/media/admin-media.controller.ts` checks `@AnyPermissions('cms.create', 'cms.update', 'mobile_config.update', 'ad_placements.update')`, whereas `ADMIN_PERMISSION_CATALOG` defines `cms.manage` and `ad_placements.manage`. Also `ALLOWED_FOLDERS` lacks `'welcome'`.
4. **Confirmed Bug — Duplicate `DioApiClient` in Flutter Bootstrap:**
   - `deal one app/lib/bootstrap/bootstrap.dart` instantiates a `DioApiClient` without `onSessionExpired`, while `apiClientProvider` in `core_providers.dart` creates a second `DioApiClient` with `onSessionExpired`.
5. **Caching & Revalidation Gap on Pre-Auth Content:**
   - `OnboardingRemoteRepository` caches raw JSON in `SharedPreferences` without ETag (`If-None-Match`) revalidation or TTL/version invalidation.
6. **Guest Access Friction:**
   - Pre-auth `OnboardingPage` has no Guest Access CTA even though guest browsing is supported and `l10n.onboardingBrowseGuest` exists.

---

## 6. Integration Risks & Mitigations

| Risk | Impact | Mitigation |
| --- | --- | --- |
| Breaking existing `/onboarding` or `OnboardingCmsModule` | Existing tests and older mobile clients fail | Keep `OnboardingCmsModule` intact; add Welcome Screen as a dedicated additive module and route (`/welcome`) with backward compatibility |
| Partial / non-atomic publishing | Mobile clients see half-edited screen | Wrap publish & rollback in Prisma `$transaction` with atomic version swap + Redis cache invalidation |
| Unpublished or admin data leaking to public API | Security / content leak | Strict public response projection returning only `PUBLISHED` version + enabled, visible, in-schedule components |
| Single component failure crashing Welcome Screen | App unusable at launch | Per-component error boundary + defensive JSON parsing + unknown-type graceful skip + image fallback |
| Concurrent admin edits overwriting each other | Lost edits | Optimistic concurrency version check (`version` field) on component updates and atomic reorder |
| Unsafe navigation targets (e.g. `javascript:` URLs) | XSS / open redirect | Strict backend DTO + Zod validation allowing only relative `/...` routes or `https://` URLs |

---

## 7. Implementation Plan

1. **Phase 2 — Backend (`backend/src/modules/welcome-screen/` + Prisma migration):**
   - Add normalized Prisma models (`WelcomeScreen`, `WelcomeScreenVersion`, `WelcomeComponent`, `WelcomeComponentMedia`, `WelcomeComponentType`).
   - Run safe additive Prisma migration on local dev DB.
   - Implement `WelcomeScreenModule`, `WelcomeScreenController`, `WelcomeComponentsController`, `WelcomeScreenService`, `WelcomeComponentsService`, DTOs & Zod per-type validators.
   - Fix `AdminMediaController` permissions and add `'welcome'` to `ALLOWED_FOLDERS`.
2. **Phase 3 — Admin Dashboard (`admin-web/src/features/welcome-screen/`):**
   - Add `/welcome-screen` route and sidebar entry under `Mobile Control`.
   - Implement independent component list (CRUD, toggle enable/visibility, DnD + arrow reorder), type-specific component editor with `ImageUploadField` (`folder="welcome"`), single-component & full-screen mobile preview, publish workflow, and version history with rollback.
3. **Phase 4 & 5 & 6 — Flutter Mobile App (`deal one app/lib/features/welcome/` + auth/cache fixes):**
   - Implement typed models, `WelcomeScreenRepository` with `HybridCacheManager` + ETag (`If-None-Match`) revalidation + offline fallback, Riverpod providers, `WelcomeComponentRegistry` with per-component error isolation, 9 independent component widgets, and `WelcomeScreenPage`.
   - Register `/welcome` public route in `AppRouter` and unify `DioApiClient` wiring in `bootstrap.dart`.
4. **Phase 7 & 8 — Testing, E2E Validation & Final Audit:**
   - Backend Jest unit & E2E tests (public access, auth/RBAC, tenant isolation, CRUD, reorder, atomic publish, validation, media security).
   - Admin Dashboard Vitest tests (loading, CRUD, reorder, upload, publish, permission gating, error handling).
   - Flutter unit & widget tests (public fetch, parsing, independent rendering, unknown type, missing image, offline cache, token refresh & concurrent 401 single-flight).
   - Live real End-to-End verification across PostgreSQL + Backend + Admin API + Flutter/HTTP flow.
   - Produce remaining docs (`architecture.md`, `data-contracts.md`, `api-specification.md`, `authentication-flow.md`, `implementation-progress.md`, `testing-report.md`, `security-report.md`, `unresolved-issues.md`).
