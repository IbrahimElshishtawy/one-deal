-- AlterTable: categories (Additive-only global hierarchy & merchandising columns)
ALTER TABLE "categories"
  ADD COLUMN IF NOT EXISTS "description_ar" TEXT,
  ADD COLUMN IF NOT EXISTS "description_en" TEXT,
  ADD COLUMN IF NOT EXISTS "image_url" VARCHAR(500),
  ADD COLUMN IF NOT EXISTS "banner_url" VARCHAR(500),
  ADD COLUMN IF NOT EXISTS "is_featured" BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS "show_on_home" BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS "home_products_limit" INTEGER NOT NULL DEFAULT 6,
  ADD COLUMN IF NOT EXISTS "country_codes" TEXT[] NOT NULL DEFAULT ARRAY['EG']::TEXT[],
  ADD COLUMN IF NOT EXISTS "archived_at" TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP;

-- CreateIndex
CREATE INDEX IF NOT EXISTS "idx_categories_parent_active_sort"
  ON "categories"("parent_id", "is_active", "sort_order");

CREATE INDEX IF NOT EXISTS "idx_categories_home_active_sort"
  ON "categories"("show_on_home", "is_active", "sort_order");
