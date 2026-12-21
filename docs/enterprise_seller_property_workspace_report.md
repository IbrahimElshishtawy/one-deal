# Deal One — Enterprise Seller Property Workspace
## Consolidated Architecture, Implementation & Readiness Report

**Date:** 2026-12-21  
**Scope:** NestJS Backend (`backend/`), Flutter Mobile App (`deal one app/`), React Admin Dashboard (`admin-web/`).

---

## 1. Phase A — Audit & Integration Map

### Reused Existing Infrastructure
- **Backend**: `SellerCenterModule`, `ListingsModule`, `CommerceOperationsModule`, `AdminAuthModule` (`AdminJwtAuthGuard`, `PermissionsGuard`, `@CurrentStaff()`), `PrismaService`, `AuditLog`, `SellerDeal`, `Favorite`, `Conversation`, `Message`, `Booking`, `PropertyViewing`, `PropertyViewingBooking`, `ListingModerationHistory`.
- **Flutter**: `SellerCenterRepository`, `SellerListingActionHandler`, `DealOneBottomNavTokens.safeScrollBottomPadding(context)`, `AppNetworkImage`, `GoRouter`.
- **Admin Web**: `apiClient`, `PermissionGate`, `PagePermissionGuard`, `navigationConfig.ts`, React Query (`@tanstack/react-query`).
  
### Identified Schema Gap (Deferred Pending Approval)
- `backend/prisma/schema.prisma` does **not** currently contain `ListingComment` or `ListingReview` tables.
- Per safety rules, no destructive or unapproved schema migration was executed. Instead, the backend returns `commentsSupported: false` / `reviewsSupported: false`, the Flutter tab renders an honest status message without fake reviews, and the migration + rollback plan is documented in Section 5 below.

---

## 2. Phase B — Backend Implementation (`backend/`)

### Seller Property Workspace APIs (`SellerCenterController` + `PropertyWorkspaceService`)
Protected by `JwtAuthGuard`, `SellerAuthorizationGuard`, `@RequireSellerCapability(CAN_ACCESS_SELLER_DASHBOARD)`, and strict seller-account ownership verification (IDOR-safe):

1. `GET /api/v1/seller-center/listings/:id/workspace`
   - Aggregated KPIs (`viewsCount`, `favoritesCount`, `inquiriesCount`, `contactRevealsCount`, `viewingsCount`, `completenessScore`).
   - Dynamic Smart Context Alerts (`missing_photos`, `missing_location`, `expiring_soon`, `unanswered_inquiries`, `pending_viewings`).
   - Tab badge counts & lifecycle action flags (`canEdit`, `canRenew`, `canPause`, `canResume`, `canMarkSoldOrRented`, `canDuplicate`, `canArchive`, `canDelete`).
2. `GET /api/v1/seller-center/listings/:id/interested`
   - **Favorites** (privacy-safe: display name & avatar only — **never exposes phone/email**; includes `contactStatus` and `canInitiateOutreach`).
   - **Inquiries** (conversations with last message, timestamp, and `unanswered` / `replied` status).
   - **Viewings** (strictly separated `individualBookings` vs `openHouseBookings`).
3. `POST /api/v1/seller-center/listings/:id/outreach`
   - Enforces buyer actually favorited the property (`403` otherwise).
   - Enforces **single-initiative outreach policy** (`409 Conflict` if a conversation already exists).
   - Creates `Conversation` + initial `Message` + `AuditLog` (`seller.property_outreach`) atomically.
4. `POST /api/v1/seller-center/listings/:id/close-deal`
   - Prevents duplicate deal recording (`409 Conflict` if already `sold`/`rented`, guarded by atomic `updateMany`).
   - Transitions listing availability (`sold`/`rented`), creates `SellerDeal` (`COMPLETED`, `sellerReportedOnly: !viaDealOne`), generates a trackable `transactionId` UUID, and writes `AuditLog` (`seller.property_deal_closed`).

### Admin Property Operations APIs (`AdminPropertyOperationsController` + `PropertyOperationsService`)
Protected by `AdminJwtAuthGuard` + `PermissionsGuard` + `@Permissions(...)`:

1. `GET /api/v1/admin/property-operations/listings` (`listings.read`) — Search/filter by title, UUID, seller, status, kind, city + pagination.
2. `GET /api/v1/admin/property-operations/listings/:id` (`listings.read`) — Full property details, authorized seller info, metrics, and linked deals.
3. `GET /api/v1/admin/property-operations/listings/:id/timeline` (`listings.read`) — Chronological real-data Activity Timeline aggregated from `Listing`, `ListingModerationHistory`, `Favorite`, `Conversation`, `Booking`, `SellerDeal`, and `AuditLog`.
4. `POST /api/v1/admin/property-operations/listings/:id/suspend` & `unsuspend` (`listings.moderate`) — Requires `@CurrentStaff().staffId` and mandatory `reason`, writes `AuditLog`.
5. `GET /api/v1/admin/property-operations/bi` (`listings.read`) — Live DB-aggregated Business Intelligence (active properties, avg views, view→inquiry %, inquiry→viewing %, deal closure %, unanswered properties, top engaging properties).

---

## 3. Phase C — Flutter Seller Property Workspace (`deal one app/`)

- Upgraded `SellerListingDetailPage` to Premium Dark Mode (`#111315`, `#1A1D21`, `#2A2F36`, `#F59E0B`, `#3B82F6`, `#F9FAFB`, `#9CA3AF`, `#22C55E`, `#EF4444`) with Arabic RTL support and `DealOneBottomNavTokens.safeScrollBottomPadding(context)`.
- **Property Header**: Thumbnail, title, price, location, kind, status badge, publish/expiry dates, `معاينة كمشتري` (`/listings/:id`), and `⋮` menu.
- **Smart Context Banner**: Tappable backend alerts wired to edit, renew, inquiries, or viewings.
- **2×2 Interactive KPI Cards**: Views, Favorites, Inquiries, Contact Reveals.
- **3 Internal Tabs**: `المهتمون` (Favorites + single-initiative Outreach dialog, Inquiries + open chat, Individual & Open-House Viewings), `التعليقات والتقييمات` (honest migration-pending state), `التفاصيل` (completeness bar, description, attributes, dates, edit CTA).
- **Bottom Action Bar**: `تعديل العقار` + `تم البيع / التأجير` (Deal One vs Outside confirmation dialog returning Transaction UUID).

---

## 4. Phase D — Admin Property Operations (`admin-web/`)

- Added `PropertyOperationsPage` at `/property-operations` (wired into `App.tsx` and `navigationConfig.ts` with `listings.read` guard).
- Live BI strip, multi-filter paginated properties table, Property Details & Chronological Activity Timeline drawer, and RBAC-gated (`listings.moderate`) Suspend/Unsuspend with mandatory reason. Zero mock data.

---

## 5. Proposed Schema Migration Plan (Awaiting Approval)

To enable **Comments / Q&A** and **Verified Reviews** without fake data:
1. Add `ListingComment` (`id UUID`, `listingId UUID`, `authorUserId UUID`, `parentCommentId UUID?`, `body TEXT`, `isSellerReply BOOLEAN`, `isPinned BOOLEAN`, `deletedAt TIMESTAMPTZ`, `createdAt`) with index `(listingId, createdAt DESC)`.
2. Add `ListingReview` (`id UUID`, `listingId UUID`, `reviewerUserId UUID`, `verifiedBookingId UUID?`, `verifiedDealId UUID?`, `rating SMALLINT CHECK (1..5)`, `comment TEXT`, `sellerReply TEXT?`, `sellerRepliedAt TIMESTAMPTZ?`, `createdAt`) with unique constraint `(listingId, reviewerUserId)`.
3. **Rollback Plan**: Purely additive tables; rollback is `DROP TABLE IF EXISTS listing_reviews; DROP TABLE IF EXISTS listing_comments;` with zero impact on existing tables.

---

## 6. Verification Results

- **Backend**: `npm run build` (0 errors) + Jest unit tests (`property-workspace.service.spec.ts`, `property-operations.service.spec.ts` — 6/6 passed).
- **Flutter**: `flutter analyze` on all modified/created files (0 issues).
- **Admin Web**: `npm run build` (`tsc -b && vite build`, 0 errors).
