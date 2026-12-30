-- Additive Migration: Maintenance Payment Attempts Ledger
DO $$ BEGIN
  CREATE TYPE "MaintenancePaymentStatus" AS ENUM (
    'INITIATED',
    'PENDING',
    'SUCCEEDED',
    'FAILED',
    'EXPIRED',
    'REFUNDED'
  );
EXCEPTION
  WHEN duplicate_object THEN NULL;
END $$;

CREATE TABLE IF NOT EXISTS "maintenance_payment_attempts" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "invoice_id" UUID NOT NULL,
  "work_order_id" UUID,
  "buyer_user_id" UUID NOT NULL,
  "provider_account_id" UUID NOT NULL,
  "provider" VARCHAR(40) NOT NULL DEFAULT 'PAYMOB',
  "amount" DECIMAL(14,2) NOT NULL,
  "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
  "status" "MaintenancePaymentStatus" NOT NULL DEFAULT 'PENDING',
  "idempotency_key" VARCHAR(140) NOT NULL,
  "provider_reference" VARCHAR(140) NOT NULL,
  "webhook_event_id" VARCHAR(160),
  "raw_webhook_payload" JSONB,
  "failure_reason" TEXT,
  "expires_at" TIMESTAMPTZ,
  "paid_at" TIMESTAMPTZ,
  "refunded_at" TIMESTAMPTZ,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "maintenance_payment_attempts_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "maintenance_payment_attempts_idempotency_key_key" UNIQUE ("idempotency_key"),
  CONSTRAINT "maintenance_payment_attempts_provider_reference_key" UNIQUE ("provider_reference"),
  CONSTRAINT "maintenance_payment_attempts_webhook_event_id_key" UNIQUE ("webhook_event_id"),
  CONSTRAINT "maintenance_payment_attempts_invoice_id_fkey"
    FOREIGN KEY ("invoice_id") REFERENCES "maintenance_invoices"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "idx_maint_pay_att_inv_status"
  ON "maintenance_payment_attempts" ("invoice_id", "status");
CREATE INDEX IF NOT EXISTS "idx_maint_pay_att_status_created"
  ON "maintenance_payment_attempts" ("status", "created_at" DESC);
