-- ============================================================================
-- Migration: 20261231020000_add_centralized_reels_foundation
-- Description: Additive schema for the centralized Deal One Reels platform
--              (reels, reel_video_assets, reel_webhook_events, interactions,
--               account_follows, and nullable reports.reel_id).
--
-- Rollback:
--   DROP TABLE IF EXISTS "account_follows";
--   DROP TABLE IF EXISTS "reel_view_events";
--   DROP TABLE IF EXISTS "reel_comments";
--   DROP TABLE IF EXISTS "reel_saves";
--   DROP TABLE IF EXISTS "reel_likes";
--   DROP TABLE IF EXISTS "reel_webhook_events";
--   ALTER TABLE "reports" DROP CONSTRAINT IF EXISTS "reports_reel_id_fkey";
--   DROP INDEX IF EXISTS "idx_reports_reel_status";
--   ALTER TABLE "reports" DROP COLUMN IF EXISTS "reel_id";
--   DROP TABLE IF EXISTS "reel_video_assets";
--   DROP TABLE IF EXISTS "reels";
--   DROP TYPE IF EXISTS "ReelPublicationStatus";
--   DROP TYPE IF EXISTS "ReelModerationStatus";
--   DROP TYPE IF EXISTS "ReelAutoCheckStatus";
--   DROP TYPE IF EXISTS "ReelProcessingStatus";
-- ============================================================================

CREATE TYPE "ReelProcessingStatus" AS ENUM ('UPLOADING', 'PROCESSING', 'READY', 'FAILED');
CREATE TYPE "ReelAutoCheckStatus" AS ENUM ('PENDING', 'PASSED', 'FLAGGED', 'FAILED');
CREATE TYPE "ReelModerationStatus" AS ENUM ('DRAFT', 'PENDING_REVIEW', 'IN_REVIEW', 'ESCALATED', 'APPROVED', 'REJECTED', 'SUSPENDED');
CREATE TYPE "ReelPublicationStatus" AS ENUM ('UNPUBLISHED', 'PUBLISHED', 'ARCHIVED');

CREATE TABLE "reels" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "account_id" UUID NOT NULL,
    "creator_user_id" UUID NOT NULL,
    "section_slug" VARCHAR(60) NOT NULL,
    "category_id" UUID,
    "linked_listing_id" UUID,
    "title" VARCHAR(200) NOT NULL,
    "caption" TEXT,
    "tags" TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[],
    "cover_image_key" VARCHAR(500),
    "cover_image_url" VARCHAR(600),
    "language" VARCHAR(10) NOT NULL DEFAULT 'ar',
    "processing_status" "ReelProcessingStatus" NOT NULL DEFAULT 'UPLOADING',
    "auto_check_status" "ReelAutoCheckStatus" NOT NULL DEFAULT 'PENDING',
    "auto_check_summary" JSONB,
    "moderation_status" "ReelModerationStatus" NOT NULL DEFAULT 'DRAFT',
    "publication_status" "ReelPublicationStatus" NOT NULL DEFAULT 'UNPUBLISHED',
    "assigned_to_staff_id" UUID,
    "reviewed_by_staff_id" UUID,
    "reviewed_at" TIMESTAMPTZ,
    "rejection_reason_code" VARCHAR(60),
    "rejection_reason" TEXT,
    "published_at" TIMESTAMPTZ,
    "views_count" INTEGER NOT NULL DEFAULT 0,
    "unique_views_count" INTEGER NOT NULL DEFAULT 0,
    "likes_count" INTEGER NOT NULL DEFAULT 0,
    "comments_count" INTEGER NOT NULL DEFAULT 0,
    "saves_count" INTEGER NOT NULL DEFAULT 0,
    "shares_count" INTEGER NOT NULL DEFAULT 0,
    "reports_count" INTEGER NOT NULL DEFAULT 0,
    "ranking_score" DOUBLE PRECISION NOT NULL DEFAULT 0,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "deleted_at" TIMESTAMPTZ,

    CONSTRAINT "reels_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "reels_account_id_fkey" FOREIGN KEY ("account_id") REFERENCES "accounts"("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "reels_creator_user_id_fkey" FOREIGN KEY ("creator_user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "reels_category_id_fkey" FOREIGN KEY ("category_id") REFERENCES "categories"("id") ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT "reels_linked_listing_id_fkey" FOREIGN KEY ("linked_listing_id") REFERENCES "listings"("id") ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT "reels_assigned_to_staff_id_fkey" FOREIGN KEY ("assigned_to_staff_id") REFERENCES "staff_users"("id") ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT "reels_reviewed_by_staff_id_fkey" FOREIGN KEY ("reviewed_by_staff_id") REFERENCES "staff_users"("id") ON DELETE SET NULL ON UPDATE CASCADE
);

CREATE INDEX "idx_reels_global_feed" ON "reels"("publication_status", "moderation_status", "processing_status", "published_at" DESC, "id" DESC) WHERE "deleted_at" IS NULL;
CREATE INDEX "idx_reels_section_feed" ON "reels"("section_slug", "publication_status", "moderation_status", "processing_status", "published_at" DESC, "id" DESC) WHERE "deleted_at" IS NULL;
CREATE INDEX "idx_reels_account_storefront" ON "reels"("account_id", "publication_status", "moderation_status", "published_at" DESC) WHERE "deleted_at" IS NULL;
CREATE INDEX "idx_reels_account_studio" ON "reels"("account_id", "created_at" DESC) WHERE "deleted_at" IS NULL;
CREATE INDEX "idx_reels_linked_listing" ON "reels"("linked_listing_id", "publication_status", "moderation_status", "published_at" DESC) WHERE "linked_listing_id" IS NOT NULL AND "deleted_at" IS NULL;
CREATE INDEX "idx_reels_moderation_queue" ON "reels"("moderation_status", "section_slug", "created_at" ASC) WHERE "deleted_at" IS NULL;
CREATE INDEX "idx_reels_assigned_queue" ON "reels"("assigned_to_staff_id", "moderation_status", "created_at" ASC) WHERE "deleted_at" IS NULL;

CREATE TABLE "reel_video_assets" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "reel_id" UUID,
    "account_id" UUID NOT NULL,
    "uploader_user_id" UUID NOT NULL,
    "provider" VARCHAR(40) NOT NULL DEFAULT 'cloudflare_stream',
    "stream_uid" VARCHAR(128) NOT NULL,
    "require_signed_urls" BOOLEAN NOT NULL DEFAULT true,
    "processing_status" "ReelProcessingStatus" NOT NULL DEFAULT 'UPLOADING',
    "duration_seconds" DOUBLE PRECISION,
    "width" INTEGER,
    "height" INTEGER,
    "size_bytes" BIGINT,
    "aspect_ratio" VARCHAR(20),
    "stream_thumbnail_url" VARCHAR(600),
    "error_code" VARCHAR(80),
    "error_message" TEXT,
    "upload_expires_at" TIMESTAMPTZ NOT NULL,
    "ready_at" TIMESTAMPTZ,
    "deleted_from_provider_at" TIMESTAMPTZ,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "reel_video_assets_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "reel_video_assets_reel_id_fkey" FOREIGN KEY ("reel_id") REFERENCES "reels"("id") ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT "reel_video_assets_account_id_fkey" FOREIGN KEY ("account_id") REFERENCES "accounts"("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "reel_video_assets_uploader_user_id_fkey" FOREIGN KEY ("uploader_user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE UNIQUE INDEX "reel_video_assets_reel_id_key" ON "reel_video_assets"("reel_id");
CREATE UNIQUE INDEX "reel_video_assets_stream_uid_key" ON "reel_video_assets"("stream_uid");
CREATE UNIQUE INDEX "uq_reel_video_assets_provider_uid" ON "reel_video_assets"("provider", "stream_uid");
CREATE INDEX "idx_reel_video_assets_status_updated" ON "reel_video_assets"("processing_status", "updated_at");
CREATE INDEX "idx_reel_video_assets_account_created" ON "reel_video_assets"("account_id", "created_at" DESC);

CREATE TABLE "reel_webhook_events" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "provider" VARCHAR(40) NOT NULL DEFAULT 'cloudflare_stream',
    "event_key" VARCHAR(160) NOT NULL,
    "stream_uid" VARCHAR(128) NOT NULL,
    "status" VARCHAR(30) NOT NULL DEFAULT 'processed',
    "payload" JSONB NOT NULL,
    "processed_at" TIMESTAMPTZ,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "reel_webhook_events_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "reel_webhook_events_event_key_key" ON "reel_webhook_events"("event_key");
CREATE INDEX "idx_reel_webhook_events_uid_created" ON "reel_webhook_events"("stream_uid", "created_at" DESC);

CREATE TABLE "reel_likes" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "reel_id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "reel_likes_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "reel_likes_reel_id_fkey" FOREIGN KEY ("reel_id") REFERENCES "reels"("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "reel_likes_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE UNIQUE INDEX "uq_reel_likes_reel_user" ON "reel_likes"("reel_id", "user_id");
CREATE INDEX "idx_reel_likes_user_created" ON "reel_likes"("user_id", "created_at" DESC);

CREATE TABLE "reel_saves" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "reel_id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "reel_saves_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "reel_saves_reel_id_fkey" FOREIGN KEY ("reel_id") REFERENCES "reels"("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "reel_saves_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE UNIQUE INDEX "uq_reel_saves_reel_user" ON "reel_saves"("reel_id", "user_id");
CREATE INDEX "idx_reel_saves_user_created" ON "reel_saves"("user_id", "created_at" DESC);

CREATE TABLE "reel_comments" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "reel_id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "parent_comment_id" UUID,
    "body" TEXT NOT NULL,
    "moderation_status" VARCHAR(20) NOT NULL DEFAULT 'approved',
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "deleted_at" TIMESTAMPTZ,

    CONSTRAINT "reel_comments_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "reel_comments_reel_id_fkey" FOREIGN KEY ("reel_id") REFERENCES "reels"("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "reel_comments_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "reel_comments_parent_comment_id_fkey" FOREIGN KEY ("parent_comment_id") REFERENCES "reel_comments"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX "idx_reel_comments_reel_created" ON "reel_comments"("reel_id", "created_at" DESC);
CREATE INDEX "idx_reel_comments_parent_created" ON "reel_comments"("parent_comment_id", "created_at" ASC);

CREATE TABLE "reel_view_events" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "reel_id" UUID NOT NULL,
    "viewer_hash" VARCHAR(64) NOT NULL,
    "view_day" DATE NOT NULL,
    "watch_duration_ms" INTEGER NOT NULL DEFAULT 0,
    "completed" BOOLEAN NOT NULL DEFAULT false,
    "viewed_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "reel_view_events_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "reel_view_events_reel_id_fkey" FOREIGN KEY ("reel_id") REFERENCES "reels"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE UNIQUE INDEX "uq_reel_view_daily_viewer" ON "reel_view_events"("reel_id", "viewer_hash", "view_day");
CREATE INDEX "idx_reel_view_events_reel_day" ON "reel_view_events"("reel_id", "view_day" DESC);

CREATE TABLE "account_follows" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "follower_user_id" UUID NOT NULL,
    "account_id" UUID NOT NULL,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "account_follows_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "account_follows_follower_user_id_fkey" FOREIGN KEY ("follower_user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "account_follows_account_id_fkey" FOREIGN KEY ("account_id") REFERENCES "accounts"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE UNIQUE INDEX "uq_account_follows_user_account" ON "account_follows"("follower_user_id", "account_id");
CREATE INDEX "idx_account_follows_account_created" ON "account_follows"("account_id", "created_at" DESC);

ALTER TABLE "reports" ADD COLUMN IF NOT EXISTS "reel_id" UUID;
ALTER TABLE "reports" ADD CONSTRAINT "reports_reel_id_fkey" FOREIGN KEY ("reel_id") REFERENCES "reels"("id") ON DELETE CASCADE ON UPDATE CASCADE;
CREATE INDEX IF NOT EXISTS "idx_reports_reel_status" ON "reports"("reel_id", "status");
