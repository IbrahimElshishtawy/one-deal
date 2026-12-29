# Deal One — Engineering Services Buyer Phase 2 Report
## Profile, Saved Engineering Locations & 3-Tab Engineering Favorites

**Date:** 2026-12-29  
**Branch:** `main` (base commit `4fdea35`)  
**Scope:** Phase 2 ONLY — Shared Profile reuse, Saved Engineering Locations (Additive Prisma + NestJS + Flutter Google Maps CRUD), and Section-Isolated 3-Tab Engineering Favorites (Services / Engineers / Offices).

---

## 1. Git State (Before & After)

- **Pre-existing local modified files (preserved completely untouched):**
  - `deal one app/lib/features/appliances_decor/presentation/screens/home_living_cart_screen.dart`
  - `deal one app/lib/features/orders/presentation/widgets/checkout_sheet.dart`
  - `deal one app/lib/features/services_engineering/presentation/widgets/services_hero_sliver_app_bar.dart`
  - `deal one app/lib/features/space_planner/presentation/screens/space_planner_home_screen.dart`
- **No Commit, Push, Reset, or Stash executed.**

---

## 2. What Was Reused (Zero Duplication)

- **Profile & Account Security:** Reused existing `ProfileScreen` (`/home-services/buyer/profile`) and `AccountSecurityPage` (`/home-services/buyer/security`) backed by `/api/v1/users` and `/api/v1/auth/sessions` — no duplicate User model or profile backend created.
- **Listing Favorites Table:** Reused existing `Favorite` Prisma model (`favorites`) for Tab 1 (Engineering Services), adding strict server-side `sectionSlug = 'services'` category-tree validation.
- **Google Maps:** Reused existing `google_maps_flutter` integration for interactive coordinate picking in `EngineeringSavedLocationsPage`.

---

## 3. Prisma Schema & Additive Migration

- **Schema:** `backend/prisma/schema.prisma` (validated via `npx prisma validate` & `npx prisma generate`)
- **Migration:** `backend/prisma/migrations/20261229114000_engineering_buyer_locations_and_provider_favorites/migration.sql`
- **New Additive Models & Enums:**
  1. `EngineeringLocationType` (`HOME`, `OFFICE`, `PROJECT_SITE`, `WORK_SITE`, `OTHER`)
  2. `EngineeringProviderKind` (`ENGINEER`, `OFFICE`)
  3. `EngineeringSavedLocation` (`engineering_saved_locations`) — includes PostgreSQL partial unique index `uq_engineering_saved_locations_user_default` on `(user_id, section_slug) WHERE is_default = true` to guarantee at most one default location per user at the database level.
  4. `EngineeringProviderFavorite` (`engineering_provider_favorites`) — supports Tab 2 (Engineers) & Tab 3 (Offices) with `@@unique([userId, accountId])`.

---

## 4. Backend API Endpoints (`/api/v1/engineering-services`)

Module: `backend/src/modules/engineering-services/` (registered in `AppModule`, guarded by `JwtAuthGuard`):

| Method | Endpoint | Purpose & Security Enforcement |
|---|---|---|
| `GET` | `/api/v1/engineering-services/locations` | Paginated list of current user's saved locations (`sectionSlug='services'`), ordered `isDefault DESC, updatedAt DESC` |
| `POST` | `/api/v1/engineering-services/locations` | Create location with lat/lng & DTO validation; auto-defaults first location; atomic `$transaction` single-default swap |
| `PATCH` | `/api/v1/engineering-services/locations/:id` | Ownership-checked update (`userId === req.user.id`); atomic default swap |
| `POST` | `/api/v1/engineering-services/locations/:id/set-default` | Ownership-checked atomic default switch |
| `DELETE` | `/api/v1/engineering-services/locations/:id` | Ownership-checked delete; promotes next most recent location if deleted item was default |
| `GET` | `/api/v1/engineering-services/favorites?tab=services\|engineers\|offices` | Server-enforced `sectionSlug='services'`, active/published only, paginated, searchable |
| `POST` | `/api/v1/engineering-services/favorites/services/:listingId` | Rejects unpublished, suspended, deleted, or non-engineering (`real-estate`, `cars`, etc.) listings with `400` |
| `DELETE` | `/api/v1/engineering-services/favorites/services/:listingId` | Removes service favorite for current user |
| `POST` | `/api/v1/engineering-services/favorites/providers/:accountId` | Validates active account with `APPROVED` `services` section membership; auto-classifies `ENGINEER` vs `OFFICE` |
| `DELETE` | `/api/v1/engineering-services/favorites/providers/:accountId` | Removes provider favorite for current user |

---

## 5. Flutter Clean Architecture & Screens

- **Domain:** `engineering_buyer_entities.dart`, `engineering_buyer_repository.dart`
- **Data:** `engineering_buyer_remote_datasource.dart`, `engineering_buyer_repository_impl.dart`
- **Application:** `engineering_buyer_providers.dart` (`engineeringSavedLocationsProvider`, `engineeringFavoritesProvider`)
- **Presentation:**
  - `EngineeringSavedLocationsPage` (wired to `/home-services/buyer/locations`): CRUD, Google Maps pin picker, location types, default badge & toggle, delete confirmation, Loading/Empty/Error+Retry, RTL Dark M3.
  - `EngineeringFavoritesPage` (wired to `/home-services/buyer/favorites`): 3 independent tabs (`الخدمات الهندسية`, `المهندسون`, `المكاتب والشركات`), remove & open detail, Loading/Empty/Error+Retry, RTL Dark M3.

---

## 6. Verification Results

- **Prisma:** `npx prisma validate && npx prisma generate` → **Passed**
- **Backend Jest (`engineering-buyer.service.spec.ts`):** **8 / 8 passed** (IDOR blocking, atomic single-default, cross-section rejection for non-engineering listings, unpublished listing rejection, non-engineering provider rejection, `ENGINEER` vs `OFFICE` classification)
- **Backend Build (`npm run build`):** **Passed (0 errors)**
- **Flutter Analyze (9 Phase 2 files):** **No issues found! (1.8s)**
- **Flutter Tests (`engineering_buyer_phase2_test.dart` + `services_buyer_drawer_phase1_test.dart` + `engineering_services_navigation_test.dart`):** **22 / 22 passed**

---

## 7. Phase 2 Final Verification Gate (Audit Results)

### 7.1 Architectural Comparison: `Favorite` vs. `EngineeringProviderFavorite`
- **Why `EngineeringProviderFavorite` is justified (No Duplication):**
  - Existing `Favorite` (`favorites`) enforces `listing_id UUID NOT NULL REFERENCES listings(id)` and `@@unique([userId, listingId])`. It only models **Listing** favorites.
  - Modifying `favorites.listing_id` to nullable to store `account_id` would risk breaking `FavoritesService`, `BuyerCollectionsService`, and all 6 other marketplace sections.
  - **Result:** Tab 1 (`services`) **reuses `Favorite` directly** (no duplicate listing favorites table). Tabs 2 & 3 (`engineers`, `offices`) use `EngineeringProviderFavorite` (`account_id` + `provider_kind`), with zero data duplication and zero conflict with existing screens.

### 7.2 Verification Matrix

| Area | Status | Evidence / Details |
|---|---|---|
| **Prisma Schema & Client Generation** | **Verified** | `npx prisma validate && npx prisma generate` succeeded with 0 errors. |
| **Migration Status (`prisma migrate status`)** | **Not verified (DB Runtime)** | Local DB (`localhost:5432/marketspace`) has 8 pending migrations including `20261229114000_engineering_buyer_locations_and_provider_favorites`. Migration was **not** applied to live/prod DB; partial unique index `uq_engineering_saved_locations_user_default` is defined in SQL but not yet runtime-tested against PostgreSQL. |
| **Backend Ownership (IDOR) & Cross-Section Isolation** | **Verified with limitations** | 8/8 Jest unit tests pass (`engineering-buyer.service.spec.ts`) covering IDOR blocking, atomic default swap, cross-section listing rejection, unpublished rejection, and provider membership validation. Live HTTP + PostgreSQL E2E tests not yet executed. |
| **Backend Build (`npm run build`)** | **Verified** | `nest build` exited 0 with 0 TypeScript errors. |
| **Profile Reuse (No Duplicate User Model)** | **Verified** | `/home-services/buyer/profile` reuses `ProfileScreen` and `/home-services/buyer/security` reuses `AccountSecurityPage`. |
| **Flutter Saved Locations CRUD + Google Maps** | **Verified with limitations** | `flutter analyze` (0 issues) and widget tests (22/22 passed) verify CRUD, default toggle, empty/error states, and RTL. Google Maps native rendering requires device/emulator smoke test. |
| **Flutter Favorites 3-Tab Navigation (`_openItem`)** | **Verified** | Fixed in Phase 2.1: `EngineeringFavoritesPage.resolveDestination` routes `services` → `RouteNames.listingDetailFor(id)` (`/listings/:id`) and both `engineers` & `offices` → registered `RouteNames.sellerPublicProfileFor(id)` (`/sellers/:sellerId` → `SellerPublicProfilePage`). Invalid/empty `targetId` displays a localized `SnackBar` without crashing or navigating. Covered by widget tests. |
| **Git Hygiene & Protected Files** | **Verified** | All 4 pre-existing local modified files untouched; no commit/push/reset/stash performed. |

### 7.3 Phase 2.1 Update — Isolated Test DB Setup Steps (Migration Runtime Verification)
- **Redacted DB Target Found:** `backend/.env` → `postgresql://<redacted>@localhost:5432/marketspace?schema=public` (primary dev DB with 8 pending migrations). No `.env.test` or `TEST_DATABASE_URL` exists.
- **Action Taken:** Did **not** apply migrations to `marketspace` or Production.
- **How to run isolated Migration & Partial Unique Index verification safely:**
  1. Create an isolated PostgreSQL database: `createdb marketspace_test`
  2. Run migrations strictly against it: `DATABASE_URL="postgresql://<user>:<pass>@localhost:5432/marketspace_test?schema=public" npx prisma migrate deploy`
  3. Verify `uq_engineering_saved_locations_user_default` by inserting two `is_default = true` rows for the same `(user_id, 'services')` (must fail with PostgreSQL `23505` unique violation) and one `is_default = true` row for a different `user_id` (must succeed).
- **Clear Separation of Results:**
  - **Code, Static Analysis, Build & Automated Unit/Widget Tests:** **Verified** (`flutter analyze`: 0 issues; Flutter tests: **23/23 passed**; Backend Jest: **8/8 passed**; `nest build`: 0 errors; `prisma validate & generate`: passed).
  - **Live PostgreSQL Migration & Partial Unique Index Runtime:** **Not verified** (blocked on provisioning an isolated `marketspace_test` database).

Stopped after Phase 2.1 as instructed — **Phase 3 has NOT been started.**
