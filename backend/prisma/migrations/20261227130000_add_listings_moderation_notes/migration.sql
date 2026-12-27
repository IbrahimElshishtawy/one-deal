-- Reconcile Prisma schema drift: add missing listings.moderation_notes column
-- Additive-only, nullable TEXT column matching prisma/schema.prisma (moderationNotes String? @map("moderation_notes") @db.Text)
ALTER TABLE "listings" ADD COLUMN IF NOT EXISTS "moderation_notes" TEXT;
