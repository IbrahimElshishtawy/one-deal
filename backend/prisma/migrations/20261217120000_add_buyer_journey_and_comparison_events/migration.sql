-- Phase 2 Buyer Journey & Comparison Events (Strictly Additive, Forward-Only)

-- 1. Create BuyerInterestStatus enum
CREATE TYPE "BuyerInterestStatus" AS ENUM (
  'INTERESTED',
  'REVIEWING',
  'CONTACTED',
  'SHORTLISTED',
  'PURCHASED',
  'NOT_INTERESTED'
);

-- 2. Extend public.favorites with nullable interest_status (Option A1: NULL = UNCLASSIFIED) and updated_at
ALTER TABLE "favorites"
  ADD COLUMN "interest_status" "BuyerInterestStatus",
  ADD COLUMN "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP;

CREATE INDEX "idx_favorites_user_interest_status"
  ON "favorites" ("user_id", "interest_status");

CREATE INDEX "idx_favorites_created_at"
  ON "favorites" ("created_at" DESC);

-- 3. Add time-window index on listing_view_events for cross-listing analytics
CREATE INDEX "idx_listing_views_day"
  ON "listing_view_events" ("view_day" DESC);

-- 4. Create dedicated buyer_listing_notes table (schema-level isolation)
CREATE TABLE "buyer_listing_notes" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "user_id" UUID NOT NULL,
  "listing_id" UUID NOT NULL,
  "note" TEXT NOT NULL,
  "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT "buyer_listing_notes_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "chk_buyer_listing_notes_len" CHECK (char_length("note") BETWEEN 1 AND 1000)
);

CREATE UNIQUE INDEX "uq_buyer_listing_note_user_listing"
  ON "buyer_listing_notes" ("user_id", "listing_id");

CREATE INDEX "idx_buyer_listing_notes_user_updated"
  ON "buyer_listing_notes" ("user_id", "updated_at" DESC);

ALTER TABLE "buyer_listing_notes"
  ADD CONSTRAINT "buyer_listing_notes_user_id_fkey"
    FOREIGN KEY ("user_id") REFERENCES "users"("id")
    ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT "buyer_listing_notes_listing_id_fkey"
    FOREIGN KEY ("listing_id") REFERENCES "listings"("id")
    ON DELETE CASCADE ON UPDATE CASCADE;

-- 5. Create buyer_collections with DB-enforced normalized name uniqueness
CREATE TABLE "buyer_collections" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "user_id" UUID NOT NULL,
  "name" VARCHAR(100) NOT NULL,
  "normalized_name" VARCHAR(100) NOT NULL,
  "description" VARCHAR(240),
  "color_hex" VARCHAR(16),
  "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT "buyer_collections_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "chk_buyer_collections_name_nonempty" CHECK (char_length(btrim("name")) >= 1),
  CONSTRAINT "chk_buyer_collections_norm_nonempty" CHECK (char_length("normalized_name") >= 1),
  CONSTRAINT "chk_buyer_collections_norm_canonical"
    CHECK ("normalized_name" = lower(btrim("normalized_name")))
);

CREATE UNIQUE INDEX "uq_buyer_collection_user_normalized_name"
  ON "buyer_collections" ("user_id", "normalized_name");

CREATE INDEX "idx_buyer_collections_user_created"
  ON "buyer_collections" ("user_id", "created_at" DESC);

ALTER TABLE "buyer_collections"
  ADD CONSTRAINT "buyer_collections_user_id_fkey"
    FOREIGN KEY ("user_id") REFERENCES "users"("id")
    ON DELETE CASCADE ON UPDATE CASCADE;

CREATE TABLE "buyer_collection_items" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "collection_id" UUID NOT NULL,
  "listing_id" UUID NOT NULL,
  "added_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT "buyer_collection_items_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "uq_buyer_collection_item"
  ON "buyer_collection_items" ("collection_id", "listing_id");

CREATE INDEX "idx_buyer_collection_items_listing"
  ON "buyer_collection_items" ("listing_id");

ALTER TABLE "buyer_collection_items"
  ADD CONSTRAINT "buyer_collection_items_collection_id_fkey"
    FOREIGN KEY ("collection_id") REFERENCES "buyer_collections"("id")
    ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT "buyer_collection_items_listing_id_fkey"
    FOREIGN KEY ("listing_id") REFERENCES "listings"("id")
    ON DELETE CASCADE ON UPDATE CASCADE;

-- 6. Create listing_comparison_events (daily comparison-set deduplication, keyed HMAC)
CREATE TABLE "listing_comparison_events" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "listing_id" UUID NOT NULL,
  "viewer_hash" VARCHAR(64) NOT NULL,
  "comparison_key" VARCHAR(64) NOT NULL,
  "key_version" SMALLINT NOT NULL DEFAULT 1,
  "compared_day" DATE NOT NULL,
  "compared_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT "listing_comparison_events_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "chk_listing_comp_key_version_pos" CHECK ("key_version" >= 1)
);

CREATE UNIQUE INDEX "uq_listing_comparison_daily_set"
  ON "listing_comparison_events" (
    "listing_id",
    "viewer_hash",
    "comparison_key",
    "compared_day",
    "key_version"
  );

CREATE INDEX "idx_listing_comp_dedup_lookup"
  ON "listing_comparison_events" ("listing_id", "comparison_key", "compared_day");

CREATE INDEX "idx_listing_comp_listing_day"
  ON "listing_comparison_events" ("listing_id", "compared_day" DESC);

CREATE INDEX "idx_listing_comp_day"
  ON "listing_comparison_events" ("compared_day" DESC);

ALTER TABLE "listing_comparison_events"
  ADD CONSTRAINT "listing_comparison_events_listing_id_fkey"
    FOREIGN KEY ("listing_id") REFERENCES "listings"("id")
    ON DELETE CASCADE ON UPDATE CASCADE;
