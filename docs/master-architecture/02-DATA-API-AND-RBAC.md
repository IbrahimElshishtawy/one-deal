# Deal One — Master System Design & Architecture Discovery
## Part 2: Prisma ERD, API Inventory & Admin RBAC Matrix

---

## 1. Current vs Proposed Prisma ERD (#11)

```mermaid
erDiagram
  User ||--o{ Account : owns
  Account ||--o| SellerBusinessProfile : has
  Account ||--o{ Branch : operates
  User ||--o{ SectionMembership : holds
  Section ||--o{ BusinessActivityType : defines
  BusinessActivityType ||--o{ SectionMembership : grants
  Category ||--o{ Category : parent_of
  Category ||--o{ CategoryField : has
  Account ||--o{ Listing : publishes
  Category ||--o{ Listing : categorizes
  Listing ||--o{ ListingMedia : has
  Listing ||--o{ Booking : receives
  Listing ||--o| FeaturedServicePlacement : promoted_by
  EmergencyServiceType ||--o{ EmergencyServiceRequest : classifies
  User ||--o{ EmergencyServiceRequest : submits
  CommerceTransaction ||--o{ TransactionEvent : logs
  CommerceTransaction ||--o{ TransactionAgreement : formalizes
  CommerceTransaction ||--o{ TransactionFulfillment : fulfills
  CommerceTransaction ||--o{ TransactionDispute : resolves
```

### Model Classification (Zero Duplicate Tables)

| Model | Classification | Notes |
|---|---|---|
| `User`, `Account`, `AccountMember`, `SellerBusinessProfile`, `Branch` | **Existing** | Reuse as-is for sellers, workshops, and providers |
| `Section`, `BusinessActivityType`, `SectionMembership`, `ActivityPermission` | **Existing** | Reuse for single & multi-activity seller model |
| `Category`, `CategoryField`, `FilterGroup`, `CategoryFilterDefinition` | **Existing** | Reuse for dynamic automotive & service categories |
| `Listing`, `ListingMedia`, `ListingAttribute`, `ListingReview` | **Existing** | Reuse for products, cars, real estate, and services |
| `Booking`, `RfqRequest`, `Quotation`, `BuyerRequest`, `Offer`, `NegotiationThread` | **Existing** | Reuse for unified services & quotations |
| `CommerceTransaction`, `TransactionAgreement`, `TransactionPaymentIntent`, `TransactionFulfillment`, `TransactionDispute` | **Existing** | Reuse as single transaction engine |
| `AuditLog`, `StaffRole`, `StaffUser` | **Existing** | Reuse for all Admin RBAC and audit trails |
| `EmergencyServiceType`, `EmergencyServiceRequest` | **New Model Required (Additive)** | Roadside emergency types, idempotent requests, status history |
| `FeaturedServicePlacement` | **New Model Required (Additive)** | Curated featured services separate from organic demand |
| `SectionDetailConfig` | **New Model Required (Additive)** | Admin-managed 6-section listing fields, actions, location privacy |
| `EmergencyProviderAvailability` | **New Model (Phase 2 Optional)** | Online/offline toggle, last known lat/lng, coverage radius for auto-dispatch |

---

## 2. API Inventory (#12)

### Existing & Reusable
- `GET /api/v1/categories`, `GET /api/v1/listings`, `GET /api/v1/listings/:id`, `POST /api/v1/listings/:id/contact`
- `GET /api/v1/home/most-requested-services`, `GET /api/v1/home/sections/:sectionSlug`
- `POST /api/v1/bookings`, `GET /api/v1/bookings`, `PATCH /api/v1/bookings/:id/status`
- `GET /api/v1/sections/:slug/business-types`, `GET /api/v1/me/section-memberships`
- `GET /api/v1/seller-center/listings`, `PATCH /api/v1/seller-center/commerce/products/:id/pricing-stock`, `POST /api/v1/seller-center/commerce/products/bulk-pricing`
- `GET /api/v1/admin/categories`, `GET /api/v1/admin/listings`, `GET /api/v1/admin/audit-logs`

### Existing — Requires Extension
- `GET /api/v1/seller-center/commerce/pricing-inventory/summary` — Add `search`, `filter`, `page`, `limit` + `pagination` meta (strict JWT seller ownership).
- `GET /api/v1/listings/:id` — Ensure `ownerUserId` is consistently exposed for owner-aware UI (backed by server-side ownership guards).

### Missing & Required (New Additive Endpoints)
- **Public / Buyer**:
  - `GET /api/v1/automotive/emergency-types`
  - `POST /api/v1/automotive/emergency-requests` (JWT, idempotent)
  - `GET /api/v1/automotive/emergency-requests/my` (JWT, paginated)
  - `GET /api/v1/automotive/emergency-requests/:id` (JWT, owner-only)
  - `PATCH /api/v1/automotive/emergency-requests/:id/cancel` (JWT, owner-only)
  - `GET /api/v1/automotive/categories`
  - `GET /api/v1/automotive/maintenance-centers` & `GET /api/v1/automotive/maintenance-centers/:accountId`
  - `GET /api/v1/services/featured`
  - `GET /api/v1/sections/:sectionSlug/detail-config`
- **Admin (`/api/v1/admin/automotive-ops/...`)**:
  - `GET/POST/PATCH /emergency-types`
  - `GET/PATCH /emergency-requests`
  - `GET/POST/DELETE /featured-services`
  - `GET/PATCH /maintenance-centers`
  - `GET/PUT /section-detail-configs`
  - `GET/PATCH /seller-activities`

---

## 3. Admin RBAC Matrix (#13)

Following existing `<module>.<action>` convention (`admin-permissions.constant.ts`):

| Permission Key | Module | Scope | Audit Logged |
|---|---|---|---|
| `automotive.categories.read` / `.manage` | `automotive` | Automotive categories, attributes, ordering | Yes |
| `automotive.emergency.read` / `.manage` | `automotive` | Emergency types, incoming queue, assignment, status | Yes |
| `automotive.maintenance.read` / `.manage` | `automotive` | Maintenance centers, featured flag, visibility | Yes |
| `automotive.sellers.read` / `.manage` | `automotive` | Seller business activities (`SectionMembership`) | Yes |
| `services.featured.read` / `.manage` | `services` | Featured services placements & promo windows | Yes |
| `listings.details_config.read` / `.manage` | `listings` | 6-section fields, actions, location privacy config | Yes |
