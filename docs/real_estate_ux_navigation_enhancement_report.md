# Deal One — Real Estate UX & Navigation Enhancement Report

**Date:** 2026-12-18  
**Scope:** Real Estate & Lands section (`real-estate`) in Deal One Flutter app + minimal backward-compatible `GET /video-feed` scoping on NestJS backend.

---

## 1. Inspected Files

- `deal one app/lib/features/real_estate/presentation/pages/real_estate_home_page.dart`
- `deal one app/lib/features/real_estate/presentation/pages/real_estate_reels_page.dart`
- `deal one app/lib/features/real_estate/presentation/pages/request_inspection_page.dart`
- `deal one app/lib/features/real_estate/presentation/widgets/real_estate_header.dart`
- `deal one app/lib/features/real_estate/presentation/widgets/real_estate_feed_chrome.dart`
- `deal one app/lib/features/real_estate/presentation/widgets/property_card.dart`
- `deal one app/lib/features/real_estate/presentation/widgets/reel_overlay_controls.dart`
- `deal one app/lib/features/real_estate/presentation/providers/real_estate_view_mode_provider.dart`
- `deal one app/lib/features/real_estate/presentation/providers/reels_providers.dart`
- `deal one app/lib/features/real_estate/data/repositories/reels_repository.dart`
- `deal one app/lib/features/real_estate/domain/entities/reel_item_entity.dart`
- `deal one app/lib/core/navigation/config/deal_one_navigation_tokens.dart`
- `deal one app/lib/core/navigation/config/section_navigation_registry.dart`
- `deal one app/lib/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart`
- `deal one app/lib/core/navigation/presentation/widgets/deal_one_curved_nav_bar.dart`
- `deal one app/lib/core/navigation/drawer/config/categories/real_estate_drawer.dart`
- `deal one app/lib/core/marketplace/section_home_controller.dart`
- `deal one app/lib/core/marketplace/section_home_repository.dart`
- `deal one app/lib/core/marketplace/section_home_models.dart`
- `deal one app/lib/core/design_system/server_driven_filter_sheet.dart`
- `deal one app/lib/core/routing/route_names.dart`
- `deal one app/lib/app/app_router.dart`
- `deal one app/lib/features/listings/domain/entities/listing_entity.dart`
- `deal one app/lib/features/listings/presentation/widgets/location_selector_sheet.dart`
- `deal one app/lib/features/live_viewings/presentation/widgets/viewing_filter_widget.dart`
- `deal one app/lib/features/live_viewings/presentation/widgets/seller_viewings_tab.dart`
- `deal one app/lib/features/purchase_requests/presentation/widgets/purchase_request_sheet.dart`
- `backend/src/modules/video/video.controller.ts`
- `backend/src/modules/video/video.service.ts`
- `backend/src/modules/listings/dto/filter-listings.dto.ts`
- `backend/prisma/schema.prisma` (`Listing`, `Project`, `Category`, `Area`)

## 2. Modified Files

- `deal one app/lib/features/real_estate/presentation/widgets/real_estate_header.dart`
  - Removed duplicate map button from search row.
  - Expanded search field and kept `Icons.tune` filter button with active filter badge (`real_estate_filter_badge`), hidden when `activeFilterCount == 0`.
  - Added Explore shortcut button (`real_estate_explore_button`) in the header.
- `deal one app/lib/features/real_estate/presentation/pages/real_estate_home_page.dart`
  - Wired `showRealEstateAdvancedSearchSheet` and replaced hardcoded bottom padding with `DealOneBottomNavTokens.safeScrollBottomPadding(context)`.
- `deal one app/lib/features/real_estate/presentation/pages/real_estate_reels_page.dart`
  - Extracted reusable `RealEstateReelsFeedView` used by both standalone `RealEstateReelsPage` and Explore Tab A.
  - Added scoped bottom-nav hiding (`real_estate_reels_standalone`), app lifecycle pause/resume, `isActive` pause/resume, quick property details bottom sheet, and inspection booking integration.
- `deal one app/lib/features/real_estate/presentation/widgets/reel_overlay_controls.dart`
  - Updated RTL overlay layout (bottom-start info + end action rail: Quick Details, Book Inspection, Chat, Favorite, Share).
  - Wrapped bottom section in `Expanded` + `Align` + `SingleChildScrollView(reverse: true)` to eliminate vertical overflow on small screens (`320x568`).
- `deal one app/lib/features/real_estate/domain/entities/reel_item_entity.dart`
  - Added optional `areaName`, `listingKind`, `categorySlug`, `categoryNameAr`, `categoryNameEn`, `isRent`, `areaSqm`, and normalized `streamUid`.
- `deal one app/lib/features/real_estate/data/repositories/reels_repository.dart`
  - Added optional `categorySlug` query param and safe parsing for new fields.
- `deal one app/lib/features/real_estate/presentation/providers/reels_providers.dart`
  - Scoped Reels feed requests to `categorySlug: 'real-estate'` with `mounted` checks and cursor deduplication.
- `deal one app/lib/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart`
  - Animated bottom navigation visibility via `isBottomNavVisibleProvider` using `AnimatedSlide`, `AnimatedOpacity`, and `IgnorePointer`.
- `deal one app/lib/core/navigation/config/deal_one_navigation_tokens.dart`
  - Added `safeScrollBottomPadding(BuildContext context)`.
- `deal one app/lib/core/navigation/drawer/config/categories/real_estate_drawer.dart`
  - Added Explore tool entry and pointed Companies & Developers to `/real-estate/explore?tab=projects`.
- `deal one app/lib/core/marketplace/section_home_repository.dart`
  - JSON-encoded `attributes` filter parameter to match backend `FilterListingsDto`.
- `deal one app/lib/core/design_system/server_driven_filter_sheet.dart`
- `deal one app/lib/features/listings/presentation/widgets/location_selector_sheet.dart`
- `deal one app/lib/features/live_viewings/presentation/widgets/viewing_filter_widget.dart`
- `deal one app/lib/features/live_viewings/presentation/widgets/seller_viewings_tab.dart`
- `deal one app/lib/features/purchase_requests/presentation/widgets/purchase_request_sheet.dart`
  - Hardened with `useRootNavigator: true`, `isScrollControlled: true`, and `useSafeArea: true`.
- `deal one app/lib/core/routing/route_names.dart` & `deal one app/lib/app/app_router.dart`
  - Registered `/real-estate/explore` (`realEstateExplore`) with optional `?tab=reels|projects|deals`.
- `backend/src/modules/video/video.controller.ts` & `backend/src/modules/video/video.service.ts`
  - Added optional `categorySlug` query param to `GET /video-feed` (backward compatible, additive fields only: `currency`, `listingKind`, `categorySlug`, `categoryNameAr`, `categoryNameEn`, `areaName`, `attributes`).
- `deal one app/test/features/real_estate/real_estate_buyer_refactor_test.dart`
  - Updated assertions for removed duplicate map button and new Advanced Search sheet title.

## 3. New Files

- `deal one app/lib/features/real_estate/presentation/widgets/real_estate_advanced_search_sheet.dart`
- `deal one app/lib/features/real_estate/presentation/widgets/reel_quick_property_details_sheet.dart`
- `deal one app/lib/features/real_estate/presentation/pages/real_estate_explore_page.dart`
- `deal one app/lib/features/real_estate/presentation/widgets/real_estate_projects_tab.dart`
- `deal one app/lib/features/real_estate/presentation/widgets/real_estate_deals_tab.dart`
- `deal one app/lib/features/real_estate/domain/models/real_estate_explore_models.dart`
- `deal one app/lib/features/real_estate/presentation/providers/real_estate_explore_provider.dart`
- `deal one app/lib/core/navigation/providers/bottom_nav_visibility_provider.dart`
- `deal one app/test/features/real_estate/real_estate_explore_and_advanced_search_test.dart`

## 4. Advanced Search Implementation

- Opened with `showModalBottomSheet(useRootNavigator: true, isScrollControlled: true, useSafeArea: true)`.
- Supports Operation Type (All / Sale / Rent), Property Type (Apartments / Villas / Lands / Shops / Office), Location (Governorate / City), Price Range (`RangeSlider` + Min/Max fields with validation), Bedrooms, Bathrooms, Finishing Level, Payment Method (when declared in `filterConfig`), Amenities (Furnished + server boolean fields), and Sort.
- Conditional UI: selecting **Lands** hides and clears rooms, bathrooms, finishing, and furnished fields.
- Debounced live count (`350ms`) with request cancellation via `CancelToken`, sticky bottom CTA displaying real server count (`عرض X عقار مطابق`), and sticky Reset button.
- Note: area range (`min_area_sqm`/`max_area_sqm`) and district (`area_id`) filters are intentionally omitted from the request payload because backend `FilterListingsDto` only supports exact-match attribute filters.

## 5. Explore Screen & Tabs

- `RealEstateExplorePage` hosts 3 persistent segmented tabs via `IndexedStack`:
  1. **Reels (`جولات فيديو`)** — full-screen vertical discovery feed; hides floating bottom nav.
  2. **Projects & Developers (`مشاريع ومطورين`)** — shows floating bottom nav.
  3. **Hot Deals (`عروض لقطة`)** — shows floating bottom nav.

## 6. Real Estate Reels

- Reuses existing `ReelsRepository` / `GET /video-feed` with `categorySlug=real-estate` and cursor pagination.
- Single active reel playback tracking with `PageView.builder`, lifecycle pause/resume, and pause on tab switch.
- Full integration with Favorites, Seller Chat, Inspection Booking (`RequestInspectionPage`), Phone Reveal, Share, and Quick Property Details bottom sheet (preserves current reel index).

## 7. Projects & Developers

- Displays **verified** developers only (`isVerified == true`).
- Computes **Area Price Guide** strictly from live sale listings with valid `price > 0` and `area_sqm > 0` (never invents prices or trend percentages).
- Tapping an area card applies the area search filter on Real Estate Home and navigates to `/real-estate`.
- Project cards display payment plans only when real `down_payment` or `installment_years` attributes exist.

## 8. Hot Deals

- Strict data integrity:
  - Discount percentage and struck-through original price shown only when `original_price > price > 0`.
  - Below-market badge requires at least 2 real reference listings in the same area and price/m² < 92% of area average.
  - Immediate delivery requires explicit real delivery status attribute.
  - Quick filters dynamically show only filters that match at least one loaded deal.

## 9. Floating Navigation Stability

- Replaced uncontrolled boolean visibility with scoped lock tokens in `BottomNavVisibilityController` (`isBottomNavVisibleProvider`).
- Both Explore Reels tab (`real_estate_explore_reels`) and standalone Reels route (`real_estate_reels_standalone`) hide the bar while active and reliably release their lock on tab switch or dispose.
- `DealOneSectionBottomNav` animates hide/show with `AnimatedSlide` + `AnimatedOpacity` + `IgnorePointer`.
- All Real Estate, Live Viewings, Location Selector, and Purchase Request bottom sheets use `useRootNavigator: true`, `isScrollControlled: true`, and `useSafeArea: true`.

## 10. Test Results

- `flutter analyze` on all touched files: **No issues found**.
- `flutter test test/features/real_estate/real_estate_explore_and_advanced_search_test.dart`: **7/7 passed**.
- `flutter test test/features/real_estate/real_estate_buyer_refactor_test.dart`: **5/5 passed**.
- `backend`: `npm run build` passed, `npx jest src/modules/media`: **2/2 suites (20/20 tests) passed**.

## 11. Performance & Resources

- Switching between Large / List / Grid property view modes triggers zero API requests.
- Switching between Explore tabs uses `IndexedStack` + `AutomaticKeepAliveClientMixin` to preserve state without redundant reloads.
- Advanced Search debounces live count requests (`350ms`) and cancels superseded requests with `CancelToken`.
- Reels feed reuses existing `AppNetworkImage` caching and releases all `PageController`/`AnimationController` instances on dispose.

## 12. Features Needing Backend Support

1. **Area range filtering (`minArea`, `maxArea`) and district filter (`areaId`)** in `FilterListingsDto` and `listings.service.ts`.
2. **Dedicated Projects API** exposing the existing Prisma `Project` model with developer relation and payment plans.
3. **Historical price-per-m² trend endpoint** for real `trendPercent` indicators in the Area Price Guide.
4. **Native HLS video player dependency** (`video_player` or equivalent) is not currently in `pubspec.yaml`; Reels currently renders the real Cloudflare Stream poster/thumbnail + playback progress/state machine without adding unapproved dependencies.

## 13. Remaining Notes

- Pre-existing unrelated failures in `test/core/navigation/category_role_based_navigation_test.dart` and `test/core/navigation/deal_one_bottom_navigation_test.dart` were outside the scope of this Real Estate enhancement and were not modified.
