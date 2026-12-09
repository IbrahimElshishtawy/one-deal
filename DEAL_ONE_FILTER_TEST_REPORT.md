# DEAL ONE — ADVANCED FILTERING TEST REPORT

## 1. Summary of Executed Verification Suites

| Layer | Suite / Command | Result |
|---|---|---|
| **Database Migration** | `npx prisma migrate deploy && npx prisma generate` | **Passed** (`20261209143000_add_advanced_category_filtering_system` applied cleanly; 35 migrations up to date) |
| **Database Seed & Backfill** | `npx ts-node prisma/seeds/seed-category-filters.ts` | **Passed** (38 categories, 265 filter definitions seeded & published v1; 3,441 normalized `listing_attributes` backfilled across 1,029 listings) |
| **Backend Build** | `npm run build` (`nest build`) | **Passed** (0 TypeScript errors) |
| **Backend Unit & Security Tests** | `npx jest src/modules/filters/filter-query-builder.service.spec.ts src/modules/search/search.service.spec.ts` | **Passed — 2/2 suites, 16/16 tests** |
| **Live PostgreSQL Integration & Isolation** | All 6 verticals + 8 subcategory scenarios + security isolation check | **Passed — 9/9 checks** |
| **Admin Dashboard Build** | `npm run build` (`tsc -b && vite build`) | **Passed** (0 errors, production bundle built in 13.99s) |
| **Admin Dashboard Tests** | `npm test -- src/tests/filter-builder.test.tsx src/tests/categories.test.tsx` | **Passed — 2/2 files, 3/3 tests** |
| **Flutter Static Analysis** | `flutter analyze lib/features/filters lib/features/search` | **Passed — 0 errors, 0 warnings** |
| **Flutter Unit & Widget Tests** | `flutter test test/features/filters/dynamic_filter_system_test.dart test/features/search/search_repository_test.dart` | **Passed — 5/5 tests** |

---

## 2. Verified Functional & Security Coverage

### Functional & Category Isolation
- **Real Estate**: `apartments-for-sale` supports bedrooms/bathrooms/area range (`between`), finishing (`in`), amenities (`bool`), `price_per_sqm_asc` sorting, and real facet counts (`finishing`, `furnished`). `lands-for-sale` is strictly isolated (`hasRoomsOnLand: false`).
- **Cars & Automotive**: `cars-for-sale` supports make/dependent-model, year range, mileage range, `year_desc`/`mileage_asc`, and real facets (`fuel_type`, `transmission`). `auto-parts` is strictly isolated (`hasMileageOnParts: false`).
- **Building & Electrical Materials**: `steel-rebar` and sibling subcategories support unit-aware pricing (`unit_of_measure`).
- **Appliances, Furniture & Decor**: `refrigerators-freezers` is strictly isolated from furniture filters (`hasFurnitureOnFridge: false`).
- **Fashion & Accessories**: `shoes-footwear` supports `size_selector` with conditional hiding when `shoe_type = bags`.
- **Services & Engineering**: `ac-maintenance` and sibling services support `experience_desc` sorting with no irrelevant product `condition` filter.

### Security Validation
- SQL injection payloads in filter keys (`rooms'; DROP TABLE listings;--`) → **Rejected (HTTP 400)**.
- Irrelevant category attribute injection (`rooms` on `lands-for-sale`) → **Rejected (HTTP 400)**.
- Unsupported operators for a definition (`contains` on numeric `area_sqm`) → **Rejected (HTTP 400)**.
- Invalid numeric range (`min > max`) → **Rejected (HTTP 400)**.
- Malformed JSON in `filters` → **Rejected (HTTP 400)**.
- Excessive clauses (>25) and excessive nesting depth (>3) → **Rejected (HTTP 400)**.
- Admin Filter Builder endpoints guarded by `AdminJwtAuthGuard` + `PermissionsGuard` (`categories.read`, `categories.update`, `categories.delete`).

### Flutter UI & State Persistence
- Conditional visibility verified in `DynamicFilterSheet` widget test: selecting `Land` immediately hides `Furnished` without hardcoded category branches.
- Responsive navigation rail on wide screens (>= 720dp) and expandable sections on mobile verified.
- `ActiveFilterChipsBar` verified for chip display and `Clear All`.
- `SearchQueryDto` persists active filters in top-level Riverpod `searchActiveQueryDtoProvider` across listing navigation and refreshes.

---

## 3. Remaining Limitations & Recommended Next Steps

1. **Seller Edit Listing Dynamic Attributes**: While `ListingsService.updateListing` now automatically syncs `attributes` into `listing_attributes`, wiring the full dynamic attribute editor inside Flutter's `SellerEditListingPage` (which currently edits title/price/description/media) is recommended as a focused follow-up.
2. **Map-Based Interactive Polygon/Radius Picker**: PostGIS radius search (`lat`, `lng`, `radiusKm`) is live in `GET /api/v1/listings/search`; adding an inline map-radius picker sheet inside `DynamicFilterSheet` can build directly on top of the existing `location` universal filter config.
3. **Full Pytest Security Suite against Running Server**: Run `backend_tests/.venv/bin/pytest security/` whenever the local NestJS server is booted to validate end-to-end HTTP middleware behavior alongside the unit/DB tests verified above.
