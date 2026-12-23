-- Phase 5: Additive migration for Home & Living Financing Requests (Internal Workflow)
-- Honest internal workflow with explicit consent tracking and immutable status history.

CREATE TABLE IF NOT EXISTS "financing_requests" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "user_id" UUID NOT NULL,
  "business_id" UUID,
  "context_type" VARCHAR(30) NOT NULL,
  "context_id" UUID NOT NULL,
  "requested_amount" DECIMAL(14, 2) NOT NULL CHECK ("requested_amount" > 0),
  "tenor_months" INTEGER NOT NULL DEFAULT 12 CHECK ("tenor_months" BETWEEN 3 AND 60),
  "consent_accepted" BOOLEAN NOT NULL DEFAULT FALSE,
  "consent_accepted_at" TIMESTAMPTZ,
  "integration_mode" VARCHAR(30) NOT NULL DEFAULT 'INTERNAL_WORKFLOW',
  "status" VARCHAR(30) NOT NULL DEFAULT 'DRAFT',
  "notes" TEXT,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT "financing_requests_pkey" PRIMARY KEY ("id")
);

CREATE INDEX IF NOT EXISTS "idx_financing_requests_user_status"
  ON "financing_requests" ("user_id", "status", "created_at" DESC);

CREATE INDEX IF NOT EXISTS "idx_financing_requests_status_created"
  ON "financing_requests" ("status", "created_at" DESC);

CREATE TABLE IF NOT EXISTS "financing_status_history" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "request_id" UUID NOT NULL,
  "previous_status" VARCHAR(30),
  "new_status" VARCHAR(30) NOT NULL,
  "actor_type" VARCHAR(20) NOT NULL,
  "actor_id" UUID,
  "reason" TEXT,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT "financing_status_history_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "financing_status_history_request_id_fkey"
    FOREIGN KEY ("request_id") REFERENCES "financing_requests"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "idx_financing_history_request_created"
  ON "financing_status_history" ("request_id", "created_at" DESC);
