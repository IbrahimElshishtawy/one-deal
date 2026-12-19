# Deal One — Buyer Real Estate Map Integration Acceptance Report

## 1. Architecture
- **Mobile (`deal one app/`)**: Flutter + Riverpod + GoRouter + `google_maps_flutter` (`^2.20.1`) + `geolocator` (`^14.0.1`).
- **Backend (`backend/`)**: NestJS 10 + Fastify + Prisma 5 + PostgreSQL + PostGIS + Redis.
- **Database**: Existing `listings` table with `display_location` (`geometry(Point, 4326)`), `physical_location` (`geometry(Point, 4326)`), `latitude`, `longitude`, and existing GIST spatial indexes.

## 2. Dependencies
- Added `google_maps_flutter: ^2.20.1` to `deal one app/pubspec.yaml`.
- Reused existing `geolocator: ^14.0.1` for explicit location permission and current-location centering.

## 3. Google Maps Configuration
- **Android**: `deal one app/android/app/src/main/AndroidManifest.xml` configured with `<meta-data android:name="com.google.android.geo.API_KEY" android:value="${GOOGLE_MAPS_ANDROID_API_KEY}" />`, injected via `manifestPlaceholders` in `deal one app/android/app/build.gradle.kts` from `System.getenv("GOOGLE_MAPS_ANDROID_API_KEY")` (never committed).
- **iOS**: `deal one app/ios/Runner/AppDelegate.swift` configured with `GMSServices.provideAPIKey(...)` reading `GOOGLE_MAPS_IOS_API_KEY` from `Bundle.main.infoDictionary` (never committed).

## 4. API Contracts & Spatial Query Implementation
- **Endpoint**: `GET /api/v1/listings/map` (`MapListingsQueryDto` in `backend/src/modules/listings/dto/map-listings-query.dto.ts`).
- **Filters**: `minLat`, `maxLat`, `minLng`, `maxLng`, `zoom` (1–22), `listingKind` (`sale` | `rent`), `categorySlug`, `minPrice`, `maxPrice`, `q`, `page`, `limit` (max 200).
- **PostGIS**: Uses `l.display_location && ST_MakeEnvelope(minLng, minLat, maxLng, maxLat, 4326)` (leveraging GIST index) and `ST_SnapToGrid` for zoom-aware clustering when `zoom < 14`.
- **Visibility & Privacy**: Enforces `status = 'ACTIVE'` and `moderation_status = 'APPROVED'`; returns only map-discovery fields (no private seller info).
- **Caching**: Redis-cached per quantized bounding box, zoom, filters, and page (TTL 60s), invalidated via `listings:feed:ver`.

## 5. Security & Cost Control
- No Geocoding or Places API calls on map movement.
- `onCameraIdle` debounced by 400ms and skips unchanged bounding boxes.
- Separate Android/iOS API keys injected via environment/build configuration.

## 6. Actual Test Results
- `cd backend && npm run build`: **Passed** (0 TypeScript errors).
- `cd backend && npx jest src/modules/listings/listings.service.spec.ts`: **Passed** (7/7 tests).
- `cd "deal one app" && flutter analyze lib/features/real_estate/`: **Passed** (0 issues).
- `cd "deal one app" && flutter test test/features/real_estate/inspection_flow_test.dart`: **Passed** (4/4 tests).

## 7. Remaining Blockers
- **Google Maps API Keys**: Runtime map tile rendering on physical Android/iOS devices requires setting `GOOGLE_MAPS_ANDROID_API_KEY` and `GOOGLE_MAPS_IOS_API_KEY` in the build environment.
- **Admin Web UI**: `admin-web/src/` does not yet expose a coordinate editor UI (backend coordinate validation and PostGIS sync are already supported).
