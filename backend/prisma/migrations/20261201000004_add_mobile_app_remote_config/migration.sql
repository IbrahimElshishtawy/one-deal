-- CreateEnum
CREATE TYPE "AppConfigStatus" AS ENUM ('DRAFT', 'PUBLISHED', 'ARCHIVED', 'ROLLED_BACK');

-- CreateTable
CREATE TABLE "app_config_snapshots" (
    "id" UUID NOT NULL,
    "version" INTEGER NOT NULL,
    "status" "AppConfigStatus" NOT NULL DEFAULT 'DRAFT',
    "environment" VARCHAR(32) NOT NULL DEFAULT 'production',
    "min_app_version" VARCHAR(32) NOT NULL DEFAULT '1.0.0',
    "max_app_version" VARCHAR(32),
    "etag" VARCHAR(64) NOT NULL,
    "change_note" VARCHAR(500),
    "navigation_config" JSONB NOT NULL DEFAULT '{}',
    "screen_layouts" JSONB NOT NULL DEFAULT '{}',
    "pages_config" JSONB NOT NULL DEFAULT '{}',
    "home_config" JSONB NOT NULL DEFAULT '{}',
    "theme_tokens" JSONB NOT NULL DEFAULT '{}',
    "texts_config" JSONB NOT NULL DEFAULT '{}',
    "media_limits" JSONB NOT NULL DEFAULT '{}',
    "emergency_switches" JSONB NOT NULL DEFAULT '{}',
    "created_by_staff_id" UUID,
    "published_by_staff_id" UUID,
    "published_at" TIMESTAMPTZ,
    "rolled_back_from_id" UUID,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "app_config_snapshots_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "app_config_snapshots_version_key" ON "app_config_snapshots"("version");

-- CreateIndex
CREATE INDEX "idx_app_config_status_env" ON "app_config_snapshots"("status", "environment");

-- CreateIndex
CREATE INDEX "idx_app_config_version" ON "app_config_snapshots"("version" DESC);
