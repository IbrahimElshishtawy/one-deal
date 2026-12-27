-- Phase 2: Additive, Zero-Downtime Notification System Architecture Migration
-- Rollback: Drop notification_deliveries table, drop new indexes, drop added nullable/default columns.

-- 1. Enhance user_devices
ALTER TABLE "user_devices"
  ADD COLUMN IF NOT EXISTS "device_id" VARCHAR(128),
  ADD COLUMN IF NOT EXISTS "locale" VARCHAR(10) NOT NULL DEFAULT 'ar',
  ADD COLUMN IF NOT EXISTS "is_active" BOOLEAN NOT NULL DEFAULT true,
  ADD COLUMN IF NOT EXISTS "failure_count" SMALLINT NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS "invalidated_at" TIMESTAMPTZ;

CREATE INDEX IF NOT EXISTS "user_devices_user_id_is_active_idx" ON "user_devices"("user_id", "is_active");
CREATE INDEX IF NOT EXISTS "user_devices_fcm_token_idx" ON "user_devices"("fcm_token");
CREATE INDEX IF NOT EXISTS "user_devices_last_seen_at_idx" ON "user_devices"("last_seen_at");

-- 2. Enhance notification_templates
ALTER TABLE "notification_templates"
  ADD COLUMN IF NOT EXISTS "category" VARCHAR(30) NOT NULL DEFAULT 'SYSTEM',
  ADD COLUMN IF NOT EXISTS "priority" VARCHAR(20) NOT NULL DEFAULT 'NORMAL',
  ADD COLUMN IF NOT EXISTS "section_slug" VARCHAR(40),
  ADD COLUMN IF NOT EXISTS "channels" JSONB NOT NULL DEFAULT '["IN_APP","PUSH"]'::jsonb,
  ADD COLUMN IF NOT EXISTS "variables_schema" JSONB,
  ADD COLUMN IF NOT EXISTS "version" INTEGER NOT NULL DEFAULT 1,
  ADD COLUMN IF NOT EXISTS "updated_by_staff_id" UUID;

CREATE INDEX IF NOT EXISTS "notification_templates_category_is_active_idx" ON "notification_templates"("category", "is_active");

-- 3. Enhance notification_campaigns
ALTER TABLE "notification_campaigns"
  ADD COLUMN IF NOT EXISTS "template_id" UUID,
  ADD COLUMN IF NOT EXISTS "section_slug" VARCHAR(40),
  ADD COLUMN IF NOT EXISTS "deep_link" VARCHAR(300),
  ADD COLUMN IF NOT EXISTS "priority" VARCHAR(20) NOT NULL DEFAULT 'LOW',
  ADD COLUMN IF NOT EXISTS "idempotency_key" VARCHAR(160),
  ADD COLUMN IF NOT EXISTS "started_at" TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS "completed_at" TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS "cancelled_at" TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS "cancelled_by_staff_id" UUID;

CREATE UNIQUE INDEX IF NOT EXISTS "notification_campaigns_idempotency_key_key" ON "notification_campaigns"("idempotency_key");
CREATE INDEX IF NOT EXISTS "notification_campaigns_status_scheduled_at_idx" ON "notification_campaigns"("status", "scheduled_at");

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'notification_campaigns_template_id_fkey'
  ) THEN
    ALTER TABLE "notification_campaigns"
      ADD CONSTRAINT "notification_campaigns_template_id_fkey"
      FOREIGN KEY ("template_id") REFERENCES "notification_templates"("id") ON DELETE SET NULL ON UPDATE CASCADE;
  END IF;
END $$;

-- 4. Enhance notifications
ALTER TABLE "notifications"
  ADD COLUMN IF NOT EXISTS "campaign_id" UUID,
  ADD COLUMN IF NOT EXISTS "category" VARCHAR(30) NOT NULL DEFAULT 'SYSTEM',
  ADD COLUMN IF NOT EXISTS "priority" VARCHAR(20) NOT NULL DEFAULT 'NORMAL',
  ADD COLUMN IF NOT EXISTS "section_slug" VARCHAR(40),
  ADD COLUMN IF NOT EXISTS "action_url" VARCHAR(300),
  ADD COLUMN IF NOT EXISTS "idempotency_key" VARCHAR(160),
  ADD COLUMN IF NOT EXISTS "read_at" TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS "deleted_at" TIMESTAMPTZ;

CREATE UNIQUE INDEX IF NOT EXISTS "notifications_idempotency_key_key" ON "notifications"("idempotency_key");
CREATE INDEX IF NOT EXISTS "notifications_user_id_created_at_id_idx" ON "notifications"("user_id", "created_at" DESC, "id" DESC);
CREATE INDEX IF NOT EXISTS "notifications_campaign_id_idx" ON "notifications"("campaign_id");
CREATE INDEX IF NOT EXISTS "notifications_created_at_idx" ON "notifications"("created_at");
-- Partial index for high-scale unread count & unread inbox queries
CREATE INDEX IF NOT EXISTS "idx_notifications_user_unread_active"
  ON "notifications"("user_id", "created_at" DESC)
  WHERE "is_read" = false AND "deleted_at" IS NULL;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'notifications_campaign_id_fkey'
  ) THEN
    ALTER TABLE "notifications"
      ADD CONSTRAINT "notifications_campaign_id_fkey"
      FOREIGN KEY ("campaign_id") REFERENCES "notification_campaigns"("id") ON DELETE SET NULL ON UPDATE CASCADE;
  END IF;
END $$;

-- 5. Create notification_deliveries (NEW)
CREATE TABLE IF NOT EXISTS "notification_deliveries" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "notification_id" UUID NOT NULL,
  "device_id" UUID,
  "channel" VARCHAR(20) NOT NULL DEFAULT 'PUSH',
  "status" VARCHAR(20) NOT NULL DEFAULT 'PENDING',
  "provider_message_id" VARCHAR(200),
  "error_code" VARCHAR(64),
  "error_message" TEXT,
  "attempt_count" SMALLINT NOT NULL DEFAULT 0,
  "next_retry_at" TIMESTAMPTZ,
  "sent_at" TIMESTAMPTZ,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "notification_deliveries_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "notification_deliveries_notification_id_fkey"
    FOREIGN KEY ("notification_id") REFERENCES "notifications"("id") ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT "notification_deliveries_device_id_fkey"
    FOREIGN KEY ("device_id") REFERENCES "user_devices"("id") ON DELETE SET NULL ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "notification_deliveries_notification_id_idx" ON "notification_deliveries"("notification_id");
CREATE INDEX IF NOT EXISTS "notification_deliveries_status_next_retry_at_idx" ON "notification_deliveries"("status", "next_retry_at");
CREATE INDEX IF NOT EXISTS "notification_deliveries_created_at_idx" ON "notification_deliveries"("created_at" DESC);

-- 6. Enhance outbox_events
ALTER TABLE "outbox_events"
  ADD COLUMN IF NOT EXISTS "idempotency_key" VARCHAR(160);

CREATE UNIQUE INDEX IF NOT EXISTS "outbox_events_idempotency_key_key" ON "outbox_events"("idempotency_key");

-- 7. Enhance user_notification_preferences
ALTER TABLE "user_notification_preferences"
  ADD COLUMN IF NOT EXISTS "orders_updates" BOOLEAN NOT NULL DEFAULT true,
  ADD COLUMN IF NOT EXISTS "transactions_updates" BOOLEAN NOT NULL DEFAULT true,
  ADD COLUMN IF NOT EXISTS "offers_updates" BOOLEAN NOT NULL DEFAULT true,
  ADD COLUMN IF NOT EXISTS "buyer_requests_updates" BOOLEAN NOT NULL DEFAULT true,
  ADD COLUMN IF NOT EXISTS "payments_updates" BOOLEAN NOT NULL DEFAULT true,
  ADD COLUMN IF NOT EXISTS "support_updates" BOOLEAN NOT NULL DEFAULT true,
  ADD COLUMN IF NOT EXISTS "quiet_hours_start" VARCHAR(5),
  ADD COLUMN IF NOT EXISTS "quiet_hours_end" VARCHAR(5),
  ADD COLUMN IF NOT EXISTS "timezone" VARCHAR(50) NOT NULL DEFAULT 'Africa/Cairo';
