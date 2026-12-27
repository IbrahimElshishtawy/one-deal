-- Verified Rollback Script for 20261228003000_phase2_notification_architecture
-- Safe to run on disposable/test DBs or before traffic relies on Phase 2 columns.

DROP TABLE IF EXISTS "notification_deliveries";

DROP INDEX IF EXISTS "idx_notifications_user_unread_active";
DROP INDEX IF EXISTS "notifications_created_at_idx";
DROP INDEX IF EXISTS "notifications_campaign_id_idx";
DROP INDEX IF EXISTS "notifications_user_id_created_at_id_idx";
DROP INDEX IF EXISTS "notifications_idempotency_key_key";

ALTER TABLE "notifications"
  DROP CONSTRAINT IF EXISTS "notifications_campaign_id_fkey",
  DROP COLUMN IF EXISTS "deleted_at",
  DROP COLUMN IF EXISTS "read_at",
  DROP COLUMN IF EXISTS "idempotency_key",
  DROP COLUMN IF EXISTS "action_url",
  DROP COLUMN IF EXISTS "section_slug",
  DROP COLUMN IF EXISTS "priority",
  DROP COLUMN IF EXISTS "category",
  DROP COLUMN IF EXISTS "campaign_id";

DROP INDEX IF EXISTS "notification_campaigns_status_scheduled_at_idx";
DROP INDEX IF EXISTS "notification_campaigns_idempotency_key_key";

ALTER TABLE "notification_campaigns"
  DROP CONSTRAINT IF EXISTS "notification_campaigns_template_id_fkey",
  DROP COLUMN IF EXISTS "cancelled_by_staff_id",
  DROP COLUMN IF EXISTS "cancelled_at",
  DROP COLUMN IF EXISTS "completed_at",
  DROP COLUMN IF EXISTS "started_at",
  DROP COLUMN IF EXISTS "idempotency_key",
  DROP COLUMN IF EXISTS "priority",
  DROP COLUMN IF EXISTS "deep_link",
  DROP COLUMN IF EXISTS "section_slug",
  DROP COLUMN IF EXISTS "template_id";

DROP INDEX IF EXISTS "notification_templates_category_is_active_idx";

ALTER TABLE "notification_templates"
  DROP COLUMN IF EXISTS "updated_by_staff_id",
  DROP COLUMN IF EXISTS "version",
  DROP COLUMN IF EXISTS "variables_schema",
  DROP COLUMN IF EXISTS "channels",
  DROP COLUMN IF EXISTS "section_slug",
  DROP COLUMN IF EXISTS "priority",
  DROP COLUMN IF EXISTS "category";

DROP INDEX IF EXISTS "user_devices_last_seen_at_idx";
DROP INDEX IF EXISTS "user_devices_fcm_token_idx";
DROP INDEX IF EXISTS "user_devices_user_id_is_active_idx";

ALTER TABLE "user_devices"
  DROP COLUMN IF EXISTS "invalidated_at",
  DROP COLUMN IF EXISTS "failure_count",
  DROP COLUMN IF EXISTS "is_active",
  DROP COLUMN IF EXISTS "locale",
  DROP COLUMN IF EXISTS "device_id";

DROP INDEX IF EXISTS "outbox_events_idempotency_key_key";

ALTER TABLE "outbox_events"
  DROP COLUMN IF EXISTS "idempotency_key";

ALTER TABLE "user_notification_preferences"
  DROP COLUMN IF EXISTS "timezone",
  DROP COLUMN IF EXISTS "quiet_hours_end",
  DROP COLUMN IF EXISTS "quiet_hours_start",
  DROP COLUMN IF EXISTS "support_updates",
  DROP COLUMN IF EXISTS "payments_updates",
  DROP COLUMN IF EXISTS "buyer_requests_updates",
  DROP COLUMN IF EXISTS "offers_updates",
  DROP COLUMN IF EXISTS "transactions_updates",
  DROP COLUMN IF EXISTS "orders_updates";
