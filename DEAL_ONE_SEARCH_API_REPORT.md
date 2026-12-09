# DEAL ONE — SEARCH & FILTER API REPORT

## 1. Public Endpoints

| Method & Path | Purpose | Auth |
|---|---|---|
| `GET /api/v1/filters/config` | Returns latest published filter configuration (`groups`, `definitions`, `options`, `conditions`, `universalFilters`, `sortOptions`) for `categoryId`/`categorySlug`/`subcategoryId`/`subcategorySlug`. Cached in Redis (TTL 300s, version-invalidated on publish/rollback). | Public |
| `GET /api/v1/listings/search` | Primary unified search API supporting universal filters, structured dynamic `filters` JSON, PostGIS radius, deterministic sorting, pagination, optional facets (`includeFacets=true`), and optional filter config (`includeFilterConfig=true`). | Public |
| `GET /api/v1/search` | Backwards-compatible alias sharing the exact same upgraded `SearchService` engine. | Public |
| `GET /api/v1/filters/saved-searches` | Lists authenticated user's saved searches. | JWT |
| `POST /api/v1/filters/saved-searches` | Saves search & filter criteria for the authenticated user. | JWT |
| `DELETE /api/v1/filters/saved-searches/:id` | Deletes a saved search (strict ownership check). | JWT |

## 2. Admin Endpoints (`/api/v1/admin/filters/*`)

Protected by `AdminJwtAuthGuard` + `PermissionsGuard` (`categories.read`, `categories.update`, `categories.delete`):
- `GET /categories/:categoryId` — Full admin schema (groups, definitions, options, conditions, versions)
- `POST /categories/:categoryId/groups`, `PATCH /groups/:groupId`, `DELETE /groups/:groupId`
- `POST /categories/:categoryId/definitions`, `PATCH /definitions/:id`, `DELETE /definitions/:id`
- `PATCH /categories/:categoryId/reorder`
- `GET /categories/:categoryId/preview`
- `POST /categories/:categoryId/publish`
- `GET /categories/:categoryId/versions`
- `POST /categories/:categoryId/rollback/:versionNumber`

## 3. Supported Filter Operators & Security Validation

All 12 operators are compiled into 100% parameterized Prisma queries against indexed `listing_attributes` columns (`FilterQueryBuilderService`):
- `eq`, `neq`, `gt`, `lt`, `gte`, `lte`, `between`, `in`, `not_in`, `contains`, `bool`, `exists`
- Supports flat maps, clause arrays, and nested `AND`/`OR` groups.

Hardened security controls:
- Strict key regex (`/^[a-z][a-z0-9_]{0,63}$/`) — blocks SQL injection attempts in keys.
- Category allow-list validation — rejects attributes not registered for the active category (e.g., `rooms` on `lands-for-sale` returns HTTP 400).
- Per-attribute operator allow-list — rejects unsupported operators.
- Category/subcategory hierarchy pairing validation — rejects mismatched pairs.
- Complexity caps: max **25 clauses**, max **3 nesting levels**, max **30 values** in `in`/`not_in`, max **50 items/page**.

## 4. Sorting System

- **Universal Sorts**: `recommended`, `newest`, `oldest`, `price_asc`, `price_desc`, `most_viewed`, `most_favorited`, `recently_updated`.
- **Category-Specific Sorts**:
  - Real Estate: `price_per_sqm_asc` (computed strictly from real stored `price / area_sqm`).
  - Cars: `year_desc`, `mileage_asc`.
  - Building Materials: unit-aware `price_asc` paired with `unitOfMeasure`.
  - Services: `experience_desc`.
- Every sort includes a deterministic secondary tie-breaker (`id DESC`) so paginated results never jump between pages.
