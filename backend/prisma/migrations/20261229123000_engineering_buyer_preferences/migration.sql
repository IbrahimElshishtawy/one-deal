-- Additive Migration: Engineering Buyer Section Preferences (Phase 7)

CREATE TABLE "engineering_buyer_preferences" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "user_id" UUID NOT NULL,
  "section_slug" VARCHAR(40) NOT NULL DEFAULT 'services',
  "preferred_specialties" TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[],
  "preferred_service_types" TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[],
  "search_radius_km" INTEGER NOT NULL DEFAULT 25,
  "provider_visibility" JSONB NOT NULL DEFAULT '{}',
  "contact_prefs" JSONB NOT NULL DEFAULT '{}',
  "privacy_prefs" JSONB NOT NULL DEFAULT '{}',
  "notification_prefs" JSONB NOT NULL DEFAULT '{}',
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "engineering_buyer_preferences_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "engineering_buyer_preferences_user_id_key"
  ON "engineering_buyer_preferences" ("user_id");

CREATE INDEX "idx_eng_buyer_prefs_section"
  ON "engineering_buyer_preferences" ("section_slug");
