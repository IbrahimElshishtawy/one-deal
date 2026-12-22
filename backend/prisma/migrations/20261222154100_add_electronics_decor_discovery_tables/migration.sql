-- CreateEnum
CREATE TYPE "LookDesignStatus" AS ENUM ('DRAFT', 'PENDING_REVIEW', 'PUBLISHED', 'REJECTED', 'ARCHIVED');

-- CreateEnum
CREATE TYPE "BundleStatus" AS ENUM ('DRAFT', 'PENDING_REVIEW', 'PUBLISHED', 'PAUSED', 'REJECTED');

-- CreateEnum
CREATE TYPE "PreOwnedConditionGrade" AS ENUM ('NEW', 'USED', 'REFURBISHED', 'EXCELLENT');

-- CreateEnum
CREATE TYPE "VerificationBadgeStatus" AS ENUM ('NONE', 'PENDING', 'VERIFIED', 'REJECTED');

-- CreateEnum
CREATE TYPE "InspectionStatus" AS ENUM ('PENDING', 'PASSED', 'FAILED');


-- Add optional bundle_id to cart_items if missing
ALTER TABLE "cart_items" ADD COLUMN IF NOT EXISTS "bundle_id" UUID;

CREATE TABLE "commerce_transactions" (
    "id" UUID NOT NULL,
    "transaction_type" VARCHAR(40) NOT NULL,
    "buyer_user_id" UUID,
    "seller_account_id" UUID NOT NULL,
    "listing_id" UUID,
    "conversation_id" UUID,
    "order_id" UUID,
    "purchase_request_id" UUID,
    "booking_id" UUID,
    "viewing_booking_id" UUID,
    "workflow_session_id" UUID,
    "rfq_request_id" UUID,
    "seller_deal_id" UUID,
    "current_status" VARCHAR(40) NOT NULL,
    "previous_status" VARCHAR(40),
    "version" INTEGER NOT NULL DEFAULT 1,
    "idempotency_key" VARCHAR(120),
    "assigned_admin_id" UUID,
    "is_disputed" BOOLEAN NOT NULL DEFAULT false,
    "is_on_hold" BOOLEAN NOT NULL DEFAULT false,
    "hold_reason" TEXT,
    "completed_at" TIMESTAMPTZ,
    "cancelled_at" TIMESTAMPTZ,
    "cancellation_reason" TEXT,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "commerce_transactions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "look_designs" (
    "id" UUID NOT NULL,
    "slug" VARCHAR(120) NOT NULL,
    "section_slug" VARCHAR(80) NOT NULL DEFAULT 'home-appliances',
    "room_slug" VARCHAR(80),
    "seller_account_id" UUID,
    "title_ar" VARCHAR(200) NOT NULL,
    "title_en" VARCHAR(200) NOT NULL,
    "description_ar" TEXT,
    "description_en" TEXT,
    "image_url" VARCHAR(600) NOT NULL,
    "image_width" INTEGER,
    "image_height" INTEGER,
    "status" "LookDesignStatus" NOT NULL DEFAULT 'DRAFT',
    "version" INTEGER NOT NULL DEFAULT 1,
    "sort_order" INTEGER NOT NULL DEFAULT 0,
    "rejection_reason" TEXT,
    "created_by_staff_id" UUID,
    "published_at" TIMESTAMPTZ,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "deleted_at" TIMESTAMPTZ,

    CONSTRAINT "look_designs_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "look_hotspots" (
    "id" UUID NOT NULL,
    "look_design_id" UUID NOT NULL,
    "listing_id" UUID NOT NULL,
    "x_percent" DOUBLE PRECISION NOT NULL,
    "y_percent" DOUBLE PRECISION NOT NULL,
    "label_ar" VARCHAR(120),
    "label_en" VARCHAR(120),
    "sort_order" INTEGER NOT NULL DEFAULT 0,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "look_hotspots_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "room_categories" (
    "id" UUID NOT NULL,
    "slug" VARCHAR(80) NOT NULL,
    "section_slug" VARCHAR(80) NOT NULL DEFAULT 'home-appliances',
    "name_ar" VARCHAR(120) NOT NULL,
    "name_en" VARCHAR(120) NOT NULL,
    "description_ar" TEXT,
    "description_en" TEXT,
    "cover_image_url" VARCHAR(600),
    "sort_order" INTEGER NOT NULL DEFAULT 0,
    "is_active" BOOLEAN NOT NULL DEFAULT true,
    "linked_category_slugs" JSONB NOT NULL DEFAULT '[]',
    "default_filters_json" JSONB NOT NULL DEFAULT '{}',
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "deleted_at" TIMESTAMPTZ,

    CONSTRAINT "room_categories_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "room_listings" (
    "id" UUID NOT NULL,
    "room_id" UUID NOT NULL,
    "listing_id" UUID NOT NULL,
    "sort_order" INTEGER NOT NULL DEFAULT 0,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "room_listings_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "bundle_definitions" (
    "id" UUID NOT NULL,
    "slug" VARCHAR(120) NOT NULL,
    "section_slug" VARCHAR(80) NOT NULL DEFAULT 'home-appliances',
    "seller_account_id" UUID NOT NULL,
    "room_slug" VARCHAR(80),
    "title_ar" VARCHAR(200) NOT NULL,
    "title_en" VARCHAR(200) NOT NULL,
    "description_ar" TEXT,
    "description_en" TEXT,
    "cover_image_url" VARCHAR(600),
    "bundle_price" DECIMAL(14,2) NOT NULL,
    "original_total_price" DECIMAL(14,2) NOT NULL,
    "discount_percent" INTEGER NOT NULL DEFAULT 0,
    "status" "BundleStatus" NOT NULL DEFAULT 'DRAFT',
    "starts_at" TIMESTAMPTZ,
    "ends_at" TIMESTAMPTZ,
    "sort_order" INTEGER NOT NULL DEFAULT 0,
    "rejection_reason" TEXT,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "deleted_at" TIMESTAMPTZ,

    CONSTRAINT "bundle_definitions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "bundle_items" (
    "id" UUID NOT NULL,
    "bundle_id" UUID NOT NULL,
    "listing_id" UUID NOT NULL,
    "quantity" INTEGER NOT NULL DEFAULT 1,
    "sort_order" INTEGER NOT NULL DEFAULT 0,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "bundle_items_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "pre_owned_product_info" (
    "id" UUID NOT NULL,
    "listing_id" UUID NOT NULL,
    "condition_grade" "PreOwnedConditionGrade" NOT NULL DEFAULT 'USED',
    "usage_duration_months" INTEGER,
    "purchase_date" TIMESTAMPTZ,
    "defects_summary" TEXT,
    "verification_status" "VerificationBadgeStatus" NOT NULL DEFAULT 'NONE',
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "pre_owned_product_info_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "inspection_records" (
    "id" UUID NOT NULL,
    "listing_id" UUID NOT NULL,
    "inspector_staff_id" UUID,
    "status" "InspectionStatus" NOT NULL DEFAULT 'PENDING',
    "checklist_json" JSONB NOT NULL DEFAULT '{}',
    "document_url" VARCHAR(600),
    "inspected_at" TIMESTAMPTZ,
    "notes" TEXT,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "inspection_records_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "warranty_records" (
    "id" UUID NOT NULL,
    "listing_id" UUID NOT NULL,
    "provider_name" VARCHAR(160) NOT NULL,
    "warranty_type" VARCHAR(80) NOT NULL,
    "expires_at" TIMESTAMPTZ NOT NULL,
    "document_url" VARCHAR(600),
    "verification_status" "VerificationBadgeStatus" NOT NULL DEFAULT 'PENDING',
    "verified_by_staff_id" UUID,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "warranty_records_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "commerce_transactions_order_id_key" ON "commerce_transactions"("order_id");

-- CreateIndex
CREATE UNIQUE INDEX "commerce_transactions_purchase_request_id_key" ON "commerce_transactions"("purchase_request_id");

-- CreateIndex
CREATE UNIQUE INDEX "commerce_transactions_booking_id_key" ON "commerce_transactions"("booking_id");

-- CreateIndex
CREATE UNIQUE INDEX "commerce_transactions_viewing_booking_id_key" ON "commerce_transactions"("viewing_booking_id");

-- CreateIndex
CREATE UNIQUE INDEX "commerce_transactions_workflow_session_id_key" ON "commerce_transactions"("workflow_session_id");

-- CreateIndex
CREATE UNIQUE INDEX "commerce_transactions_rfq_request_id_key" ON "commerce_transactions"("rfq_request_id");

-- CreateIndex
CREATE UNIQUE INDEX "commerce_transactions_seller_deal_id_key" ON "commerce_transactions"("seller_deal_id");

-- CreateIndex
CREATE INDEX "idx_commerce_tx_seller_status_updated" ON "commerce_transactions"("seller_account_id", "current_status", "updated_at" DESC);

-- CreateIndex
CREATE INDEX "idx_commerce_tx_buyer_status_updated" ON "commerce_transactions"("buyer_user_id", "current_status", "updated_at" DESC);

-- CreateIndex
CREATE INDEX "idx_commerce_tx_listing_status" ON "commerce_transactions"("listing_id", "current_status");

-- CreateIndex
CREATE INDEX "idx_commerce_tx_type_status_created" ON "commerce_transactions"("transaction_type", "current_status", "created_at" DESC);

-- CreateIndex
CREATE UNIQUE INDEX "look_designs_slug_key" ON "look_designs"("slug");

-- CreateIndex
CREATE INDEX "idx_look_designs_section_status" ON "look_designs"("section_slug", "status", "sort_order");

-- CreateIndex
CREATE INDEX "idx_look_designs_seller_status" ON "look_designs"("seller_account_id", "status");

-- CreateIndex
CREATE INDEX "idx_look_designs_room_status" ON "look_designs"("room_slug", "status");

-- CreateIndex
CREATE INDEX "idx_look_hotspots_design_order" ON "look_hotspots"("look_design_id", "sort_order");

-- CreateIndex
CREATE INDEX "idx_look_hotspots_listing" ON "look_hotspots"("listing_id");

-- CreateIndex
CREATE UNIQUE INDEX "room_categories_slug_key" ON "room_categories"("slug");

-- CreateIndex
CREATE INDEX "idx_room_categories_section_active" ON "room_categories"("section_slug", "is_active", "sort_order");

-- CreateIndex
CREATE INDEX "idx_room_listings_room_order" ON "room_listings"("room_id", "sort_order");

-- CreateIndex
CREATE INDEX "idx_room_listings_listing" ON "room_listings"("listing_id");

-- CreateIndex
CREATE UNIQUE INDEX "room_listings_room_id_listing_id_key" ON "room_listings"("room_id", "listing_id");

-- CreateIndex
CREATE UNIQUE INDEX "bundle_definitions_slug_key" ON "bundle_definitions"("slug");

-- CreateIndex
CREATE INDEX "idx_bundle_definitions_section_status" ON "bundle_definitions"("section_slug", "status", "sort_order");

-- CreateIndex
CREATE INDEX "idx_bundle_definitions_seller_status" ON "bundle_definitions"("seller_account_id", "status");

-- CreateIndex
CREATE INDEX "idx_bundle_definitions_room_status" ON "bundle_definitions"("room_slug", "status");

-- CreateIndex
CREATE INDEX "idx_bundle_items_bundle_order" ON "bundle_items"("bundle_id", "sort_order");

-- CreateIndex
CREATE INDEX "idx_bundle_items_listing" ON "bundle_items"("listing_id");

-- CreateIndex
CREATE UNIQUE INDEX "bundle_items_bundle_id_listing_id_key" ON "bundle_items"("bundle_id", "listing_id");

-- CreateIndex
CREATE UNIQUE INDEX "pre_owned_product_info_listing_id_key" ON "pre_owned_product_info"("listing_id");

-- CreateIndex
CREATE INDEX "idx_pre_owned_grade_status" ON "pre_owned_product_info"("condition_grade", "verification_status");

-- CreateIndex
CREATE INDEX "idx_inspection_records_listing_status" ON "inspection_records"("listing_id", "status");

-- CreateIndex
CREATE INDEX "idx_warranty_records_listing_status" ON "warranty_records"("listing_id", "verification_status", "expires_at");

-- CreateIndex
CREATE INDEX "cart_items_bundle_id_idx" ON "cart_items"("bundle_id");

ALTER TABLE "look_hotspots" ADD CONSTRAINT "look_hotspots_look_design_id_fkey" FOREIGN KEY ("look_design_id") REFERENCES "look_designs"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "look_hotspots" ADD CONSTRAINT "look_hotspots_listing_id_fkey" FOREIGN KEY ("listing_id") REFERENCES "listings"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "room_listings" ADD CONSTRAINT "room_listings_room_id_fkey" FOREIGN KEY ("room_id") REFERENCES "room_categories"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "room_listings" ADD CONSTRAINT "room_listings_listing_id_fkey" FOREIGN KEY ("listing_id") REFERENCES "listings"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "bundle_items" ADD CONSTRAINT "bundle_items_bundle_id_fkey" FOREIGN KEY ("bundle_id") REFERENCES "bundle_definitions"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "bundle_items" ADD CONSTRAINT "bundle_items_listing_id_fkey" FOREIGN KEY ("listing_id") REFERENCES "listings"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "pre_owned_product_info" ADD CONSTRAINT "pre_owned_product_info_listing_id_fkey" FOREIGN KEY ("listing_id") REFERENCES "listings"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "inspection_records" ADD CONSTRAINT "inspection_records_listing_id_fkey" FOREIGN KEY ("listing_id") REFERENCES "listings"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "warranty_records" ADD CONSTRAINT "warranty_records_listing_id_fkey" FOREIGN KEY ("listing_id") REFERENCES "listings"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- RenameIndex
