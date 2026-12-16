-- Phase 20: Forward-Only Schema Drift Reconciliation
-- Reconciles listings.rejection_reason (present in schema.prisma since moderation history)
-- so clean-database migrations succeed without prisma db push.
-- Safe on existing databases (IF NOT EXISTS preserves all existing data).

ALTER TABLE "listings"
  ADD COLUMN IF NOT EXISTS "rejection_reason" TEXT;
