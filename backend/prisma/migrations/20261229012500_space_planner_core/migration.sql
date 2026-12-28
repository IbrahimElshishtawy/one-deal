-- Space Planner: 2D Room Planner, Shopping Lists & Multi-Store Quotations (Additive Migration)
-- Safe, non-destructive, additive-only schema changes.

DO $$ BEGIN
  CREATE TYPE "SpaceProjectStatus" AS ENUM (
    'DRAFT', 'DESIGNING', 'PRODUCT_SELECTION', 'QUOTATION_PENDING',
    'READY_TO_PURCHASE', 'PURCHASING', 'IN_PROGRESS', 'COMPLETED', 'ARCHIVED'
  );
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE "SpaceRoomShape" AS ENUM ('RECTANGLE', 'SQUARE', 'L_SHAPED', 'CUSTOM_POLYGON');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE "SpaceShoppingItemStatus" AS ENUM (
    'PLANNED', 'NEEDS_QUOTE', 'SELECTED', 'IN_CART', 'PURCHASED', 'UNAVAILABLE', 'REPLACED', 'REMOVED'
  );
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

CREATE TABLE IF NOT EXISTS "space_projects" (
  "id" UUID NOT NULL,
  "user_id" UUID NOT NULL,
  "section_slug" VARCHAR(80) NOT NULL DEFAULT 'home-appliances',
  "source_look_id" UUID,
  "name" VARCHAR(200) NOT NULL,
  "description" TEXT,
  "project_type" VARCHAR(40) NOT NULL DEFAULT 'SINGLE_ROOM',
  "room_type" VARCHAR(60) NOT NULL DEFAULT 'LIVING_ROOM',
  "cover_image_url" VARCHAR(600),
  "design_style" VARCHAR(60),
  "color_palette_json" JSONB NOT NULL DEFAULT '{}'::jsonb,
  "budget_min" DECIMAL(14, 2),
  "budget_max" DECIMAL(14, 2),
  "budget_currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
  "budget_flexibility" VARCHAR(30),
  "status" "SpaceProjectStatus" NOT NULL DEFAULT 'DRAFT',
  "completion_percent" INTEGER NOT NULL DEFAULT 0,
  "idempotency_key" VARCHAR(128),
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "deleted_at" TIMESTAMPTZ,
  CONSTRAINT "space_projects_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX IF NOT EXISTS "uq_space_project_idempotency" ON "space_projects"("user_id", "idempotency_key");
CREATE INDEX IF NOT EXISTS "idx_space_projects_user_status" ON "space_projects"("user_id", "status", "updated_at" DESC);

CREATE TABLE IF NOT EXISTS "space_rooms" (
  "id" UUID NOT NULL,
  "project_id" UUID NOT NULL,
  "name" VARCHAR(150) NOT NULL,
  "room_type" VARCHAR(60) NOT NULL DEFAULT 'LIVING_ROOM',
  "shape" "SpaceRoomShape" NOT NULL DEFAULT 'RECTANGLE',
  "width_cm" DECIMAL(10, 2) NOT NULL,
  "length_cm" DECIMAL(10, 2) NOT NULL,
  "height_cm" DECIMAL(10, 2),
  "display_unit" VARCHAR(10) NOT NULL DEFAULT 'M',
  "polygon_json" JSONB,
  "openings_json" JSONB NOT NULL DEFAULT '[]'::jsonb,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "space_rooms_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "space_rooms_project_id_fkey" FOREIGN KEY ("project_id") REFERENCES "space_projects"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "idx_space_rooms_project" ON "space_rooms"("project_id");

CREATE TABLE IF NOT EXISTS "room_layouts" (
  "id" UUID NOT NULL,
  "room_id" UUID NOT NULL,
  "version" INTEGER NOT NULL DEFAULT 1,
  "grid_size_cm" INTEGER NOT NULL DEFAULT 10,
  "metadata_json" JSONB NOT NULL DEFAULT '{}'::jsonb,
  "last_saved_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "room_layouts_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "room_layouts_room_id_fkey" FOREIGN KEY ("room_id") REFERENCES "space_rooms"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE UNIQUE INDEX IF NOT EXISTS "room_layouts_room_id_key" ON "room_layouts"("room_id");

CREATE TABLE IF NOT EXISTS "room_elements" (
  "id" UUID NOT NULL,
  "layout_id" UUID NOT NULL,
  "listing_id" UUID,
  "object_type" VARCHAR(60) NOT NULL,
  "label" VARCHAR(150) NOT NULL,
  "asset_ref" VARCHAR(200),
  "pos_x_cm" DECIMAL(10, 2) NOT NULL,
  "pos_y_cm" DECIMAL(10, 2) NOT NULL,
  "width_cm" DECIMAL(10, 2) NOT NULL,
  "depth_cm" DECIMAL(10, 2) NOT NULL,
  "height_cm" DECIMAL(10, 2),
  "rotation_deg" DECIMAL(6, 2) NOT NULL DEFAULT 0,
  "scale_x" DECIMAL(6, 3) NOT NULL DEFAULT 1,
  "scale_y" DECIMAL(6, 3) NOT NULL DEFAULT 1,
  "layer_order" INTEGER NOT NULL DEFAULT 0,
  "is_estimated" BOOLEAN NOT NULL DEFAULT false,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "room_elements_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "room_elements_layout_id_fkey" FOREIGN KEY ("layout_id") REFERENCES "room_layouts"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "idx_room_elements_layout" ON "room_elements"("layout_id", "layer_order");
CREATE INDEX IF NOT EXISTS "idx_room_elements_listing" ON "room_elements"("listing_id");

CREATE TABLE IF NOT EXISTS "project_shopping_list_items" (
  "id" UUID NOT NULL,
  "project_id" UUID NOT NULL,
  "listing_id" UUID NOT NULL,
  "store_account_id" UUID NOT NULL,
  "quantity" INTEGER NOT NULL DEFAULT 1,
  "selected_variant" VARCHAR(120),
  "unit_price_snapshot" DECIMAL(14, 2),
  "status" "SpaceShoppingItemStatus" NOT NULL DEFAULT 'PLANNED',
  "order_id" UUID,
  "notes" TEXT,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "project_shopping_list_items_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "project_shopping_list_items_project_id_fkey" FOREIGN KEY ("project_id") REFERENCES "space_projects"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE UNIQUE INDEX IF NOT EXISTS "uq_project_shopping_item" ON "project_shopping_list_items"("project_id", "listing_id", "selected_variant");
CREATE INDEX IF NOT EXISTS "idx_project_shopping_store" ON "project_shopping_list_items"("project_id", "store_account_id");
CREATE INDEX IF NOT EXISTS "idx_project_shopping_status" ON "project_shopping_list_items"("project_id", "status");

CREATE TABLE IF NOT EXISTS "project_store_requests" (
  "id" UUID NOT NULL,
  "project_id" UUID NOT NULL,
  "store_account_id" UUID NOT NULL,
  "buyer_request_id" UUID NOT NULL,
  "item_ids_json" JSONB NOT NULL DEFAULT '[]'::jsonb,
  "idempotency_key" VARCHAR(128) NOT NULL,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "project_store_requests_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "project_store_requests_project_id_fkey" FOREIGN KEY ("project_id") REFERENCES "space_projects"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE UNIQUE INDEX IF NOT EXISTS "uq_project_store_req_idem" ON "project_store_requests"("project_id", "store_account_id", "idempotency_key");
CREATE INDEX IF NOT EXISTS "idx_project_store_requests_project" ON "project_store_requests"("project_id");
CREATE INDEX IF NOT EXISTS "idx_project_store_requests_buyer_req" ON "project_store_requests"("buyer_request_id");

CREATE TABLE IF NOT EXISTS "project_activity_events" (
  "id" UUID NOT NULL,
  "project_id" UUID NOT NULL,
  "actor_user_id" UUID NOT NULL,
  "event_type" VARCHAR(60) NOT NULL,
  "summary" VARCHAR(300) NOT NULL,
  "payload_json" JSONB NOT NULL DEFAULT '{}'::jsonb,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "project_activity_events_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "project_activity_events_project_id_fkey" FOREIGN KEY ("project_id") REFERENCES "space_projects"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "idx_project_activity_project" ON "project_activity_events"("project_id", "created_at" DESC);
