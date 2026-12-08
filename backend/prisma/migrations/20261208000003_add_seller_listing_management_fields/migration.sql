-- Additive migration for Seller Listings Management Center
-- Rollback plan: DROP INDEXES below and ALTER TABLE "listings" DROP COLUMN IF EXISTS "is_admin_suspended", "admin_suspension_reason", "admin_suspended_at";

ALTER TABLE "listings"
  ADD COLUMN IF NOT EXISTS "is_admin_suspended" BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS "admin_suspension_reason" TEXT,
  ADD COLUMN IF NOT EXISTS "admin_suspended_at" TIMESTAMPTZ;

CREATE INDEX IF NOT EXISTS "idx_listings_account_active_created"
  ON "listings" ("account_id", "deleted_at", "created_at" DESC);

CREATE INDEX IF NOT EXISTS "idx_listings_account_category"
  ON "listings" ("account_id", "category_id", "deleted_at");

CREATE INDEX IF NOT EXISTS "idx_listings_account_availability"
  ON "listings" ("account_id", "availability_status", "deleted_at");
