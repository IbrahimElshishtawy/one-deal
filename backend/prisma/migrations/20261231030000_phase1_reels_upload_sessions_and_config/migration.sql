-- Phase 1: Reels upload sessions, moderation history, linked entities, and section configs.
-- Strictly additive; preserves existing reels/reel_video_assets tables.

-- ReelUploadSession status lifecycle enum
DO $$ BEGIN
  CREATE TYPE "ReelUploadSessionStatus" AS ENUM (
    'ISSUED', 'UPLOADED', 'PROCESSING', 'READY', 'FAILED', 'EXPIRED', 'ATTACHED', 'PURGED'
  );
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  CREATE TYPE "ReelModerationActorType" AS ENUM ('SYSTEM', 'STAFF');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  CREATE TYPE "ReelLinkedEntityType" AS ENUM ('LISTING', 'PROJECT', 'BUNDLE', 'BRANCH', 'ACCOUNT');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

-- Upload sessions issued via Cloudflare Stream direct creator upload.
-- Anchors streamUid ownership to an account + user so listing creation and
-- reel creation can verify ownership (BOLA/IDOR fix).
CREATE TABLE IF NOT EXISTS "reel_upload_sessions" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "stream_uid" VARCHAR(128) NOT NULL,
    "account_id" UUID NOT NULL,
    "created_by_user_id" UUID NOT NULL,
    "section_slug" VARCHAR(60) NOT NULL,
    "status" "ReelUploadSessionStatus" NOT NULL DEFAULT 'ISSUED',
    "max_duration_sec" INTEGER NOT NULL,
    "max_file_size_mb" INTEGER NOT NULL DEFAULT 60,
    "require_signed_urls" BOOLEAN NOT NULL DEFAULT true,
    "duration_sec" INTEGER,
    "width" INTEGER,
    "height" INTEGER,
    "file_size_bytes" BIGINT,
    "thumbnail_url" VARCHAR(600),
    "error_reason_code" VARCHAR(100),
    "expires_at" TIMESTAMPTZ NOT NULL,
    "attached_at" TIMESTAMPTZ,
    "purged_at" TIMESTAMPTZ,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT now(),
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT now(),

    CONSTRAINT "reel_upload_sessions_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "reel_upload_sessions_account_id_fkey"
      FOREIGN KEY ("account_id") REFERENCES "accounts"("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "reel_upload_sessions_created_by_user_id_fkey"
      FOREIGN KEY ("created_by_user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "chk_reel_upload_sessions_section_slug"
      CHECK ("section_slug" IN ('real-estate', 'home-appliances', 'cars', 'services', 'building-materials', 'fashion'))
);

CREATE UNIQUE INDEX IF NOT EXISTS "reel_upload_sessions_stream_uid_key" ON "reel_upload_sessions"("stream_uid");
CREATE INDEX IF NOT EXISTS "idx_reel_upload_sessions_acct_created" ON "reel_upload_sessions"("account_id", "created_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_reel_upload_sessions_acct_sec_created" ON "reel_upload_sessions"("account_id", "section_slug", "created_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_reel_upload_sessions_status_exp" ON "reel_upload_sessions"("status", "expires_at");

-- Immutable audit trail of automated checks and human moderation decisions.
CREATE TABLE IF NOT EXISTS "reel_moderation_history" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "reel_id" UUID NOT NULL,
    "actor_type" "ReelModerationActorType" NOT NULL,
    "staff_id" UUID,
    "action" VARCHAR(40) NOT NULL,
    "previous_status" VARCHAR(30),
    "new_status" VARCHAR(30) NOT NULL,
    "reason_code" VARCHAR(80),
    "notes" TEXT,
    "signals_snapshot" JSONB,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT now(),

    CONSTRAINT "reel_moderation_history_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "reel_moderation_history_reel_id_fkey"
      FOREIGN KEY ("reel_id") REFERENCES "reels"("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "reel_moderation_history_staff_id_fkey"
      FOREIGN KEY ("staff_id") REFERENCES "staff_users"("id") ON DELETE SET NULL ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "idx_reel_mod_hist_reel_created" ON "reel_moderation_history"("reel_id", "created_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_reel_mod_hist_staff_created" ON "reel_moderation_history"("staff_id", "created_at" DESC);

-- Reel -> commerce entity associations (listings, projects, bundles, branches, accounts).
CREATE TABLE IF NOT EXISTS "reel_linked_entities" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "reel_id" UUID NOT NULL,
    "entity_type" "ReelLinkedEntityType" NOT NULL,
    "listing_id" UUID,
    "entity_id" UUID NOT NULL,
    "cta_type" VARCHAR(40),
    "sort_order" SMALLINT NOT NULL DEFAULT 0,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT now(),

    CONSTRAINT "reel_linked_entities_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "reel_linked_entities_reel_id_fkey"
      FOREIGN KEY ("reel_id") REFERENCES "reels"("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "reel_linked_entities_listing_id_fkey"
      FOREIGN KEY ("listing_id") REFERENCES "listings"("id") ON DELETE SET NULL ON UPDATE CASCADE
);

CREATE UNIQUE INDEX IF NOT EXISTS "uq_reel_linked_entity" ON "reel_linked_entities"("reel_id", "entity_type", "entity_id");
CREATE INDEX IF NOT EXISTS "idx_reel_linked_entities_reel_sort" ON "reel_linked_entities"("reel_id", "sort_order");
CREATE INDEX IF NOT EXISTS "idx_reel_linked_entities_listing" ON "reel_linked_entities"("listing_id");

-- Per-section reels configuration (kill switch, caps, quotas) with canonical six-section CHECK.
CREATE TABLE IF NOT EXISTS "reel_section_configs" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "section_slug" VARCHAR(60) NOT NULL,
    "is_enabled" BOOLEAN NOT NULL DEFAULT true,
    "max_duration_sec" INTEGER NOT NULL DEFAULT 60,
    "max_file_size_mb" INTEGER NOT NULL DEFAULT 60,
    "require_manual_review" BOOLEAN NOT NULL DEFAULT true,
    "auto_flag_threshold" DOUBLE PRECISION NOT NULL DEFAULT 0.7,
    "daily_quota_per_seller" INTEGER NOT NULL DEFAULT 5,
    "updated_by_staff_id" UUID,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT now(),
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT now(),

    CONSTRAINT "reel_section_configs_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "reel_section_configs_updated_by_staff_id_fkey"
      FOREIGN KEY ("updated_by_staff_id") REFERENCES "staff_users"("id") ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT "chk_reel_section_configs_section_slug"
      CHECK ("section_slug" IN ('real-estate', 'home-appliances', 'cars', 'services', 'building-materials', 'fashion'))
);

CREATE UNIQUE INDEX IF NOT EXISTS "reel_section_configs_section_slug_key" ON "reel_section_configs"("section_slug");

-- Seed the six canonical sections idempotently.
INSERT INTO "reel_section_configs"
  ("section_slug", "is_enabled", "max_duration_sec", "max_file_size_mb", "require_manual_review", "auto_flag_threshold", "daily_quota_per_seller")
VALUES
  ('real-estate', true, 60, 60, true, 0.7, 5),
  ('home-appliances', true, 60, 60, true, 0.7, 5),
  ('cars', true, 60, 60, true, 0.7, 5),
  ('services', true, 60, 60, true, 0.7, 5),
  ('building-materials', true, 60, 60, true, 0.7, 5),
  ('fashion', true, 60, 60, true, 0.7, 5)
ON CONFLICT ("section_slug") DO NOTHING;
