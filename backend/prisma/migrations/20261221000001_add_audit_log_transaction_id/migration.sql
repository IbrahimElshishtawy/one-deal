-- Add missing transaction_id column and index on audit_log to match Prisma schema
ALTER TABLE "audit_log"
  ADD COLUMN IF NOT EXISTS "transaction_id" UUID;

CREATE INDEX IF NOT EXISTS "audit_log_transaction_id_created_at_idx"
  ON "audit_log"("transaction_id", "created_at" DESC);
