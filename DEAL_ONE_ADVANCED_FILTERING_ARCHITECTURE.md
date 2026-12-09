# DEAL ONE — ADVANCED CATEGORY-SPECIFIC FILTERING ARCHITECTURE

## 1. Existing Implementation (Audit Summary)

Prior to this implementation:
- **Database**: `Category` and `CategoryField` existed (105 categories, 1,034 listings across 6 active verticals), with all dynamic attributes stored exclusively inside an unnormalized `Listing.attributes` JSONB column.
- **Backend Search (`GET /api/v1/search`)**: Supported only strict JSONB `equals` checks on a fixed set of hardcoded keys (`rooms`, `baths`, `brand`, `year`, etc.). It lacked numeric ranges (`between`, `gte`, `lte`), multi-select (`in`, `not_in`), boolean/exists operators, nested AND/OR groups, unit-aware pricing, category-specific sorting, facets, and Redis caching. Additionally, passing both `cityId` and `governorateId` overwrote `cityId`.
- **Admin Dashboard (`admin-web`)**: Had only a basic dynamic-fields modal inside `CategoriesPage` with no filter groups, no operator configuration, no conditional visibility rules, no drag-and-drop ordering, no preview, and no versioned publish/rollback workflow.
- **Flutter Mobile App (`deal one app`)**: `SearchScreen` used a hardcoded `_openDynamicFilterSheet` with string-matching branches (`isRealEstate`, `isCars`, `isFashion`) rather than server-driven published filter definitions.

---

## 2. New Full-Stack Architecture

```
┌────────────────────────────────────────────────────────────────────────────┐
│                           Admin Dashboard (React 18)                       │
│   /filters (FilterBuilderPage) — Groups, 15 Control Types, Options,        │
│   Conditional Visibility, Live Interactive Preview, Publish & Rollback     │
└──────────────────────────────────┬─────────────────────────────────────────┘
                                   │ POST /api/v1/admin/filters/* (RBAC)
                                   ▼
┌────────────────────────────────────────────────────────────────────────────┐
│                     NestJS 10 Backend (FiltersModule + SearchModule)       │
│  • FiltersService: Published Snapshot Cache (Redis), Admin CRUD, Sync      │
│  • FilterQueryBuilderService: Strict Allow-list + 12 Operators + AND/OR    │
│  • SearchService: GET /api/v1/listings/search & /api/v1/search + Facets    │
│  • ListingsService: Auto-syncs Listing.attributes -> listing_attributes    │
└──────────────────────────────────┬─────────────────────────────────────────┘
                                   │ Prisma 5 Parameterized Queries
                                   ▼
┌────────────────────────────────────────────────────────────────────────────┐
│                       PostgreSQL 16 + PostGIS + Redis                      │
│  • filter_groups, category_filter_definitions, filter_options              │
│  • filter_conditions, filter_configuration_versions                        │
│  • listing_attributes (normalized & B-tree indexed EAV), saved_searches    │
└──────────────────────────────────┬─────────────────────────────────────────┘
                                   │ GET /api/v1/filters/config
                                   │ GET /api/v1/listings/search
                                   ▼
┌────────────────────────────────────────────────────────────────────────────┐
│                     Flutter Mobile App (Riverpod + Dio)                    │
│  • publishedFilterConfigProvider (cached per category)                     │
│  • DynamicFilterSheet (responsive mobile & tablet, zero hardcoded logic)   │
│  • evaluateFilterVisibility() (executes admin conditional rules live)      │
│  • ActiveFilterChipsBar + SearchQueryDto (persisted in Riverpod state)     │
└────────────────────────────────────────────────────────────────────────────┘
```

---

## 3. Database Schema Changes (100% Additive & Backwards-Compatible)

Migration: `backend/prisma/migrations/20261209143000_add_advanced_category_filtering_system/migration.sql`

New tables:
1. `filter_groups` — Organizes filters into collapsible bilingual sections per category.
2. `category_filter_definitions` — Stores stable key, bilingual labels/descriptions/units, `controlType` (15 types), `dataType`, `allowedOperators`, `min/max/step`, `defaultValue`, `validationRules`, `uiConfig`, visibility, and sort order.
3. `filter_options` — Structured bilingual options with `parentOptionValue` (dependent selects like Make → Model) and `colorHex` (visual color swatches).
4. `filter_conditions` — Admin-configurable conditional visibility rules (`dependsOnKey`, `operator`, `expectedValue`, `logicGroup`, `action`).
5. `filter_configuration_versions` — Immutable published snapshots (`versionNumber`, `status`, `snapshot`, `changeSummary`, `publishedByAdminId`) enabling instant rollback and Redis cache invalidation.
6. `listing_attributes` — Normalized, indexed EAV table (`value_text`, `value_number`, `value_boolean`, `value_date`, `value_array`) synced automatically on listing create/update and backfilled across 1,029 existing listings (3,441 rows). Missing legacy values are never faked.
7. `saved_searches` — Authenticated user saved search criteria.

New performance indexes on `listings`:
- `idx_listings_cat_price (category_id, price)`
- `idx_listings_pub_price (publication_status, moderation_status, availability_status, price)`
- `idx_listings_kind_cat (listing_kind, category_id)`

---

## 4. Seeded Coverage

`backend/prisma/seeds/seed-category-filters.ts` seeded **38 categories and 265 filter definitions** with published v1 snapshots across all 6 Deal One verticals (`real-estate`, `cars`, `building-materials`, `home-appliances`, `fashion`, `services`) and backfilled **3,441 normalized `listing_attributes`** across **1,029 active listings**.
