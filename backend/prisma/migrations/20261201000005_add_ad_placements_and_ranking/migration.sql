-- AlterTable
ALTER TABLE "listings" ADD COLUMN "is_pinned" BOOLEAN NOT NULL DEFAULT false,
ADD COLUMN "priority_score" INTEGER NOT NULL DEFAULT 0;

-- CreateEnum
CREATE TYPE "AdPlacementMode" AS ENUM ('ORGANIC', 'PROMOTED', 'MIXED');

-- CreateEnum
CREATE TYPE "PromotionalAdStatus" AS ENUM ('DRAFT', 'ACTIVE', 'PAUSED', 'ENDED');

-- CreateTable
CREATE TABLE "ad_placements" (
    "id" UUID NOT NULL,
    "slot_key" VARCHAR(80) NOT NULL,
    "name_ar" VARCHAR(150) NOT NULL,
    "name_en" VARCHAR(150) NOT NULL,
    "screen_key" VARCHAR(80) NOT NULL,
    "is_active" BOOLEAN NOT NULL DEFAULT true,
    "mode" "AdPlacementMode" NOT NULL DEFAULT 'MIXED',
    "allow_organic" BOOLEAN NOT NULL DEFAULT true,
    "allow_promoted" BOOLEAN NOT NULL DEFAULT true,
    "prioritize_featured" BOOLEAN NOT NULL DEFAULT true,
    "allowed_categories" TEXT[] DEFAULT ARRAY[]::TEXT[],
    "max_items" INTEGER NOT NULL DEFAULT 6,
    "sort_order" INTEGER NOT NULL DEFAULT 0,
    "sort_method" VARCHAR(40) NOT NULL DEFAULT 'RANKED',
    "target_audience" VARCHAR(40) NOT NULL DEFAULT 'all',
    "starts_at" TIMESTAMPTZ,
    "ends_at" TIMESTAMPTZ,
    "max_impressions" INTEGER,
    "frequency_cap_per_user" INTEGER,
    "targeting_rules" JSONB NOT NULL DEFAULT '{}',
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "ad_placements_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "promotional_ads" (
    "id" UUID NOT NULL,
    "placement_id" UUID NOT NULL,
    "title_ar" VARCHAR(200) NOT NULL,
    "title_en" VARCHAR(200) NOT NULL,
    "subtitle_ar" VARCHAR(400),
    "subtitle_en" VARCHAR(400),
    "image_url" VARCHAR(500),
    "action_url" VARCHAR(500),
    "target_section_slug" VARCHAR(80),
    "target_audience" VARCHAR(40) NOT NULL DEFAULT 'all',
    "priority" INTEGER NOT NULL DEFAULT 0,
    "status" "PromotionalAdStatus" NOT NULL DEFAULT 'DRAFT',
    "starts_at" TIMESTAMPTZ,
    "ends_at" TIMESTAMPTZ,
    "max_impressions" INTEGER,
    "impressions_count" INTEGER NOT NULL DEFAULT 0,
    "clicks_count" INTEGER NOT NULL DEFAULT 0,
    "created_by_staff_id" UUID,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "promotional_ads_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "ad_ranking_rules" (
    "id" UUID NOT NULL,
    "name" VARCHAR(80) NOT NULL,
    "is_active" BOOLEAN NOT NULL DEFAULT true,
    "pinned_weight" INTEGER NOT NULL DEFAULT 100,
    "featured_weight" INTEGER NOT NULL DEFAULT 60,
    "recency_weight" INTEGER NOT NULL DEFAULT 40,
    "priority_weight" INTEGER NOT NULL DEFAULT 30,
    "category_affinity_weight" INTEGER NOT NULL DEFAULT 20,
    "geo_proximity_weight" INTEGER NOT NULL DEFAULT 25,
    "user_activity_weight" INTEGER NOT NULL DEFAULT 15,
    "updated_by_staff_id" UUID,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "ad_ranking_rules_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "ad_placements_slot_key_key" ON "ad_placements"("slot_key");
CREATE INDEX "idx_ad_placements_screen" ON "ad_placements"("screen_key", "is_active", "sort_order");
CREATE INDEX "idx_promotional_ads_placement_status" ON "promotional_ads"("placement_id", "status", "priority" DESC);
CREATE UNIQUE INDEX "ad_ranking_rules_name_key" ON "ad_ranking_rules"("name");

-- AddForeignKey
ALTER TABLE "promotional_ads" ADD CONSTRAINT "promotional_ads_placement_id_fkey" FOREIGN KEY ("placement_id") REFERENCES "ad_placements"("id") ON DELETE CASCADE ON UPDATE CASCADE;
