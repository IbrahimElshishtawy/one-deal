# Deal One — Master System Design & Architecture Discovery
## Part 1: Journeys, Unified Services, Emergency Dispatch, Transaction Integration & Navigation

---

## 1. Buyer Journey Maps (#4)

### Automotive Buyer Journey
`Cars Home` → (`Browse Cars` | `Dynamic Category` | `Search & Filters`) → `Car Details (Shared Shell + Cars Config)` → (`Book Inspection` | `Request Viewing` | `Contact Seller`).
`Maintenance Tab` → `Maintenance Discovery` → `Maintenance Center Detail` → `Service Detail` → `Booking` → `Activity Hub Tracking`.
`Emergency SOS Strip (3 Equal Tiles)` → `Dedicated Emergency Request Screen` → `GPS/Map Pin + Vehicle/Problem` → `Submit (Idempotent)` → `Live Request Tracking` → `Completion & Rating`.

### Services Buyer Journey
`Services Home` → (`Most Requested Services (Organic)` | `Featured Services (Curated)` | `Service Categories`) → `Service Details` → (`Book Appointment` | `Request Service / Quotation`) → `Tracking & Reviews`.

### Shared Buyer Screens (Required States for Every Screen)
Every screen (`Search`, `Listing Details`, `Location Picker`, `Chat`, `Notifications`, `Favorites`, `Transaction Center`, `Orders & Requests`, `Reviews`) enforces:
- **Loading State**: Skeleton / Shimmer.
- **Empty State**: Context-specific Arabic/English message + clear CTA (never conflated with 404).
- **Error State**: Actionable message + `Retry` reloading the exact failed query.

---

## 2. Seller Journey Maps (#5)

```mermaid
flowchart LR
  REG[Seller Registration & Section Membership] --> APPR[Admin Verification & Activity Approval]
  APPR --> DASH[Unified Seller Dashboard]
  DASH --> INV[Price & Inventory + Bulk Updates]
  DASH --> AUTO[Automotive Dashboard: Cars / Maintenance / Spare Parts]
  DASH --> REQ[Incoming Bookings, Quotes & Negotiations]
  REQ --> TX[Unified Transaction Center]
```

- **Automotive Seller Dashboard**: Compact header (business info + 1 primary Add button) → Compact KPI bar (Cars, Maintenance Services, Incoming Requests, Active Items) → Activity-gated Top Tabs (`سياراتي`, `خدمات الصيانة`, `قطع الغيار`, `الطلبات الواردة`) with search, filters, status, edit, and empty state.

---

## 3. Admin Journey Maps (#6)

- **Catalog**: Six Sections → Categories/Subcategories → Dynamic Attributes (`CategoryField`) → Filters → Listing Detail Config (`SectionDetailConfig`).
- **Services**: Service Categories → Providers → Maintenance Centers (featured/ordering) → Featured Services (promotion windows, separate from organic demand).
- **Emergency Operations**: Unassigned Requests Queue → Available Providers → Manual/Auto Assignment → Reassignment → Status Monitoring → Audit Trail.
- **Sellers & Transactions**: Verification Queue → Seller Business Activities (`SectionMembership`) → Transaction Policies, Agreements & Disputes.

---

## 4. Unified Services Engine Workflow (#7)

All service verticals (**Maintenance**, **Home Services**, **Inspection**, **On-demand**, **Appointment-based**) share one infrastructure (`Listing[service]` + `Booking` + `BuyerRequest`/`Quotation` + `CommerceTransaction`):

```mermaid
stateDiagram-v2
  [*] --> REQUESTED: Buyer submits Booking / Service Request
  REQUESTED --> QUOTED: Provider sends Quotation (optional)
  REQUESTED --> CONFIRMED: Instant / Direct Acceptance
  QUOTED --> CONFIRMED: Buyer accepts Quotation
  CONFIRMED --> ASSIGNED: Provider / Technician Assigned
  ASSIGNED --> IN_PROGRESS: Service Started
  IN_PROGRESS --> COMPLETED: Fulfillment Confirmed
  COMPLETED --> REVIEWED: ListingReview submitted
  REQUESTED --> CANCELLED
  CONFIRMED --> CANCELLED
```

- **Conversion to `CommerceTransaction`**: Triggered when a `Booking` or `Quotation` is **CONFIRMED** with a binding price/agreement, reusing `CommerceTransaction` + `TransactionFulfillment` + `TransactionDispute` (no parallel order/payment engine).

---

## 5. Emergency Dispatch Workflow (#8)

```mermaid
stateDiagram-v2
  [*] --> CREATED
  CREATED --> PENDING: Location & Coverage Validated
  PENDING --> PROVIDER_ASSIGNED: Auto or Admin Manual Assignment
  PROVIDER_ASSIGNED --> ACCEPTED: Provider Accepts (within timeout)
  PROVIDER_ASSIGNED --> PENDING: Provider Rejects / Timeout -> Reassign
  ACCEPTED --> IN_PROGRESS: En Route -> Arrived -> Working
  IN_PROGRESS --> COMPLETED: Customer / Provider Confirms
  PENDING --> CANCELLED
  ACCEPTED --> CANCELLED
```

### Operational Policies (Configurable by Admin, Enforced by Backend)
- **Idempotency**: Mandatory `idempotencyKey` (`@unique`) prevents duplicate SOS dispatches on retry.
- **Concurrent Assignment Protection**: Optimistic lock (`version` / atomic `updateMany` where `status = PENDING`) prevents double-assigning two providers.
- **No WebSocket Yet**: Phase 1 tracking uses authenticated polling (`GET /automotive/emergency-requests/:id`) + push notifications; WebSocket/SSE can be added in Phase 2.
- **No Provider Available**: Escalates to Admin Emergency Operations Queue for manual dispatch.

---

## 6. Unified Transaction Center Integration (#9)

| Domain Flow | Pre-Transaction Entity | Conversion Trigger | Transaction Engine Models Used |
|---|---|---|---|
| **Product Purchase (Appliances / Fashion)** | `Cart` / `Order` | Checkout confirmed | `CommerceTransaction`, `TransactionPaymentIntent`, `TransactionFulfillment`, `TransactionShipment` |
| **Real Estate** | `PropertyViewingBooking` / `RealEstateOffer` | Offer accepted | `CommerceTransaction`, `TransactionAgreement`, `TransactionEvent` |
| **Car Sale** | `Booking` (Inspection) / `BuyerRequest` | Offer accepted | `CommerceTransaction`, `NegotiationThread`, `TransactionAgreement` |
| **Building Materials** | `RfqRequest` → `Quotation` | Quotation accepted | `CommerceTransaction`, `TransactionFulfillment`, `TransactionDispute` |
| **Services & Maintenance** | `Booking` / `BuyerRequest` | Provider confirms | `CommerceTransaction`, `TransactionFulfillment`, `ListingReview` |
| **Roadside Emergency** | `EmergencyServiceRequest` | Provider accepts / completes | Optional link to `CommerceTransaction` if paid in-app (owner decision) |

---

## 7. Screen Inventory (#14) & Navigation Map (#15)

| Layer | Screen / Route | Status | Action Required |
|---|---|---|---|
| **Flutter Seller** | `/home-appliances/seller-studio/price-inventory` | Existing (Fixed in Phase 1) | Search, filters, pagination, proper Empty/Error states |
| **Flutter Buyer** | `/cars` (`CarsMaintenanceHomePage`) | Existing | Replace hardcoded categories with backend `/automotive/categories` |
| **Flutter Buyer** | `/cars/maintenance` (`MaintenanceDiscoveryPage`) | New | Dedicated maintenance centers & services discovery |
| **Flutter Buyer** | `/cars/emergency/:serviceSlug` (`EmergencyRequestPage`) | New | Dedicated request form + live status tracking |
| **Flutter Shared** | `/listings/:id` (`ListingDetailScreen`) | Existing | Shared Shell + `SectionDetailConfig` + Owner bar + Google Maps |
| **Flutter Seller** | `/seller-management/cars/services` (`SellerManagementPage`) | Existing (Needs Redesign) | Replace duplicate cards with compact KPIs + activity-gated tabs |
| **Admin Web** | `/automotive-ops` (`AutomotiveOpsPage`) | New | Emergency, Featured Services, Maintenance, Detail Config, Seller Activities |
