-- Additive migration for Deal One Fashion & Accessories:
-- Viewing History, Multiple Wishlists, Store Follows, My Sizes & Preferences,
-- Product Variants (Atomic Inventory), Coupons, and Returns & Exchanges.
-- Zero destructive operations.

CREATE TYPE "FashionSizeCategory" AS ENUM (
  'MEN_CLOTHING',
  'WOMEN_CLOTHING',
  'KIDS_CLOTHING',
  'SHOES',
  'RINGS',
  'ACCESSORIES'
);

CREATE TYPE "FashionSizeSystem" AS ENUM ('EU', 'UK', 'US', 'INTL');

CREATE TYPE "FashionReturnType" AS ENUM (
  'RETURN_REFUND',
  'EXCHANGE_SIZE',
  'EXCHANGE_COLOR',
  'EXCHANGE_PRODUCT'
);

CREATE TYPE "FashionReturnStatus" AS ENUM (
  'PENDING',
  'APPROVED',
  'REJECTED',
  'INFO_REQUESTED',
  'IN_TRANSIT',
  'RECEIVED',
  'REFUNDED',
  'EXCHANGED',
  'CANCELLED'
);

CREATE TYPE "FashionCouponDiscountType" AS ENUM ('PERCENTAGE', 'FIXED_AMOUNT');

CREATE TABLE IF NOT EXISTS "fashion_viewed_items" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "user_id" UUID NOT NULL,
  "listing_id" UUID NOT NULL,
  "viewed_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "fashion_viewed_items_pkey" PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX IF NOT EXISTS "uq_fashion_viewed_user_listing" ON "fashion_viewed_items"("user_id", "listing_id");
CREATE INDEX IF NOT EXISTS "idx_fashion_viewed_recent" ON "fashion_viewed_items"("user_id", "viewed_at" DESC);

CREATE TABLE IF NOT EXISTS "fashion_wishlists" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "owner_user_id" UUID NOT NULL,
  "name" VARCHAR(120) NOT NULL,
  "occasion" VARCHAR(80),
  "category" VARCHAR(80),
  "is_shareable" BOOLEAN NOT NULL DEFAULT false,
  "share_token" VARCHAR(64),
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "fashion_wishlists_pkey" PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX IF NOT EXISTS "fashion_wishlists_share_token_key" ON "fashion_wishlists"("share_token");
CREATE INDEX IF NOT EXISTS "idx_fashion_wishlist_owner" ON "fashion_wishlists"("owner_user_id", "created_at" DESC);

CREATE TABLE IF NOT EXISTS "fashion_wishlist_items" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "wishlist_id" UUID NOT NULL,
  "listing_id" UUID NOT NULL,
  "variant_id" UUID,
  "notes" VARCHAR(240),
  "added_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "fashion_wishlist_items_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "fashion_wishlist_items_wishlist_id_fkey" FOREIGN KEY ("wishlist_id") REFERENCES "fashion_wishlists"("id") ON DELETE CASCADE ON UPDATE CASCADE
);
CREATE UNIQUE INDEX IF NOT EXISTS "uq_fashion_wishlist_listing" ON "fashion_wishlist_items"("wishlist_id", "listing_id");
CREATE INDEX IF NOT EXISTS "idx_fashion_wishlist_items" ON "fashion_wishlist_items"("wishlist_id", "added_at" DESC);

CREATE TABLE IF NOT EXISTS "fashion_store_follows" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "follower_user_id" UUID NOT NULL,
  "store_account_id" UUID NOT NULL,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "fashion_store_follows_pkey" PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX IF NOT EXISTS "uq_fashion_store_follow" ON "fashion_store_follows"("follower_user_id", "store_account_id");
CREATE INDEX IF NOT EXISTS "idx_fashion_follow_user" ON "fashion_store_follows"("follower_user_id", "created_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_fashion_follow_store" ON "fashion_store_follows"("store_account_id");

CREATE TABLE IF NOT EXISTS "fashion_size_profiles" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "user_id" UUID NOT NULL,
  "category" "FashionSizeCategory" NOT NULL,
  "size_system" "FashionSizeSystem" NOT NULL DEFAULT 'EU',
  "size_value" VARCHAR(40) NOT NULL,
  "brand_name" VARCHAR(80),
  "fit_note" VARCHAR(160),
  "measurements" JSONB NOT NULL DEFAULT '{}',
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "fashion_size_profiles_pkey" PRIMARY KEY ("id")
);
CREATE INDEX IF NOT EXISTS "idx_fashion_size_user_cat" ON "fashion_size_profiles"("user_id", "category");

CREATE TABLE IF NOT EXISTS "fashion_preferences" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "user_id" UUID NOT NULL,
  "favorite_colors" JSONB NOT NULL DEFAULT '[]',
  "favorite_brands" JSONB NOT NULL DEFAULT '[]',
  "preferred_styles" JSONB NOT NULL DEFAULT '[]',
  "preferred_categories" JSONB NOT NULL DEFAULT '[]',
  "min_price" DECIMAL(14, 2),
  "max_price" DECIMAL(14, 2),
  "use_for_personalization" BOOLEAN NOT NULL DEFAULT true,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "fashion_preferences_pkey" PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX IF NOT EXISTS "fashion_preferences_user_id_key" ON "fashion_preferences"("user_id");

CREATE TABLE IF NOT EXISTS "fashion_product_variants" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "listing_id" UUID NOT NULL,
  "seller_account_id" UUID NOT NULL,
  "sku" VARCHAR(80),
  "size" VARCHAR(40),
  "size_system" VARCHAR(16),
  "color" VARCHAR(60),
  "material" VARCHAR(80),
  "style" VARCHAR(80),
  "image_url" VARCHAR(500),
  "price" DECIMAL(14, 2) NOT NULL,
  "discount_price" DECIMAL(14, 2),
  "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
  "available_qty" INTEGER NOT NULL DEFAULT 0,
  "reserved_qty" INTEGER NOT NULL DEFAULT 0,
  "is_active" BOOLEAN NOT NULL DEFAULT true,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "fashion_product_variants_pkey" PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX IF NOT EXISTS "fashion_product_variants_sku_key" ON "fashion_product_variants"("sku");
CREATE INDEX IF NOT EXISTS "idx_fashion_variant_listing" ON "fashion_product_variants"("listing_id", "is_active");
CREATE INDEX IF NOT EXISTS "idx_fashion_variant_seller" ON "fashion_product_variants"("seller_account_id", "is_active");

CREATE TABLE IF NOT EXISTS "fashion_coupons" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "store_account_id" UUID,
  "created_by_user_id" UUID NOT NULL,
  "code" VARCHAR(40) NOT NULL,
  "title_ar" VARCHAR(160) NOT NULL,
  "title_en" VARCHAR(160),
  "discount_type" "FashionCouponDiscountType" NOT NULL,
  "discount_value" DECIMAL(12, 2) NOT NULL,
  "min_order_amount" DECIMAL(14, 2),
  "max_discount_amount" DECIMAL(14, 2),
  "max_total_uses" INTEGER,
  "current_uses" INTEGER NOT NULL DEFAULT 0,
  "applicable_listings" JSONB NOT NULL DEFAULT '[]',
  "terms" TEXT,
  "starts_at" TIMESTAMPTZ NOT NULL,
  "ends_at" TIMESTAMPTZ NOT NULL,
  "is_active" BOOLEAN NOT NULL DEFAULT true,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "fashion_coupons_pkey" PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX IF NOT EXISTS "fashion_coupons_code_key" ON "fashion_coupons"("code");
CREATE INDEX IF NOT EXISTS "idx_fashion_coupon_store" ON "fashion_coupons"("store_account_id", "is_active");
CREATE INDEX IF NOT EXISTS "idx_fashion_coupon_active_window" ON "fashion_coupons"("is_active", "starts_at", "ends_at");

CREATE TABLE IF NOT EXISTS "fashion_return_requests" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "reference" VARCHAR(40) NOT NULL,
  "order_id" UUID NOT NULL,
  "order_item_id" UUID NOT NULL,
  "variant_id" UUID,
  "buyer_user_id" UUID NOT NULL,
  "seller_account_id" UUID NOT NULL,
  "return_type" "FashionReturnType" NOT NULL,
  "quantity" INTEGER NOT NULL,
  "reason" VARCHAR(200) NOT NULL,
  "notes" TEXT,
  "requested_size" VARCHAR(40),
  "requested_color" VARCHAR(60),
  "evidence_urls" JSONB NOT NULL DEFAULT '[]',
  "status" "FashionReturnStatus" NOT NULL DEFAULT 'PENDING',
  "refund_id" UUID,
  "decision_notes" TEXT,
  "decided_by_user_id" UUID,
  "decided_at" TIMESTAMPTZ,
  "audit_log" JSONB NOT NULL DEFAULT '[]',
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "fashion_return_requests_pkey" PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX IF NOT EXISTS "fashion_return_requests_reference_key" ON "fashion_return_requests"("reference");
CREATE INDEX IF NOT EXISTS "idx_fashion_return_buyer" ON "fashion_return_requests"("buyer_user_id", "status");
CREATE INDEX IF NOT EXISTS "idx_fashion_return_seller" ON "fashion_return_requests"("seller_account_id", "status");
CREATE INDEX IF NOT EXISTS "idx_fashion_return_order_item" ON "fashion_return_requests"("order_item_id");
