# Deal One — Appliances & Decor Product Discovery & Daily Engagement Development Report

> **Scope**: Production-safe transformation of the Appliances & Decor (`home-appliances`) vertical into a Pinterest-inspired Product Discovery & Daily Engagement platform with zero regressions and zero destructive migrations.

---

## 1. Current Architecture (Baseline)
- **Backend (`backend/`)**: NestJS 10 + Fastify + Prisma 5 + PostgreSQL + Redis (`/api/v1`). Appliances & Decor public endpoints live in `CommerceOperationsModule` (`PublicElectronicsDecorController`) alongside `ListingsModule` and `HomeModule`.
- **Mobile App (`deal one app/`)**: Flutter + Riverpod + GoRouter + Dio + `cached_network_image`. Section home lives in `lib/features/appliances_decor/presentation/pages/appliances_decor_home_page.dart`, sharing `DealOneSectionBottomNav`, `DealOneSearchBar`, `FavoriteHeartButton`, and `ListingDetailScreen`.
- **Isolation**: `home-appliances` is isolated from `real-estate`, `services`, `cars`, `fashion`, and `building-materials` via hierarchical `Category` trees (`resolveCategoryDescendantIds`).

## 2. Existing Features Preserved (Zero Regression)
- Global Bottom Navigation (`DealOneSectionBottomNav`) and Drawer (`AppliancesDrawer`).
- Role-aware Buyer / Seller mode (`appliancesModeOverrideProvider`, `accountCapabilitiesProvider`) and Seller Pending Orders alert strip.
- Server-driven quick categories (`electronicsDecorConfigProvider`) and filter sheet (`showServerDrivenFilterSheet`).
- Existing Search (`RouteNames.search`), Favorites (`FavoriteHeartButton`), Product Details (`ListingDetailScreen`), Cart, Purchase Requests, Seller Center, and Real Estate flows.
- Guest access behavior and existing auth guards.

## 3. UX Problems Found in Baseline
1. Uniform fixed-height grid (`baseMainAxisExtent: 265`) felt like a static catalog rather than a visual discovery experience.
2. Feed ordering relied only on `refreshedAt desc` without multi-signal discovery ranking or sponsored/organic separation.
3. No daily engagement hooks (Daily Discoveries, Trending Products, New Arrivals) to encourage habitual daily visits.
4. No dynamic Editorial Collections strip/detail flow with Masonry browsing and sharing.
5. No "منتجات ممكن تعجبك" (Similar Products) section on Product Details.

## 4. New Experience Architecture
Ordered, uncluttered vertical flow on `AppliancesDecorHomePage`:
1. **Header & Search** (`_AppliancesHomeAppBar` + `DealOneSearchBar`)
2. **Personalized Discovery Entry** (`PersonalizedDiscoveryBar` — privacy-respecting opt-in toggle + reset)
3. **Category Navigation & Quick Filters** (Backend-driven chips + New / Used / Deals / Warranty)
4. **Featured Editorial Collections** (`EditorialCollectionsStrip` → `EditorialCollectionDetailPage`)
5. **Trending Discoveries** (`DiscoveryHighlightsStrip` — real engagement signals)
6. **Daily Discoveries** (`DiscoveryHighlightsStrip` — deterministic daily rotation)
7. **Pinterest-Inspired Masonry Product Feed** (`DiscoveryMasonryGrid` with infinite cursor pagination)
8. **Recently Viewed** (`RecentlyViewedSectionWidget`)

## 5. Components Developed (Implemented)
- **Models & Data**:
  - `deal one app/lib/features/appliances_decor/discovery/domain/models/appliances_discovery_models.dart`
  - `deal one app/lib/features/appliances_decor/discovery/data/repositories/appliances_discovery_repository.dart`
- **State & Personalization**:
  - `deal one app/lib/features/appliances_decor/discovery/application/providers/appliances_discovery_providers.dart` (`AppliancesDiscoveryController`, `DiscoveryPreferencesController`, `CollectionDetailsController`, `dailyHighlightsProvider`, `editorialCollectionsProvider`, `similarAppliancesProductsProvider`)
- **UI Widgets & Pages**:
  - `DiscoveryMasonryGrid` & `DiscoveryMasonrySkeleton` (responsive 2/3/4 columns, zero external dependencies)
  - `DiscoveryMasonryProductCard` (natural aspect ratios, independent Favorite button, explicit Sponsored badge, long-press quick actions: View Details, Discover Similar sheet, Share)
  - `EditorialCollectionsStrip` & `EditorialCollectionDetailPage` (dynamic collection page with Masonry Grid, cursor pagination, and Share)
  - `DiscoveryHighlightsStrip` & `PersonalizedDiscoveryBar`
  - `SimilarAppliancesSection` ("منتجات ممكن تعجبك" integrated into `ListingDetailScreen`)

## 6. Backend Changes (Implemented)
- Added `AppliancesDiscoveryService` (`backend/src/modules/commerce-operations/appliances-discovery.service.ts`) registered in `CommerceOperationsModule`.
- **Zero database migrations**: reuses existing `Listing`, `Category`, `ListingMedia`, and Admin-managed `RoomCategory` tables.
- **MVP Multi-Signal Ranking (`computeDiscoveryScore`)**:
  - Category relevance (0–20) + consented user interest boost (0–12)
  - Product completeness (0–15: description, brand, attributes)
  - Media quality & count (0–15)
  - Smooth recency decay `20 / (1 + ageDays / 14)` (0–20 — older quality items never vanish)
  - Genuine engagement `log1p(favorites) * 3.5 + log1p(views) * 1.2` (0–15)
  - Real discount relevance when `originalPrice > price` (0–15)
  - Explicit `isSponsored` flag separated from organic score.
- **Redis Caching**: Versioned via `listings:feed:ver` so seller publish/edit/delete invalidates discovery caches automatically.

## 7. API Changes (Additive Only — No Breaking Changes)
Under `/api/v1/marketplace/electronics-decor`:
- `GET /discovery` — Ranked discovery feed with `subcategorySlug`, `q`, `condition`, `minPrice`, `maxPrice`, `hasDiscount`, `hasWarranty`, `governorateId`, `cityId`, `preferredCategories`, `cursor`, `limit`.
- `GET /daily-highlights` — Deduplicated `dailyDiscoveries`, `trendingProducts`, and `newArrivals`.
- `GET /collections` — Active Admin-managed editorial collections.
- `GET /collections/:slug` — Dynamic collection details with cursor-paginated ranked products.
- `GET /products/:id/similar` — Similar products strictly isolated to `home-appliances`.

## 8. Performance Measurements & Safeguards
- **Scroll restoration**: `PageStorageKey('appliances_decor_discovery_scroll')` + persistent `appliancesDiscoveryControllerProvider`.
- **Pagination**: Base64url cursor `{ score, id }` with client & server deduplication and `isLoadingMore` in-flight guard; prefetch triggered at `420px` before scroll end.
- **Image delivery**: `AppNetworkImage` with `cached_network_image` and `ImageVariantSize.smallCard` / `mediumCard`.
- **Zero full-page reloads** on Favorite toggle (isolated via `FavoriteHeartButton` Riverpod state).
- **Redis TTL**: 60s versioned cache on discovery & daily highlights endpoints.

## 9. Security & Data Isolation Checks
- All queries enforce `publicationStatus: 'published'`, `moderationStatus: 'approved'`, `availabilityStatus: 'available'`, `deletedAt: null`, and `categoryId: { in: appliancesIds }`.
- Foreign subcategory slugs (e.g., `real-estate-villas`) return empty results instead of leaking other verticals.
- `getSimilarProducts` verifies the target listing belongs to `home-appliances`; non-appliances IDs return `[]`.
- Personalization is opt-in, stored locally via `SharedPreferences`, and can be toggled off or reset at any time.

## 10. Tests & Verification Results
- **Backend Jest (`appliances-discovery.service.spec.ts`)**: 7/7 tests passing (ranking, recency decay, section isolation, cursor pagination without duplicates, similar products isolation, deduplicated daily highlights, preferredCategories boost).
- **Backend Build**: `npm run build` (`nest build`) passes with exit code 0.
- **Flutter Unit & Widget Tests (`appliances_discovery_test.dart`)**: 3/3 tests passing (RTL Masonry rendering, sponsored/discount badges, card tap, Editorial Collections strip, controller cursor pagination & deduplication & error handling).
- **Flutter Analyze**: `0 issues` across all new and modified files.

## 11. Known Limitations
- Image natural aspect ratio reads `ListingMedia.metadata.width / height` when populated; legacy uploads without dimension metadata use a deterministic aspect-ratio preset per product ID.
- Candidate pool for in-memory MVP ranking is bounded to 250 recent items per filter query for predictable latency.

## 12. Deferred Improvements (Not Implemented Yet)
- Storing `width` and `height` automatically in `ListingMedia.metadata` during seller image upload.
- Dedicated Admin UI screen for curating Editorial Collections beyond existing `RoomCategory` management.
- Profile/Release-mode frame-timing benchmarks on physical Android/iOS devices.

---

## 13. Future Development Roadmap (Proposed — Not Yet Implemented)
1. **Better Personalization**: Server-side consented interest profiles combining favorites, product dwell time, and search history with privacy controls.
2. **Advanced Collections**: Multi-rule dynamic collections (budget tiers, seasonal home prep, room makeover kits) scheduled from Admin CMS.
3. **Seller Discovery**: Curated showroom spotlights, verified store follow/updates, and seller quality scorecards.
4. **Engagement Analytics**: Privacy-safe impression/click/save funnel telemetry to measure discovery CTR and daily return rate.
5. **Discovery Ranking Optimization**: Precomputed materialized ranking scores in PostgreSQL + A/B experimentation framework.
6. **More Efficient Media Delivery**: Automatic WebP/AVIF thumbnail generation with exact aspect-ratio metadata and progressive blurhash placeholders.
