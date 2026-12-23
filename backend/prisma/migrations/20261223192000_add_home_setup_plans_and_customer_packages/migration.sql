-- Phase 3 & 4: Additive migration for Customer-Built Packages & Multi-Store Home Setup Planner
-- Reuses existing BundleDefinition & BundleItem for Seller-created Packages.
-- Uses independent business_id (FK -> seller_business_profiles) for multi-store grouping.

CREATE TABLE IF NOT EXISTS "home_setup_plans" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "user_id" UUID NOT NULL,
  "title" VARCHAR(200) NOT NULL,
  "plan_type" VARCHAR(30) NOT NULL DEFAULT 'CUSTOMER_PACKAGE',
  "budget_amount" DECIMAL(14, 2),
  "notes" TEXT,
  "status" VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
  "share_token" VARCHAR(64),
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  "deleted_at" TIMESTAMPTZ,
  CONSTRAINT "home_setup_plans_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "home_setup_plans_share_token_key" UNIQUE ("share_token")
);

CREATE INDEX IF NOT EXISTS "idx_home_setup_plans_user_status"
  ON "home_setup_plans" ("user_id", "status", "created_at" DESC);

CREATE TABLE IF NOT EXISTS "home_setup_plan_items" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "plan_id" UUID NOT NULL,
  "room_name" VARCHAR(100),
  "item_type" VARCHAR(20) NOT NULL DEFAULT 'PRODUCT',
  "listing_id" UUID,
  "bundle_id" UUID,
  "business_id" UUID,
  "quantity" INTEGER NOT NULL DEFAULT 1 CHECK ("quantity" >= 1),
  "selected_options" JSONB,
  "requirement_title" VARCHAR(200),
  "price_snapshot" DECIMAL(14, 2),
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT "home_setup_plan_items_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "home_setup_plan_items_plan_id_fkey"
    FOREIGN KEY ("plan_id") REFERENCES "home_setup_plans"("id") ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT "home_setup_plan_items_bundle_id_fkey"
    FOREIGN KEY ("bundle_id") REFERENCES "bundle_definitions"("id") ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT "home_setup_plan_items_business_id_fkey"
    FOREIGN KEY ("business_id") REFERENCES "seller_business_profiles"("id") ON DELETE SET NULL ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "idx_home_setup_plan_items_plan_room"
  ON "home_setup_plan_items" ("plan_id", "room_name");

CREATE INDEX IF NOT EXISTS "idx_home_setup_plan_items_plan_business"
  ON "home_setup_plan_items" ("plan_id", "business_id");
