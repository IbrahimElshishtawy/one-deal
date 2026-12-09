-- Additive migration for Deal One Advanced Category-Specific Filtering System
-- Safe: creates only new tables, foreign keys, and indexes; zero destructive operations.

-- CreateTable: filter_groups
CREATE TABLE IF NOT EXISTS "filter_groups" (
    "id" UUID NOT NULL,
    "category_id" UUID NOT NULL,
    "key" VARCHAR(64) NOT NULL,
    "label_ar" VARCHAR(150) NOT NULL,
    "label_en" VARCHAR(150) NOT NULL,
    "description_ar" TEXT,
    "description_en" TEXT,
    "icon" VARCHAR(64),
    "sort_order" INTEGER NOT NULL DEFAULT 0,
    "is_collapsible" BOOLEAN NOT NULL DEFAULT true,
    "is_expanded_by_default" BOOLEAN NOT NULL DEFAULT true,
    "is_active" BOOLEAN NOT NULL DEFAULT true,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "filter_groups_pkey" PRIMARY KEY ("id")
);

-- CreateTable: category_filter_definitions
CREATE TABLE IF NOT EXISTS "category_filter_definitions" (
    "id" UUID NOT NULL,
    "category_id" UUID NOT NULL,
    "group_id" UUID,
    "category_field_id" UUID,
    "key" VARCHAR(64) NOT NULL,
    "label_ar" VARCHAR(150) NOT NULL,
    "label_en" VARCHAR(150) NOT NULL,
    "description_ar" TEXT,
    "description_en" TEXT,
    "placeholder_ar" VARCHAR(150),
    "placeholder_en" VARCHAR(150),
    "unit_ar" VARCHAR(40),
    "unit_en" VARCHAR(40),
    "control_type" VARCHAR(32) NOT NULL,
    "data_type" VARCHAR(20) NOT NULL,
    "allowed_operators" TEXT[] DEFAULT ARRAY['eq']::TEXT[],
    "default_operator" VARCHAR(16) NOT NULL DEFAULT 'eq',
    "min_value" DECIMAL(18,4),
    "max_value" DECIMAL(18,4),
    "step_value" DECIMAL(18,4),
    "default_value" JSONB,
    "validation_rules" JSONB NOT NULL DEFAULT '{}',
    "ui_config" JSONB NOT NULL DEFAULT '{}',
    "is_required" BOOLEAN NOT NULL DEFAULT false,
    "is_multi_select" BOOLEAN NOT NULL DEFAULT false,
    "is_searchable" BOOLEAN NOT NULL DEFAULT false,
    "is_visible" BOOLEAN NOT NULL DEFAULT true,
    "is_filterable" BOOLEAN NOT NULL DEFAULT true,
    "is_sortable" BOOLEAN NOT NULL DEFAULT false,
    "is_active" BOOLEAN NOT NULL DEFAULT true,
    "sort_order" INTEGER NOT NULL DEFAULT 0,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "category_filter_definitions_pkey" PRIMARY KEY ("id")
);

-- CreateTable: filter_options
CREATE TABLE IF NOT EXISTS "filter_options" (
    "id" UUID NOT NULL,
    "filter_definition_id" UUID NOT NULL,
    "value" VARCHAR(120) NOT NULL,
    "label_ar" VARCHAR(150) NOT NULL,
    "label_en" VARCHAR(150) NOT NULL,
    "parent_option_value" VARCHAR(120),
    "color_hex" VARCHAR(16),
    "metadata" JSONB NOT NULL DEFAULT '{}',
    "sort_order" INTEGER NOT NULL DEFAULT 0,
    "is_active" BOOLEAN NOT NULL DEFAULT true,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "filter_options_pkey" PRIMARY KEY ("id")
);

-- CreateTable: filter_conditions
CREATE TABLE IF NOT EXISTS "filter_conditions" (
    "id" UUID NOT NULL,
    "target_filter_id" UUID NOT NULL,
    "depends_on_key" VARCHAR(64) NOT NULL,
    "operator" VARCHAR(16) NOT NULL,
    "expected_value" JSONB NOT NULL,
    "logic_group" VARCHAR(8) NOT NULL DEFAULT 'AND',
    "action" VARCHAR(16) NOT NULL DEFAULT 'show',
    "is_active" BOOLEAN NOT NULL DEFAULT true,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "filter_conditions_pkey" PRIMARY KEY ("id")
);

-- CreateTable: filter_configuration_versions
CREATE TABLE IF NOT EXISTS "filter_configuration_versions" (
    "id" UUID NOT NULL,
    "category_id" UUID NOT NULL,
    "version_number" INTEGER NOT NULL,
    "status" VARCHAR(20) NOT NULL DEFAULT 'published',
    "snapshot" JSONB NOT NULL,
    "change_summary" VARCHAR(300),
    "published_by_admin_id" UUID,
    "published_at" TIMESTAMPTZ,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "filter_configuration_versions_pkey" PRIMARY KEY ("id")
);

-- CreateTable: listing_attributes
CREATE TABLE IF NOT EXISTS "listing_attributes" (
    "id" UUID NOT NULL,
    "listing_id" UUID NOT NULL,
    "attribute_key" VARCHAR(64) NOT NULL,
    "value_text" VARCHAR(255),
    "value_number" DECIMAL(18,4),
    "value_boolean" BOOLEAN,
    "value_date" TIMESTAMPTZ,
    "value_array" TEXT[] DEFAULT ARRAY[]::TEXT[],
    "unit" VARCHAR(32),
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "listing_attributes_pkey" PRIMARY KEY ("id")
);

-- CreateTable: saved_searches
CREATE TABLE IF NOT EXISTS "saved_searches" (
    "id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "name" VARCHAR(150) NOT NULL,
    "category_id" UUID,
    "subcategory_id" UUID,
    "query_text" VARCHAR(200),
    "filters" JSONB NOT NULL DEFAULT '{}',
    "sort_by" VARCHAR(40),
    "notify_enabled" BOOLEAN NOT NULL DEFAULT false,
    "last_matched_at" TIMESTAMPTZ,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "saved_searches_pkey" PRIMARY KEY ("id")
);

-- Indexes: filter_groups
CREATE UNIQUE INDEX IF NOT EXISTS "filter_groups_category_id_key_key" ON "filter_groups"("category_id", "key");
CREATE INDEX IF NOT EXISTS "idx_filter_group_cat_order" ON "filter_groups"("category_id", "is_active", "sort_order");

-- Indexes: category_filter_definitions
CREATE UNIQUE INDEX IF NOT EXISTS "category_filter_definitions_category_id_key_key" ON "category_filter_definitions"("category_id", "key");
CREATE INDEX IF NOT EXISTS "idx_cat_filter_def_order" ON "category_filter_definitions"("category_id", "is_active", "is_visible", "sort_order");
CREATE INDEX IF NOT EXISTS "idx_cat_filter_def_group" ON "category_filter_definitions"("group_id");

-- Indexes: filter_options
CREATE UNIQUE INDEX IF NOT EXISTS "filter_options_filter_definition_id_value_key" ON "filter_options"("filter_definition_id", "value");
CREATE INDEX IF NOT EXISTS "idx_filter_option_order" ON "filter_options"("filter_definition_id", "is_active", "sort_order");
CREATE INDEX IF NOT EXISTS "idx_filter_option_parent" ON "filter_options"("filter_definition_id", "parent_option_value");

-- Indexes: filter_conditions
CREATE INDEX IF NOT EXISTS "idx_filter_cond_target" ON "filter_conditions"("target_filter_id", "is_active");

-- Indexes: filter_configuration_versions
CREATE UNIQUE INDEX IF NOT EXISTS "filter_configuration_versions_category_id_version_number_key" ON "filter_configuration_versions"("category_id", "version_number");
CREATE INDEX IF NOT EXISTS "idx_filter_config_cat_status" ON "filter_configuration_versions"("category_id", "status", "version_number" DESC);

-- Indexes: listing_attributes
CREATE UNIQUE INDEX IF NOT EXISTS "listing_attributes_listing_id_attribute_key_key" ON "listing_attributes"("listing_id", "attribute_key");
CREATE INDEX IF NOT EXISTS "idx_listing_attr_key_text" ON "listing_attributes"("attribute_key", "value_text");
CREATE INDEX IF NOT EXISTS "idx_listing_attr_key_num" ON "listing_attributes"("attribute_key", "value_number");
CREATE INDEX IF NOT EXISTS "idx_listing_attr_key_bool" ON "listing_attributes"("attribute_key", "value_boolean");
CREATE INDEX IF NOT EXISTS "idx_listing_attr_listing" ON "listing_attributes"("listing_id");

-- Indexes: saved_searches
CREATE INDEX IF NOT EXISTS "idx_saved_search_user_updated" ON "saved_searches"("user_id", "updated_at" DESC);

-- Performance Indexes on listings
CREATE INDEX IF NOT EXISTS "idx_listings_cat_price" ON "listings"("category_id", "price");
CREATE INDEX IF NOT EXISTS "idx_listings_pub_price" ON "listings"("publication_status", "moderation_status", "availability_status", "price");
CREATE INDEX IF NOT EXISTS "idx_listings_kind_cat" ON "listings"("listing_kind", "category_id");

-- Foreign Keys
ALTER TABLE "filter_groups" ADD CONSTRAINT "filter_groups_category_id_fkey" FOREIGN KEY ("category_id") REFERENCES "categories"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "category_filter_definitions" ADD CONSTRAINT "category_filter_definitions_category_id_fkey" FOREIGN KEY ("category_id") REFERENCES "categories"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "category_filter_definitions" ADD CONSTRAINT "category_filter_definitions_group_id_fkey" FOREIGN KEY ("group_id") REFERENCES "filter_groups"("id") ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE "category_filter_definitions" ADD CONSTRAINT "category_filter_definitions_category_field_id_fkey" FOREIGN KEY ("category_field_id") REFERENCES "category_fields"("id") ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE "filter_options" ADD CONSTRAINT "filter_options_filter_definition_id_fkey" FOREIGN KEY ("filter_definition_id") REFERENCES "category_filter_definitions"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "filter_conditions" ADD CONSTRAINT "filter_conditions_target_filter_id_fkey" FOREIGN KEY ("target_filter_id") REFERENCES "category_filter_definitions"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "filter_configuration_versions" ADD CONSTRAINT "filter_configuration_versions_category_id_fkey" FOREIGN KEY ("category_id") REFERENCES "categories"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "listing_attributes" ADD CONSTRAINT "listing_attributes_listing_id_fkey" FOREIGN KEY ("listing_id") REFERENCES "listings"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "saved_searches" ADD CONSTRAINT "saved_searches_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "saved_searches" ADD CONSTRAINT "saved_searches_category_id_fkey" FOREIGN KEY ("category_id") REFERENCES "categories"("id") ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE "saved_searches" ADD CONSTRAINT "saved_searches_subcategory_id_fkey" FOREIGN KEY ("subcategory_id") REFERENCES "categories"("id") ON DELETE SET NULL ON UPDATE CASCADE;
