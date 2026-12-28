-- Additive migration for Deal One Cars & Maintenance:
-- My Garage, Vehicle Documents & Access Grants, Vehicle History & Audit Log,
-- Maintenance Quotations & Revisions, Repair Work Orders & Change Orders.
-- Zero destructive operations.

CREATE TYPE "VehicleDocumentType" AS ENUM (
  'OWNERSHIP',
  'LICENSE',
  'INSPECTION_REPORT',
  'WARRANTY',
  'REPAIR_INVOICE',
  'INSURANCE',
  'OTHER'
);

CREATE TYPE "VehicleHistoryRecordType" AS ENUM (
  'PERIODIC_MAINTENANCE',
  'REPAIR',
  'PARTS_REPLACEMENT',
  'TECHNICAL_INSPECTION',
  'FAULT_REPORT',
  'MAINTENANCE_INVOICE',
  'WARRANTY_CLAIM',
  'SCHEDULED_APPOINTMENT',
  'ODOMETER_READING'
);

CREATE TYPE "VehicleRecordTrustStatus" AS ENUM (
  'OWNER_ADDED',
  'PROVIDER_RECORDED',
  'VERIFIED',
  'IMPORTED'
);

CREATE TYPE "MaintenanceRequestStatus" AS ENUM (
  'OPEN',
  'QUOTED',
  'NEGOTIATING',
  'APPROVED',
  'IN_PROGRESS',
  'COMPLETED',
  'CANCELLED',
  'EXPIRED'
);

CREATE TYPE "MaintenanceQuotationStage" AS ENUM (
  'PRELIMINARY_ESTIMATE',
  'FINAL_QUOTATION',
  'APPROVED_QUOTATION'
);

CREATE TYPE "MaintenanceQuotationStatus" AS ENUM (
  'DRAFT',
  'SENT',
  'COUNTER_OFFERED',
  'ACCEPTED',
  'REJECTED',
  'SUPERSEDED',
  'EXPIRED'
);

CREATE TYPE "RepairWorkOrderStatus" AS ENUM (
  'SCHEDULED',
  'VEHICLE_RECEIVED',
  'DIAGNOSING',
  'AWAITING_APPROVAL',
  'APPROVED_FOR_WORK',
  'IN_PROGRESS',
  'CHANGE_ORDER_PENDING',
  'COMPLETED',
  'DELIVERED',
  'CANCELLED'
);

CREATE TYPE "RepairChangeOrderStatus" AS ENUM (
  'PENDING_APPROVAL',
  'APPROVED',
  'REJECTED'
);

CREATE TABLE IF NOT EXISTS "garage_vehicles" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "owner_user_id" UUID NOT NULL,
  "make" VARCHAR(80) NOT NULL,
  "model" VARCHAR(80) NOT NULL,
  "year" INTEGER NOT NULL,
  "trim" VARCHAR(80),
  "fuel_type" VARCHAR(40),
  "transmission" VARCHAR(40),
  "plate_number" VARCHAR(40),
  "color" VARCHAR(40),
  "odometer_km" INTEGER NOT NULL DEFAULT 0,
  "image_url" VARCHAR(500),
  "vin" VARCHAR(40),
  "engine_capacity" VARCHAR(40),
  "engine_details" VARCHAR(200),
  "vehicle_type" VARCHAR(60),
  "technical_specs" JSONB NOT NULL DEFAULT '{}',
  "warranty_status" VARCHAR(40),
  "warranty_expires_at" TIMESTAMPTZ,
  "next_service_due_at" TIMESTAMPTZ,
  "next_service_due_km" INTEGER,
  "is_archived" BOOLEAN NOT NULL DEFAULT false,
  "archived_at" TIMESTAMPTZ,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "garage_vehicles_pkey" PRIMARY KEY ("id")
);

CREATE INDEX IF NOT EXISTS "idx_garage_vehicles_owner" ON "garage_vehicles"("owner_user_id", "is_archived", "created_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_garage_vehicles_owner_vin" ON "garage_vehicles"("owner_user_id", "vin");

CREATE TABLE IF NOT EXISTS "vehicle_documents" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "vehicle_id" UUID NOT NULL,
  "owner_user_id" UUID NOT NULL,
  "document_type" "VehicleDocumentType" NOT NULL,
  "title" VARCHAR(200) NOT NULL,
  "file_url" VARCHAR(600) NOT NULL,
  "mime_type" VARCHAR(100),
  "file_size_bytes" INTEGER,
  "is_sensitive" BOOLEAN NOT NULL DEFAULT true,
  "issued_at" TIMESTAMPTZ,
  "expires_at" TIMESTAMPTZ,
  "notes" TEXT,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "vehicle_documents_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "vehicle_documents_vehicle_id_fkey" FOREIGN KEY ("vehicle_id") REFERENCES "garage_vehicles"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "idx_vehicle_docs_vehicle_type" ON "vehicle_documents"("vehicle_id", "document_type");
CREATE INDEX IF NOT EXISTS "idx_vehicle_docs_owner" ON "vehicle_documents"("owner_user_id");

CREATE TABLE IF NOT EXISTS "vehicle_access_grants" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "vehicle_id" UUID NOT NULL,
  "owner_user_id" UUID NOT NULL,
  "provider_account_id" UUID NOT NULL,
  "maintenance_request_id" UUID,
  "allow_documents" BOOLEAN NOT NULL DEFAULT false,
  "allow_history" BOOLEAN NOT NULL DEFAULT true,
  "allow_vin" BOOLEAN NOT NULL DEFAULT false,
  "granted_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "expires_at" TIMESTAMPTZ,
  "revoked_at" TIMESTAMPTZ,
  CONSTRAINT "vehicle_access_grants_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "vehicle_access_grants_vehicle_id_fkey" FOREIGN KEY ("vehicle_id") REFERENCES "garage_vehicles"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE UNIQUE INDEX IF NOT EXISTS "uq_vehicle_provider_grant" ON "vehicle_access_grants"("vehicle_id", "provider_account_id");
CREATE INDEX IF NOT EXISTS "idx_vehicle_grant_provider" ON "vehicle_access_grants"("provider_account_id", "revoked_at");

CREATE TABLE IF NOT EXISTS "vehicle_history_records" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "vehicle_id" UUID NOT NULL,
  "owner_user_id" UUID NOT NULL,
  "record_type" "VehicleHistoryRecordType" NOT NULL,
  "occurred_at" TIMESTAMPTZ NOT NULL,
  "odometer_km" INTEGER,
  "provider_account_id" UUID,
  "provider_name" VARCHAR(160),
  "work_order_id" UUID,
  "title" VARCHAR(200) NOT NULL,
  "description" TEXT,
  "parts_used" JSONB NOT NULL DEFAULT '[]',
  "cost_amount" DECIMAL(14, 2),
  "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
  "attachment_urls" JSONB NOT NULL DEFAULT '[]',
  "data_source" VARCHAR(80) NOT NULL DEFAULT 'OWNER_MANUAL',
  "import_source_name" VARCHAR(120),
  "trust_status" "VehicleRecordTrustStatus" NOT NULL DEFAULT 'OWNER_ADDED',
  "verified_by_admin_id" UUID,
  "verified_at" TIMESTAMPTZ,
  "created_by_user_id" UUID NOT NULL,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "vehicle_history_records_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "vehicle_history_records_vehicle_id_fkey" FOREIGN KEY ("vehicle_id") REFERENCES "garage_vehicles"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "idx_vehicle_history_timeline" ON "vehicle_history_records"("vehicle_id", "occurred_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_vehicle_history_owner_trust" ON "vehicle_history_records"("owner_user_id", "trust_status");

CREATE TABLE IF NOT EXISTS "vehicle_history_audit_logs" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "history_record_id" UUID NOT NULL,
  "actor_user_id" UUID NOT NULL,
  "actor_role" VARCHAR(40) NOT NULL,
  "action" VARCHAR(40) NOT NULL,
  "previous_data" JSONB,
  "new_data" JSONB,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "vehicle_history_audit_logs_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "vehicle_history_audit_logs_history_record_id_fkey" FOREIGN KEY ("history_record_id") REFERENCES "vehicle_history_records"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "idx_vehicle_history_audit_record" ON "vehicle_history_audit_logs"("history_record_id", "created_at" DESC);

CREATE TABLE IF NOT EXISTS "maintenance_requests" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "reference" VARCHAR(40) NOT NULL,
  "idempotency_key" VARCHAR(120),
  "buyer_user_id" UUID NOT NULL,
  "vehicle_id" UUID NOT NULL,
  "problem_type" VARCHAR(120) NOT NULL,
  "specialty" VARCHAR(100) NOT NULL,
  "description" TEXT NOT NULL,
  "attachment_urls" JSONB NOT NULL DEFAULT '[]',
  "latitude" DOUBLE PRECISION,
  "longitude" DOUBLE PRECISION,
  "location_address" VARCHAR(300),
  "preferred_date" TIMESTAMPTZ,
  "target_provider_ids" JSONB NOT NULL DEFAULT '[]',
  "status" "MaintenanceRequestStatus" NOT NULL DEFAULT 'OPEN',
  "approved_quotation_id" UUID,
  "conversation_id" UUID,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "maintenance_requests_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "maintenance_requests_vehicle_id_fkey" FOREIGN KEY ("vehicle_id") REFERENCES "garage_vehicles"("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE UNIQUE INDEX IF NOT EXISTS "maintenance_requests_reference_key" ON "maintenance_requests"("reference");
CREATE UNIQUE INDEX IF NOT EXISTS "maintenance_requests_idempotency_key_key" ON "maintenance_requests"("idempotency_key");
CREATE INDEX IF NOT EXISTS "idx_maint_req_buyer" ON "maintenance_requests"("buyer_user_id", "status", "created_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_maint_req_vehicle" ON "maintenance_requests"("vehicle_id", "created_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_maint_req_status_spec" ON "maintenance_requests"("status", "specialty");

CREATE TABLE IF NOT EXISTS "maintenance_quotations" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "quotation_number" VARCHAR(40) NOT NULL,
  "request_id" UUID NOT NULL,
  "provider_account_id" UUID NOT NULL,
  "branch_id" UUID,
  "submitted_by_user_id" UUID NOT NULL,
  "stage" "MaintenanceQuotationStage" NOT NULL DEFAULT 'PRELIMINARY_ESTIMATE',
  "status" "MaintenanceQuotationStatus" NOT NULL DEFAULT 'SENT',
  "version" INTEGER NOT NULL DEFAULT 1,
  "preliminary_diagnosis" TEXT,
  "work_description" TEXT NOT NULL,
  "parts_total" DECIMAL(14, 2) NOT NULL DEFAULT 0,
  "labor_cost" DECIMAL(14, 2) NOT NULL DEFAULT 0,
  "tax_amount" DECIMAL(14, 2) NOT NULL DEFAULT 0,
  "total_amount" DECIMAL(14, 2) NOT NULL,
  "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
  "estimated_duration_hrs" INTEGER,
  "valid_until" TIMESTAMPTZ NOT NULL,
  "terms_and_exclusions" TEXT,
  "warranty_terms" TEXT,
  "approved_by_user_id" UUID,
  "approved_at" TIMESTAMPTZ,
  "approved_snapshot" JSONB,
  "rejected_reason" TEXT,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "maintenance_quotations_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "maintenance_quotations_request_id_fkey" FOREIGN KEY ("request_id") REFERENCES "maintenance_requests"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE UNIQUE INDEX IF NOT EXISTS "maintenance_quotations_quotation_number_key" ON "maintenance_quotations"("quotation_number");
CREATE INDEX IF NOT EXISTS "idx_maint_quot_request_status" ON "maintenance_quotations"("request_id", "status");
CREATE INDEX IF NOT EXISTS "idx_maint_quot_provider" ON "maintenance_quotations"("provider_account_id", "created_at" DESC);

CREATE TABLE IF NOT EXISTS "maintenance_quotation_items" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "quotation_id" UUID NOT NULL,
  "item_type" VARCHAR(20) NOT NULL DEFAULT 'PART',
  "name" VARCHAR(200) NOT NULL,
  "part_number" VARCHAR(80),
  "quantity" DECIMAL(12, 3) NOT NULL DEFAULT 1,
  "unit_price" DECIMAL(14, 2) NOT NULL,
  "line_total" DECIMAL(14, 2) NOT NULL,
  "warranty" VARCHAR(120),
  "notes" TEXT,
  CONSTRAINT "maintenance_quotation_items_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "maintenance_quotation_items_quotation_id_fkey" FOREIGN KEY ("quotation_id") REFERENCES "maintenance_quotations"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "idx_maint_quot_items_quot" ON "maintenance_quotation_items"("quotation_id");

CREATE TABLE IF NOT EXISTS "maintenance_quotation_revisions" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "quotation_id" UUID NOT NULL,
  "version" INTEGER NOT NULL,
  "actor_user_id" UUID NOT NULL,
  "actor_role" VARCHAR(20) NOT NULL,
  "action" VARCHAR(40) NOT NULL,
  "proposed_total" DECIMAL(14, 2),
  "notes" TEXT,
  "snapshot" JSONB NOT NULL DEFAULT '{}',
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "maintenance_quotation_revisions_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "maintenance_quotation_revisions_quotation_id_fkey" FOREIGN KEY ("quotation_id") REFERENCES "maintenance_quotations"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "idx_maint_quot_rev_version" ON "maintenance_quotation_revisions"("quotation_id", "version");

CREATE TABLE IF NOT EXISTS "repair_work_orders" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "work_order_number" VARCHAR(40) NOT NULL,
  "request_id" UUID NOT NULL,
  "quotation_id" UUID NOT NULL,
  "vehicle_id" UUID NOT NULL,
  "buyer_user_id" UUID NOT NULL,
  "provider_account_id" UUID NOT NULL,
  "branch_id" UUID,
  "assigned_technician_user_id" UUID,
  "status" "RepairWorkOrderStatus" NOT NULL DEFAULT 'SCHEDULED',
  "diagnostic_report" TEXT,
  "diagnostic_attachments" JSONB NOT NULL DEFAULT '[]',
  "authorized_amount" DECIMAL(14, 2) NOT NULL,
  "final_amount" DECIMAL(14, 2),
  "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
  "approved_by_user_id" UUID,
  "approved_at" TIMESTAMPTZ,
  "approved_quote_snapshot" JSONB,
  "parts_used" JSONB NOT NULL DEFAULT '[]',
  "odometer_at_service_km" INTEGER,
  "invoice_reference" VARCHAR(80),
  "transaction_payment_id" UUID,
  "delivered_at" TIMESTAMPTZ,
  "delivery_confirmed_by_id" UUID,
  "history_record_id" UUID,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "repair_work_orders_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "repair_work_orders_request_id_fkey" FOREIGN KEY ("request_id") REFERENCES "maintenance_requests"("id") ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT "repair_work_orders_quotation_id_fkey" FOREIGN KEY ("quotation_id") REFERENCES "maintenance_quotations"("id") ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT "repair_work_orders_vehicle_id_fkey" FOREIGN KEY ("vehicle_id") REFERENCES "garage_vehicles"("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE UNIQUE INDEX IF NOT EXISTS "repair_work_orders_work_order_number_key" ON "repair_work_orders"("work_order_number");
CREATE UNIQUE INDEX IF NOT EXISTS "repair_work_orders_quotation_id_key" ON "repair_work_orders"("quotation_id");
CREATE INDEX IF NOT EXISTS "idx_work_order_buyer_status" ON "repair_work_orders"("buyer_user_id", "status");
CREATE INDEX IF NOT EXISTS "idx_work_order_provider_status" ON "repair_work_orders"("provider_account_id", "status");
CREATE INDEX IF NOT EXISTS "idx_work_order_vehicle" ON "repair_work_orders"("vehicle_id", "created_at" DESC);

CREATE TABLE IF NOT EXISTS "repair_change_orders" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "work_order_id" UUID NOT NULL,
  "requested_by_user_id" UUID NOT NULL,
  "description" TEXT NOT NULL,
  "additional_parts" JSONB NOT NULL DEFAULT '[]',
  "additional_amount" DECIMAL(14, 2) NOT NULL,
  "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
  "status" "RepairChangeOrderStatus" NOT NULL DEFAULT 'PENDING_APPROVAL',
  "decided_by_user_id" UUID,
  "decided_at" TIMESTAMPTZ,
  "decision_notes" TEXT,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "repair_change_orders_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "repair_change_orders_work_order_id_fkey" FOREIGN KEY ("work_order_id") REFERENCES "repair_work_orders"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "idx_change_order_work_order" ON "repair_change_orders"("work_order_id", "status");
