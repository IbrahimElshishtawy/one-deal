# Deal One — Property Workspace
## Phase 20: Comments, Verified Reviews & Moderation — Pre-Implementation Audit

**Date:** 2026-12-21  
**Branch:** `main` (`origin/main`)  
**HEAD Commit:** `188a77a` (clean working tree)  
**Mode:** Read-only Pre-Implementation Audit (no Prisma schema edits, no migrations created/applied).

---

## 1. Existing Architecture & Reusable Components

### Backend (`backend/`)
- **Stack**: NestJS 10 + Fastify + Prisma 5 + PostgreSQL 16 + PostGIS + Redis + BullMQ.
- **Reusable Modules & Guards**:
  - `ListingsModule` (`listings`), `SellerCenterModule` (`seller-center` with `PropertyWorkspaceService`), `CommerceOperationsModule` (`admin/property-operations` with `PropertyOperationsService`), `ModerationModule`, `AdminAuthModule` (`AdminJwtAuthGuard`, `PermissionsGuard`, `@CurrentStaff()`, `@Permissions(...)`).
  - `JwtAuthGuard`, `SellerAuthorizationGuard`, `@RequireSellerCapability(...)`, `AuditLog`, `PrismaService`, `RedisService`.
- **Existing Pagination & Response Conventions**:
  - Offset pagination (`page`, `limit`) on admin tables; cursor/limit pagination supported on high-volume feeds.
  - Global response envelope + `ValidationPipe` DTO validation.

### Flutter (`deal one app/`)
- **Buyer Property Details**: `lib/features/real_estate/presentation/pages/real_estate_details_page.dart`.
- **Seller Property Workspace**: `lib/features/seller_center/presentation/pages/seller_listing_detail_page.dart` (already has Tab 2 `التعليقات والتقييمات` wired to `commentsSupported` / `reviewsSupported` flags).
- **Networking & State**: Riverpod 2 (`FutureProvider.autoDispose.family`), Dio via `ApiClient` & `ApiEndpoints`, GoRouter, Premium Dark Mode RTL design tokens.

### Admin Web (`admin-web/`)
- **Existing Moderation & Property Pages**:
  - `src/features/property-operations/PropertyOperationsPage.tsx` (`/property-operations`)
  - `src/features/listings/ListingsPage.tsx` (`/listings`)
  - `src/features/reports/ReportsPage.tsx` (`/reports`)
- **RBAC**: `PagePermissionGuard` and `PermissionGate` using existing seeded permissions (`listings.read`, `listings.moderate`).

---

## 2. Existing Models, Relations & Schema Compatibility Findings

### Confirmed: Zero Duplicate Comment/Review Tables
- `backend/prisma/schema.prisma` contains **no** `ListingComment`, `ListingReview`, `Comment`, or `Review` models (only `SellerDocumentReview`, `OrderPaymentReview`, and `Report`).

### Critical Finding: Existing Schema Drift (Root Cause)
- `npx prisma migrate status` reports **45 migrations applied — Database schema is up to date**.
- However, `schema.prisma` currently contains unmigrated Phase 1 additions on `AuditLog` (`request_id`, `transaction_id`, `old_status`, `new_status`) and `SellerDeal` (`version`, `idempotency_key`) that do **not** exist in the 45 applied migration files.
- **Impact for Phase 20**: Running `prisma migrate dev` blindly would mix unrelated Phase 1 drift into the Phase 20 migration. Therefore, Phase 20 must use a **clean, standalone, hand-reviewed SQL migration** (tested on an isolated PostgreSQL database) that adds ONLY Phase 20 tables/indexes without touching unrelated tables.

---

## 3. Server-Side Review Eligibility Policy (Grounded in Existing Lifecycle)

Based on actual models in `schema.prisma`:

| Source Model | Eligible Condition | Rejected Conditions |
| --- | --- | --- |
| `Booking` (Individual Viewing) | `userId = currentUser.id AND listingId = :id AND status = 'completed'` | `pending`, `confirmed`, `cancelled`, `rejected`, `no_show` |
| `PropertyViewingBooking` (Open House) | `userId = currentUser.id AND viewing.propertyId = :id AND status = 'ATTENDED'` | `CONFIRMED`, `CANCELLED`, `NO_SHOW` |
| `SellerDeal` (Platform-Verified Deal) | `customerUserId = currentUser.id AND listingId = :id AND status = 'COMPLETED' AND sellerReportedOnly = false` | `NEW_INQUIRY`, `NEGOTIATING`, `CANCELLED`, or `sellerReportedOnly = true` (unverified self-report) |

- **Strictly Server-Side**: Client never supplies `userId` or eligibility flags. Backend queries the 3 tables above for `req.user.id` and `listingId`, and also verifies `listing.account.ownerUserId !== req.user.id` (blocks self-review).
- **Conversations / Favorites**: Explicitly **NOT** eligible.

---

## 4. Proposed Database Design (Awaiting Approval)

1. **`listing_comments`**:
   - `id UUID PK`, `listing_id UUID FK -> listings(id) ON DELETE CASCADE`, `author_user_id UUID FK -> users(id) ON DELETE RESTRICT`, `parent_comment_id UUID NULL FK -> listing_comments(id) ON DELETE CASCADE`
   - `body TEXT` (2..2000 chars), `is_seller_reply BOOLEAN DEFAULT FALSE`, `is_pinned BOOLEAN DEFAULT FALSE`
   - `moderation_status VARCHAR(20) DEFAULT 'approved'` (`approved | pending | hidden | rejected`), `moderation_reason TEXT NULL`, `moderated_by_staff_id UUID NULL`, `moderated_at TIMESTAMPTZ NULL`
   - `created_at`, `updated_at`, `deleted_at TIMESTAMPTZ NULL`
   - **Indexes**: `(listing_id, is_pinned DESC, created_at DESC, id DESC) WHERE deleted_at IS NULL AND moderation_status = 'approved'`, `(moderation_status, created_at DESC)`.
2. **`listing_reviews`**:
   - `id UUID PK`, `listing_id UUID FK -> listings(id) ON DELETE CASCADE`, `reviewer_user_id UUID FK -> users(id) ON DELETE RESTRICT`
   - `eligibility_source VARCHAR(30) NOT NULL` (`booking | viewing_booking | seller_deal`)
   - `verified_booking_id UUID NULL FK -> bookings(id) ON DELETE SET NULL`
   - `verified_viewing_booking_id UUID NULL FK -> property_viewing_bookings(id) ON DELETE SET NULL`
   - `verified_deal_id UUID NULL FK -> seller_deals(id) ON DELETE SET NULL`
   - `rating SMALLINT NOT NULL CHECK (rating BETWEEN 1 AND 5)`, `comment TEXT NULL`
   - `seller_reply TEXT NULL`, `seller_replied_at TIMESTAMPTZ NULL`
   - `moderation_status VARCHAR(20) DEFAULT 'approved'`, `moderation_reason TEXT NULL`, `moderated_by_staff_id UUID NULL`, `moderated_at TIMESTAMPTZ NULL`
   - `created_at`, `updated_at`, `deleted_at TIMESTAMPTZ NULL`
   - **DB Constraints**:
     - `UNIQUE (listing_id, reviewer_user_id)` — prevents duplicate reviews even under concurrent requests.
     - `CHECK (verified_booking_id IS NOT NULL OR verified_viewing_booking_id IS NOT NULL OR verified_deal_id IS NOT NULL)` — guarantees no unverified review can be inserted.
   - **Indexes**: `(listing_id, created_at DESC, id DESC) WHERE deleted_at IS NULL AND moderation_status = 'approved'`, `(moderation_status, created_at DESC)`.

---

## 5. Security Risks & Mitigations

- **IDOR / Ownership Bypass**: Verify `comment.authorUserId === req.user.id` for user edits/deletes; verify `listing.account.ownerUserId === req.user.id` for seller replies & pinning.
- **Self-Review**: Block `reviewerUserId === listing.account.ownerUserId` (`403 Forbidden`).
- **Concurrent Duplicate Reviews**: Enforced by PostgreSQL `UNIQUE (listing_id, reviewer_user_id)` (`P2002` → `409 Conflict`).
- **Concurrent Pinning**: Atomic `$transaction` enforcing max pinned comments per listing (e.g., max 1 or 3).
- **XSS / Payload Abuse**: DTO `MaxLength(2000)`, strip/reject raw HTML tags, render as plain text in Flutter & React.
- **Privacy**: Public responses expose only `displayName` & `avatarUrl` — never `phone`, `email`, `bookingId`, or `dealId`.
- **Admin RBAC**: Reuse `listings.read` & `listings.moderate` with mandatory `reason` and `AuditLog` recording `previousState` → `newState`.

---

## 6. Unresolved Business Decisions Requiring Your Approval

Before Phase B (Migration & Implementation), please confirm:

1. **Database Design & Migration**: Approve creating `listing_comments` and `listing_reviews` via a standalone SQL migration (tested on an isolated PostgreSQL test DB first; Production DB untouched).
2. **Max Pinned Comments per Listing**: Recommended **1** pinned comment per listing (atomic swap when pinning a new one), or **3**?
3. **Default Moderation Mode**: Recommended **Post-Moderation** (`moderation_status = 'approved'` immediately, with user reporting + Admin Hide/Reject/Restore), or **Pre-Moderation** (`pending` until admin approves)?
4. **Edit Window**: Allow users to edit their own comment/review anytime (with `updatedAt` indicator), or restrict edits to e.g. 24 hours?
