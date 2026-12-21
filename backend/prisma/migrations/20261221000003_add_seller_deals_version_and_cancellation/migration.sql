-- Add missing columns on seller_deals to match Prisma schema (fixes Seller Center 500 P2022)
ALTER TABLE "seller_deals"
  ADD COLUMN IF NOT EXISTS "cancellation_reason" TEXT,
  ADD COLUMN IF NOT EXISTS "cancelled_at" TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS "idempotency_key" VARCHAR(120),
  ADD COLUMN IF NOT EXISTS "version" INTEGER NOT NULL DEFAULT 1;

CREATE UNIQUE INDEX IF NOT EXISTS "seller_deals_idempotency_key_key"
  ON "seller_deals"("idempotency_key");
