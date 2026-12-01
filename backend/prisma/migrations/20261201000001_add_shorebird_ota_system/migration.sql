-- Shorebird Enterprise OTA Release, Patch & Telemetry Tables

CREATE TYPE "OtaPlatform" AS ENUM ('ANDROID', 'IOS');
CREATE TYPE "OtaTrack" AS ENUM ('STABLE', 'STAGING', 'BETA');
CREATE TYPE "OtaDeploymentStatus" AS ENUM (
  'DRAFT',
  'PENDING_APPROVAL',
  'APPROVED',
  'QUEUED',
  'BUILDING',
  'UPLOADING',
  'PUBLISHED',
  'FAILED',
  'ROLLING_BACK',
  'ROLLED_BACK',
  'CANCELLED'
);

CREATE TABLE "ota_releases" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "platform" "OtaPlatform" NOT NULL,
  "version" VARCHAR(32) NOT NULL,
  "build_number" INTEGER NOT NULL,
  "shorebird_release_id" VARCHAR(120) NOT NULL,
  "shorebird_app_id" VARCHAR(120) NOT NULL,
  "channel" VARCHAR(40) NOT NULL DEFAULT 'production',
  "git_commit_sha" VARCHAR(64) NOT NULL,
  "status" "OtaDeploymentStatus" NOT NULL DEFAULT 'PUBLISHED',
  "created_by_staff_id" UUID,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "deployed_at" TIMESTAMPTZ,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "ota_releases_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "ota_releases_created_by_staff_id_fkey"
    FOREIGN KEY ("created_by_staff_id") REFERENCES "staff_users"("id") ON DELETE SET NULL
);

CREATE UNIQUE INDEX "uq_ota_release_platform_ver_build_channel"
  ON "ota_releases"("platform", "version", "build_number", "channel");
CREATE INDEX "idx_ota_releases_platform_status"
  ON "ota_releases"("platform", "status");
CREATE INDEX "idx_ota_releases_deployed_at"
  ON "ota_releases"("deployed_at" DESC);

CREATE TABLE "ota_patches" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "release_id" UUID NOT NULL,
  "patch_number" INTEGER,
  "platform" "OtaPlatform" NOT NULL,
  "track" "OtaTrack" NOT NULL DEFAULT 'STABLE',
  "environment" VARCHAR(32) NOT NULL DEFAULT 'production',
  "description" VARCHAR(500) NOT NULL,
  "release_notes" TEXT,
  "source_branch" VARCHAR(120) NOT NULL,
  "git_commit_sha" VARCHAR(64) NOT NULL,
  "rollout_percentage" INTEGER NOT NULL DEFAULT 100,
  "deployment_status" "OtaDeploymentStatus" NOT NULL DEFAULT 'DRAFT',
  "rollback_status" "OtaDeploymentStatus",
  "idempotency_key" VARCHAR(120) NOT NULL,
  "cicd_run_id" VARCHAR(120),
  "cicd_workflow_url" VARCHAR(500),
  "deployment_logs" TEXT,
  "rollback_logs" TEXT,
  "error_message" TEXT,
  "created_by_staff_id" UUID,
  "approved_by_staff_id" UUID,
  "published_at" TIMESTAMPTZ,
  "rolled_back_at" TIMESTAMPTZ,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "ota_patches_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "ota_patches_release_id_fkey"
    FOREIGN KEY ("release_id") REFERENCES "ota_releases"("id") ON DELETE CASCADE,
  CONSTRAINT "ota_patches_created_by_staff_id_fkey"
    FOREIGN KEY ("created_by_staff_id") REFERENCES "staff_users"("id") ON DELETE SET NULL,
  CONSTRAINT "ota_patches_approved_by_staff_id_fkey"
    FOREIGN KEY ("approved_by_staff_id") REFERENCES "staff_users"("id") ON DELETE SET NULL
);

CREATE UNIQUE INDEX "ota_patches_idempotency_key_key" ON "ota_patches"("idempotency_key");
CREATE INDEX "idx_ota_patches_release_patch" ON "ota_patches"("release_id", "patch_number");
CREATE INDEX "idx_ota_patches_platform_status" ON "ota_patches"("platform", "deployment_status");
CREATE INDEX "idx_ota_patches_created_at" ON "ota_patches"("created_at" DESC);

CREATE TABLE "ota_telemetry_events" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "platform" "OtaPlatform" NOT NULL,
  "app_version" VARCHAR(32) NOT NULL,
  "build_number" INTEGER NOT NULL,
  "patch_number" INTEGER,
  "event_type" VARCHAR(40) NOT NULL,
  "device_hash" VARCHAR(64),
  "error_message" VARCHAR(500),
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "ota_telemetry_events_pkey" PRIMARY KEY ("id")
);

CREATE INDEX "idx_ota_telemetry_platform_ver_patch"
  ON "ota_telemetry_events"("platform", "app_version", "patch_number");
CREATE INDEX "idx_ota_telemetry_event_created"
  ON "ota_telemetry_events"("event_type", "created_at" DESC);
