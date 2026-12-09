# Deal One — Dynamic Onboarding Management Report

## 1. What Existed Before
- Onboarding was hardcoded in `deal one app/lib/features/auth/presentation/widgets/onboarding/onboarding_slide_data.dart` (3 fixed slides) using procedural `CustomPaint` scenes (`onboarding_illustration.dart`) with no real photography, no backend API, and no Admin Dashboard management interface.

## 2. What Was Changed
- **Database & Backend (`backend/src/modules/onboarding-cms/`)**:
  - Added `onboarding_versions` and `onboarding_slides` tables via additive Prisma migration `20261209000001_add_onboarding_home_builder_auth_policy`.
  - Auto-seeds v1 `PUBLISHED` onboarding with 3 high-resolution bilingual slides if empty.
  - Added Redis-cached (`cms:onboarding:published`, 300s TTL) + `ETag`/`304 Not Modified` public endpoint `GET /api/v1/onboarding/published` filtering enabled slides within their `startsAt`/`endsAt` schedule.
  - Added Admin CRUD, drag-and-drop reordering, atomic `$transaction` publish, unpublish, and version rollback endpoints — all invalidating Redis immediately and logging to `SecurityAuditService`.
  - Added `POST /api/v1/admin/media/upload` with magic-bytes & MIME validation (`image/jpeg`, `image/png`, `image/webp`, max 5 MB), storing images in Cloudflare R2 (or local static `/uploads/cms/onboarding/...` in dev) — never storing binaries in PostgreSQL.
- **Flutter Mobile App (`deal one app/`)**:
  - Added `RemoteOnboardingConfig` / `RemoteOnboardingSlide` typed models, `OnboardingRemoteRepository` (`SharedPreferences` JSON cache + offline fallback), and `publishedOnboardingProvider`.
  - Created `OnboardingBackgroundView` rendering full-bleed real images via `AppNetworkImage` with configurable `BoxFit`, `Alignment`, and multi-stop readability gradient overlays, falling back gracefully to `OnboardingIllustration` when offline.
  - Refactored `OnboardingPage` to render dynamic slide counts, Skip/Next/Get Started/Custom Route actions, smooth `PageView` transitions, and contrast-safe Skip pill backdrop.
- **Admin Dashboard (`admin-web/`)**:
  - Built `OnboardingManagementPage` (`/onboarding-cms`) with slide CRUD modal, real image upload (`ImageUploadField`), drag-and-drop sorting, enable/disable toggle, scheduling, EN/AR fields, overlay color/opacity sliders, live EN/AR mobile phone preview, publish modal, and one-click version rollback.

## 3. Files Created & Modified
- **Backend**:
  - `backend/prisma/schema.prisma`
  - `backend/prisma/migrations/20261209000001_add_onboarding_home_builder_auth_policy/migration.sql`
  - `backend/src/modules/onboarding-cms/{dto/onboarding-cms.dto.ts,onboarding-cms.service.ts,onboarding-cms.controller.ts,onboarding-cms.module.ts,onboarding-cms.service.spec.ts}`
  - `backend/src/modules/media/{admin-media.controller.ts,media.service.ts,media.module.ts}`
  - `backend/src/main.ts`, `backend/src/app.module.ts`
- **Flutter**:
  - `deal one app/lib/features/auth/domain/entities/onboarding_config.dart`
  - `deal one app/lib/features/auth/data/repositories/onboarding_remote_repository.dart`
  - `deal one app/lib/features/auth/presentation/widgets/onboarding/onboarding_background_view.dart`
  - `deal one app/lib/features/auth/presentation/pages/onboarding/onboarding_page.dart`
  - `deal one app/lib/core/network/api_endpoints.dart`
- **Admin Web**:
  - `admin-web/src/components/ImageUploadField.tsx`
  - `admin-web/src/features/cms-builder/OnboardingManagementPage.tsx`
  - `admin-web/src/core/api/client.ts`

## 4. API Endpoints
- Public: `GET /api/v1/onboarding/published` (ETag + 304)
- Admin (`mobile_config.read` / `update` / `publish`):
  - `GET /api/v1/admin/onboarding/versions`
  - `GET /api/v1/admin/onboarding/draft`
  - `GET /api/v1/admin/onboarding/versions/:id`
  - `POST /api/v1/admin/onboarding/draft/slides`
  - `PATCH /api/v1/admin/onboarding/draft/slides/:slideId`
  - `DELETE /api/v1/admin/onboarding/draft/slides/:slideId`
  - `PUT /api/v1/admin/onboarding/draft/reorder`
  - `POST /api/v1/admin/onboarding/draft/publish`
  - `POST /api/v1/admin/onboarding/versions/:id/unpublish`
  - `POST /api/v1/admin/onboarding/versions/:id/rollback`
  - `POST /api/v1/admin/media/upload?folder=onboarding`

## 5. Tests Executed & Results
- Backend Jest (`onboarding-cms.service.spec.ts`): **4/4 passed** (enabled-slide filtering, Redis caching, atomic publish + cache invalidation, empty-draft rejection, rollback).
- Flutter (`cms_auth_home_overhaul_test.dart`): `RemoteOnboardingConfig` parsing & sorting **passed**.
- Live HTTP integration test against PostgreSQL + Redis: `GET /api/v1/onboarding/published` returned `200` with 3 seeded slides + ETag, and `304 Not Modified` on `If-None-Match`.

## 6. Remaining Limitations & Known Risks
- Default seeded onboarding slides reference Unsplash URLs until an admin uploads branded Deal One imagery to Cloudflare R2 / storage.
- In production, `R2_ACCOUNT_ID`, `R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY`, and `R2_PUBLIC_DOMAIN` must be configured so uploaded images are served from CDN rather than local container disk.
