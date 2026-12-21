-- Add remaining missing nullable columns on audit_log to match Prisma schema
ALTER TABLE "audit_log"
  ADD COLUMN IF NOT EXISTS "request_id" VARCHAR(100),
  ADD COLUMN IF NOT EXISTS "old_status" VARCHAR(40),
  ADD COLUMN IF NOT EXISTS "new_status" VARCHAR(40);
