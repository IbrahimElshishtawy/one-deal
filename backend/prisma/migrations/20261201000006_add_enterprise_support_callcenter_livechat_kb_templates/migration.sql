-- CreateTable: notification_templates
CREATE TABLE "notification_templates" (
    "id" UUID NOT NULL,
    "key" VARCHAR(80) NOT NULL,
    "type" VARCHAR(50) NOT NULL,
    "title_ar" VARCHAR(200) NOT NULL,
    "title_en" VARCHAR(200) NOT NULL,
    "body_ar" TEXT NOT NULL,
    "body_en" TEXT NOT NULL,
    "default_action_url" VARCHAR(300),
    "is_mandatory_system" BOOLEAN NOT NULL DEFAULT false,
    "is_active" BOOLEAN NOT NULL DEFAULT true,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "notification_templates_pkey" PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX "notification_templates_key_key" ON "notification_templates"("key");

-- CreateTable: support_sla_policies
CREATE TABLE "support_sla_policies" (
    "id" UUID NOT NULL,
    "priority" VARCHAR(20) NOT NULL,
    "first_response_minutes" INTEGER NOT NULL,
    "resolution_minutes" INTEGER NOT NULL,
    "escalation_minutes" INTEGER NOT NULL,
    "is_active" BOOLEAN NOT NULL DEFAULT true,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "support_sla_policies_pkey" PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX "support_sla_policies_priority_key" ON "support_sla_policies"("priority");

-- CreateTable: call_center_logs
CREATE TABLE "call_center_logs" (
    "id" UUID NOT NULL,
    "ticket_id" UUID,
    "user_id" UUID,
    "staff_id" UUID NOT NULL,
    "customer_phone" VARCHAR(32),
    "channel" VARCHAR(30) NOT NULL DEFAULT 'PHONE',
    "outcome" VARCHAR(40) NOT NULL,
    "notes" TEXT,
    "callback_at" TIMESTAMPTZ,
    "callback_done" BOOLEAN NOT NULL DEFAULT false,
    "started_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "ended_at" TIMESTAMPTZ,
    "duration_seconds" INTEGER,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "call_center_logs_pkey" PRIMARY KEY ("id")
);
CREATE INDEX "idx_call_center_staff_created" ON "call_center_logs"("staff_id", "created_at" DESC);
CREATE INDEX "idx_call_center_callbacks" ON "call_center_logs"("callback_done", "callback_at");

-- CreateTable: support_chat_sessions
CREATE TABLE "support_chat_sessions" (
    "id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "assigned_staff_id" UUID,
    "status" VARCHAR(30) NOT NULL DEFAULT 'WAITING',
    "subject" VARCHAR(200),
    "linked_ticket_id" UUID,
    "first_response_at" TIMESTAMPTZ,
    "closed_at" TIMESTAMPTZ,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "support_chat_sessions_pkey" PRIMARY KEY ("id")
);
CREATE INDEX "idx_support_chat_status" ON "support_chat_sessions"("status", "updated_at" DESC);
CREATE INDEX "idx_support_chat_staff" ON "support_chat_sessions"("assigned_staff_id", "status");

-- CreateTable: support_chat_messages
CREATE TABLE "support_chat_messages" (
    "id" UUID NOT NULL,
    "session_id" UUID NOT NULL,
    "sender_type" VARCHAR(20) NOT NULL,
    "sender_id" UUID NOT NULL,
    "body" TEXT NOT NULL,
    "attachment_url" VARCHAR(500),
    "is_internal_note" BOOLEAN NOT NULL DEFAULT false,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "support_chat_messages_pkey" PRIMARY KEY ("id")
);
CREATE INDEX "idx_support_chat_messages_session" ON "support_chat_messages"("session_id", "created_at");
ALTER TABLE "support_chat_messages" ADD CONSTRAINT "support_chat_messages_session_id_fkey" FOREIGN KEY ("session_id") REFERENCES "support_chat_sessions"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- CreateTable: canned_responses
CREATE TABLE "canned_responses" (
    "id" UUID NOT NULL,
    "shortcut" VARCHAR(40) NOT NULL,
    "category" VARCHAR(50) NOT NULL DEFAULT 'general',
    "title_ar" VARCHAR(150) NOT NULL,
    "title_en" VARCHAR(150) NOT NULL,
    "body_ar" TEXT NOT NULL,
    "body_en" TEXT NOT NULL,
    "is_active" BOOLEAN NOT NULL DEFAULT true,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "canned_responses_pkey" PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX "canned_responses_shortcut_key" ON "canned_responses"("shortcut");

-- CreateTable: knowledge_base_articles
CREATE TABLE "knowledge_base_articles" (
    "id" UUID NOT NULL,
    "slug" VARCHAR(120) NOT NULL,
    "category" VARCHAR(50) NOT NULL,
    "title_ar" VARCHAR(250) NOT NULL,
    "title_en" VARCHAR(250) NOT NULL,
    "body_ar" TEXT NOT NULL,
    "body_en" TEXT NOT NULL,
    "audience" VARCHAR(30) NOT NULL DEFAULT 'BOTH',
    "is_published" BOOLEAN NOT NULL DEFAULT true,
    "sort_order" INTEGER NOT NULL DEFAULT 0,
    "views_count" INTEGER NOT NULL DEFAULT 0,
    "helpful_count" INTEGER NOT NULL DEFAULT 0,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "knowledge_base_articles_pkey" PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX "knowledge_base_articles_slug_key" ON "knowledge_base_articles"("slug");
CREATE INDEX "idx_kb_articles_cat_audience" ON "knowledge_base_articles"("category", "audience", "is_published");
