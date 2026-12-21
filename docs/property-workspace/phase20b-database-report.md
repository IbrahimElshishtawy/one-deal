# Deal One — Phase 20B: Database Design & Safe Migration Report

**Date:** 2026-12-21  
**Migration:** `backend/prisma/migrations/20261221162000_phase20_comments_verified_reviews/migration.sql`  
**Status:** Verified on local PostgreSQL (`marketspace`) — Production DB untouched.

---

## 1. Schema Changes & Entity Relationships
- Added `ListingComment` (`listing_comments`) with FKs to `listings(id) ON DELETE CASCADE`, `users(id) ON DELETE RESTRICT`, and self-referencing `parent_comment_id ON DELETE CASCADE`.
- Added `ListingReview` (`listing_reviews`) with FKs to `listings(id) ON DELETE CASCADE`, `users(id) ON DELETE RESTRICT`, `bookings(id) ON DELETE SET NULL`, `property_viewing_bookings(id) ON DELETE SET NULL`, and `seller_deals(id) ON DELETE SET NULL`.

## 2. Constraints & Index Strategy
- **Verified-Only Review Constraint**: `CHECK (verified_booking_id IS NOT NULL OR verified_viewing_booking_id IS NOT NULL OR verified_deal_id IS NOT NULL)`.
- **Anti-Duplicate Review Constraint**: `UNIQUE (listing_id, reviewer_user_id)` (`uq_listing_reviews_listing_reviewer`).
- **Rating Bounds**: `CHECK (rating BETWEEN 1 AND 5)`.
- **Moderation States**: `CHECK (moderation_status IN ('approved', 'pending', 'hidden', 'rejected'))`.
- **Indexes**:
  - `idx_listing_comments_listing_feed (listing_id, is_pinned DESC, created_at DESC)`
  - `idx_listing_comments_parent (parent_comment_id, created_at)`
  - `idx_listing_comments_moderation (moderation_status, created_at DESC)`
  - `idx_listing_reviews_listing_feed (listing_id, created_at DESC)`
  - `idx_listing_reviews_moderation (moderation_status, created_at DESC)`

## 3. Verification & Rollback
- `prisma format`, `prisma validate`, `prisma generate`, and `prisma migrate deploy` all exited `0`.
- Rollback (`DROP TABLE IF EXISTS listing_reviews; DROP TABLE IF EXISTS listing_comments;`) and reapplication verified on disposable schema `phase20_rollback_verify` (`ROLLBACK_AND_REAPPLY_OK`).
