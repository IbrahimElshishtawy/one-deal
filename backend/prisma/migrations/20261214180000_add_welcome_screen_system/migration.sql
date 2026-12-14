-- CreateEnum
CREATE TYPE "WelcomeComponentType" AS ENUM (
  'HEADER',
  'HERO_BANNER',
  'ANNOUNCEMENT',
  'PROMO_CARDS',
  'CATEGORIES_PREVIEW',
  'FEATURED_ITEMS',
  'CTA_BUTTONS',
  'FOOTER',
  'CUSTOM_SECTION'
);

-- CreateTable
CREATE TABLE "welcome_screens" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "slug" VARCHAR(80) NOT NULL DEFAULT 'default',
  "tenant_id" UUID,
  "name_ar" VARCHAR(160) NOT NULL DEFAULT 'الشاشة الترحيبية',
  "name_en" VARCHAR(160) NOT NULL DEFAULT 'Welcome Screen',
  "active_version_id" UUID,
  "created_by_id" UUID,
  "updated_by_id" UUID,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT "welcome_screens_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "welcome_screen_versions" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "screen_id" UUID NOT NULL,
  "version" INTEGER NOT NULL,
  "status" "AppConfigStatus" NOT NULL DEFAULT 'DRAFT',
  "etag" VARCHAR(64) NOT NULL DEFAULT '',
  "change_note" VARCHAR(500),
  "published_by_id" UUID,
  "published_at" TIMESTAMPTZ,
  "rolled_back_from_id" UUID,
  "created_by_id" UUID,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT "welcome_screen_versions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "welcome_components" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "version_id" UUID NOT NULL,
  "stable_key" VARCHAR(80) NOT NULL,
  "type" "WelcomeComponentType" NOT NULL,
  "sort_order" INTEGER NOT NULL DEFAULT 0,
  "is_enabled" BOOLEAN NOT NULL DEFAULT true,
  "is_visible" BOOLEAN NOT NULL DEFAULT true,
  "title_ar" VARCHAR(200),
  "title_en" VARCHAR(200),
  "subtitle_ar" VARCHAR(400),
  "subtitle_en" VARCHAR(400),
  "body_ar" TEXT,
  "body_en" TEXT,
  "cta_label_ar" VARCHAR(100),
  "cta_label_en" VARCHAR(100),
  "navigation_target" VARCHAR(500),
  "navigation_type" VARCHAR(20) NOT NULL DEFAULT 'route',
  "style_config" JSONB NOT NULL DEFAULT '{}',
  "content_config" JSONB NOT NULL DEFAULT '{}',
  "starts_at" TIMESTAMPTZ,
  "ends_at" TIMESTAMPTZ,
  "revision" INTEGER NOT NULL DEFAULT 1,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT "welcome_components_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "welcome_component_media" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "component_id" UUID NOT NULL,
  "slot" VARCHAR(40) NOT NULL DEFAULT 'primary',
  "url" VARCHAR(1000) NOT NULL,
  "storage_key" VARCHAR(500),
  "alt_ar" VARCHAR(200),
  "alt_en" VARCHAR(200),
  "content_type" VARCHAR(100),
  "size_bytes" INTEGER,
  "sort_order" INTEGER NOT NULL DEFAULT 0,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT "welcome_component_media_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "welcome_screens_slug_tenant_id_key" ON "welcome_screens"("slug", "tenant_id");
CREATE UNIQUE INDEX "uq_welcome_screens_global_slug" ON "welcome_screens"("slug") WHERE "tenant_id" IS NULL;
CREATE INDEX "idx_welcome_screens_tenant" ON "welcome_screens"("tenant_id");
CREATE INDEX "idx_welcome_screens_slug" ON "welcome_screens"("slug");

CREATE UNIQUE INDEX "welcome_screen_versions_screen_id_version_key" ON "welcome_screen_versions"("screen_id", "version");
CREATE INDEX "idx_welcome_screen_versions_status" ON "welcome_screen_versions"("screen_id", "status");

CREATE UNIQUE INDEX "welcome_components_version_id_stable_key_key" ON "welcome_components"("version_id", "stable_key");
CREATE INDEX "idx_welcome_components_version_order" ON "welcome_components"("version_id", "sort_order");
CREATE INDEX "idx_welcome_components_active" ON "welcome_components"("version_id", "is_enabled", "is_visible");

CREATE INDEX "idx_welcome_component_media_order" ON "welcome_component_media"("component_id", "sort_order");

-- AddForeignKey
ALTER TABLE "welcome_screen_versions"
  ADD CONSTRAINT "welcome_screen_versions_screen_id_fkey"
  FOREIGN KEY ("screen_id") REFERENCES "welcome_screens"("id") ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "welcome_components"
  ADD CONSTRAINT "welcome_components_version_id_fkey"
  FOREIGN KEY ("version_id") REFERENCES "welcome_screen_versions"("id") ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "welcome_component_media"
  ADD CONSTRAINT "welcome_component_media_component_id_fkey"
  FOREIGN KEY ("component_id") REFERENCES "welcome_components"("id") ON DELETE CASCADE ON UPDATE CASCADE;
