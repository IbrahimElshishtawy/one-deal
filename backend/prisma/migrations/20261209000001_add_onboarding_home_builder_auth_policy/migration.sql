-- CreateTable
CREATE TABLE "onboarding_versions" (
    "id" UUID NOT NULL,
    "version" INTEGER NOT NULL,
    "status" "AppConfigStatus" NOT NULL DEFAULT 'DRAFT',
    "etag" VARCHAR(64) NOT NULL,
    "change_note" VARCHAR(500),
    "created_by_staff_id" UUID,
    "published_by_staff_id" UUID,
    "published_at" TIMESTAMPTZ,
    "rolled_back_from_id" UUID,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "onboarding_versions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "onboarding_slides" (
    "id" UUID NOT NULL,
    "version_id" UUID NOT NULL,
    "sort_order" INTEGER NOT NULL DEFAULT 0,
    "is_enabled" BOOLEAN NOT NULL DEFAULT true,
    "title_ar" VARCHAR(200) NOT NULL,
    "title_en" VARCHAR(200) NOT NULL,
    "description_ar" TEXT NOT NULL,
    "description_en" TEXT NOT NULL,
    "cta_label_ar" VARCHAR(80) NOT NULL DEFAULT 'التالي',
    "cta_label_en" VARCHAR(80) NOT NULL DEFAULT 'Next',
    "cta_action" VARCHAR(40) NOT NULL DEFAULT 'next',
    "cta_route" VARCHAR(200),
    "show_skip" BOOLEAN NOT NULL DEFAULT true,
    "image_url" VARCHAR(1000) NOT NULL,
    "image_storage_key" VARCHAR(500),
    "image_fit" VARCHAR(24) NOT NULL DEFAULT 'cover',
    "image_alignment" VARCHAR(24) NOT NULL DEFAULT 'center',
    "overlay_color" VARCHAR(20) NOT NULL DEFAULT '#0B1B34',
    "overlay_opacity" DOUBLE PRECISION NOT NULL DEFAULT 0.55,
    "starts_at" TIMESTAMPTZ,
    "ends_at" TIMESTAMPTZ,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "onboarding_slides_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "home_page_configs" (
    "id" UUID NOT NULL,
    "version" INTEGER NOT NULL,
    "status" "AppConfigStatus" NOT NULL DEFAULT 'DRAFT',
    "etag" VARCHAR(64) NOT NULL,
    "change_note" VARCHAR(500),
    "created_by_staff_id" UUID,
    "published_by_staff_id" UUID,
    "published_at" TIMESTAMPTZ,
    "rolled_back_from_id" UUID,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "home_page_configs_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "home_widget_definitions" (
    "key" VARCHAR(64) NOT NULL,
    "name_ar" VARCHAR(120) NOT NULL,
    "name_en" VARCHAR(120) NOT NULL,
    "description_ar" TEXT NOT NULL,
    "description_en" TEXT NOT NULL,
    "category" VARCHAR(40) NOT NULL DEFAULT 'content',
    "supported_layouts" JSONB NOT NULL DEFAULT '[]',
    "default_settings" JSONB NOT NULL DEFAULT '{}',
    "is_system" BOOLEAN NOT NULL DEFAULT false,
    "allow_multiple" BOOLEAN NOT NULL DEFAULT false,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "home_widget_definitions_pkey" PRIMARY KEY ("key")
);

-- CreateTable
CREATE TABLE "home_widget_configs" (
    "id" UUID NOT NULL,
    "page_config_id" UUID NOT NULL,
    "widget_key" VARCHAR(64) NOT NULL,
    "title_ar" VARCHAR(160) NOT NULL,
    "title_en" VARCHAR(160) NOT NULL,
    "subtitle_ar" VARCHAR(240),
    "subtitle_en" VARCHAR(240),
    "sort_order" INTEGER NOT NULL DEFAULT 0,
    "is_enabled" BOOLEAN NOT NULL DEFAULT true,
    "layout" VARCHAR(40) NOT NULL DEFAULT 'default',
    "item_limit" INTEGER NOT NULL DEFAULT 10,
    "audience" VARCHAR(32) NOT NULL DEFAULT 'all',
    "visibility_rules" JSONB NOT NULL DEFAULT '{}',
    "settings" JSONB NOT NULL DEFAULT '{}',
    "starts_at" TIMESTAMPTZ,
    "ends_at" TIMESTAMPTZ,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "home_widget_configs_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "home_shortcuts" (
    "id" UUID NOT NULL,
    "title_ar" VARCHAR(100) NOT NULL,
    "title_en" VARCHAR(100) NOT NULL,
    "subtitle_ar" VARCHAR(160),
    "subtitle_en" VARCHAR(160),
    "icon_name" VARCHAR(64) NOT NULL DEFAULT 'category',
    "image_url" VARCHAR(1000),
    "image_storage_key" VARCHAR(500),
    "background_color" VARCHAR(20) NOT NULL DEFAULT '#EEF4FF',
    "text_color" VARCHAR(20) NOT NULL DEFAULT '#0F2A56',
    "destination_type" VARCHAR(32) NOT NULL DEFAULT 'route',
    "destination_route" VARCHAR(250) NOT NULL,
    "destination_slug" VARCHAR(100),
    "size" VARCHAR(20) NOT NULL DEFAULT 'medium',
    "sort_order" INTEGER NOT NULL DEFAULT 0,
    "is_enabled" BOOLEAN NOT NULL DEFAULT true,
    "audience" VARCHAR(32) NOT NULL DEFAULT 'all',
    "starts_at" TIMESTAMPTZ,
    "ends_at" TIMESTAMPTZ,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "home_shortcuts_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "home_promo_banners" (
    "id" UUID NOT NULL,
    "title_ar" VARCHAR(160) NOT NULL,
    "title_en" VARCHAR(160) NOT NULL,
    "description_ar" TEXT,
    "description_en" TEXT,
    "image_url" VARCHAR(1000) NOT NULL,
    "image_storage_key" VARCHAR(500),
    "cta_label_ar" VARCHAR(80),
    "cta_label_en" VARCHAR(80),
    "cta_route" VARCHAR(250) NOT NULL DEFAULT '/search',
    "cta_category_slug" VARCHAR(100),
    "background_color" VARCHAR(20) NOT NULL DEFAULT '#0F2A56',
    "sort_order" INTEGER NOT NULL DEFAULT 0,
    "is_enabled" BOOLEAN NOT NULL DEFAULT true,
    "starts_at" TIMESTAMPTZ,
    "ends_at" TIMESTAMPTZ,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "home_promo_banners_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "auth_policy_configs" (
    "id" VARCHAR(32) NOT NULL DEFAULT 'default',
    "registration_enabled" BOOLEAN NOT NULL DEFAULT true,
    "phone_otp_login_enabled" BOOLEAN NOT NULL DEFAULT true,
    "password_login_enabled" BOOLEAN NOT NULL DEFAULT true,
    "email_verification_required" BOOLEAN NOT NULL DEFAULT false,
    "phone_verification_required" BOOLEAN NOT NULL DEFAULT true,
    "social_login_google_enabled" BOOLEAN NOT NULL DEFAULT false,
    "social_login_apple_enabled" BOOLEAN NOT NULL DEFAULT false,
    "password_min_length" INTEGER NOT NULL DEFAULT 8,
    "password_require_uppercase" BOOLEAN NOT NULL DEFAULT true,
    "password_require_lowercase" BOOLEAN NOT NULL DEFAULT true,
    "password_require_number" BOOLEAN NOT NULL DEFAULT true,
    "password_require_symbol" BOOLEAN NOT NULL DEFAULT false,
    "access_token_ttl_minutes" INTEGER NOT NULL DEFAULT 15,
    "refresh_token_ttl_days" INTEGER NOT NULL DEFAULT 30,
    "max_active_sessions_per_user" INTEGER NOT NULL DEFAULT 5,
    "max_failed_login_attempts" INTEGER NOT NULL DEFAULT 5,
    "lockout_duration_minutes" INTEGER NOT NULL DEFAULT 15,
    "auth_maintenance_mode" BOOLEAN NOT NULL DEFAULT false,
    "auth_maintenance_message_ar" VARCHAR(400) NOT NULL DEFAULT 'نظام تسجيل الدخول في وضع الصيانة المؤقتة حالياً. يرجى المحاولة لاحقاً.',
    "auth_maintenance_message_en" VARCHAR(400) NOT NULL DEFAULT 'Authentication is temporarily under maintenance. Please try again shortly.',
    "security_notifications_enabled" BOOLEAN NOT NULL DEFAULT true,
    "disclose_block_reason_to_user" BOOLEAN NOT NULL DEFAULT true,
    "default_suspension_reason_ar" VARCHAR(400) NOT NULL DEFAULT 'تم تعليق حسابك مؤقتاً لمراجعة الامتثال لسياسات ديل ون.',
    "default_suspension_reason_en" VARCHAR(400) NOT NULL DEFAULT 'Your account is temporarily suspended pending a Deal One policy review.',
    "support_contact_email" VARCHAR(160) NOT NULL DEFAULT 'support@dealone.eg',
    "support_contact_phone" VARCHAR(40) NOT NULL DEFAULT '+201000000000',
    "support_contact_url" VARCHAR(300) NOT NULL DEFAULT 'https://dealone.eg/support',
    "updated_by_staff_id" UUID,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "auth_policy_configs_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "onboarding_versions_version_key" ON "onboarding_versions"("version");

-- CreateIndex
CREATE INDEX "idx_onboarding_versions_status_version" ON "onboarding_versions"("status", "version" DESC);

-- CreateIndex
CREATE INDEX "idx_onboarding_slides_version_order" ON "onboarding_slides"("version_id", "sort_order");

-- CreateIndex
CREATE INDEX "idx_onboarding_slides_version_enabled" ON "onboarding_slides"("version_id", "is_enabled", "sort_order");

-- CreateIndex
CREATE UNIQUE INDEX "home_page_configs_version_key" ON "home_page_configs"("version");

-- CreateIndex
CREATE INDEX "idx_home_page_configs_status_version" ON "home_page_configs"("status", "version" DESC);

-- CreateIndex
CREATE INDEX "idx_home_widget_configs_page_order" ON "home_widget_configs"("page_config_id", "sort_order");

-- CreateIndex
CREATE INDEX "idx_home_widget_configs_page_enabled" ON "home_widget_configs"("page_config_id", "is_enabled", "sort_order");

-- CreateIndex
CREATE INDEX "idx_home_widget_configs_widget_key" ON "home_widget_configs"("widget_key");

-- CreateIndex
CREATE INDEX "idx_home_shortcuts_enabled_order" ON "home_shortcuts"("is_enabled", "sort_order");

-- CreateIndex
CREATE INDEX "idx_home_promo_banners_enabled_order" ON "home_promo_banners"("is_enabled", "sort_order");

ALTER TABLE "onboarding_slides" ADD CONSTRAINT "onboarding_slides_version_id_fkey" FOREIGN KEY ("version_id") REFERENCES "onboarding_versions"("id") ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "home_widget_configs" ADD CONSTRAINT "home_widget_configs_page_config_id_fkey" FOREIGN KEY ("page_config_id") REFERENCES "home_page_configs"("id") ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "home_widget_configs" ADD CONSTRAINT "home_widget_configs_widget_key_fkey" FOREIGN KEY ("widget_key") REFERENCES "home_widget_definitions"("key") ON DELETE RESTRICT ON UPDATE CASCADE;
