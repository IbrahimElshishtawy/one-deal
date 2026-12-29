-- Additive Migration: Engineering Services Projects, Members & Milestones (Phase 4)

CREATE TYPE "EngineeringProjectStatus" AS ENUM (
  'DRAFT', 'PLANNING', 'ACTIVE', 'ON_HOLD', 'COMPLETED', 'CANCELLED'
);

CREATE TYPE "EngineeringMemberStatus" AS ENUM (
  'PENDING', 'ACCEPTED', 'REJECTED', 'REVOKED'
);

CREATE TYPE "EngineeringMilestoneStatus" AS ENUM (
  'PENDING', 'IN_PROGRESS', 'SUBMITTED', 'UNDER_REVIEW', 'APPROVED', 'REJECTED', 'BLOCKED', 'CANCELLED'
);

CREATE TABLE "engineering_projects" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "owner_user_id" UUID NOT NULL,
  "section_slug" VARCHAR(40) NOT NULL DEFAULT 'services',
  "name" VARCHAR(200) NOT NULL,
  "project_type_key" VARCHAR(80) NOT NULL,
  "specialty_key" VARCHAR(80),
  "description" TEXT,
  "saved_location_id" UUID,
  "address" VARCHAR(500),
  "latitude" DOUBLE PRECISION,
  "longitude" DOUBLE PRECISION,
  "estimated_budget" DECIMAL(14,2),
  "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
  "start_date" DATE,
  "expected_end_date" DATE,
  "status" "EngineeringProjectStatus" NOT NULL DEFAULT 'PLANNING',
  "version" INTEGER NOT NULL DEFAULT 1,
  "deleted_at" TIMESTAMPTZ,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "engineering_projects_pkey" PRIMARY KEY ("id")
);

CREATE INDEX "idx_eng_projects_owner_section"
  ON "engineering_projects" ("owner_user_id", "section_slug", "status", "updated_at" DESC);

CREATE TABLE "engineering_project_transactions" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "project_id" UUID NOT NULL,
  "transaction_id" UUID NOT NULL,
  "linked_by_user_id" UUID NOT NULL,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "engineering_project_transactions_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "engineering_project_transactions_project_id_fkey"
    FOREIGN KEY ("project_id") REFERENCES "engineering_projects"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE UNIQUE INDEX "uq_eng_project_transaction"
  ON "engineering_project_transactions" ("project_id", "transaction_id");

CREATE INDEX "idx_eng_project_tx_tx_id"
  ON "engineering_project_transactions" ("transaction_id");

CREATE TABLE "engineering_project_members" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "project_id" UUID NOT NULL,
  "account_id" UUID,
  "user_id" UUID,
  "transaction_id" UUID,
  "role" VARCHAR(60) NOT NULL,
  "permissions_json" JSONB NOT NULL DEFAULT '{}',
  "status" "EngineeringMemberStatus" NOT NULL DEFAULT 'PENDING',
  "invited_by_user_id" UUID NOT NULL,
  "responded_at" TIMESTAMPTZ,
  "revoked_at" TIMESTAMPTZ,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "engineering_project_members_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "engineering_project_members_project_id_fkey"
    FOREIGN KEY ("project_id") REFERENCES "engineering_projects"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX "idx_eng_project_members_project_status"
  ON "engineering_project_members" ("project_id", "status");

CREATE INDEX "idx_eng_project_members_user"
  ON "engineering_project_members" ("user_id", "status");

CREATE TABLE "engineering_project_milestones" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "project_id" UUID NOT NULL,
  "transaction_id" UUID,
  "assigned_account_id" UUID,
  "title" VARCHAR(200) NOT NULL,
  "description" TEXT,
  "sort_order" INTEGER NOT NULL DEFAULT 0,
  "start_date" DATE,
  "expected_end_date" DATE,
  "completed_at" TIMESTAMPTZ,
  "progress_percent" INTEGER NOT NULL DEFAULT 0,
  "status" "EngineeringMilestoneStatus" NOT NULL DEFAULT 'PENDING',
  "attachments_json" JSONB NOT NULL DEFAULT '[]',
  "provider_notes" TEXT,
  "buyer_notes" TEXT,
  "version" INTEGER NOT NULL DEFAULT 1,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "engineering_project_milestones_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "engineering_project_milestones_project_id_fkey"
    FOREIGN KEY ("project_id") REFERENCES "engineering_projects"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX "idx_eng_milestones_project_order"
  ON "engineering_project_milestones" ("project_id", "sort_order");

CREATE TABLE "engineering_project_milestone_updates" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "milestone_id" UUID NOT NULL,
  "actor_user_id" UUID NOT NULL,
  "action" VARCHAR(60) NOT NULL,
  "previous_status" "EngineeringMilestoneStatus",
  "new_status" "EngineeringMilestoneStatus",
  "progress_percent" INTEGER,
  "note" TEXT,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "engineering_project_milestone_updates_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "engineering_project_milestone_updates_milestone_id_fkey"
    FOREIGN KEY ("milestone_id") REFERENCES "engineering_project_milestones"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX "idx_eng_milestone_updates_milestone"
  ON "engineering_project_milestone_updates" ("milestone_id", "created_at" DESC);
