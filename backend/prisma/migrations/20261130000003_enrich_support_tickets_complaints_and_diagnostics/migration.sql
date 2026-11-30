-- AlterTable: Enrich support_tickets with reference numbers, complaint/technical metadata,
-- safe diagnostic info, status history timeline, and support responses thread.

ALTER TABLE "support_tickets"
  ADD COLUMN IF NOT EXISTS "reference_number" VARCHAR(32),
  ADD COLUMN IF NOT EXISTS "sub_category" VARCHAR(50),
  ADD COLUMN IF NOT EXISTS "related_user_id" UUID,
  ADD COLUMN IF NOT EXISTS "related_conversation_id" UUID,
  ADD COLUMN IF NOT EXISTS "steps_to_reproduce" TEXT,
  ADD COLUMN IF NOT EXISTS "expected_behavior" TEXT,
  ADD COLUMN IF NOT EXISTS "actual_behavior" TEXT,
  ADD COLUMN IF NOT EXISTS "device_info" JSONB,
  ADD COLUMN IF NOT EXISTS "status_history" JSONB NOT NULL DEFAULT '[]'::jsonb,
  ADD COLUMN IF NOT EXISTS "responses" JSONB NOT NULL DEFAULT '[]'::jsonb;

CREATE UNIQUE INDEX IF NOT EXISTS "support_tickets_reference_number_key"
  ON "support_tickets"("reference_number");

CREATE INDEX IF NOT EXISTS "idx_support_tickets_reference"
  ON "support_tickets"("reference_number");
