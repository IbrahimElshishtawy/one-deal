-- Phase 16: Refund Ledger, Append-Only Payment Review History, and COD Collection (Strictly Additive)

CREATE TYPE "OrderRefundStatus" AS ENUM ('PENDING', 'COMPLETED', 'FAILED');

ALTER TABLE "order_payments"
  ADD COLUMN IF NOT EXISTS "cod_collected_at" TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS "cod_collected_by_actor_type" VARCHAR(20),
  ADD COLUMN IF NOT EXISTS "cod_collected_by_actor_id" UUID,
  ADD COLUMN IF NOT EXISTS "cod_collection_note" TEXT;

CREATE TABLE "order_refunds" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "order_id" UUID NOT NULL,
  "payment_id" UUID NOT NULL,
  "amount" DECIMAL(14,2) NOT NULL,
  "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
  "reason" TEXT NOT NULL,
  "status" "OrderRefundStatus" NOT NULL DEFAULT 'PENDING',
  "initiated_by_actor_type" VARCHAR(20) NOT NULL,
  "initiated_by_actor_id" UUID NOT NULL,
  "provider_reference" VARCHAR(150),
  "idempotency_key" VARCHAR(128) NOT NULL,
  "request_hash" VARCHAR(64) NOT NULL,
  "failure_reason" TEXT,
  "completed_at" TIMESTAMPTZ,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "order_refunds_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "order_refunds_payment_id_fkey" FOREIGN KEY ("payment_id") REFERENCES "order_payments"("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE UNIQUE INDEX "uq_order_refund_order_idempotency" ON "order_refunds"("order_id", "idempotency_key");
CREATE INDEX "idx_order_refunds_payment_status" ON "order_refunds"("payment_id", "status");
CREATE INDEX "idx_order_refunds_order_created" ON "order_refunds"("order_id", "created_at");

CREATE TABLE "order_payment_reviews" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "order_id" UUID NOT NULL,
  "payment_id" UUID NOT NULL,
  "reviewer_actor_type" VARCHAR(20) NOT NULL,
  "reviewer_actor_id" UUID NOT NULL,
  "decision" VARCHAR(20) NOT NULL,
  "previous_status" "OrderPaymentStatus" NOT NULL,
  "new_status" "OrderPaymentStatus" NOT NULL,
  "reason" TEXT,
  "payment_version" INTEGER NOT NULL,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "order_payment_reviews_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "order_payment_reviews_payment_id_fkey" FOREIGN KEY ("payment_id") REFERENCES "order_payments"("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE INDEX "idx_order_payment_reviews_payment_created" ON "order_payment_reviews"("payment_id", "created_at");
CREATE INDEX "idx_order_payment_reviews_order_created" ON "order_payment_reviews"("order_id", "created_at");
