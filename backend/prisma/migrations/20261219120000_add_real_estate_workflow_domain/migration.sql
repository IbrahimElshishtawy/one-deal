-- Additive migration: Real Estate Unified Workflow Domain
-- Safe for existing data; no columns or tables are dropped or narrowed.

-- 1. Optional viewing metadata extensions on bookings
ALTER TABLE "bookings"
  ADD COLUMN IF NOT EXISTS "viewing_type" VARCHAR(20),
  ADD COLUMN IF NOT EXISTS "suggested_date" DATE,
  ADD COLUMN IF NOT EXISTS "suggested_time" VARCHAR(10),
  ADD COLUMN IF NOT EXISTS "reschedule_reason" TEXT,
  ADD COLUMN IF NOT EXISTS "workflow_session_id" UUID;

-- 2. Enums
DO $$ BEGIN
  CREATE TYPE "RealEstateWorkflowType" AS ENUM (
    'VIEWING',
    'NEGOTIATION',
    'RENTAL',
    'PAYMENT_PLAN_INQUIRY',
    'UNIT_RESERVATION'
  );
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  CREATE TYPE "RealEstatePaymentMethod" AS ENUM ('CASH', 'INSTALLMENT');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  CREATE TYPE "RealEstateOfferStatus" AS ENUM (
    'PENDING',
    'COUNTER_OFFERED',
    'ACCEPTED',
    'REJECTED',
    'WITHDRAWN',
    'EXPIRED'
  );
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

-- 3. Workflow Sessions
CREATE TABLE IF NOT EXISTS "real_estate_workflow_sessions" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "reference" VARCHAR(36) NOT NULL,
  "listing_id" UUID NOT NULL,
  "initiator_user_id" UUID NOT NULL,
  "owner_account_id" UUID NOT NULL,
  "workflow_type" "RealEstateWorkflowType" NOT NULL,
  "current_status" VARCHAR(40) NOT NULL,
  "idempotency_key" VARCHAR(120),
  "booking_id" UUID,
  "viewing_booking_id" UUID,
  "purchase_request_id" UUID,
  "seller_deal_id" UUID,
  "cancellation_reason" TEXT,
  "metadata" JSONB,
  "version" INTEGER NOT NULL DEFAULT 1,
  "expires_at" TIMESTAMPTZ,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "real_estate_workflow_sessions_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX IF NOT EXISTS "real_estate_workflow_sessions_reference_key"
  ON "real_estate_workflow_sessions"("reference");

CREATE UNIQUE INDEX IF NOT EXISTS "uq_re_workflow_initiator_type_idempotency"
  ON "real_estate_workflow_sessions"("initiator_user_id", "workflow_type", "idempotency_key");

CREATE INDEX IF NOT EXISTS "idx_re_workflow_listing_type_status"
  ON "real_estate_workflow_sessions"("listing_id", "workflow_type", "current_status");

CREATE INDEX IF NOT EXISTS "idx_re_workflow_initiator_updated"
  ON "real_estate_workflow_sessions"("initiator_user_id", "updated_at" DESC);

CREATE INDEX IF NOT EXISTS "idx_re_workflow_owner_status_updated"
  ON "real_estate_workflow_sessions"("owner_account_id", "current_status", "updated_at" DESC);

CREATE INDEX IF NOT EXISTS "idx_re_workflow_status_expires"
  ON "real_estate_workflow_sessions"("current_status", "expires_at");

-- 4. Append-Only State Transition History
CREATE TABLE IF NOT EXISTS "real_estate_workflow_transitions" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "workflow_id" UUID NOT NULL,
  "previous_state" VARCHAR(40),
  "new_state" VARCHAR(40) NOT NULL,
  "actor_id" UUID NOT NULL,
  "actor_role" VARCHAR(30) NOT NULL,
  "reason" TEXT,
  "correlation_id" VARCHAR(120),
  "request_id" VARCHAR(120),
  "metadata" JSONB,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "real_estate_workflow_transitions_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "real_estate_workflow_transitions_workflow_id_fkey"
    FOREIGN KEY ("workflow_id") REFERENCES "real_estate_workflow_sessions"("id")
    ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "idx_re_workflow_transitions_workflow_created"
  ON "real_estate_workflow_transitions"("workflow_id", "created_at" ASC);

CREATE INDEX IF NOT EXISTS "idx_re_workflow_transitions_actor_created"
  ON "real_estate_workflow_transitions"("actor_id", "created_at" DESC);

-- 5. Negotiation Offers History
CREATE TABLE IF NOT EXISTS "real_estate_offers" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "workflow_id" UUID NOT NULL,
  "parent_offer_id" UUID,
  "offered_by_user_id" UUID NOT NULL,
  "offered_by_role" VARCHAR(20) NOT NULL,
  "proposed_price" DECIMAL(14, 2) NOT NULL,
  "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
  "payment_method" "RealEstatePaymentMethod" NOT NULL DEFAULT 'CASH',
  "notes" TEXT,
  "status" "RealEstateOfferStatus" NOT NULL DEFAULT 'PENDING',
  "expires_at" TIMESTAMPTZ,
  "responded_at" TIMESTAMPTZ,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "real_estate_offers_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "real_estate_offers_workflow_id_fkey"
    FOREIGN KEY ("workflow_id") REFERENCES "real_estate_workflow_sessions"("id")
    ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "idx_re_offers_workflow_created"
  ON "real_estate_offers"("workflow_id", "created_at" DESC);

CREATE INDEX IF NOT EXISTS "idx_re_offers_status_expires"
  ON "real_estate_offers"("status", "expires_at");

-- 6. Structured Rental Requests
CREATE TABLE IF NOT EXISTS "real_estate_rental_requests" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "workflow_id" UUID NOT NULL,
  "move_in_date" DATE NOT NULL,
  "lease_duration_months" INTEGER NOT NULL,
  "rental_amount" DECIMAL(14, 2),
  "security_deposit" DECIMAL(14, 2),
  "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
  "payment_terms" TEXT,
  "notes" TEXT,
  "status" VARCHAR(40) NOT NULL DEFAULT 'PENDING',
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "real_estate_rental_requests_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "real_estate_rental_requests_workflow_id_key" UNIQUE ("workflow_id"),
  CONSTRAINT "real_estate_rental_requests_workflow_id_fkey"
    FOREIGN KEY ("workflow_id") REFERENCES "real_estate_workflow_sessions"("id")
    ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "idx_re_rental_requests_status_move_in"
  ON "real_estate_rental_requests"("status", "move_in_date");

-- 7. Developer & Project Inquiries / Unit Reservations
CREATE TABLE IF NOT EXISTS "real_estate_project_inquiries" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "workflow_id" UUID NOT NULL,
  "inquiry_type" VARCHAR(40) NOT NULL,
  "project_id" UUID,
  "unit_code" VARCHAR(60),
  "preferred_plan" TEXT,
  "notes" TEXT,
  "developer_response" TEXT,
  "status" VARCHAR(40) NOT NULL DEFAULT 'PENDING',
  "reserved_at" TIMESTAMPTZ,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "real_estate_project_inquiries_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "real_estate_project_inquiries_workflow_id_key" UNIQUE ("workflow_id"),
  CONSTRAINT "real_estate_project_inquiries_workflow_id_fkey"
    FOREIGN KEY ("workflow_id") REFERENCES "real_estate_workflow_sessions"("id")
    ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "idx_re_project_inquiries_type_status"
  ON "real_estate_project_inquiries"("inquiry_type", "status");

CREATE INDEX IF NOT EXISTS "idx_re_project_inquiries_project_unit"
  ON "real_estate_project_inquiries"("project_id", "unit_code");

-- Partial unique index: prevent double active unit reservation for the same project + unit_code
CREATE UNIQUE INDEX IF NOT EXISTS "uq_re_active_unit_reservation"
  ON "real_estate_project_inquiries"("project_id", "unit_code")
  WHERE "inquiry_type" = 'UNIT_RESERVATION'
    AND "status" IN ('UNIT_RESERVED', 'APPROVED')
    AND "unit_code" IS NOT NULL;
