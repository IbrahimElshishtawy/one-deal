# Electronics, Furniture & Home Decor Categories Redesign — Acceptance Report

**Project:** Deal One (`backend/`, `deal one app/`, `admin-web/`)  
**Date:** 2026-12-08

---

## 1. Architecture Audit & Root Causes of Layout/Spacing Bugs

### Root Causes Found in `deal one app/`
1. **Bottom Nav Overlap & Dead Whitespace (`appliances_decor_home_page.dart`)**:
   - Used `Scaffold(extendBody: true)` + `SafeArea(bottom: false)` + hardcoded `SizedBox(height: 96)`, while `DealOneCurvedNavBar` height is `100dp + MediaQuery.paddingOf(context).bottom` (up to `134dp` on gesture-bar/iOS devices), causing bottom clipping on modern devices.
   - Rendered an unconditional `Padding(vertical: 16)` wrapping an empty `SizedBox.shrink()`, creating `32dp` of dead whitespace at the bottom.
2. **Card Flex Stretching & Fabricated Data (`appliance_product_card.dart`)**:
   - Used `Expanded(flex: 9)` + `Expanded(flex: 12)` with `MainAxisAlignment.spaceBetween`, stretching awkward vertical gaps at larger accessibility text scales.
   - Contained hardcoded `'TOSHIBA'` fallback brand, fabricated `oldPrice = price * 1.12`, fabricated `monthly = price / 24`, hardcoded `'الأكثر مبيعاً'` on every card, hardcoded countdown `'02 س : 14 د'`, and hardcoded Valu/Aman promo card.
   - Cart SnackBar action dropped `?tab=cart&category=home-appliances`.
3. **Hardcoded Subcategory Filtering**:
   - `_activeSegment` filtered subcategories using `slug.contains('decor') || slug.contains('furniture')` and only filtered listings by the **first** matching subcategory.
4. **Live Viewings Entry Point Fix (`real_estate_home_page.dart`)**:
   - The `معاينات حية` section previously only rendered when `feed.livePreviews.isNotEmpty` and navigated to `RouteNames.realEstateReels` instead of `RouteNames.liveViewings`. Updated to always display the `المعاينات الحية للعقارات` card and navigate directly to `LivePropertyViewingsPage` (`/real-estate/live-viewings`).

### Root Causes Found in `backend/` & `admin-web/`
- `categories` table lacked `description_ar/en`, `image_url`, `banner_url`, `is_featured`, `show_on_home`, `home_products_limit`, `country_codes`, `archived_at`, and `updated_at`.
- `CategoriesService` only traversed 1 level of `children`, preventing multi-level trees (`Main Category → Subcategory → Nested Subcategory → Products`).
- `admin-web/src/features/categories/CategoriesPage.tsx` lacked multi-level tree rendering, inline subcategory creation, reorder buttons, image/banner URLs, descriptions, featured/home toggles, home products limit, country availability, and archive/delete.

---

## 2. Database Changes & Global Taxonomy

- **Migration:** `backend/prisma/migrations/20261208000002_enhance_global_categories_hierarchy/migration.sql` (additive-only; rollback = `ALTER TABLE categories DROP COLUMN ...`).
- **New Columns on `categories`:** `description_ar`, `description_en`, `image_url`, `banner_url`, `is_featured`, `show_on_home`, `home_products_limit`, `country_codes` (`TEXT[]`), `archived_at`, `updated_at`, plus indexes `idx_categories_parent_active_sort` and `idx_categories_home_active_sort`.
- **Idempotent Global Taxonomy Upsert (`backend/prisma/seeds/seed-global-home-categories.ts`):**
  - Synced 8 global branches under `home-appliances` (101 active categories total in PostgreSQL, preserving all 174 existing real listings):
    1. `electronics-appliances` (10 subcategories + dynamic filters: `brand`, `condition`, `warranty`, `power_consumption`; `showOnHome: true`)
    2. `furniture` (11 subcategories + dynamic filters: `material`, `dimensions`, `color`, `condition`, `style`; `showOnHome: true`)
    3. `home-decor` (9 subcategories + dynamic filters: `style`, `color`, `material`; `showOnHome: true`)
    4. `lighting` (5 subcategories)
    5. `kitchen-dining` (5 subcategories)
    6. `home-organization` (4 subcategories)
    7. `smart-home` (4 subcategories)
    8. `home-accessories` (3 subcategories)

---

## 3. Backend APIs (`/api/v1`)

| Method | Path | Description |
| --- | --- | --- |
| `GET` | `/categories` | Existing category tree (plus optional `countryCode`, `featured`, `showOnHome` recursive mode) |
| `GET` | `/categories/tree` | Full recursive multi-level category tree with rolled-up `listingsCount` and `fields` |
| `GET` | `/categories/home-sections` | Dynamic Home Screen showcase sections (`showOnHome: true`) with live products & subcategories |
| `GET` | `/categories/:id/children` | Direct children (and nested children) for a category ID or slug |
| `GET` | `/categories/:id/products` | Paginated products across category + all recursive descendants, search, price, condition, dynamic JSONB attributes, sorting, featured strip, and per-category filter schema |
| `GET` | `/products/featured` | Featured products (optionally scoped by `categoryId`) |
| `GET` | `/products/latest` | Latest products (optionally scoped by `categoryId`) |
| `POST / PATCH / DELETE` | `/admin/categories` (+ `/reorder`, `/:id/fields`) | Full Admin CRUD with descriptions, image/banner URLs, `isFeatured`, `showOnHome`, `homeProductsLimit`, `countryCodes`, archiving, and dual Redis cache invalidation (`home:feed:ver` + `listings:feed:ver`) |

---

## 4. Flutter Redesign & 20 Independent Reusable Widgets

- **Design Tokens:** `CommerceDesignTokens` (`lib/features/appliances_decor/presentation/theme/commerce_design_tokens.dart`) — WCAG AA high-contrast colors, typography scale, spacing scale, radii, and safe-area-aware `bottomNavClearance(context)`.
- **Data & State Layer:** `commerce_category_models.dart`, `commerce_categories_repository.dart` (5-min in-memory cache), `commerce_categories_providers.dart` (Riverpod + 350ms debounced search + infinite pagination).
- **All 20 Independent Widgets (`lib/features/appliances_decor/presentation/widgets/commerce/`):**
  - `HomeCategorySectionWidget`, `CategoryHeaderWidget`, `CategoryBannerWidget`, `CategoryTitleWidget`, `CategorySeeMoreWidget`, `SubcategoryGridWidget`, `SubcategoryCardWidget`, `FeaturedProductsWidget`, `ProductHorizontalListWidget`, `ProductGridWidget`, `ProductCardWidget`, `ProductImageWidget`, `ProductPriceWidget`, `ProductConditionBadgeWidget`, `CategorySearchWidget`, `CategoryFilterWidget`, `CategorySortWidget`, `CategoryEmptyStateWidget`, `CategoryLoadingWidget`, `CategoryErrorWidget`.
- **Pages & Routing:**
  - `CategoryLandingPage` registered at `/categories/view/:id` (`RouteNames.categoryLandingFor(id)`).
  - `MainHubPage` dynamically renders `HomeCategorySectionWidget` for every `showOnHome: true` category from `GET /categories/home-sections`, with **عرض المزيد** navigating via real Backend Category ID while preserving Navigation Stack.
  - `AppliancesDecorHomePage` and `ApplianceProductCard` refactored with zero hardcoded mock data, balanced non-stretching cards, dynamic DB branches, and exact `bottomNavClearance`.

---

## 5. Admin Dashboard Integration (`admin-web/`)

- Upgraded `admin-web/src/features/categories/CategoriesPage.tsx` with:
  - Recursive multi-level list + search + filter (`all`, `active`, `featured`, `home`).
  - Create/edit modal with `slug`, `parentId`, `nameAr/En`, `descriptionAr/En`, `imageUrl`, `bannerUrl`, `sortOrder`, `homeProductsLimit`, `countryCodes`, `isActive`, `isFeatured`, `showOnHome`.
  - Inline move up/down reorder (`PATCH /admin/categories/reorder`), quick Home/Featured toggles, inline "Add Subcategory", Archive/Delete confirmation, and Dynamic Fields editor with `select` options.

---

## 6. Performance Improvements

- Single flat DB query + `groupBy` for recursive tree construction (zero N+1 queries) cached in Redis (`600s` for tree, `120s` for home sections) and 5-minute client-side repository cache in Flutter.
- 350ms debounced search in `CategoryLandingController`.
- Infinite scroll pagination (`page`/`limit`) and pull-to-refresh.
- Dual cache invalidation (`home:feed:ver` + `listings:feed:ver`) on every Admin category update so changes appear immediately without an app store update.

---

## 7. Verification & Test Results (Executed)

| Layer | Command | Result |
| --- | --- | --- |
| Prisma Migration & Seed | `cd backend && npx prisma validate && npx prisma migrate deploy && npx prisma generate && npx ts-node prisma/seeds/seed-global-home-categories.ts` | **PASSED** (31 migrations applied, 101 active categories synced) |
| Backend Jest Tests & Build | `cd backend && npx jest src/modules/categories/ src/modules/viewings/ && npm run build` | **PASSED** (2 suites, **14/14 tests passed**, `nest build` exit 0) |
| Flutter Static Analysis | `cd "deal one app" && flutter analyze lib/features/appliances_decor lib/features/real_estate/presentation/pages/real_estate_home_page.dart lib/features/main_hub/presentation/pages/main_hub_page.dart lib/app/app_router.dart lib/core/routing/route_names.dart lib/core/network/api_endpoints.dart test/features/appliances_decor/commerce_categories_redesign_test.dart` | **PASSED** (`No issues found!`) |
| Flutter Redesign & Responsive Tests | `cd "deal one app" && flutter test test/features/appliances_decor/commerce_categories_redesign_test.dart` | **PASSED** (**3/3 tests passed**, including 320px RTL overflow check & LTR test) |
| Admin Web Tests & Production Build | `cd admin-web && npm test && npm run build` | **PASSED** (6 files, **12/12 tests passed**, including `categories.test.tsx`; `tsc -b && vite build` exit 0) |

---

## 8. Remaining Notes

- Live interactive device/emulator rendering and live browser click-through against a running dev server were not executed in this session; all unit, widget, responsive 320px RTL/LTR, static analysis, DB migration/seed, and production build checks passed.
