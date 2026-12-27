-- Additive Migration: Real Estate Purchase & Rental Offers + Policy
-- Safe, non-destructive, zero breaking changes to existing tables.

ALTER TYPE "RealEstatePaymentMethod" ADD VALUE IF NOT EXISTS 'FINANCING';

DO $$ BEGIN
  CREATE TYPE "RealEstatePaymentFrequency" AS ENUM ('ONE_TIME', 'MONTHLY', 'QUARTERLY', 'SEMI_ANNUAL', 'ANNUAL');
EXCEPTION WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
  CREATE TYPE "RealEstateRentalPeriodType" AS ENUM ('MONTHLY', 'YEARLY', 'FIXED_TERM');
EXCEPTION WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
  CREATE TYPE "RealEstateOfferType" AS ENUM ('PURCHASE', 'RENTAL');
EXCEPTION WHEN duplicate_object THEN null;
END $$;

ALTER TABLE "real_estate_workflow_sessions"
  ADD COLUMN IF NOT EXISTS "offer_type" "RealEstateOfferType",
  ADD COLUMN IF NOT EXISTS "negotiation_thread_id" UUID,
  ADD COLUMN IF NOT EXISTS "commerce_transaction_id" UUID;

CREATE UNIQUE INDEX IF NOT EXISTS "real_estate_workflow_sessions_commerce_transaction_id_key"
  ON "real_estate_workflow_sessions"("commerce_transaction_id")
  WHERE "commerce_transaction_id" IS NOT NULL;

CREATE TABLE IF NOT EXISTS "real_estate_purchase_offers" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "workflow_id" UUID NOT NULL,
  "listing_id" UUID NOT NULL,
  "buyer_user_id" UUID NOT NULL,
  "seller_account_id" UUID NOT NULL,
  "parent_offer_id" UUID,
  "version_number" INTEGER NOT NULL DEFAULT 1,
  "offered_by_user_id" UUID NOT NULL,
  "offered_by_role" VARCHAR(20) NOT NULL,
  "listed_price" DECIMAL(14,2) NOT NULL,
  "proposed_price" DECIMAL(14,2) NOT NULL,
  "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
  "payment_method" "RealEstatePaymentMethod" NOT NULL DEFAULT 'CASH',
  "down_payment" DECIMAL(14,2),
  "remaining_amount" DECIMAL(14,2),
  "installment_count" INTEGER,
  "installment_amount" DECIMAL(14,2),
  "payment_frequency" "RealEstatePaymentFrequency",
  "payment_start_date" DATE,
  "handover_date" DATE,
  "inspection_terms" TEXT,
  "special_terms" TEXT,
  "buyer_notes" TEXT,
  "status" "RealEstateOfferStatus" NOT NULL DEFAULT 'PENDING',
  "expires_at" TIMESTAMPTZ NOT NULL,
  "buyer_confirmed_at" TIMESTAMPTZ,
  "seller_confirmed_at" TIMESTAMPTZ,
  "responded_at" TIMESTAMPTZ,
  "rejection_reason" TEXT,
  "idempotency_key" VARCHAR(120),
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "real_estate_purchase_offers_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "real_estate_purchase_offers_workflow_id_fkey" FOREIGN KEY ("workflow_id") REFERENCES "real_estate_workflow_sessions"("id") ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT "chk_re_purchase_offer_positive_price" CHECK ("proposed_price" > 0 AND "listed_price" >= 0),
  CONSTRAINT "chk_re_purchase_offer_non_negative_payments" CHECK (
    ("down_payment" IS NULL OR "down_payment" >= 0) AND
    ("remaining_amount" IS NULL OR "remaining_amount" >= 0) AND
    ("installment_count" IS NULL OR "installment_count" > 0) AND
    ("installment_amount" IS NULL OR "installment_amount" > 0)
  )
);

CREATE UNIQUE INDEX IF NOT EXISTS "uq_re_purchase_offer_idempotency"
  ON "real_estate_purchase_offers"("offered_by_user_id", "idempotency_key")
  WHERE "idempotency_key" IS NOT NULL;
CREATE INDEX IF NOT EXISTS "idx_re_purchase_offers_workflow_version"
  ON "real_estate_purchase_offers"("workflow_id", "version_number" DESC);
CREATE INDEX IF NOT EXISTS "idx_re_purchase_offers_listing_status"
  ON "real_estate_purchase_offers"("listing_id", "status");
CREATE INDEX IF NOT EXISTS "idx_re_purchase_offers_buyer_status"
  ON "real_estate_purchase_offers"("buyer_user_id", "status", "created_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_re_purchase_offers_seller_status"
  ON "real_estate_purchase_offers"("seller_account_id", "status", "created_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_re_purchase_offers_status_expires"
  ON "real_estate_purchase_offers"("status", "expires_at");

CREATE TABLE IF NOT EXISTS "real_estate_rental_offers" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "workflow_id" UUID NOT NULL,
  "listing_id" UUID NOT NULL,
  "buyer_user_id" UUID NOT NULL,
  "seller_account_id" UUID NOT NULL,
  "parent_offer_id" UUID,
  "version_number" INTEGER NOT NULL DEFAULT 1,
  "offered_by_user_id" UUID NOT NULL,
  "offered_by_role" VARCHAR(20) NOT NULL,
  "rental_period_type" "RealEstateRentalPeriodType" NOT NULL DEFAULT 'MONTHLY',
  "listed_rent" DECIMAL(14,2),
  "proposed_rent" DECIMAL(14,2) NOT NULL,
  "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
  "security_deposit" DECIMAL(14,2) NOT NULL DEFAULT 0,
  "advance_payment" DECIMAL(14,2),
  "payment_frequency" "RealEstatePaymentFrequency" NOT NULL DEFAULT 'MONTHLY',
  "lease_duration_months" INTEGER NOT NULL,
  "lease_start_date" DATE NOT NULL,
  "lease_end_date" DATE,
  "renewal_terms" TEXT,
  "rent_escalation_terms" TEXT,
  "termination_terms" TEXT,
  "handover_date" DATE,
  "maintenance_responsibility" TEXT,
  "utilities_responsibility" TEXT,
  "special_terms" TEXT,
  "notes" TEXT,
  "status" "RealEstateOfferStatus" NOT NULL DEFAULT 'PENDING',
  "expires_at" TIMESTAMPTZ NOT NULL,
  "buyer_confirmed_at" TIMESTAMPTZ,
  "seller_confirmed_at" TIMESTAMPTZ,
  "responded_at" TIMESTAMPTZ,
  "rejection_reason" TEXT,
  "idempotency_key" VARCHAR(120),
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "real_estate_rental_offers_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "real_estate_rental_offers_workflow_id_fkey" FOREIGN KEY ("workflow_id") REFERENCES "real_estate_workflow_sessions"("id") ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT "chk_re_rental_offer_positive_rent" CHECK ("proposed_rent" > 0 AND "security_deposit" >= 0 AND "lease_duration_months" > 0),
  CONSTRAINT "chk_re_rental_offer_advance_non_negative" CHECK ("advance_payment" IS NULL OR "advance_payment" >= 0)
);

CREATE UNIQUE INDEX IF NOT EXISTS "uq_re_rental_offer_idempotency"
  ON "real_estate_rental_offers"("offered_by_user_id", "idempotency_key")
  WHERE "idempotency_key" IS NOT NULL;
CREATE INDEX IF NOT EXISTS "idx_re_rental_offers_workflow_version"
  ON "real_estate_rental_offers"("workflow_id", "version_number" DESC);
CREATE INDEX IF NOT EXISTS "idx_re_rental_offers_listing_status"
  ON "real_estate_rental_offers"("listing_id", "status");
CREATE INDEX IF NOT EXISTS "idx_re_rental_offers_buyer_status"
  ON "real_estate_rental_offers"("buyer_user_id", "status", "created_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_re_rental_offers_seller_status"
  ON "real_estate_rental_offers"("seller_account_id", "status", "created_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_re_rental_offers_status_expires"
  ON "real_estate_rental_offers"("status", "expires_at");

CREATE TABLE IF NOT EXISTS "real_estate_offer_policies" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "policy_key" VARCHAR(40) NOT NULL DEFAULT 'DEFAULT',
  "default_expiry_hours" INTEGER NOT NULL DEFAULT 72,
  "min_expiry_hours" INTEGER NOT NULL DEFAULT 12,
  "max_expiry_hours" INTEGER NOT NULL DEFAULT 336,
  "max_counter_rounds" INTEGER NOT NULL DEFAULT 10,
  "max_active_offers_per_listing" INTEGER NOT NULL DEFAULT 25,
  "allow_simultaneous_offers" BOOLEAN NOT NULL DEFAULT true,
  "updated_by_admin_id" UUID,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "real_estate_offer_policies_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "real_estate_offer_policies_policy_key_key" UNIQUE ("policy_key")
);
