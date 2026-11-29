-- Non-destructive incremental migration for Seller Settings & Business Management:
-- 1. seller_business_profiles (1:1 with accounts)
-- 2. user_notification_preferences (1:1 with users)
-- 3. seller_communication_settings (1:1 with accounts)
-- 4. account_closure_requests (workflow with cooling-off period)

CREATE TABLE IF NOT EXISTS "seller_business_profiles" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "account_id" UUID NOT NULL,
    "business_name" VARCHAR(150) NOT NULL,
    "business_type" VARCHAR(20) NOT NULL DEFAULT 'individual',
    "description" TEXT,
    "logo_url" VARCHAR(500),
    "cover_image_url" VARCHAR(500),
    "contact_phone" VARCHAR(25),
    "contact_email" VARCHAR(255),
    "country" VARCHAR(80) NOT NULL DEFAULT 'Egypt',
    "city" VARCHAR(100),
    "district" VARCHAR(100),
    "address" TEXT,
    "latitude" DOUBLE PRECISION,
    "longitude" DOUBLE PRECISION,
    "working_hours" JSONB NOT NULL DEFAULT '{}',
    "social_links" JSONB NOT NULL DEFAULT '{}',
    "website_url" VARCHAR(500),
    "category_settings" JSONB NOT NULL DEFAULT '{}',
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "seller_business_profiles_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "seller_business_profiles_account_id_key" UNIQUE ("account_id"),
    CONSTRAINT "seller_business_profiles_account_id_fkey"
        FOREIGN KEY ("account_id") REFERENCES "accounts"("id")
        ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE IF NOT EXISTS "user_notification_preferences" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "user_id" UUID NOT NULL,
    "in_app_enabled" BOOLEAN NOT NULL DEFAULT true,
    "push_enabled" BOOLEAN NOT NULL DEFAULT true,
    "email_enabled" BOOLEAN NOT NULL DEFAULT true,
    "ad_approved" BOOLEAN NOT NULL DEFAULT true,
    "ad_rejected" BOOLEAN NOT NULL DEFAULT true,
    "ad_changes_required" BOOLEAN NOT NULL DEFAULT true,
    "ad_expiring" BOOLEAN NOT NULL DEFAULT true,
    "ad_expired" BOOLEAN NOT NULL DEFAULT true,
    "new_message" BOOLEAN NOT NULL DEFAULT true,
    "new_conversation" BOOLEAN NOT NULL DEFAULT true,
    "conversation_updates" BOOLEAN NOT NULL DEFAULT true,
    "new_favorite" BOOLEAN NOT NULL DEFAULT true,
    "new_interaction" BOOLEAN NOT NULL DEFAULT true,
    "ad_activity" BOOLEAN NOT NULL DEFAULT true,
    "verification_updates" BOOLEAN NOT NULL DEFAULT true,
    "category_permission_updates" BOOLEAN NOT NULL DEFAULT true,
    "security_alerts" BOOLEAN NOT NULL DEFAULT true,
    "system_announcements" BOOLEAN NOT NULL DEFAULT true,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "user_notification_preferences_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "user_notification_preferences_user_id_key" UNIQUE ("user_id"),
    CONSTRAINT "user_notification_preferences_user_id_fkey"
        FOREIGN KEY ("user_id") REFERENCES "users"("id")
        ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE IF NOT EXISTS "seller_communication_settings" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "account_id" UUID NOT NULL,
    "allow_messages" BOOLEAN NOT NULL DEFAULT true,
    "show_phone" BOOLEAN NOT NULL DEFAULT true,
    "show_contact_on_listings" BOOLEAN NOT NULL DEFAULT true,
    "show_email" BOOLEAN NOT NULL DEFAULT false,
    "auto_welcome_message" TEXT,
    "quick_replies" JSONB NOT NULL DEFAULT '[]',
    "account_visibility" VARCHAR(20) NOT NULL DEFAULT 'public',
    "business_profile_visibility" VARCHAR(20) NOT NULL DEFAULT 'public',
    "contact_visibility" VARCHAR(20) NOT NULL DEFAULT 'all',
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "seller_communication_settings_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "seller_communication_settings_account_id_key" UNIQUE ("account_id"),
    CONSTRAINT "seller_communication_settings_account_id_fkey"
        FOREIGN KEY ("account_id") REFERENCES "accounts"("id")
        ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE IF NOT EXISTS "account_closure_requests" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "user_id" UUID NOT NULL,
    "status" VARCHAR(20) NOT NULL DEFAULT 'PENDING',
    "reason" TEXT,
    "scheduled_deletion_at" TIMESTAMPTZ NOT NULL,
    "requested_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "cancelled_at" TIMESTAMPTZ,

    CONSTRAINT "account_closure_requests_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "account_closure_requests_user_id_fkey"
        FOREIGN KEY ("user_id") REFERENCES "users"("id")
        ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "idx_account_closure_user_status"
    ON "account_closure_requests"("user_id", "status");
