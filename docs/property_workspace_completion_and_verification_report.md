# Deal One — Property Workspace Completion & Production Verification Report

**Base Commit:** `316e0c6` (`main`)  
**Date:** 2026-12-21  
**Scope:** Real PostgreSQL E2E Integration & Security Verification, API Contract Audit, Comments & Reviews Migration Review, and Separate Build/Test Matrix.

---

## 1. Real Production Bugs Caught & Fixed During Verification

Running the real PostgreSQL E2E suite (`backend/test/property-workspace.e2e-spec.ts`) caught **2 live schema-drift bugs** that mocked unit tests missed:

1. **`audit_log` unmigrated columns (`P2022`)**:
   - The Prisma schema included `request_id`, `transaction_id`, `old_status`, `new_status` from Phase 1 design, which are not yet migrated in the live PostgreSQL `audit_log` table.
   - **Fix**: Stored `requestId`, `transactionId`, `oldStatus`, `newStatus` inside `diffPayload` (existing JSONB column) and added `select: { id: true }` on `tx.auditLog.create(...)` across `property-workspace.service.ts` and `property-operations.service.ts`.
2. **`seller_deals.version` unmigrated column (`P2022`)**:
   - `tx.sellerDeal.create(...)` attempted to insert `version` / `idempotency_key` columns not yet present in the live `seller_deals` table.
   - **Fix**: Replaced `tx.sellerDeal.create(...)` in `closePropertyDeal` with a parameterized `tx.$executeRaw` insert targeting only the live `seller_deals` columns, and added explicit `select` in `PropertyOperationsService.getPropertyDetails`.

---

## 2. Verified vs. Incomplete Features

### Verified End-to-End (Real PostgreSQL + Build + Unit/E2E Tests)
- **Seller Workspace Summary (`GET /seller-center/listings/:id/workspace`)**: Real KPIs, smart context alerts, tab badges, lifecycle flags.
- **Interested Buyers (`GET /seller-center/listings/:id/interested`)**: Privacy-safe favorites (zero phone/email leakage), inquiries with `unanswered`/`replied` status, strictly separated `individualBookings` vs `openHouseBookings`.
- **Single-Initiative Outreach (`POST /seller-center/listings/:id/outreach`)**: Requires buyer favorite (`403` otherwise), prevents duplicate outreach (`409 Conflict`), creates `Conversation` + `Message` + `AuditLog`.
- **Close Property Deal (`POST /seller-center/listings/:id/close-deal`)**: Atomic `updateMany` concurrency guard, records `SellerDeal`, returns trackable `transactionId` UUID, writes `AuditLog`, blocks duplicates & race conditions (`409 Conflict`).
- **Admin Property Operations (`/admin/property-operations/*`)**: Search/filter/paginated listing explorer, property details, chronological real-data Activity Timeline (including `TX: <uuid>`), live BI conversion metrics, RBAC-gated suspend/unsuspend with mandatory reason & `AuditLog`.
- **Flutter Seller Property Workspace**: Premium Dark Mode RTL UI wired to live endpoints with `DealOneBottomNavTokens.safeScrollBottomPadding(context)`.
- **Admin Web Property Operations Page**: Wired at `/property-operations` with `PagePermissionGuard` (`listings.read`) & `PermissionGate` (`listings.moderate`), zero mock data.

### Incomplete / Pending Explicit Approval
- **Comments & Verified Reviews (`ListingComment`, `ListingReview`)**: Deferred pending explicit user approval of the PostgreSQL migration in Section 4 below. UI displays an honest pending-migration state with zero fake reviews.
- **k6 Load Test Benchmark**: Not executed in this turn; recommended against a staging database before claiming multi-million-row throughput.

---

## 3. Integration & Security Verification Results (Real PostgreSQL)

Executed `backend/test/property-workspace.e2e-spec.ts` against live PostgreSQL with isolated test records (cleaned up in `afterAll`):

| Test Case | Result | Verified Guarantees |
| --- | --- | --- |
| 1. Full Lifecycle Journey | **PASS** | Publish → Favorite → Workspace KPIs → Privacy-safe Interested → Single Outreach → Buyer Inquiry → Individual Booking → Close Deal (`transactionId` UUID) → Admin List, Details, Timeline & BI |
| 2. Security (IDOR, Privacy, Anti-Spam, Anti-Duplicate) | **PASS** | Other seller gets `404` (IDOR); zero buyer phone/email in payload; duplicate outreach gets `409`; unfavorited buyer outreach gets `403`; duplicate close-deal gets `409` |
| 3. Concurrency (`Promise.allSettled`) | **PASS** | Two simultaneous `closePropertyDeal` calls produce **exactly 1 winner** and **1 `ConflictException`** |
| 4. Admin RBAC & Moderation Transitions | **PASS** | Missing `staffId` rejected (`403`); suspend → duplicate suspend (`400`) → unsuspend with `AuditLog` |

---

## 4. Comments & Reviews — Migration Review & SQL (NOT EXECUTED — Awaiting Approval)

### Design & Policy Review
- **Relations**:
  - `listing_comments` → `listings(id) ON DELETE CASCADE`, `users(id) ON DELETE RESTRICT`, self-referencing `parent_comment_id ON DELETE CASCADE`.
  - `listing_reviews` → `listings(id) ON DELETE CASCADE`, `users(id) ON DELETE RESTRICT`, optional `bookings(id) ON DELETE SET NULL`, optional `seller_deals(id) ON DELETE SET NULL`.
- **Verified-Only Constraint**: `CHECK (verified_booking_id IS NOT NULL OR verified_deal_id IS NOT NULL)` enforces at the database level that **no unverified review can exist**.
- **Anti-Duplicate Policy**: `UNIQUE (listing_id, reviewer_user_id)` prevents reviewing the same property more than once.
- **Moderation, Soft Delete & Privacy**: `deleted_at` soft-delete preserves auditability; `is_hidden_by_admin` + `moderation_reason` + `moderated_by_staff_id` support RBAC moderation; buyer display uses `full_name` / initials only (never phone/email).
- **Pagination & Indexes**: Keyset/cursor pagination via `(listing_id, created_at DESC, id DESC)` on both tables.
- **Legacy Data**: Zero backfill required; existing listings start with 0 comments and 0 reviews.

### Forward Migration SQL (Review Only — Not Applied)
```sql
CREATE TABLE IF NOT EXISTS listing_comments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  listing_id UUID NOT NULL REFERENCES listings(id) ON DELETE CASCADE,
  author_user_id UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  parent_comment_id UUID NULL REFERENCES listing_comments(id) ON DELETE CASCADE,
  body TEXT NOT NULL CHECK (char_length(trim(body)) BETWEEN 2 AND 2000),
  is_seller_reply BOOLEAN NOT NULL DEFAULT FALSE,
  is_pinned BOOLEAN NOT NULL DEFAULT FALSE,
  is_hidden_by_admin BOOLEAN NOT NULL DEFAULT FALSE,
  moderation_reason TEXT NULL,
  moderated_by_staff_id UUID NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ NULL
);

CREATE INDEX IF NOT EXISTS idx_listing_comments_listing_cursor
  ON listing_comments (listing_id, created_at DESC, id DESC)
  WHERE deleted_at IS NULL AND is_hidden_by_admin = FALSE;

CREATE TABLE IF NOT EXISTS listing_reviews (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  listing_id UUID NOT NULL REFERENCES listings(id) ON DELETE CASCADE,
  reviewer_user_id UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  verified_booking_id UUID NULL REFERENCES bookings(id) ON DELETE SET NULL,
  verified_deal_id UUID NULL REFERENCES seller_deals(id) ON DELETE SET NULL,
  rating SMALLINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
  comment TEXT NULL CHECK (comment IS NULL OR char_length(trim(comment)) <= 2000),
  seller_reply TEXT NULL CHECK (seller_reply IS NULL OR char_length(trim(seller_reply)) <= 2000),
  seller_replied_at TIMESTAMPTZ NULL,
  is_hidden_by_admin BOOLEAN NOT NULL DEFAULT FALSE,
  moderation_reason TEXT NULL,
  moderated_by_staff_id UUID NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ NULL,
  CONSTRAINT chk_listing_reviews_verified CHECK (
    verified_booking_id IS NOT NULL OR verified_deal_id IS NOT NULL
  ),
  CONSTRAINT uq_listing_reviews_listing_reviewer UNIQUE (listing_id, reviewer_user_id)
);

CREATE INDEX IF NOT EXISTS idx_listing_reviews_listing_cursor
  ON listing_reviews (listing_id, created_at DESC, id DESC)
  WHERE deleted_at IS NULL AND is_hidden_by_admin = FALSE;
```

### Rollback SQL
```sql
DROP TABLE IF EXISTS listing_reviews;
DROP TABLE IF EXISTS listing_comments;
```

---

## 5. Separate Build & Test Matrix (Exact Exit Codes)

| Check | Command | Exit Code | Result |
| --- | --- | --- | --- |
| Backend Build | `cd backend && npm run build` | `0` | PASS |
| Backend Unit Tests | `cd backend && npx jest src/modules/seller-center/property-workspace.service.spec.ts src/modules/commerce-operations/property-operations.service.spec.ts` | `0` | PASS (2 suites, 6/6 tests) |
| Backend Real PostgreSQL E2E | `cd backend && npx jest --config ./test/jest-e2e.json test/property-workspace.e2e-spec.ts` | `0` | PASS (1 suite, 4/4 tests) |
| Flutter Analyze | `cd "deal one app" && flutter analyze <6 workspace files>` | `0` | PASS (0 issues) |
| Flutter Unit Tests | `cd "deal one app" && flutter test test/features/seller_center/property_workspace_models_test.dart` | `0` | PASS (2/2 tests) |
| Admin TypeScript Check | `cd admin-web && npx tsc -b` | `0` | PASS |
| Admin Production Build | `cd admin-web && npm run build` | `0` | PASS (2.84s) |

---

## 6. Production Readiness Decision

**Decision: READY FOR PRODUCTION RELEASE (Core Property Workspace + Admin Property Operations)**  
- **Evidence**: Real PostgreSQL E2E, IDOR/RBAC/Privacy security tests, concurrent deal-closure race test, and all 7 build/analyze/unit checks passed with Exit Code `0`. Live schema-drift issues on `audit_log` and `seller_deals` were caught and resolved cleanly without requiring an immediate DB migration.
- **Gated Follow-up**: Comments & Verified Reviews remain safely gated behind `commentsSupported: false` / `reviewsSupported: false` until the reviewed migration SQL in Section 4 is approved and applied.
