-- CreateEnum
CREATE TYPE "UnifiedTransactionStatus" AS ENUM ('INITIATED', 'NEGOTIATING', 'OFFER_PENDING', 'AGREEMENT_PENDING', 'CONFIRMED', 'PAYMENT_PENDING', 'IN_PROGRESS', 'AWAITING_ACCEPTANCE', 'COMPLETED', 'CANCELLED', 'DISPUTED', 'EXPIRED');

-- CreateEnum
CREATE TYPE "WorkflowVersionStatus" AS ENUM ('DRAFT', 'PUBLISHED', 'ARCHIVED');

-- CreateEnum
CREATE TYPE "PolicyType" AS ENUM ('CANCELLATION', 'REFUND', 'NEGOTIATION', 'PAYMENT', 'BUYER_REQUEST');

-- AlterTable
ALTER TABLE "commerce_transactions" ADD COLUMN     "current_step_key" VARCHAR(80),
ADD COLUMN     "main_status" "UnifiedTransactionStatus",
ADD COLUMN     "policy_version_id" UUID,
ADD COLUMN     "section_slug" VARCHAR(60),
ADD COLUMN     "step_due_at" TIMESTAMPTZ,
ADD COLUMN     "workflow_version_id" UUID;

-- CreateTable
CREATE TABLE "workflow_definitions" (
    "id" UUID NOT NULL,
    "code" VARCHAR(80) NOT NULL,
    "section_slug" VARCHAR(60) NOT NULL,
    "transaction_type" VARCHAR(50) NOT NULL,
    "name_en" VARCHAR(160) NOT NULL,
    "name_ar" VARCHAR(160) NOT NULL,
    "description_en" TEXT,
    "description_ar" TEXT,
    "is_enabled" BOOLEAN NOT NULL DEFAULT true,
    "active_version_id" UUID,
    "created_by_id" UUID,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "workflow_definitions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "workflow_versions" (
    "id" UUID NOT NULL,
    "workflow_definition_id" UUID NOT NULL,
    "version_number" INTEGER NOT NULL,
    "status" "WorkflowVersionStatus" NOT NULL DEFAULT 'DRAFT',
    "changelog" TEXT,
    "published_at" TIMESTAMPTZ,
    "published_by_id" UUID,
    "created_by_id" UUID,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "workflow_versions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "workflow_steps" (
    "id" UUID NOT NULL,
    "workflow_version_id" UUID NOT NULL,
    "step_key" VARCHAR(80) NOT NULL,
    "name_en" VARCHAR(160) NOT NULL,
    "name_ar" VARCHAR(160) NOT NULL,
    "description_en" TEXT,
    "description_ar" TEXT,
    "sort_order" INTEGER NOT NULL,
    "mapped_main_status" "UnifiedTransactionStatus" NOT NULL,
    "is_mandatory" BOOLEAN NOT NULL DEFAULT true,
    "is_terminal" BOOLEAN NOT NULL DEFAULT false,
    "allow_cancellation" BOOLEAN NOT NULL DEFAULT true,
    "responsible_roles" JSONB NOT NULL DEFAULT '[]',
    "required_action" VARCHAR(80),
    "required_documents" JSONB NOT NULL DEFAULT '[]',
    "approvals_required" JSONB NOT NULL DEFAULT '[]',
    "sla_hours" INTEGER,
    "config" JSONB,

    CONSTRAINT "workflow_steps_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "workflow_transitions" (
    "id" UUID NOT NULL,
    "workflow_version_id" UUID NOT NULL,
    "from_step_key" VARCHAR(80) NOT NULL,
    "to_step_key" VARCHAR(80) NOT NULL,
    "action_key" VARCHAR(80) NOT NULL,
    "label_en" VARCHAR(120) NOT NULL,
    "label_ar" VARCHAR(120) NOT NULL,
    "allowed_roles" JSONB NOT NULL DEFAULT '[]',
    "conditions" JSONB,
    "notify_events" JSONB NOT NULL DEFAULT '[]',

    CONSTRAINT "workflow_transitions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "transaction_status_configs" (
    "id" UUID NOT NULL,
    "status_key" "UnifiedTransactionStatus" NOT NULL,
    "label_en" VARCHAR(100) NOT NULL,
    "label_ar" VARCHAR(100) NOT NULL,
    "is_terminal" BOOLEAN NOT NULL DEFAULT false,
    "allowed_domains" JSONB NOT NULL DEFAULT '[]',
    "allowed_roles" JSONB NOT NULL DEFAULT '[]',
    "notify_template" VARCHAR(80),
    "updated_by_id" UUID,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "transaction_status_configs_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "transaction_policies" (
    "id" UUID NOT NULL,
    "code" VARCHAR(80) NOT NULL,
    "policy_type" "PolicyType" NOT NULL,
    "section_slug" VARCHAR(60),
    "transaction_type" VARCHAR(50),
    "name_en" VARCHAR(160) NOT NULL,
    "name_ar" VARCHAR(160) NOT NULL,
    "is_enabled" BOOLEAN NOT NULL DEFAULT true,
    "active_version_id" UUID,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "transaction_policies_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "transaction_policy_versions" (
    "id" UUID NOT NULL,
    "policy_id" UUID NOT NULL,
    "version_number" INTEGER NOT NULL,
    "status" "WorkflowVersionStatus" NOT NULL DEFAULT 'DRAFT',
    "rules" JSONB NOT NULL,
    "changelog" TEXT,
    "published_at" TIMESTAMPTZ,
    "published_by_id" UUID,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "transaction_policy_versions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "transaction_global_settings" (
    "id" UUID NOT NULL,
    "key" VARCHAR(100) NOT NULL,
    "value" JSONB NOT NULL,
    "description" TEXT,
    "updated_by_id" UUID,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "transaction_global_settings_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "workflow_definitions_code_key" ON "workflow_definitions"("code");

-- CreateIndex
CREATE UNIQUE INDEX "workflow_definitions_active_version_id_key" ON "workflow_definitions"("active_version_id");

-- CreateIndex
CREATE INDEX "idx_workflow_def_section_enabled" ON "workflow_definitions"("section_slug", "is_enabled");

-- CreateIndex
CREATE INDEX "idx_workflow_version_def_status" ON "workflow_versions"("workflow_definition_id", "status");

-- CreateIndex
CREATE UNIQUE INDEX "workflow_versions_workflow_definition_id_version_number_key" ON "workflow_versions"("workflow_definition_id", "version_number");

-- CreateIndex
CREATE INDEX "idx_workflow_step_order" ON "workflow_steps"("workflow_version_id", "sort_order");

-- CreateIndex
CREATE UNIQUE INDEX "workflow_steps_workflow_version_id_step_key_key" ON "workflow_steps"("workflow_version_id", "step_key");

-- CreateIndex
CREATE INDEX "idx_workflow_transition_from" ON "workflow_transitions"("workflow_version_id", "from_step_key");

-- CreateIndex
CREATE UNIQUE INDEX "workflow_transitions_workflow_version_id_from_step_key_acti_key" ON "workflow_transitions"("workflow_version_id", "from_step_key", "action_key");

-- CreateIndex
CREATE UNIQUE INDEX "transaction_status_configs_status_key_key" ON "transaction_status_configs"("status_key");

-- CreateIndex
CREATE UNIQUE INDEX "transaction_policies_code_key" ON "transaction_policies"("code");

-- CreateIndex
CREATE UNIQUE INDEX "transaction_policies_active_version_id_key" ON "transaction_policies"("active_version_id");

-- CreateIndex
CREATE INDEX "idx_tx_policy_type_section" ON "transaction_policies"("policy_type", "section_slug", "is_enabled");

-- CreateIndex
CREATE UNIQUE INDEX "transaction_policy_versions_policy_id_version_number_key" ON "transaction_policy_versions"("policy_id", "version_number");

-- CreateIndex
CREATE UNIQUE INDEX "transaction_global_settings_key_key" ON "transaction_global_settings"("key");

-- CreateIndex
CREATE INDEX "idx_commerce_tx_section_main_status" ON "commerce_transactions"("section_slug", "main_status", "updated_at" DESC);

-- AddForeignKey
ALTER TABLE "commerce_transactions" ADD CONSTRAINT "commerce_transactions_workflow_version_id_fkey" FOREIGN KEY ("workflow_version_id") REFERENCES "workflow_versions"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "commerce_transactions" ADD CONSTRAINT "commerce_transactions_policy_version_id_fkey" FOREIGN KEY ("policy_version_id") REFERENCES "transaction_policy_versions"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "workflow_definitions" ADD CONSTRAINT "workflow_definitions_active_version_id_fkey" FOREIGN KEY ("active_version_id") REFERENCES "workflow_versions"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "workflow_versions" ADD CONSTRAINT "workflow_versions_workflow_definition_id_fkey" FOREIGN KEY ("workflow_definition_id") REFERENCES "workflow_definitions"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "workflow_steps" ADD CONSTRAINT "workflow_steps_workflow_version_id_fkey" FOREIGN KEY ("workflow_version_id") REFERENCES "workflow_versions"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "workflow_transitions" ADD CONSTRAINT "workflow_transitions_workflow_version_id_fkey" FOREIGN KEY ("workflow_version_id") REFERENCES "workflow_versions"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "transaction_policies" ADD CONSTRAINT "transaction_policies_active_version_id_fkey" FOREIGN KEY ("active_version_id") REFERENCES "transaction_policy_versions"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "transaction_policy_versions" ADD CONSTRAINT "transaction_policy_versions_policy_id_fkey" FOREIGN KEY ("policy_id") REFERENCES "transaction_policies"("id") ON DELETE CASCADE ON UPDATE CASCADE;

