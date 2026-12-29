# ULE Flutter Integration Guide

## Directory Structure (`deal one app/lib/features/universal_listing/`)
- `domain/`: `UleAttributeDataType` (15), `UleActionType` (10), `UniversalListingDetails`, `UleActionExecutionResult`, `UniversalListingRepository`, `UleException`.
- `data/`: `UniversalListingDetailsParser`, `UniversalListingRepositoryImpl` (reuses `ApiClient` / Dio).
- `application/`: Riverpod providers (`uleListingDetailsProvider`, `uleSectionConfigProvider`, `uleActionExecutionControllerProvider`).
- `presentation/`:
  - `screens/universal_listing_details_page.dart`: Core orchestrator.
  - `widgets/`: `UleMediaGallery`, `UleDynamicAttributesSection` (15-type safe formatter stripping HTML/scripts), `UleStickyActionBar` (renders Backend-allowed actions only), core cards.
  - `sections/`: 6 isolated section folders + `UleSectionExperienceRegistry`.
  - `seller/`: `UleSellerDynamicAttributesForm` & `UleSellerListingEditorPage`.
  - `states/`: `UleLoadingState` (`ProductDetailSkeleton`), `UleErrorState` (404/401/network/retry).

## Compatibility
- Legacy `ListingDetailScreen` and `RealEstateDetailsPage` remain untouched for safe gradual rollout.
- Uses `package:material_ui/material_ui.dart` (0 analyzer issues on Flutter 3.47); zero prohibited dependencies (`fl_chart`, `flutter_svg`, `lucide_icons`).
