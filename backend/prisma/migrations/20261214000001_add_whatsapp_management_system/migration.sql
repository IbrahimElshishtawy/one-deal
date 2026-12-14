-- Additive-only migration for Deal One WhatsApp Management System
-- Safe to apply without downtime or data loss.

CREATE TABLE IF NOT EXISTS "whatsapp_connections" (
  "id" VARCHAR(32) NOT NULL DEFAULT 'default',
  "provider_type" VARCHAR(30) NOT NULL DEFAULT 'BAILEYS_QR',
  "status" VARCHAR(30) NOT NULL DEFAULT 'DISCONNECTED',
  "connected_phone" VARCHAR(30),
  "display_name" VARCHAR(120),
  "device_jid" VARCHAR(120),
  "last_connected_at" TIMESTAMPTZ,
  "last_disconnected_at" TIMESTAMPTZ,
  "last_error" VARCHAR(500),
  "qr_expires_at" TIMESTAMPTZ,
  "otp_enabled" BOOLEAN NOT NULL DEFAULT true,
  "otp_expiry_seconds" INTEGER NOT NULL DEFAULT 300,
  "otp_resend_cooldown_seconds" INTEGER NOT NULL DEFAULT 60,
  "otp_max_attempts" INTEGER NOT NULL DEFAULT 5,
  "otp_phone_rate_limit_per_15m" INTEGER NOT NULL DEFAULT 3,
  "otp_ip_rate_limit_per_15m" INTEGER NOT NULL DEFAULT 10,
  "otp_account_rate_limit_per_15m" INTEGER NOT NULL DEFAULT 5,
  "fallback_to_sms" BOOLEAN NOT NULL DEFAULT true,
  "updated_by_staff_id" UUID,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "whatsapp_connections_pkey" PRIMARY KEY ("id")
);

CREATE TABLE IF NOT EXISTS "whatsapp_session_metadata" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "connection_id" VARCHAR(32) NOT NULL,
  "encrypted_creds" TEXT NOT NULL,
  "iv" VARCHAR(64) NOT NULL,
  "auth_tag" VARCHAR(64) NOT NULL,
  "key_version" VARCHAR(20) NOT NULL DEFAULT 'v1',
  "session_fingerprint" VARCHAR(128),
  "last_synced_at" TIMESTAMPTZ,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "whatsapp_session_metadata_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "whatsapp_session_metadata_connection_id_fkey"
    FOREIGN KEY ("connection_id") REFERENCES "whatsapp_connections"("id")
    ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE UNIQUE INDEX IF NOT EXISTS "whatsapp_session_metadata_connection_id_key"
  ON "whatsapp_session_metadata"("connection_id");

CREATE TABLE IF NOT EXISTS "whatsapp_templates" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "key" VARCHAR(80) NOT NULL,
  "name" VARCHAR(160) NOT NULL,
  "category" VARCHAR(30) NOT NULL DEFAULT 'TRANSACTIONAL',
  "language" VARCHAR(15) NOT NULL DEFAULT 'ar',
  "body" TEXT NOT NULL,
  "variables" JSONB NOT NULL DEFAULT '[]'::jsonb,
  "provider_template_name" VARCHAR(120),
  "is_active" BOOLEAN NOT NULL DEFAULT true,
  "created_by_staff_id" UUID,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "whatsapp_templates_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX IF NOT EXISTS "whatsapp_templates_key_key"
  ON "whatsapp_templates"("key");
CREATE INDEX IF NOT EXISTS "idx_wa_templates_category_active"
  ON "whatsapp_templates"("category", "is_active");

CREATE TABLE IF NOT EXISTS "whatsapp_campaigns" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "name" VARCHAR(180) NOT NULL,
  "template_id" UUID,
  "rendered_preview" TEXT NOT NULL,
  "audience_filter" JSONB NOT NULL DEFAULT '{}'::jsonb,
  "template_variables" JSONB NOT NULL DEFAULT '{}'::jsonb,
  "status" VARCHAR(30) NOT NULL DEFAULT 'DRAFT',
  "total_recipients" INTEGER NOT NULL DEFAULT 0,
  "sent_count" INTEGER NOT NULL DEFAULT 0,
  "delivered_count" INTEGER NOT NULL DEFAULT 0,
  "failed_count" INTEGER NOT NULL DEFAULT 0,
  "created_by_staff_id" UUID,
  "started_at" TIMESTAMPTZ,
  "completed_at" TIMESTAMPTZ,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "whatsapp_campaigns_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "whatsapp_campaigns_template_id_fkey"
    FOREIGN KEY ("template_id") REFERENCES "whatsapp_templates"("id")
    ON DELETE SET NULL ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "idx_wa_campaigns_status_created"
  ON "whatsapp_campaigns"("status", "created_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_wa_campaigns_template"
  ON "whatsapp_campaigns"("template_id");

CREATE TABLE IF NOT EXISTS "whatsapp_campaign_recipients" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "campaign_id" UUID NOT NULL,
  "user_id" UUID,
  "phone" VARCHAR(25) NOT NULL,
  "customer_name" VARCHAR(160),
  "status" VARCHAR(30) NOT NULL DEFAULT 'PENDING',
  "error_message" VARCHAR(500),
  "sent_at" TIMESTAMPTZ,
  "delivered_at" TIMESTAMPTZ,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "whatsapp_campaign_recipients_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "whatsapp_campaign_recipients_campaign_id_fkey"
    FOREIGN KEY ("campaign_id") REFERENCES "whatsapp_campaigns"("id")
    ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE UNIQUE INDEX IF NOT EXISTS "uq_wa_campaign_recipient_phone"
  ON "whatsapp_campaign_recipients"("campaign_id", "phone");
CREATE INDEX IF NOT EXISTS "idx_wa_campaign_recipient_status"
  ON "whatsapp_campaign_recipients"("campaign_id", "status");

CREATE TABLE IF NOT EXISTS "whatsapp_message_logs" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "idempotency_key" VARCHAR(160) NOT NULL,
  "recipient_phone" VARCHAR(25) NOT NULL,
  "user_id" UUID,
  "message_type" VARCHAR(20) NOT NULL DEFAULT 'DIRECT',
  "template_id" UUID,
  "campaign_id" UUID,
  "campaign_recipient_id" UUID,
  "body_preview" VARCHAR(500) NOT NULL,
  "provider_type" VARCHAR(30) NOT NULL DEFAULT 'BAILEYS_QR',
  "provider_message_id" VARCHAR(160),
  "status" VARCHAR(30) NOT NULL DEFAULT 'QUEUED',
  "attempts" INTEGER NOT NULL DEFAULT 0,
  "error_message" VARCHAR(500),
  "queued_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "sent_at" TIMESTAMPTZ,
  "delivered_at" TIMESTAMPTZ,
  "failed_at" TIMESTAMPTZ,
  "created_by_staff_id" UUID,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "whatsapp_message_logs_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "whatsapp_message_logs_template_id_fkey"
    FOREIGN KEY ("template_id") REFERENCES "whatsapp_templates"("id")
    ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT "whatsapp_message_logs_campaign_id_fkey"
    FOREIGN KEY ("campaign_id") REFERENCES "whatsapp_campaigns"("id")
    ON DELETE SET NULL ON UPDATE CASCADE
);

CREATE UNIQUE INDEX IF NOT EXISTS "whatsapp_message_logs_idempotency_key_key"
  ON "whatsapp_message_logs"("idempotency_key");
CREATE INDEX IF NOT EXISTS "idx_wa_msg_status_created"
  ON "whatsapp_message_logs"("status", "created_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_wa_msg_phone_created"
  ON "whatsapp_message_logs"("recipient_phone", "created_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_wa_msg_type_created"
  ON "whatsapp_message_logs"("message_type", "created_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_wa_msg_campaign"
  ON "whatsapp_message_logs"("campaign_id");
CREATE INDEX IF NOT EXISTS "idx_wa_msg_provider_id"
  ON "whatsapp_message_logs"("provider_message_id");
