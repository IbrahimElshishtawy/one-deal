-- Phase 2: Additive migration for Context-Aware & General Store Conversations + Structured Messages
-- Safe & Backward-Compatible:
-- 1. Preserves existing uq_conversation_pair(listing_id, buyer_user_id) for all legacy listing conversations.
-- 2. Adds partial unique indexes to prevent duplicate GENERAL_STORE and contextual conversations per Business.
-- 3. Adds message_type (default 'text') and optional JSONB payload on messages.

ALTER TABLE "conversations"
  ALTER COLUMN "listing_id" DROP NOT NULL,
  ADD COLUMN IF NOT EXISTS "business_id" UUID,
  ADD COLUMN IF NOT EXISTS "context_type" VARCHAR(30) NOT NULL DEFAULT 'LISTING',
  ADD COLUMN IF NOT EXISTS "context_id" UUID;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'conversations_business_id_fkey'
  ) THEN
    ALTER TABLE "conversations"
      ADD CONSTRAINT "conversations_business_id_fkey"
      FOREIGN KEY ("business_id") REFERENCES "seller_business_profiles"("id")
      ON DELETE SET NULL ON UPDATE CASCADE;
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS "idx_conversations_business_context"
  ON "conversations" ("business_id", "context_type", "last_message_at" DESC);

-- Prevent duplicate General Store conversations between a buyer and a business
CREATE UNIQUE INDEX IF NOT EXISTS "uq_conversations_general_store"
  ON "conversations" ("buyer_user_id", "business_id")
  WHERE "context_type" = 'GENERAL_STORE' AND "business_id" IS NOT NULL;

-- Prevent duplicate contextual conversations for the same (buyer, business, context_type, context_id)
CREATE UNIQUE INDEX IF NOT EXISTS "uq_conversations_context_pair"
  ON "conversations" ("buyer_user_id", "business_id", "context_type", "context_id")
  WHERE "context_id" IS NOT NULL AND "context_type" <> 'LISTING';

ALTER TABLE "messages"
  ADD COLUMN IF NOT EXISTS "message_type" VARCHAR(30) NOT NULL DEFAULT 'text',
  ADD COLUMN IF NOT EXISTS "payload" JSONB;
