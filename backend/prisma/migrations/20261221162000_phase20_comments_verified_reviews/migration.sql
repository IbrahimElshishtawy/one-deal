-- Phase 20B: Listing Comments, Seller Replies & Verified Property Reviews
-- Purely additive, non-destructive migration.

CREATE TABLE IF NOT EXISTS listing_comments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  listing_id UUID NOT NULL REFERENCES listings(id) ON DELETE CASCADE,
  author_user_id UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  parent_comment_id UUID NULL REFERENCES listing_comments(id) ON DELETE CASCADE,
  body TEXT NOT NULL CHECK (char_length(trim(body)) BETWEEN 2 AND 2000),
  is_seller_reply BOOLEAN NOT NULL DEFAULT FALSE,
  is_pinned BOOLEAN NOT NULL DEFAULT FALSE,
  moderation_status VARCHAR(20) NOT NULL DEFAULT 'approved'
    CHECK (moderation_status IN ('approved', 'pending', 'hidden', 'rejected')),
  moderation_reason TEXT NULL,
  moderated_by_staff_id UUID NULL,
  moderated_at TIMESTAMPTZ NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ NULL
);

CREATE INDEX IF NOT EXISTS idx_listing_comments_listing_feed
  ON listing_comments (listing_id, is_pinned DESC, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_listing_comments_parent
  ON listing_comments (parent_comment_id, created_at);

CREATE INDEX IF NOT EXISTS idx_listing_comments_moderation
  ON listing_comments (moderation_status, created_at DESC);

CREATE TABLE IF NOT EXISTS listing_reviews (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  listing_id UUID NOT NULL REFERENCES listings(id) ON DELETE CASCADE,
  reviewer_user_id UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  eligibility_source VARCHAR(30) NOT NULL
    CHECK (eligibility_source IN ('booking', 'viewing_booking', 'seller_deal')),
  verified_booking_id UUID NULL REFERENCES bookings(id) ON DELETE SET NULL,
  verified_viewing_booking_id UUID NULL REFERENCES property_viewing_bookings(id) ON DELETE SET NULL,
  verified_deal_id UUID NULL REFERENCES seller_deals(id) ON DELETE SET NULL,
  rating SMALLINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
  comment TEXT NULL CHECK (comment IS NULL OR char_length(trim(comment)) <= 2000),
  seller_reply TEXT NULL CHECK (seller_reply IS NULL OR char_length(trim(seller_reply)) <= 2000),
  seller_replied_at TIMESTAMPTZ NULL,
  moderation_status VARCHAR(20) NOT NULL DEFAULT 'approved'
    CHECK (moderation_status IN ('approved', 'pending', 'hidden', 'rejected')),
  moderation_reason TEXT NULL,
  moderated_by_staff_id UUID NULL,
  moderated_at TIMESTAMPTZ NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ NULL,
  CONSTRAINT chk_listing_reviews_verified CHECK (
    verified_booking_id IS NOT NULL
    OR verified_viewing_booking_id IS NOT NULL
    OR verified_deal_id IS NOT NULL
  ),
  CONSTRAINT uq_listing_reviews_listing_reviewer UNIQUE (listing_id, reviewer_user_id)
);

CREATE INDEX IF NOT EXISTS idx_listing_reviews_listing_feed
  ON listing_reviews (listing_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_listing_reviews_moderation
  ON listing_reviews (moderation_status, created_at DESC);
