-- Additive Migration: Engineering Services Buyer Saved Locations & Provider Favorites (Phase 2)

CREATE TYPE "EngineeringLocationType" AS ENUM (
  'HOME',
  'OFFICE',
  'PROJECT_SITE',
  'WORK_SITE',
  'OTHER'
);

CREATE TYPE "EngineeringProviderKind" AS ENUM (
  'ENGINEER',
  'OFFICE'
);

CREATE TABLE "engineering_saved_locations" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "user_id" UUID NOT NULL,
  "section_slug" VARCHAR(40) NOT NULL DEFAULT 'services',
  "label" VARCHAR(120) NOT NULL,
  "location_type" "EngineeringLocationType" NOT NULL DEFAULT 'PROJECT_SITE',
  "address" VARCHAR(500) NOT NULL,
  "governorate_name" VARCHAR(120),
  "city_name" VARCHAR(120),
  "latitude" DOUBLE PRECISION NOT NULL,
  "longitude" DOUBLE PRECISION NOT NULL,
  "place_id" VARCHAR(200),
  "notes" TEXT,
  "is_default" BOOLEAN NOT NULL DEFAULT false,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT "engineering_saved_locations_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "engineering_saved_locations_user_id_fkey"
    FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX "idx_eng_saved_locations_user_section"
  ON "engineering_saved_locations" ("user_id", "section_slug", "is_default" DESC, "updated_at" DESC);

-- Guarantee at most one default engineering location per user per section at the DB level
CREATE UNIQUE INDEX "uq_engineering_saved_locations_user_default"
  ON "engineering_saved_locations" ("user_id", "section_slug")
  WHERE "is_default" = true;

CREATE TABLE "engineering_provider_favorites" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "user_id" UUID NOT NULL,
  "account_id" UUID NOT NULL,
  "section_slug" VARCHAR(40) NOT NULL DEFAULT 'services',
  "provider_kind" "EngineeringProviderKind" NOT NULL,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT "engineering_provider_favorites_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "engineering_provider_favorites_user_id_fkey"
    FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT "engineering_provider_favorites_account_id_fkey"
    FOREIGN KEY ("account_id") REFERENCES "accounts"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE UNIQUE INDEX "uq_eng_provider_favorite_user_account"
  ON "engineering_provider_favorites" ("user_id", "account_id");

CREATE INDEX "idx_eng_provider_favorites_user_kind"
  ON "engineering_provider_favorites" ("user_id", "section_slug", "provider_kind", "created_at" DESC);

CREATE INDEX "idx_eng_provider_favorites_account"
  ON "engineering_provider_favorites" ("account_id");
