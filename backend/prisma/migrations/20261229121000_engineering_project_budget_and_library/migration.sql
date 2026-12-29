-- Additive Migration: Engineering Project Budget & Library (Phase 5)

CREATE TYPE "EngineeringBudgetCategory" AS ENUM (
  'DESIGN', 'STRUCTURAL', 'MEP', 'SUPERVISION', 'MATERIALS', 'EXECUTION', 'OTHER'
);

CREATE TYPE "EngineeringChangeOrderType" AS ENUM (
  'ADDITIONAL_COST', 'VARIATION', 'EXPENSE'
);

CREATE TYPE "EngineeringChangeOrderStatus" AS ENUM (
  'PENDING_APPROVAL', 'APPROVED', 'REJECTED', 'CANCELLED'
);

CREATE TYPE "EngineeringFileCategory" AS ENUM (
  'ARCHITECTURAL', 'STRUCTURAL', 'ELECTRICAL', 'MECHANICAL', 'CAD', 'PDF',
  'SITE_PHOTOS', 'INSPECTION_REPORT', 'EXECUTION_REPORT', 'CONTRACT', 'HANDOVER', 'OTHER'
);

CREATE TYPE "EngineeringFileVisibility" AS ENUM (
  'OWNER_ONLY', 'PROJECT_MEMBERS', 'SPECIFIC_TRANSACTION'
);

CREATE TABLE "engineering_project_budget_items" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "project_id" UUID NOT NULL,
  "milestone_id" UUID,
  "category" "EngineeringBudgetCategory" NOT NULL DEFAULT 'OTHER',
  "title" VARCHAR(200) NOT NULL,
  "quoted_amount" DECIMAL(14,2) NOT NULL,
  "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
  "notes" TEXT,
  "version" INTEGER NOT NULL DEFAULT 1,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "engineering_project_budget_items_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "engineering_project_budget_items_project_id_fkey"
    FOREIGN KEY ("project_id") REFERENCES "engineering_projects"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX "idx_eng_budget_items_project_cat"
  ON "engineering_project_budget_items" ("project_id", "category");

CREATE INDEX "idx_eng_budget_items_milestone"
  ON "engineering_project_budget_items" ("milestone_id");

CREATE TABLE "engineering_project_change_orders" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "project_id" UUID NOT NULL,
  "transaction_id" UUID,
  "milestone_id" UUID,
  "type" "EngineeringChangeOrderType" NOT NULL DEFAULT 'ADDITIONAL_COST',
  "title" VARCHAR(200) NOT NULL,
  "reason" TEXT NOT NULL,
  "amount" DECIMAL(14,2) NOT NULL,
  "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
  "status" "EngineeringChangeOrderStatus" NOT NULL DEFAULT 'PENDING_APPROVAL',
  "requested_by_user_id" UUID NOT NULL,
  "decided_by_user_id" UUID,
  "decision_reason" TEXT,
  "decided_at" TIMESTAMPTZ,
  "version" INTEGER NOT NULL DEFAULT 1,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "engineering_project_change_orders_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "engineering_project_change_orders_project_id_fkey"
    FOREIGN KEY ("project_id") REFERENCES "engineering_projects"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX "idx_eng_change_orders_project_status"
  ON "engineering_project_change_orders" ("project_id", "status", "created_at" DESC);

CREATE TABLE "engineering_project_files" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "project_id" UUID NOT NULL,
  "milestone_id" UUID,
  "transaction_id" UUID,
  "uploaded_by_user_id" UUID NOT NULL,
  "category" "EngineeringFileCategory" NOT NULL DEFAULT 'OTHER',
  "title" VARCHAR(200) NOT NULL,
  "current_version_number" INTEGER NOT NULL DEFAULT 1,
  "visibility" "EngineeringFileVisibility" NOT NULL DEFAULT 'PROJECT_MEMBERS',
  "deleted_at" TIMESTAMPTZ,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "engineering_project_files_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "engineering_project_files_project_id_fkey"
    FOREIGN KEY ("project_id") REFERENCES "engineering_projects"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX "idx_eng_files_project_cat"
  ON "engineering_project_files" ("project_id", "category", "updated_at" DESC);

CREATE INDEX "idx_eng_files_milestone"
  ON "engineering_project_files" ("milestone_id");

CREATE TABLE "engineering_project_file_versions" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "file_id" UUID NOT NULL,
  "version_number" INTEGER NOT NULL,
  "storage_key" VARCHAR(500) NOT NULL,
  "mime_type" VARCHAR(120) NOT NULL,
  "size_bytes" INTEGER NOT NULL,
  "checksum_sha256" VARCHAR(64),
  "uploaded_by_user_id" UUID NOT NULL,
  "change_note" TEXT,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "engineering_project_file_versions_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "engineering_project_file_versions_file_id_fkey"
    FOREIGN KEY ("file_id") REFERENCES "engineering_project_files"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE UNIQUE INDEX "uq_eng_file_version"
  ON "engineering_project_file_versions" ("file_id", "version_number");

CREATE INDEX "idx_eng_file_versions_file"
  ON "engineering_project_file_versions" ("file_id", "version_number" DESC);
