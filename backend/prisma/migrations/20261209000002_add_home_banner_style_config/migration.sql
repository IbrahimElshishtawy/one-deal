-- Additive migration: add style_config JSONB column to home_promo_banners
-- Rollback: ALTER TABLE "home_promo_banners" DROP COLUMN IF EXISTS "style_config";
ALTER TABLE "home_promo_banners"
ADD COLUMN IF NOT EXISTS "style_config" JSONB NOT NULL DEFAULT '{}'::jsonb;
