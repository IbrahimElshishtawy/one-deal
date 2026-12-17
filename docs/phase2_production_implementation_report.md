# Deal One — Phase 2 Production Implementation Report

**Date:** 2026-12-17  
**Status:** `VERIFIED` (Local Dev + Isolated PostgreSQL + Cross-Stack Automated Verification)  
**Audit Reference:** `phase2_integration_audit_v3.md`

---

## 1. Implemented Features (Locked Decisions Enforced)

1. **Buyer Favorites & Interest Status (Option A1):**
   - Extended existing `FavoritesModule` with nullable `favorites.interest_status` (`NULL` = `UNCLASSIFIED`) and `favorites.updated_at`.
   - Zero silent backfill: all 31 existing favorites in local dev DB remained `interest_status = NULL`, and newly created favorites start with `interest_status = NULL` until the buyer explicitly selects one of the 6 stages (`INTERESTED`, `REVIEWING`, `CONTACTED`, `SHORTLISTED`, `PURCHASED`, `NOT_INTERESTED`).
   - Added `PATCH /api/v1/favorites/:listingId/interest` (including `null` reset), `GET /api/v1/favorites/summary`, plus additive `interestStatus`, `collectionId`, and `sortBy` query filters on `GET /api/v1/favorites` while preserving all 7 existing routes and contracts.
2. **Private Buyer Notes (Dedicated `buyer_listing_notes` Table):**
   - Created schema-isolated `buyer_listing_notes` table with `CHECK (char_length(note) BETWEEN 1 AND 1000)` and `UNIQUE (user_id, listing_id)`.
   - Added `GET /api/v1/favorites/:listingId/note` and `PATCH /api/v1/favorites/:listingId/note` strictly scoped to the authenticated buyer (`user.id`).
   - Hardened `SellerCenterService.getInteractions` (`seller-center.service.ts`) from `include:` to explicit `select:`.
3. **Buyer Collections (Normalized DB-Enforced Uniqueness):**
   - Created `buyer_collections` (with `normalized_name`, `UNIQUE (user_id, normalized_name)`, and PostgreSQL `CHECK (normalized_name = lower(btrim(normalized_name)))`) and `buyer_collection_items`.
   - Implemented full CRUD under `/api/v1/favorites/collections/*` with trim + whitespace collapse + Unicode NFC + lowercase normalization matching DB constraints.
4. **Listing Comparison & HMAC Rotation Concurrency Safety:**
   - Added `POST /api/v1/favorites/compare` (2–4 distinct live listings, deduplicates input IDs before validation, returns category-specific `CategoryField` attributes + `unavailableIds`).
   - Implemented daily comparison-set deduplication in `listing_comparison_events` with keyed HMAC pseudonymization (`ANALYTICS_HMAC_SECRET`, `ANALYTICS_HMAC_KEY_VERSION`, optional `ANALYTICS_HMAC_PREVIOUS_SECRET` / `ANALYTICS_HMAC_NEXT_SECRET` via NestJS `ConfigService`, never reusing `JWT_SECRET`, never storing raw `userId`).
   - Implemented PostgreSQL transaction-level advisory locking (`pg_advisory_xact_lock` with lock key derived in-memory independent of HMAC key version + `SET LOCAL lock_timeout = '2000ms'`) so concurrent current/previous-key requests across multiple instances create **zero** duplicate daily events and never fail buyer responses if optional analytics fails.
   - Enforced Redis rate limiting (`30 req/min/user`).
   - Implemented `ComparisonEventsRetentionProcessor` in existing `WorkerModule` / `WorkerService` (BullMQ repeatable daily job) using explicit UTC cutoff (`180` days) and bounded deletion batches (`500` rows/batch).
5. **Admin Deal One Intelligence Backend (`AdminOperationsModule`):**
   - Added `AdminIntelligenceController` & `AdminIntelligenceService` guarded by `AdminJwtAuthGuard`, `PermissionsGuard`, and `@Permissions('analytics.read')` with 60s Redis `getOrSet` caching:
     - `GET /api/v1/admin/intelligence/market-overview`
     - `GET /api/v1/admin/intelligence/products`
     - `GET /api/v1/admin/intelligence/products/:listingId`
     - `GET /api/v1/admin/intelligence/audience`
   - Enforced all locked analytics accuracy rules:
     - `conversationsWithFirstMessage` strictly uses `MIN(messages.sent_at)` for buyer-authored messages falling within `[from, to]`.
     - `uniqueContactPairs` deduplicates `audit_log (CONTACT_REVEALED)` and `conversations` via SQL `UNION` on `(buyer_id, listing_id)`.
     - `listingViewerReach` explicitly labeled as sum of per-listing unique viewers; `crossListingUniqueViewers` returns `available: false`.
     - All 6 interest stages + `UNCLASSIFIED` reported separately; `interestContactRatePct`, `purchaseIntentRatePct`, and `purchasedStatusRatePct` reported separately with explicit self-reported disclaimer on `PURCHASED`.
     - `ageCohorts` returns `available: false` (never inferred).
6. **Flutter Production Integration (`deal one app/`):**
   - Added `BuyerJourneyRepository` contract, `BuyerJourneyMapper` / `BuyerCategoryCatalog` DTOs, and `BuyerJourneyRepositoryImpl` wired to existing Dio `ApiClient` + `AuthInterceptor` (single-flight token refresh).
   - Replaced mock initialization in `buyerJourneyProvider` with real async loading, error/retry, rollback on API failure, session-scoped reset on `(isAuthenticated, userId)`, preservation across Buyer/Seller capability switches, and bidirectional sync with `favoritesProvider` / `favoriteIdsProvider`.
   - Removed production `Demo Data` badge from `BuyerJourneyCenterPage`, added refresh button, supported Option A1 nullable `interestStatus` (`غير مصنف` / `Unclassified`), network image thumbnails, and fixed vertical overflow in `BuyerEmptyStateView` across 320px phones and 844x390 landscape.
7. **Admin Web Production Integration (`admin-web/`):**
   - Added typed `intelligenceApi.ts` + React Query hooks (`useMarketOverview`, `useProductIntelligenceList`, `useProductDetailIntelligence`, `useAudienceInsights`) and reusable `InterestConversionWidget` + `UnavailableMetricCard`.
   - Connected `MarketOverviewPage`, `ProductIntelligencePage`, and `AudienceInsightsPage` to real backend endpoints with loading/error/empty/retry states, EN/AR RTL/LTR support, and explicit disclaimers (`listingViewerReach`, `PURCHASED`, `ageCohorts: available: false`, `crossListingUniqueViewers: available: false`).
   - Kept `CommercialOperationsPage` strictly **DEMO-ONLY** (`isDemoOnly={true}`, zero backend calls).

---

## 2. Exact Modified & Created Files

### Backend (`backend/`)
- **Modified:**
  - `backend/prisma/schema.prisma`
  - `backend/src/modules/favorites/dto/get-favorites-query.dto.ts`
  - `backend/src/modules/favorites/favorites.service.ts`
  - `backend/src/modules/favorites/favorites.controller.ts`
  - `backend/src/modules/favorites/favorites.module.ts`
  - `backend/src/modules/seller-center/seller-center.service.ts` (explicit `select:` hardening on `getInteractions`)
  - `backend/src/modules/admin-operations/admin-operations.module.ts`
  - `backend/src/workers/worker.module.ts`
  - `backend/src/workers/worker.service.ts`
- **Created:**
  - `backend/prisma/migrations/20261217120000_add_buyer_journey_and_comparison_events/migration.sql`
  - `backend/src/modules/favorites/dto/update-interest-status.dto.ts`
  - `backend/src/modules/favorites/dto/upsert-private-note.dto.ts`
  - `backend/src/modules/favorites/dto/buyer-collection.dto.ts`
  - `backend/src/modules/favorites/dto/compare-listings.dto.ts`
  - `backend/src/modules/favorites/buyer-collections.service.ts`
  - `backend/src/modules/favorites/buyer-comparison.service.ts`
  - `backend/src/modules/favorites/buyer-journey.service.spec.ts`
  - `backend/src/modules/admin-operations/dto/admin-intelligence-query.dto.ts`
  - `backend/src/modules/admin-operations/services/admin-intelligence.service.ts`
  - `backend/src/modules/admin-operations/controllers/admin-intelligence.controller.ts`
  - `backend/src/workers/comparison-events-retention.processor.ts`
  - `backend/test/phase2-buyer-journey-intelligence.e2e-spec.ts`

### Flutter (`deal one app/`)
- **Modified:**
  - `deal one app/lib/core/network/api_endpoints.dart`
  - `deal one app/lib/features/buyer_journey/domain/entities/buyer_interest_status.dart`
  - `deal one app/lib/features/buyer_journey/domain/entities/buyer_journey_models.dart`
  - `deal one app/lib/features/buyer_journey/application/providers/buyer_journey_provider.dart`
  - `deal one app/lib/features/buyer_journey/presentation/pages/buyer_journey_center_page.dart`
  - `deal one app/lib/features/buyer_journey/presentation/widgets/buyer_overview_tab.dart`
  - `deal one app/lib/features/buyer_journey/presentation/widgets/buyer_saved_listings_tab.dart`
  - `deal one app/lib/features/buyer_journey/presentation/widgets/buyer_saved_listing_card.dart`
  - `deal one app/lib/features/buyer_journey/presentation/widgets/buyer_collections_tab.dart`
  - `deal one app/lib/features/buyer_journey/presentation/widgets/buyer_comparison_tab.dart`
  - `deal one app/lib/features/buyer_journey/presentation/widgets/buyer_journey_states.dart`
  - `deal one app/test/features/buyer_journey/buyer_journey_center_test.dart`
  - `deal one app/test/features/buyer_journey/buyer_journey_responsive_test.dart`
- **Created:**
  - `deal one app/lib/features/buyer_journey/domain/repositories/buyer_journey_repository.dart`
  - `deal one app/lib/features/buyer_journey/data/dto/buyer_journey_dtos.dart`
  - `deal one app/lib/features/buyer_journey/data/repositories/buyer_journey_repository_impl.dart`
  - `deal one app/test/features/buyer_journey/fake_buyer_journey_repository.dart`

### Admin Web (`admin-web/`)
- **Modified:**
  - `admin-web/src/features/intelligence/components/IntelligenceHeader.tsx`
  - `admin-web/src/features/intelligence/pages/MarketOverviewPage.tsx`
  - `admin-web/src/features/intelligence/pages/ProductIntelligencePage.tsx`
  - `admin-web/src/features/intelligence/pages/AudienceInsightsPage.tsx`
  - `admin-web/src/features/intelligence/pages/CommercialOperationsPage.tsx`
  - `admin-web/src/features/intelligence/data/intelligenceMockData.ts` (`formatNumber` optional locale)
  - `admin-web/src/tests/intelligence.test.tsx`
- **Created:**
  - `admin-web/src/features/intelligence/api/intelligenceApi.ts`
  - `admin-web/src/features/intelligence/components/InterestConversionWidget.tsx`

---

## 3. Migration & Database Verification

- **Migration Name:** `20261217120000_add_buyer_journey_and_comparison_events`
- **Isolated Verification DB:** `deal_one_phase2_mig_test` (localhost:5432) — all 44 migrations applied cleanly via `prisma migrate deploy`, `prisma migrate status` confirmed `Database schema is up to date!`, temp DB dropped cleanly.
- **Local Development DB:** `marketspace` (localhost:5432) — applied cleanly via `prisma migrate deploy`; verified `31` existing favorites retained with `0` non-null `interest_status` (100% Option A1 compliant).
- **Production DB:** Not touched.

---

## 4. Verification & Build Results

| Layer | Command | Result |
| --- | --- | --- |
| **Backend Build** | `cd backend && npm run build` (`nest build`) | **PASS** (exit 0) |
| **Backend Phase 2 Unit** | `npx jest src/modules/favorites/buyer-journey.service.spec.ts` | **PASS** (16/16) |
| **Backend Favorites + Seller Unit** | `npx jest src/modules/favorites/favorites.service.spec.ts src/modules/favorites/buyer-journey.service.spec.ts src/modules/seller-center/my-ads.service.spec.ts` | **PASS** (32/32) |
| **Backend Real PostgreSQL E2E & Concurrency** | `npx jest --config ./test/jest-e2e.json test/phase2-buyer-journey-intelligence.e2e-spec.ts` | **PASS** (6/6 against isolated PostgreSQL `deal_one_phase2_e2e_test`, zero mocked Prisma) |
| **Backend Full Unit Suite** | `cd backend && npm test` | **84/87 suites PASS (678/682 tests)** — 2 pre-existing unrelated failures (`core/database/migrate-deploy.spec.ts` hardcoded 17 migrations vs 44; `modules/support/support.service.spec.ts` legal CMS draft flag) |
| **Flutter Static Analysis** | `flutter analyze lib/features/buyer_journey/ lib/core/network/api_endpoints.dart` | **PASS** (0 issues) |
| **Flutter Tests** | `flutter test test/features/buyer_journey/ test/features/favorites/ test/features/orders/` | **PASS** (22/22: responsive 320–430px + landscape 844x390, DTOs, Option A1, rollback, sync, Seller Center nav, Favorites, Orders) |
| **Admin Web Tests** | `cd admin-web && npm test` (`vitest run`) | **PASS** (11/11 files, 31/31 tests) |
| **Admin Web Production Build** | `cd admin-web && npm run build` (`tsc -b && vite build`) | **PASS** (exit 0, 2.62s) |

---

## 5. Known Limitations & Remaining Risks (Verified vs. Unverified)

- **Verified:** All backend services, PostgreSQL constraints (`chk_buyer_collections_norm_canonical`, `uq_buyer_collection_user_normalized_name`, `uq_listing_comparison_daily_set`), concurrent HMAC key-rotation deduplication via `pg_advisory_xact_lock`, private note isolation across Seller Center & Admin Intelligence, 180-day UTC bounded retention, Flutter analyzer/widget/responsive/provider sync tests, and Admin Web tests + production Vite build.
- **Unverified / Environment-Dependent:**
  - Live device/emulator E2E (running Flutter mobile app on Android/iOS against a live NestJS server + live admin browser session) was not executed in this headless Linux workspace.
  - `ANALYTICS_HMAC_SECRET` and `ANALYTICS_HMAC_KEY_VERSION` must be provisioned in staging/production secrets before enabling comparison event recording in production (currently fails closed safely if unset).
  - Pre-existing schema drift noted in isolated fresh DB tests: `listings.moderation_notes` exists in `schema.prisma` and local dev DB `marketspace` but was missing in older historical migrations (outside Phase 2 scope; documented for separate drift reconciliation).
  - `user_devices` currently has `0` rows in local dev DB; `AudienceInsightsPage` handles this cleanly with an explicit empty state.
