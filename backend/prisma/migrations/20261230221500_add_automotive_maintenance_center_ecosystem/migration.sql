-- Additive Migration: Automotive Maintenance Center Ecosystem
-- Safe, idempotent, zero destructive operations.

DO $$ BEGIN
  CREATE TYPE "MaintenanceWorkflowStage" AS ENUM (
    'DRAFT',
    'SUBMITTED',
    'RECEIVED',
    'UNDER_REVIEW',
    'INSPECTION_REQUIRED',
    'INSPECTION_SCHEDULED',
    'INSPECTION_IN_PROGRESS',
    'ESTIMATE_PREPARED',
    'AWAITING_CUSTOMER_APPROVAL',
    'APPROVED',
    'APPOINTMENT_CONFIRMED',
    'VEHICLE_RECEIVED',
    'IN_SERVICE',
    'WAITING_FOR_PARTS',
    'QUALITY_INSPECTION',
    'READY_FOR_DELIVERY',
    'DELIVERED',
    'COMPLETED',
    'CANCELLED',
    'REJECTED',
    'DISPUTED'
  );
EXCEPTION
  WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  CREATE TYPE "MaintenanceServiceMode" AS ENUM ('CENTER', 'MOBILE');
EXCEPTION
  WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  CREATE TYPE "SparePartMovementType" AS ENUM (
    'RESTOCK',
    'RESERVE',
    'ISSUE',
    'RETURN',
    'DAMAGE',
    'ADJUSTMENT'
  );
EXCEPTION
  WHEN duplicate_object THEN NULL;
END $$;

-- Additive columns on maintenance_requests
ALTER TABLE "maintenance_requests"
  ADD COLUMN IF NOT EXISTS "workflow_stage" "MaintenanceWorkflowStage" NOT NULL DEFAULT 'SUBMITTED',
  ADD COLUMN IF NOT EXISTS "service_mode" "MaintenanceServiceMode" NOT NULL DEFAULT 'CENTER',
  ADD COLUMN IF NOT EXISTS "is_vehicle_drivable" BOOLEAN NOT NULL DEFAULT true,
  ADD COLUMN IF NOT EXISTS "inline_vehicle_data" JSONB,
  ADD COLUMN IF NOT EXISTS "additional_notes" TEXT,
  ADD COLUMN IF NOT EXISTS "assigned_center_id" UUID;

CREATE INDEX IF NOT EXISTS "idx_maint_req_buyer_stage"
  ON "maintenance_requests" ("buyer_user_id", "workflow_stage", "created_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_maint_req_center_stage"
  ON "maintenance_requests" ("assigned_center_id", "workflow_stage");

-- Additive columns on repair_work_orders
ALTER TABLE "repair_work_orders"
  ADD COLUMN IF NOT EXISTS "supervisor_user_id" UUID,
  ADD COLUMN IF NOT EXISTS "paused_reason" TEXT,
  ADD COLUMN IF NOT EXISTS "expected_delivery_at" TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS "work_stage_photos" JSONB NOT NULL DEFAULT '[]'::jsonb,
  ADD COLUMN IF NOT EXISTS "technician_notes" TEXT;

-- Maintenance Service Categories (17 admin-manageable categories)
CREATE TABLE IF NOT EXISTS "maintenance_service_categories" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "slug" VARCHAR(80) NOT NULL,
  "name_ar" VARCHAR(120) NOT NULL,
  "name_en" VARCHAR(120) NOT NULL,
  "icon_key" VARCHAR(60) NOT NULL DEFAULT 'build',
  "group" VARCHAR(40) NOT NULL DEFAULT 'CORE',
  "sort_order" INTEGER NOT NULL DEFAULT 0,
  "is_active" BOOLEAN NOT NULL DEFAULT true,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "maintenance_service_categories_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "maintenance_service_categories_slug_key" UNIQUE ("slug")
);

CREATE INDEX IF NOT EXISTS "idx_maint_cat_active_sort"
  ON "maintenance_service_categories" ("is_active", "sort_order");

-- Workflow Audit Logs
CREATE TABLE IF NOT EXISTS "maintenance_workflow_audit_logs" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "request_id" UUID NOT NULL,
  "work_order_id" UUID,
  "from_stage" "MaintenanceWorkflowStage" NOT NULL,
  "to_stage" "MaintenanceWorkflowStage" NOT NULL,
  "actor_user_id" UUID NOT NULL,
  "actor_role" VARCHAR(30) NOT NULL,
  "reason" TEXT,
  "metadata" JSONB NOT NULL DEFAULT '{}'::jsonb,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "maintenance_workflow_audit_logs_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "maintenance_workflow_audit_logs_request_id_fkey"
    FOREIGN KEY ("request_id") REFERENCES "maintenance_requests"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "idx_maint_wf_audit_req"
  ON "maintenance_workflow_audit_logs" ("request_id", "created_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_maint_wf_audit_wo"
  ON "maintenance_workflow_audit_logs" ("work_order_id", "created_at" DESC);

-- Maintenance Technicians & Supervisors
CREATE TABLE IF NOT EXISTS "maintenance_technicians" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "provider_account_id" UUID NOT NULL,
  "user_id" UUID,
  "name" VARCHAR(120) NOT NULL,
  "phone" VARCHAR(30),
  "role" VARCHAR(30) NOT NULL DEFAULT 'TECHNICIAN',
  "specialties" JSONB NOT NULL DEFAULT '[]'::jsonb,
  "working_hours" JSONB NOT NULL DEFAULT '{}'::jsonb,
  "is_available" BOOLEAN NOT NULL DEFAULT true,
  "is_active" BOOLEAN NOT NULL DEFAULT true,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "maintenance_technicians_pkey" PRIMARY KEY ("id")
);

CREATE INDEX IF NOT EXISTS "idx_maint_tech_provider"
  ON "maintenance_technicians" ("provider_account_id", "is_active");
CREATE INDEX IF NOT EXISTS "idx_maint_tech_user"
  ON "maintenance_technicians" ("user_id");

-- Spare Parts Inventory
CREATE TABLE IF NOT EXISTS "spare_part_items" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "provider_account_id" UUID NOT NULL,
  "sku" VARCHAR(80) NOT NULL,
  "name_ar" VARCHAR(160) NOT NULL,
  "name_en" VARCHAR(160),
  "description" TEXT,
  "manufacturer" VARCHAR(100),
  "compatible_vehicles" JSONB NOT NULL DEFAULT '[]'::jsonb,
  "quantity_available" INTEGER NOT NULL DEFAULT 0,
  "quantity_reserved" INTEGER NOT NULL DEFAULT 0,
  "reorder_threshold" INTEGER NOT NULL DEFAULT 5,
  "purchase_cost" DECIMAL(14,2) NOT NULL,
  "sale_price" DECIMAL(14,2) NOT NULL,
  "supplier_name" VARCHAR(140),
  "is_active" BOOLEAN NOT NULL DEFAULT true,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "spare_part_items_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "uq_spare_part_provider_sku" UNIQUE ("provider_account_id", "sku")
);

CREATE INDEX IF NOT EXISTS "idx_spare_part_provider"
  ON "spare_part_items" ("provider_account_id", "is_active");

-- Spare Part Stock Movements
CREATE TABLE IF NOT EXISTS "spare_part_stock_movements" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "part_id" UUID NOT NULL,
  "work_order_id" UUID,
  "type" "SparePartMovementType" NOT NULL,
  "quantity" INTEGER NOT NULL,
  "previous_available" INTEGER NOT NULL,
  "new_available" INTEGER NOT NULL,
  "actor_user_id" UUID NOT NULL,
  "notes" TEXT,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "spare_part_stock_movements_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "spare_part_stock_movements_part_id_fkey"
    FOREIGN KEY ("part_id") REFERENCES "spare_part_items"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "idx_spare_part_mov_part"
  ON "spare_part_stock_movements" ("part_id", "created_at" DESC);

-- Work Order Part Allocations
CREATE TABLE IF NOT EXISTS "work_order_part_allocations" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "work_order_id" UUID NOT NULL,
  "part_id" UUID NOT NULL,
  "quantity" INTEGER NOT NULL,
  "unit_price" DECIMAL(14,2) NOT NULL,
  "status" VARCHAR(30) NOT NULL DEFAULT 'RESERVED',
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "work_order_part_allocations_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "work_order_part_allocations_work_order_id_fkey"
    FOREIGN KEY ("work_order_id") REFERENCES "repair_work_orders"("id") ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT "work_order_part_allocations_part_id_fkey"
    FOREIGN KEY ("part_id") REFERENCES "spare_part_items"("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "idx_wo_part_alloc_wo"
  ON "work_order_part_allocations" ("work_order_id");
CREATE INDEX IF NOT EXISTS "idx_wo_part_alloc_part"
  ON "work_order_part_allocations" ("part_id");
