# Deal One — Seller Center Enterprise Transformation
## Phase 0: Full System Audit Report

**Date:** 2026-12-21  
**Scope:** Flutter Mobile App (`deal one app/`), NestJS Backend + Prisma (`backend/`), React Admin Dashboard (`admin-web/`).  
**Mode:** Read-only discovery & architectural audit (no production code modified in Phase 0).

---

## 1. Architecture Diagram (Current State vs. Fragmentation)

```mermaid
flowchart TB
  subgraph Flutter["Flutter Mobile App (deal one app/)"]
    SC["SellerCenterPage\n9-Tab Top TabBar"]
    BJ["Buyer Journey\nListings, Favorites, Bookings,\nPurchase Requests, Live Viewings, Chat"]
    Mode["RealEstateUserMode\n(Real Estate only)"]
  end

  subgraph Backend["NestJS 10 + Fastify + Prisma 5 (backend/)"]
    SCHub["seller-center/\nDashboard, Listings, Interactions,\nConversations, SellerDeal (CRM)"]
    BCHub["business-center/\nOverlapping Hub (JwtAuthGuard only)"]
    Orders["orders/\nOrder + State Machine + Outbox"]
    PR["purchase-requests/\nPurchaseRequest + AuditLog"]
    RE["real-estate-workflows/\nRealEstateWorkflowSession + Transitions"]
    Book["bookings/\nBooking + State Machine"]
    View["viewings/\nPropertyViewing + Bookings"]
    Chat["chat/\nREST + SSE Stream"]
    Notif["notifications/ + workers/\nOutboxPublisherProcessor + FCM"]
    AdminOps["admin-operations/ + moderation/\nAuditLog + AdminOrders + AdminRE"]
  end

  subgraph Admin["React 18 Admin Dashboard (admin-web/)"]
    Overview["/ Overview\n(No Commerce KPIs)"]
    OrdersUI["/orders OrdersPage\n(No search, no detail modal)"]
    ViewUI["/viewings ViewingsPage"]
    REUI["/real-estate-operations\n(Orphaned: missing from Sidebar)"]
    AuditUI["/audit-logs AuditLogsPage"]
    IntelUI["/intelligence/commercial\n(Mock Data Only)"]
  end

  SC --> SCHub
  SC --> PR
  SC --> View
  BJ --> Book
  BJ --> PR
  BJ --> View
  BJ --> Chat
  OrdersUI --> AdminOps
  ViewUI --> AdminOps
  REUI --> RE
  AuditUI --> AdminOps
```

---

## 2. Current Implementation Map

### A. Flutter Mobile App (`deal one app/`)
| Area | Current Files | Status |
| --- | --- | --- |
| **Seller Center Shell** | `lib/features/seller_center/presentation/pages/seller_center_page.dart` | 9-tab scrollable top `TabBar` (`Dashboard`, `My Ads`, `Posts`, `Interactions`, `Chat`, `CRM`, `Purchase Requests`, `Viewings`, `Analytics`). |
| **Navigation & Mode Switch** | `lib/core/navigation/presentation/widgets/deal_one_navigation_shell.dart`, `lib/core/navigation/providers/section_navigation_provider.dart` | `accountCapabilitiesProvider` preserves session/account without logout. However, the AppBar "Buyer Mode" button only renders when `sectionSlug == 'real-estate'`. |
| **Clean Architecture** | `lib/features/seller_center/{presentation,application,domain,data}/` | Well-layered; zero direct Dio calls in Widgets. Legacy duplicate widgets exist in `presentation/widgets/my_ads/`. |
| **Bottom Nav Clearance** | `lib/core/navigation/config/deal_one_navigation_tokens.dart` (`safeScrollBottomPadding`) | Helper exists, but **0 files** in `seller_center/`, `purchase_requests/`, or `live_viewings/` use it. |

### B. NestJS Backend (`backend/`)
| Area | Current Modules / Files | Status |
| --- | --- | --- |
| **Seller Hubs** | `src/modules/seller-center/`, `src/modules/business-center/` | Overlapping responsibilities (`overview`, `listings`, `conversations`, `analytics`) with inconsistent guards (`SellerAuthorizationGuard` vs `JwtAuthGuard`). |
| **Commerce Domains** | `orders/`, `purchase-requests/`, `bookings/`, `viewings/`, `real-estate-workflows/`, `rfq/` | 5+ disconnected transaction models. No unified Commerce Transaction Session UUID linking them. |
| **Outbox & Workers** | `src/workers/outbox-publisher.processor.ts` + 8 BullMQ workers | Production-grade Transactional Outbox with atomic claim, stale lock recovery, and exponential backoff. |
| **Realtime** | `src/modules/chat/chat.controller.ts` (`@Sse('stream')`) | SSE exists for chat; no WebSocket gateway or Seller Center realtime event stream. |

### C. Admin Dashboard (`admin-web/`)
| Area | Current Files | Status |
| --- | --- | --- |
| **Orders** | `src/features/orders/OrdersPage.tsx` | Paginated table with status filters; no search (UUID/buyer/seller/property), no detail modal, hardcoded action reasons. |
| **RE Workflows** | `src/features/real-estate-operations/RealEstateOperationsPage.tsx` | **Orphaned route** (missing from `navigationConfig.ts`), no detail view, no `PermissionGate`, hardcoded reasons. |
| **Live Viewings** | `src/features/viewings/ViewingsPage.tsx` | Working stats + detail modal + `ConfirmDialog`. |
| **Commercial Intelligence** | `src/features/intelligence/pages/CommercialOperationsPage.tsx` | **Mock-only UI** (`intelligenceMockData`). |
| **Audit Logs** | `src/features/audit-logs/AuditLogsPage.tsx` | Paginated + CSV/JSON export; missing `to` date, `requestId`, `transactionId`, and `oldStatus -> newStatus` columns. |

---

## 3. Critical Bugs

1. **[SECURITY / RBAC] Unprotected Admin RE Workflow Controller**:
   - `backend/src/modules/real-estate-workflows/admin-real-estate-workflow.controller.ts` (L18) uses `@UseGuards(AdminJwtAuthGuard)` **without `PermissionsGuard` or `@Permissions(...)`**. Any authenticated staff user can force-transition any workflow. Lines 35 & 46 also read `req.staff?.id` instead of `@CurrentStaff()` (`staff.staffId`), risking empty `actorId` in audit trails.
2. **[SECURITY / AUTH] Missing `SellerAuthorizationGuard` on Seller Orders**:
   - `backend/src/modules/orders/orders.controller.ts` (L25) relies only on `JwtAuthGuard` instead of `SellerAuthorizationGuard`.
3. **[FLUTTER / UX] Broken KPI Navigation Jump**:
   - `deal one app/lib/features/seller_center/presentation/widgets/seller_dashboard_tab.dart` (L104): "Total Views" KPI card jumps to tab index `6` (Purchase Requests) instead of `8` (Analytics).
4. **[FLUTTER / UX] Floating Bottom Nav Obscures Content**:
   - `extendBody: true` is active in `DealOneNavigationShell`, but **0 Seller Center / Purchase Requests / Live Viewings screens** apply `DealOneBottomNavTokens.safeScrollBottomPadding(context)`.
5. **[BACKEND / DATA] Unprotected `SellerDeal` Lifecycle**:
   - `backend/src/modules/seller-center/seller-center.service.ts` (L1581–1722): Free-form status updates, hard delete (no soft-delete or cancellation reason), no state machine, no optimistic locking, no `AuditLog`.
6. **[ADMIN / RBAC] Hardcoded Reasons & Missing Permission Gates**:
   - `RealEstateOperationsPage.tsx` has no `PermissionGate` on Cancel/Approve actions and hardcodes `'Cancelled by admin operations'`. `OrdersPage.tsx` hardcodes reasons for hold, review, COD, and refund actions.

---

## 4. Broken API Integrations

1. **Buyer Individual Bookings (`POST /bookings`) Disconnected from Seller Center**:
   - Buyers create individual viewing bookings via `POST /bookings`, and `BookingsRepositoryImpl` already has `PATCH /bookings/:id/status`.
   - However, `SellerViewingsTab` (Tab 7) only fetches Live Open-House Viewings (`/seller/viewings`), leaving individual buyer bookings read-only in `SellerInteractionsTab` with **no accept/reject/complete action**.
2. **Purchase Requests Lack Price Negotiation / Counter-Offer Flow**:
   - `PATCH /purchase-requests/:id/respond` only supports `CONFIRM | COMPLETE | REJECT` — no counter-offer or negotiation state in Flutter.
3. **V2 Placeholder Tab in Primary Seller Navigation**:
   - `SellerPostsTab` (`seller_posts_tab.dart`) has no backend API and occupies Tab 2 of 9.
4. **Admin Commercial Operations Page Uses Mock Data**:
   - `admin-web/src/features/intelligence/pages/CommercialOperationsPage.tsx` is wired to `intelligenceMockData` instead of live backend commerce endpoints.

---

## 5. Missing Backend Connections

- **Unified Commerce Transaction Session**: No unified Transaction UUID / read-model or linking table connecting `Order`, `PurchaseRequest`, `Booking`, `PropertyViewingBooking`, `RealEstateWorkflowSession`, `RfqRequest`, `SellerDeal`, and `Conversation`.
- **Unified Audit Trail**: `bookings/`, `viewings/`, `orders/` (uses separate `AdminOrderAction`), and `SellerDeal` do not emit unified `AuditLog` entries with `requestId` and `transactionId`.
- **Seller Center Realtime Sync**: No SSE/WebSocket event stream for Seller Center order/booking/offer status changes.
- **Buyer ↔ Seller Mode Switch Globally**: `seller_center_page.dart` hides the Buyer Mode switch button outside `sectionSlug == 'real-estate'`.

---

## 6. Missing Admin Monitoring

- **No Unified Commerce Operations Hub**: Commerce monitoring is split across `/orders`, `/viewings`, and the orphaned `/real-estate-operations` route.
- **No Admin Visibility for Bookings, Purchase Requests, Seller Deals, or RFQs**: No dedicated admin endpoints or UI views exist for these entities.
- **No Transaction Explorer**: Cannot search by UUID, buyer, seller, or property, nor filter by date range across transactions.
- **No Transaction Detail Drawer/Page**: `/orders` and `/real-estate-operations` have no detail view showing state transition timeline, linked chat, or admin internal notes.
- **No Seller SLA / Conversion Metrics**: Missing average seller response time and offer-to-deal conversion funnel.

---

## 7. Database Risks (`backend/prisma/schema.prisma`)

1. **Unenforced Foreign Keys**:
   - `Booking.workflowSessionId` (L1381) and `RealEstateWorkflowSession.{bookingId, viewingBookingId, purchaseRequestId, sellerDealId}` (L3445–3448) are plain nullable UUIDs with **no `@relation` / DB FK constraints** — risking orphaned references.
2. **Missing Optimistic Concurrency (`version`)**:
   - Missing on `Listing`, `Booking`, `PurchaseRequest`, `PropertyViewing`, `SellerDeal`, `RfqRequest`, and `Quotation`.
3. **Missing Idempotency Keys**:
   - Missing on `Booking`, `PropertyViewingBooking`, `SellerDeal`, `RfqRequest`, and `Quotation`.
4. **Hard Deletes on `SellerDeal`**:
   - Permanently deletes sales records instead of soft-delete / cancellation with reason.
5. **Unlinked `Conversation`**:
   - `Conversation` is keyed only by `@@unique([listingId, buyerUserId])` with no foreign key to active transactions/sessions.

---

## 8. Performance Risks

- **No Unified Indexed Transaction Read Model**: Aggregating seller KPIs or admin Transaction Explorer across 5+ tables at 2M+ listings will cause expensive cross-table scans without a dedicated indexed `CommerceTransaction` (or materialized/indexed session) table with composite indexes `(sellerId, status, updatedAt)`, `(buyerId, status, updatedAt)`, `(listingId, status)`.
- **Offset Pagination**: Several admin and seller endpoints use offset pagination (`skip`/`take`), which degrades at deep pages under high volume; cursor pagination is needed for Transaction Explorer and Seller Inbox/Orders.
- **Unverified Load Baseline**: No k6/Locust load test results currently exist for Seller Center dashboard, requests, or Admin Transaction Explorer.

---

## 9. Prioritized Implementation Plan

| Phase | Priority | Scope | Key Deliverables |
| --- | --- | --- | --- |
| **Phase 1** | P0 (Immediate) | **Architecture & Data Integrity** | Design unified `CommerceTransaction` / session linking strategy, state machines, FK constraints, `version` + `idempotencyKey` additions, composite indexes, and safe non-destructive migration plan with rollback. |
| **Phase 2** | P0 | **Backend Integration & Security** | Fix `AdminRealEstateWorkflowController` RBAC + `@CurrentStaff()`, add `SellerAuthorizationGuard` to `OrdersController`, unify `AuditLog` emission (`requestId`, `transactionId`, `oldStatus`/`newStatus`), harden `SellerDeal` state machine, expose unified Seller & Admin Commerce APIs. |
| **Phase 3** | P1 | **Flutter Seller Center UX** | Replace 9-tab top bar with Two-Level Navigation (5-item Bottom Nav: Home [Overview/Analytics], My Properties, Add, Requests [Viewings/Offers/Deals], Chat), wire individual `/bookings` actions, fix KPI jump, apply `safeScrollBottomPadding` everywhere, enable global Buyer↔Seller mode switch, remove duplicate controls & `SellerPostsTab`. |
| **Phase 4** | P1 | **Admin Commerce Control Center** | Build `Commerce Operations` section (Live Overview, Transaction Explorer with UUID/buyer/seller/property search & backend pagination, Transaction Details with timeline & audit trail, RBAC-gated admin actions with mandatory reason modals). |
| **Phase 5** | P2 | **Real-Time & Notifications** | Wire all buyer/seller state transitions through `OutboxPublisherProcessor` + FCM + in-app notifications with deep links, deduplication, and backend re-fetch on open. |
| **Phase 6** | P2 | **Quality, Security & Load Testing** | Flutter unit/widget/navigation tests, Backend Jest unit/integration/concurrency/idempotency tests, Admin Vitest tests, Pytest security suite, and k6/Locust load testing with real metrics. |
| **Phase 7** | P3 | **Production Readiness** | Final verification, migration check, monitoring readiness, and final acceptance report. |
