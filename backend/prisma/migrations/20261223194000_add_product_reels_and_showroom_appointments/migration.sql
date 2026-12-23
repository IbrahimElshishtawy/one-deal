-- Phase 6: Additive migration for Product Reels & Showroom Appointments
-- Reuses existing Branch & SellerBusinessProfile without duplicating location tables.

CREATE TABLE IF NOT EXISTS "product_reels" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "business_id" UUID NOT NULL,
  "reel_type" VARCHAR(30) NOT NULL DEFAULT 'PRODUCT_SHOWCASE',
  "title" VARCHAR(200) NOT NULL,
  "description" TEXT,
  "video_url" VARCHAR(600) NOT NULL,
  "cover_image_url" VARCHAR(600),
  "linked_listing_id" UUID,
  "linked_bundle_id" UUID,
  "linked_branch_id" UUID,
  "status" VARCHAR(25) NOT NULL DEFAULT 'PENDING_REVIEW',
  "rejection_reason" TEXT,
  "views_count" INTEGER NOT NULL DEFAULT 0,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  "deleted_at" TIMESTAMPTZ,
  CONSTRAINT "product_reels_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "product_reels_business_id_fkey"
    FOREIGN KEY ("business_id") REFERENCES "seller_business_profiles"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "idx_product_reels_status_created"
  ON "product_reels" ("status", "created_at" DESC);

CREATE INDEX IF NOT EXISTS "idx_product_reels_business_status"
  ON "product_reels" ("business_id", "status");

CREATE TABLE IF NOT EXISTS "showroom_appointments" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "buyer_user_id" UUID NOT NULL,
  "business_id" UUID NOT NULL,
  "branch_id" UUID NOT NULL,
  "scheduled_at" TIMESTAMPTZ NOT NULL,
  "notes" TEXT,
  "status" VARCHAR(20) NOT NULL DEFAULT 'REQUESTED',
  "cancel_reason" TEXT,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT "showroom_appointments_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "showroom_appointments_business_id_fkey"
    FOREIGN KEY ("business_id") REFERENCES "seller_business_profiles"("id") ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT "showroom_appointments_branch_id_fkey"
    FOREIGN KEY ("branch_id") REFERENCES "branches"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "idx_showroom_appointments_buyer"
  ON "showroom_appointments" ("buyer_user_id", "scheduled_at" DESC);

CREATE INDEX IF NOT EXISTS "idx_showroom_appointments_branch"
  ON "showroom_appointments" ("business_id", "branch_id", "scheduled_at");
