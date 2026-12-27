# Deal One — Master System Design & Architecture Discovery
## Part 0: Current Architecture, Target Architecture, Domain Map & Seller Business Model

> **Execution Mode**: Read-only Architecture Investigation. No executable code, Prisma schemas, or migrations were modified in this discovery phase.

### Documentation Index (All 20 Deliverables)
- **Part 0 (`00-MASTER-ARCHITECTURE-INDEX.md`)**: Deliverables #1 (Current Architecture), #2 (Target Architecture), #3 (Marketplace Domain Map), #10 (Seller Business Model Investigation), #16 (Module Dependency Map).
- **Part 1 (`01-JOURNEYS-AND-WORKFLOWS.md`)**: Deliverables #4 (Buyer Journeys), #5 (Seller Journeys), #6 (Admin Journeys), #7 (Unified Services Workflow), #8 (Emergency Dispatch Workflow), #9 (Transaction Integration Workflow), #14 (Screen Inventory), #15 (Navigation Map).
- **Part 2 (`02-DATA-API-AND-RBAC.md`)**: Deliverables #11 (Current vs Proposed Prisma ERD), #12 (API Inventory), #13 (Admin RBAC Matrix).
- **Part 3 (`03-SECURITY-ROADMAP-AND-DECISIONS.md`)**: Deliverables #17 (Security & Reliability), #18 (Phased Implementation Roadmap), #19 (Risk Register), #20 (Decisions Requiring Owner Approval).

---

## 1. Current Architecture Report (#1)

### Stack & Topology
- **Backend (`backend/`)**: NestJS 10 + Fastify + Prisma 5 + PostgreSQL (with PostGIS) + Redis + BullMQ (`50+` modular monolith modules under `/api/v1`).
- **Admin Dashboard (`admin-web/`)**: React 18 + Vite + TypeScript + Tailwind CSS + `@tanstack/react-query` + `react-router-dom`, strictly in-memory JWT access token + cookie refresh, RBAC via `<PagePermissionGuard>` and `<PermissionGate>`.
- **Mobile App (`deal one app/`)**: Flutter + Riverpod + GoRouter + Dio + Shorebird (`36` feature directories).
- **Real-time Infrastructure Finding**: **No `@WebSocketGateway` exists in `backend/src/`**. Live status updates currently rely on HTTP polling + push notifications (`notifications` module).

### Key Verified Strengths (Reusable)
1. **Multi-Section Onboarding (`section-memberships`)**: `Section` (6 sections), `BusinessActivityType`, `SectionMembership`, `ActivityPermission`, `MembershipApplication`, `MembershipAuditLog`.
2. **Unified Transaction Center (`commerce-operations`, `workflows`, `buyer-requests`, `offers`, `negotiations`, `agreements`, `transaction-payments`, `fulfillment`, `disputes`)**: `CommerceTransaction` + policy engine (`TransactionPolicy`, `TransactionStatusConfig`).
3. **Dynamic Taxonomy (`categories`, `filters`)**: Self-referencing `Category`, `CategoryField`, `FilterGroup`, `CategoryFilterDefinition`.
4. **Seller Center (`seller-center`, `seller-settings`, `business-center`)**: Listings CRUD, pricing/inventory summary, bulk pricing with idempotency, `Branch` support.

### Key Verified Gaps
1. **No Dedicated Emergency Dispatch Engine**: Provider online/offline availability, geo-radius matching, concurrent assignment lock, acceptance timeout, and reassignment are not yet modeled.
2. **Unified Services Layer**: Services are stored as `Listing` (`listingKind='service'`) + `Booking`, without a unified service-request/quotation/assignment abstraction across home services, maintenance, and inspections.
3. **Admin Gaps**: Missing dedicated operational pages for Emergency Dispatch Queue, Provider Availability/Coverage, Featured Services scheduling, and Section Listing Detail Configuration.
4. **Flutter Gaps**: Hardcoded automotive fallbacks in `AutomotiveRemoteDataSource`, generic `ListingDetailScreen` across non-real-estate sections, and seller "خدماتي" dashboard displaying oversized duplicate cards.

---

## 2. Target Marketplace Architecture (#2) & Domain Map (#3)

A single **Unified Marketplace Engine** powers all 6 sections via **Shared Listing Core + Section-Specific Configuration (`SectionDetailConfig`, `CategoryField`, `TransactionPolicy`)**:

| Section (`slug`) | Listing Kinds | Core Attributes | Buyer Actions | Seller Actions | Transaction Workflow |
|---|---|---|---|---|---|
| **Real Estate** (`real-estate`) | `sale`, `rent` | Property Type, Area, Beds/Baths, Finishing, Location | Book Viewing, Contact, Financing (if enabled) | Edit, Pause, Manage Viewings | `PropertyViewingBooking` → `RealEstateOffer` → `CommerceTransaction` |
| **Home Appliances & Decor** (`home-appliances`) | `product` | Brand, Model, Condition, Warranty, Variants, Stock | Buy Now, Add to Cart, Compare, Contact | Price/Stock, Bulk Pricing, Orders | `Cart`/`Order` → `CommerceTransaction` → `TransactionFulfillment` |
| **Services** (`services`) | `service` | Service Area, Pricing Model, Availability, Rating | Book Appointment, Request Service, Contact | Manage Services, Bookings, Quotes | `Booking` / `BuyerRequest` → `Offer` → `CommerceTransaction` |
| **Building Materials** (`building-materials`) | `product`, `sale` | Material Type, Unit, Quantity, Delivery Info | Request Quote (RFQ), BOQ, Supply | Submit Quotation, Manage Supply | `RfqRequest` → `Quotation` → `CommerceTransaction` |
| **Cars** (`cars`) | `sale`, `rent`, `service`, `product` | Brand, Model, Year, Mileage, Transmission, Fuel, Condition | Book Inspection, Viewing, Contact, Financing | Manage Cars, Maintenance, Parts | `Booking` / `BuyerRequest` → `CommerceTransaction` |
| **Fashion** (`fashion`) | `product` | Brand, Size, Color, Material, Condition, Variants | Buy Now, Add to Cart, Select Variant | Inventory, Variants, Orders | `Cart`/`Order` → `CommerceTransaction` → `TransactionShipment` |

```mermaid
flowchart TB
  subgraph Clients
    FB[Flutter Buyer App]
    FS[Flutter Seller Center]
    AW[React Admin Dashboard]
  end
  subgraph API[NestJS Modular Monolith /api/v1]
    AUTH[Auth & Admin RBAC]
    CAT[Categories & Section Config]
    LST[Listings & Search]
    SRV[Unified Services & Bookings]
    EMG[Emergency Dispatch Engine]
    TX[Unified Transaction Center]
    SC[Seller Center & Memberships]
  end
  subgraph Data
    PG[(PostgreSQL + PostGIS + Prisma)]
    RD[(Redis Cache & Locks)]
    BQ[(BullMQ Workers)]
  end
  FB & FS & AW --> AUTH --> CAT & LST & SRV & EMG & TX & SC
  CAT & LST & SRV & EMG & TX & SC --> PG & RD & BQ
```

---

## 3. Seller Business Model Investigation (#10)

### Verified Current State in Codebase
Deal One's backend **already implements a Hybrid / Multi-Activity model** via Module 17 (`section-memberships`):
- `Account` (`accountType`: `individual | company | factory | office | store`, `sellerType`: `INDIVIDUAL | BUSINESS | SERVICE_PROVIDER`).
- `SectionMembership` links a `User` to a `Section` and a `BusinessActivityType`.
- For `cars`, `membership-catalog.config.ts` already defines 6 activities: `car_dealer`, `individual_car_seller`, `car_showroom`, `maintenance_center`, `spare_parts_store`, `automotive_service_provider`.
- Legacy `SellerCategoryPermission` (`categorySlug`) and `SellerBusinessProfile.businessType` coexist alongside `SectionMembership`.

### Recommendation: **Multiple Activities via Existing `SectionMembership` (Single-Activity Compatible)**
- **Single Activity Seller**: Holds 1 active `SectionMembership` (e.g., `maintenance_center` only) → Seller Dashboard renders only the matching tab (`خدمات الصيانة` + `الطلبات الواردة`).
- **Multi-Activity Seller**: Holds 2+ active `SectionMembership` rows (e.g., `car_dealer` + `maintenance_center` + `spare_parts_store`) → Seller Dashboard dynamically renders only the approved activity tabs (`سياراتي`, `خدمات الصيانة`, `قطع الغيار`, `الطلبات الواردة`) with 1 unified primary Add button.
- **Database Impact**: Zero breaking schema changes — reuses `Section`, `BusinessActivityType`, `SectionMembership`, `ActivityPermission`, and `Branch`.

---

## 4. Module Dependency Map (#16)

```mermaid
flowchart LR
  Listings --> Categories
  Listings --> Locations
  Listings --> Media
  SellerCenter --> Listings
  SellerCenter --> SectionMemberships
  Bookings --> Listings
  Bookings --> CommerceOps
  AutomotiveOps --> Categories
  AutomotiveOps --> Listings
  AutomotiveOps --> SectionMemberships
  AutomotiveOps --> Notifications
  CommerceOps --> BuyerRequests
  CommerceOps --> Offers
  CommerceOps --> Negotiations
  CommerceOps --> Agreements
  CommerceOps --> Fulfillment
  CommerceOps --> Disputes
```
