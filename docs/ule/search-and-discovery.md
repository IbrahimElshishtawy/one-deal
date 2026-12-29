# ULE Search, Recommendations & Discovery

## 1. Universal Search (`GET /api/v1/universal-listings/search`)
- Supports global and section-isolated search (`sectionSlug`), text query (`q`), location (`governorateName`, `cityName`), price range (`minPrice`, `maxPrice`), sorting (`relevance`, `newest`, `price_asc`, `price_desc`, `popular`), and validated dynamic attribute filters (`attributesJson`).
- **Security**: Only `isFilterable == true` attributes belonging to the requested `sectionSlug` are accepted; cross-section or invalid filters throw `400 BadRequestException`.
- **Bounds**: `limit` capped at `50`, `page` capped at `100`.
- **Caching**: Redis `ule:search:v1:{section}:{sha1}` (TTL 45s).

## 2. Recommendations (`GET /api/v1/universal-listings/recommendations`)
- Modes: `trending`, `new_arrivals`, `featured`, `recently_viewed`, `location_popular` (capped at `limit <= 30`).
- `recently_viewed` queries `UserRecentlyViewed` per authenticated user (never cached in shared public cache).
- When user history is absent or viewer is a guest, falls back deterministically to `trending_fallback` (`personalized: false`).

## 3. Admin Discovery Analytics (`GET /api/v1/admin/ule/discovery-analytics`)
- Returns real PostgreSQL counts (`totalLiveListings`, `totalFilterableAttributes`, `totalListingViewEvents`). Protected by `analytics.read` / `listing_templates.view`.
- **Note**: Full query-log analytics (popular/zero-result query tables) are not yet persisted and remain a future enhancement.
