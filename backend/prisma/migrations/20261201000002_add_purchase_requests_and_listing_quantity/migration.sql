-- Add available_quantity with non-negative CHECK constraint and PurchaseRequest table

ALTER TABLE "listings"
  ADD COLUMN IF NOT EXISTS "available_quantity" INTEGER NOT NULL DEFAULT 1;

ALTER TABLE "listings"
  DROP CONSTRAINT IF EXISTS "chk_listings_available_quantity_non_negative";

ALTER TABLE "listings"
  ADD CONSTRAINT "chk_listings_available_quantity_non_negative"
  CHECK ("available_quantity" >= 0);

CREATE TYPE "PurchaseRequestStatus" AS ENUM (
  'PENDING_SELLER',
  'CONFIRMED',
  'COMPLETED',
  'REJECTED',
  'CANCELLED'
);

CREATE TABLE "purchase_requests" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "reference" VARCHAR(32) NOT NULL,
  "listing_id" UUID NOT NULL,
  "buyer_user_id" UUID NOT NULL,
  "seller_account_id" UUID NOT NULL,
  "quantity" INTEGER NOT NULL DEFAULT 1,
  "unit_price" DECIMAL(14,2) NOT NULL,
  "total_amount" DECIMAL(14,2) NOT NULL,
  "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
  "status" "PurchaseRequestStatus" NOT NULL DEFAULT 'PENDING_SELLER',
  "idempotency_key" VARCHAR(120) NOT NULL,
  "buyer_notes" TEXT,
  "seller_notes" TEXT,
  "rejection_reason" TEXT,
  "confirmed_at" TIMESTAMPTZ,
  "completed_at" TIMESTAMPTZ,
  "cancelled_at" TIMESTAMPTZ,
  "rejected_at" TIMESTAMPTZ,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "purchase_requests_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "chk_purchase_requests_quantity_positive" CHECK ("quantity" >= 1),
  CONSTRAINT "purchase_requests_listing_id_fkey"
    FOREIGN KEY ("listing_id") REFERENCES "listings"("id") ON DELETE CASCADE,
  CONSTRAINT "purchase_requests_buyer_user_id_fkey"
    FOREIGN KEY ("buyer_user_id") REFERENCES "users"("id") ON DELETE CASCADE,
  CONSTRAINT "purchase_requests_seller_account_id_fkey"
    FOREIGN KEY ("seller_account_id") REFERENCES "accounts"("id") ON DELETE CASCADE
);

CREATE UNIQUE INDEX "purchase_requests_reference_key"
  ON "purchase_requests"("reference");
CREATE UNIQUE INDEX "uq_purchase_request_buyer_idempotency"
  ON "purchase_requests"("buyer_user_id", "idempotency_key");
CREATE UNIQUE INDEX "uq_purchase_request_active_buyer_listing"
  ON "purchase_requests"("buyer_user_id", "listing_id")
  WHERE "status" IN ('PENDING_SELLER', 'CONFIRMED');
CREATE INDEX "idx_purchase_requests_listing_status"
  ON "purchase_requests"("listing_id", "status");
CREATE INDEX "idx_purchase_requests_buyer_created"
  ON "purchase_requests"("buyer_user_id", "created_at" DESC);
CREATE INDEX "idx_purchase_requests_seller_status"
  ON "purchase_requests"("seller_account_id", "status", "created_at" DESC);
