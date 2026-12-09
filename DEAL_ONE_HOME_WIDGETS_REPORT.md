# Deal One — Independent Home Widgets & Configurable Shortcuts Report

## 1. What Existed Before
- `MainHubPage` (`deal one app/lib/features/main_hub/presentation/pages/main_hub_page.dart`) was a single 393-line widget hardcoding the exact section order (Header → Search → Promo Banner → 6 Categories → Showcase → Recommended → Featured → Latest) with no configurable Quick Shortcuts section and no per-widget backend visibility, layout, or limit controls.
- **Reservations Audit**: `MainHubPage` did not display a reservations section; reservations/bookings are used by `ActivityHubPage`, `live_viewings`, `purchase_requests`, and seller services. All backend booking/viewing modules were preserved intact while guaranteeing zero reservations UI or shortcuts on Home.

## 2. What Was Changed
- **Database & Backend (`backend/src/modules/home-cms/`)**:
  - Added 5 additive tables: `home_page_configs`, `home_widget_definitions`, `home_widget_configs`, `home_shortcuts`, and `home_promo_banners`.
  - Seeded 13 independent Deal One widget definitions (`header`, `search`, `location`, `promo_banners`, `quick_shortcuts`, `categories`, `showcase_categories`, `featured_listings`, `recommended_listings`, `popular_listings`, `latest_listings`, `recently_viewed`, `trust_verification`), default v1 published Home layout, 8 default shortcuts, and 2 default banners.
  - Exposed public Redis-cached + ETag endpoints: `GET /api/v1/home/config`, `GET /api/v1/home/shortcuts`, `GET /api/v1/home/banners`, and independent widget data endpoint `GET /api/v1/home/widgets/:widgetKey`.
- **Flutter Modular Home Architecture (`deal one app/lib/features/main_hub/`)**:
  - Added typed domain models (`HomeCmsConfigModel`, `HomeWidgetConfigModel`, `HomeShortcutModel`, `HomePromoBannerModel`) with safe offline fallback (`HomeCmsConfigModel.fallbackDefault()`).
  - Added `HomeCmsRepository` (`SharedPreferences` cache + live refresh) and `homeCmsConfigProvider` (`AsyncNotifierProvider`).
  - Built independent Home widget components:
    - `HomeQuickShortcutsWidget` (horizontal & grid layouts, small/medium/large sizes, icon or uploaded image, custom bg/text colors, destination routing).
    - `HomePromoBannersWidget` (carousel, single, and compact strip layouts with uploaded imagery and indicators).
    - `HomeTrustVerificationWidget` (verified seller highlight CTA).
    - `HomeWidgetRegistry` mapping every published widget key to its independent Sliver with per-widget loading, empty, error, layout, and `itemLimit` handling, gracefully skipping disabled or unknown widget types.
  - Refactored `MainHubPage` to render dynamically from `homeCmsConfigProvider` while preserving scroll state, pull-to-refresh, offline banner, and bottom navigation shell.

## 3. Files Created & Modified
- **Backend**:
  - `backend/src/modules/home-cms/{home-widget-catalog.constant.ts,dto/home-cms.dto.ts,home-cms.service.ts,home-cms.controller.ts,home-cms.module.ts,home-cms.service.spec.ts}`
- **Flutter**:
  - `deal one app/lib/features/main_hub/domain/entities/home_cms_config.dart`
  - `deal one app/lib/features/main_hub/data/repositories/home_cms_repository.dart`
  - `deal one app/lib/features/main_hub/presentation/providers/home_cms_providers.dart`
  - `deal one app/lib/features/main_hub/presentation/widgets/home_widgets/home_quick_shortcuts_widget.dart`
  - `deal one app/lib/features/main_hub/presentation/widgets/home_widgets/home_promo_banners_widget.dart`
  - `deal one app/lib/features/main_hub/presentation/widgets/home_widgets/home_trust_verification_widget.dart`
  - `deal one app/lib/features/main_hub/presentation/widgets/home_widgets/home_widget_registry.dart`
  - `deal one app/lib/features/main_hub/presentation/pages/main_hub_page.dart`

## 4. Tests Executed & Results
- Backend Jest (`home-cms.service.spec.ts`): **4/4 passed** (disabled widget filtering, independent widget endpoint disabled check, Redis cache invalidation on publish, rollback).
- Flutter (`flutter analyze` + `cms_auth_home_overhaul_test.dart`): **0 analyzer issues**, shortcuts grid/tap and zero-reservations fallback tests **passed**.

## 5. Remaining Limitations & Known Risks
- `recently_viewed` and `location` widget definitions are registered in the backend catalog and Admin Home Builder; adding dedicated client-side local recently-viewed history persistence can be layered in without schema or API changes.
