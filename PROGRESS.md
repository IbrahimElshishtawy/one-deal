# Deal One — Progress Log

## 2026-12-19 — Buyer Real Estate Map Integration & Booking Summary Fixes
- **Booking Request Summary (`deal one app/`)**:
  - Fixed `RenderFlex` right overflow on narrow screens in `inspection_request_success_page.dart`.
  - Added copy-to-clipboard button for the actual booking code with `SnackBar` confirmation.
  - Verified `pushReplacement` navigation prevents returning to the booking form.
- **Buyer Real Estate Map (`backend/` & `deal one app/`)**:
  - Added `google_maps_flutter: ^2.20.1` and configured Android/iOS API key placeholders via environment variables.
  - Implemented `GET /api/v1/listings/map` (`MapListingsQueryDto` + `ListingsService.getMapListings`) with PostGIS `ST_MakeEnvelope`, `ST_SnapToGrid` zoom-aware clustering, Redis caching, and `ACTIVE`/`APPROVED` visibility filtering.
  - Migrated `RealEstateMapPage` to `GoogleMap` with debounced `onCameraIdle` bounds tracking and `Geolocator` permission handling.
  - Created `REAL_ESTATE_BUYER_MAP_ACCEPTANCE_REPORT.md`.
- **Real Estate Map UX Refinement (`deal one app/`)**:
  - Improved GPS warning banner contrast in Dark Mode and added session-scoped dismiss button.
  - Synchronized `GoogleMap.style` with Dark/Light theme.
  - Removed `+`/`-` zoom buttons from `MapFloatingControls`.
  - Added 500m approximate location `Circle` and horizontal `PageView` property browsing.
  - Created `REAL_ESTATE_MAP_UX_REFINEMENT_REPORT.md`.
- **CARTO → Google Maps Migration (`deal one app/`)**:
  - Migrated `CategoryMapPage` from `FlutterMap` + CARTO tiles to `GoogleMap` with Dark/Light styling.
  - Created `REAL_ESTATE_GOOGLE_MAPS_MIGRATION_REPORT.md`.
- **Map loading & auto-location (`deal one app/`)**:
  - `CategoryMapPage` renders `GoogleMap` immediately (no full-screen spinner); slim top progress bar only while loading.
  - Location service switched from an unimplemented MethodChannel to `geolocator` (existing dependency); OS permission requested on open, last-known fix used for instant centering.
  - Nearby results are merged first while keeping all loaded listings on the map.
  - Fixed duplicated `GOOGLE_MAPS_IOS_API_KEY` entries in `ios/Runner/Info.plist`.
  - Local dev DB: backfilled `latitude`/`longitude` from `display_location` (1,034 rows).
  - `flutter analyze lib/features/maps lib/features/real_estate`: 0 issues; `flutter test test/features/maps/`: 9/9 passed.
