# ULE API Reference (`/api/v1`)

## Public & Authenticated Consumer/Seller Endpoints
| Method | Path | Auth | Purpose |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/universal-listings/sections` | Public | List 6 canonical ULE sections |
| `GET` | `/api/v1/universal-listings/sections/:sectionSlug/config` | Public | Published template, listing types, groups & attribute defs |
| `GET` | `/api/v1/universal-listings/sections/:sectionSlug/filters` | Public | Filterable dynamic attributes for a section |
| `GET` | `/api/v1/universal-listings/search` | Public | Section-isolated search with dynamic filters |
| `GET` | `/api/v1/universal-listings/recommendations` | Optional | Bounded recommendations with deterministic fallback |
| `GET` | `/api/v1/universal-listings/:id/details` | Optional | Aggregated details, attributes, seller, reviews, related, actions |
| `GET` | `/api/v1/universal-listings/:id/actions` | Optional | Evaluated actions for current viewer |
| `GET` | `/api/v1/universal-listings/:id/related` | Public | Paginated related listings (same category/section) |
| `POST` | `/api/v1/universal-listings/sections/:sectionSlug/validate-attributes` | `JwtAuthGuard` | Validate seller attribute payload |
| `PUT` | `/api/v1/universal-listings/:id/attributes` | `JwtAuthGuard` + Owner | Save validated dynamic attributes |
| `POST` | `/api/v1/universal-listings/:id/actions/:actionType/execute` | `JwtAuthGuard` | Execute allowed action with idempotency |

## Admin Endpoints (`AdminJwtAuthGuard` + `PermissionsGuard`)
| Method | Path | Permission |
| :--- | :--- | :--- |
| `GET` | `/api/v1/admin/ule/overview` | `listing_templates.view` / `listing_attributes.manage` / `listing_actions.manage` |
| `GET` | `/api/v1/admin/ule/discovery-analytics` | `analytics.read` / `listing_templates.view` |
| `GET/POST` | `/api/v1/admin/ule/listing-types` | `listing_attributes.manage` |
| `GET/POST` | `/api/v1/admin/ule/attribute-groups` | `listing_attributes.manage` |
| `GET/POST/PATCH` | `/api/v1/admin/ule/attributes` | `listing_attributes.manage` |
| `GET/PUT` | `/api/v1/admin/ule/action-policies` | `listing_actions.manage` |
| `GET/POST` | `/api/v1/admin/ule/templates` | `listing_templates.view` / `listing_templates.create` |
| `PUT` | `/api/v1/admin/ule/templates/:id/draft` | `listing_templates.update` |
| `POST` | `/api/v1/admin/ule/templates/:id/publish` | `listing_templates.publish` |
| `POST` | `/api/v1/admin/ule/templates/:id/rollback` | `listing_templates.rollback` |
