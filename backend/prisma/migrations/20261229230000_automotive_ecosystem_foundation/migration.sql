-- Additive Migration: Automotive & Maintenance Ecosystem Foundation
-- Safe, non-destructive: only adds nullable/defaulted columns and new tables.

ALTER TABLE "garage_vehicles"
  ADD COLUMN IF NOT EXISTS "purchase_date" TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS "ownership_info" JSONB NOT NULL DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS "insurance_info" JSONB NOT NULL DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS "registration_expiry" TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS "linked_transaction_id" UUID;

ALTER TABLE "vehicle_documents"
  ADD COLUMN IF NOT EXISTS "is_shareable" BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS "storage_key" VARCHAR(500);

DO $$ BEGIN
  CREATE TYPE "CarInquiryStatus" AS ENUM ('NEW', 'WAITING_RESPONSE', 'REPLIED', 'NEGOTIATING', 'CONVERTED', 'CLOSED', 'CANCELLED');
EXCEPTION WHEN duplicate_object THEN null; END $$;

DO $$ BEGIN
  CREATE TYPE "VehicleInspectionStatus" AS ENUM ('PENDING', 'SCHEDULED', 'IN_PROGRESS', 'COMPLETED', 'CANCELLED');
EXCEPTION WHEN duplicate_object THEN null; END $$;

DO $$ BEGIN
  CREATE TYPE "VehicleAppointmentStatus" AS ENUM ('UPCOMING', 'COMPLETED', 'NO_SHOW', 'CANCELLED');
EXCEPTION WHEN duplicate_object THEN null; END $$;

DO $$ BEGIN
  CREATE TYPE "MaintenanceInvoiceStatus" AS ENUM ('DRAFT', 'ISSUED', 'PENDING_PAYMENT', 'PAID', 'PARTIALLY_PAID', 'OVERDUE', 'VOID', 'REFUNDED');
EXCEPTION WHEN duplicate_object THEN null; END $$;

DO $$ BEGIN
  CREATE TYPE "VehicleWarrantyType" AS ENUM ('ORIGINAL_VEHICLE', 'SPARE_PARTS', 'MAINTENANCE_WORK', 'EXTENDED');
EXCEPTION WHEN duplicate_object THEN null; END $$;

DO $$ BEGIN
  CREATE TYPE "VehicleWarrantyClaimStatus" AS ENUM ('SUBMITTED', 'UNDER_REVIEW', 'APPROVED', 'REJECTED', 'COMPLETED');
EXCEPTION WHEN duplicate_object THEN null; END $$;

CREATE TABLE IF NOT EXISTS "automotive_comparison_sets" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "user_id" UUID NOT NULL,
  "listing_ids" JSONB NOT NULL DEFAULT '[]',
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "automotive_comparison_sets_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "automotive_comparison_sets_user_id_key" UNIQUE ("user_id")
);

CREATE TABLE IF NOT EXISTS "automotive_search_history" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "user_id" UUID NOT NULL,
  "query_text" VARCHAR(300),
  "filters_json" JSONB NOT NULL DEFAULT '{}',
  "result_count" INTEGER NOT NULL DEFAULT 0,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "automotive_search_history_pkey" PRIMARY KEY ("id")
);
CREATE INDEX IF NOT EXISTS "idx_auto_search_hist_user_created" ON "automotive_search_history"("user_id", "created_at" DESC);

CREATE TABLE IF NOT EXISTS "car_inquiries" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "reference" VARCHAR(40) NOT NULL,
  "idempotency_key" VARCHAR(120),
  "listing_id" UUID NOT NULL,
  "buyer_user_id" UUID NOT NULL,
  "seller_user_id" UUID NOT NULL,
  "conversation_id" UUID,
  "buyer_request_id" UUID,
  "status" "CarInquiryStatus" NOT NULL DEFAULT 'NEW',
  "subject" VARCHAR(200) NOT NULL,
  "question" TEXT NOT NULL,
  "last_reply_summary" TEXT,
  "last_replied_at" TIMESTAMPTZ,
  "offered_price" DECIMAL(14,2),
  "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
  "cancellation_reason" TEXT,
  "metadata" JSONB NOT NULL DEFAULT '{}',
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "car_inquiries_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "car_inquiries_reference_key" UNIQUE ("reference"),
  CONSTRAINT "car_inquiries_idempotency_key_key" UNIQUE ("idempotency_key")
);
CREATE INDEX IF NOT EXISTS "idx_car_inquiry_buyer" ON "car_inquiries"("buyer_user_id", "status", "created_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_car_inquiry_seller" ON "car_inquiries"("seller_user_id", "status", "created_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_car_inquiry_listing" ON "car_inquiries"("listing_id");

CREATE TABLE IF NOT EXISTS "vehicle_inspection_requests" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "reference" VARCHAR(40) NOT NULL,
  "idempotency_key" VARCHAR(120),
  "requester_user_id" UUID NOT NULL,
  "listing_id" UUID,
  "vehicle_id" UUID,
  "center_account_id" UUID,
  "center_name" VARCHAR(160),
  "inspection_type" VARCHAR(60) NOT NULL DEFAULT 'COMPREHENSIVE',
  "status" "VehicleInspectionStatus" NOT NULL DEFAULT 'PENDING',
  "scheduled_at" TIMESTAMPTZ,
  "location_address" VARCHAR(300),
  "notes" TEXT,
  "cancellation_reason" TEXT,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "vehicle_inspection_requests_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "vehicle_inspection_requests_reference_key" UNIQUE ("reference"),
  CONSTRAINT "vehicle_inspection_requests_idempotency_key_key" UNIQUE ("idempotency_key"),
  CONSTRAINT "vehicle_inspection_requests_vehicle_id_fkey" FOREIGN KEY ("vehicle_id") REFERENCES "garage_vehicles"("id") ON DELETE SET NULL ON UPDATE CASCADE
);
CREATE INDEX IF NOT EXISTS "idx_veh_insp_req_user" ON "vehicle_inspection_requests"("requester_user_id", "status", "created_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_veh_insp_req_center" ON "vehicle_inspection_requests"("center_account_id", "status");

CREATE TABLE IF NOT EXISTS "vehicle_inspection_reports" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "inspection_request_id" UUID NOT NULL,
  "issuer_center_name" VARCHAR(160) NOT NULL,
  "issuer_account_id" UUID,
  "inspector_name" VARCHAR(120),
  "overall_score" INTEGER,
  "overall_summary" TEXT,
  "engine_condition" JSONB NOT NULL DEFAULT '{}',
  "transmission_condition" JSONB NOT NULL DEFAULT '{}',
  "body_condition" JSONB NOT NULL DEFAULT '{}',
  "suspension_brakes" JSONB NOT NULL DEFAULT '{}',
  "paint_accidents" JSONB NOT NULL DEFAULT '{}',
  "defects" JSONB NOT NULL DEFAULT '[]',
  "recommendations" TEXT,
  "estimated_repair_cost" DECIMAL(14,2),
  "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
  "photo_urls" JSONB NOT NULL DEFAULT '[]',
  "pdf_url" VARCHAR(600),
  "is_locked" BOOLEAN NOT NULL DEFAULT true,
  "issued_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "vehicle_inspection_reports_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "vehicle_inspection_reports_inspection_request_id_key" UNIQUE ("inspection_request_id"),
  CONSTRAINT "vehicle_inspection_reports_inspection_request_id_fkey" FOREIGN KEY ("inspection_request_id") REFERENCES "vehicle_inspection_requests"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE IF NOT EXISTS "vehicle_viewing_appointments" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "reference" VARCHAR(40) NOT NULL,
  "idempotency_key" VARCHAR(120),
  "listing_id" UUID NOT NULL,
  "buyer_user_id" UUID NOT NULL,
  "seller_user_id" UUID NOT NULL,
  "scheduled_at" TIMESTAMPTZ NOT NULL,
  "location_address" VARCHAR(300),
  "latitude" DOUBLE PRECISION,
  "longitude" DOUBLE PRECISION,
  "status" "VehicleAppointmentStatus" NOT NULL DEFAULT 'UPCOMING',
  "buyer_notes" TEXT,
  "post_viewing_notes" TEXT,
  "experience_rating" INTEGER,
  "attachment_urls" JSONB NOT NULL DEFAULT '[]',
  "reschedule_count" INTEGER NOT NULL DEFAULT 0,
  "cancellation_reason" TEXT,
  "cancelled_at" TIMESTAMPTZ,
  "completed_at" TIMESTAMPTZ,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "vehicle_viewing_appointments_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "vehicle_viewing_appointments_reference_key" UNIQUE ("reference"),
  CONSTRAINT "vehicle_viewing_appointments_idempotency_key_key" UNIQUE ("idempotency_key")
);
CREATE INDEX IF NOT EXISTS "idx_veh_appt_buyer" ON "vehicle_viewing_appointments"("buyer_user_id", "status", "scheduled_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_veh_appt_seller" ON "vehicle_viewing_appointments"("seller_user_id", "status", "scheduled_at" DESC);

CREATE TABLE IF NOT EXISTS "vehicle_document_audit_logs" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "document_id" UUID NOT NULL,
  "actor_user_id" UUID NOT NULL,
  "actor_role" VARCHAR(40) NOT NULL,
  "action" VARCHAR(40) NOT NULL,
  "metadata" JSONB NOT NULL DEFAULT '{}',
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "vehicle_document_audit_logs_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "vehicle_document_audit_logs_document_id_fkey" FOREIGN KEY ("document_id") REFERENCES "vehicle_documents"("id") ON DELETE CASCADE ON UPDATE CASCADE
);
CREATE INDEX IF NOT EXISTS "idx_veh_doc_audit_doc" ON "vehicle_document_audit_logs"("document_id", "created_at" DESC);

CREATE TABLE IF NOT EXISTS "maintenance_invoices" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "invoice_number" VARCHAR(40) NOT NULL,
  "work_order_id" UUID,
  "quotation_id" UUID,
  "vehicle_id" UUID NOT NULL,
  "buyer_user_id" UUID NOT NULL,
  "provider_account_id" UUID NOT NULL,
  "status" "MaintenanceInvoiceStatus" NOT NULL DEFAULT 'ISSUED',
  "parts_subtotal" DECIMAL(14,2) NOT NULL DEFAULT 0,
  "labor_subtotal" DECIMAL(14,2) NOT NULL DEFAULT 0,
  "tax_amount" DECIMAL(14,2) NOT NULL DEFAULT 0,
  "fees_amount" DECIMAL(14,2) NOT NULL DEFAULT 0,
  "total_amount" DECIMAL(14,2) NOT NULL,
  "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
  "line_items" JSONB NOT NULL DEFAULT '[]',
  "payment_intent_id" UUID,
  "paid_at" TIMESTAMPTZ,
  "due_at" TIMESTAMPTZ,
  "pdf_url" VARCHAR(600),
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "maintenance_invoices_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "maintenance_invoices_invoice_number_key" UNIQUE ("invoice_number"),
  CONSTRAINT "maintenance_invoices_vehicle_id_fkey" FOREIGN KEY ("vehicle_id") REFERENCES "garage_vehicles"("id") ON DELETE RESTRICT ON UPDATE CASCADE
);
CREATE INDEX IF NOT EXISTS "idx_maint_inv_buyer" ON "maintenance_invoices"("buyer_user_id", "status", "created_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_maint_inv_provider" ON "maintenance_invoices"("provider_account_id", "status");

CREATE TABLE IF NOT EXISTS "vehicle_warranties" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "vehicle_id" UUID NOT NULL,
  "owner_user_id" UUID NOT NULL,
  "warranty_type" "VehicleWarrantyType" NOT NULL,
  "provider_name" VARCHAR(160) NOT NULL,
  "provider_account_id" UUID,
  "title" VARCHAR(200) NOT NULL,
  "starts_at" TIMESTAMPTZ NOT NULL,
  "expires_at" TIMESTAMPTZ NOT NULL,
  "coverage_scope" TEXT NOT NULL,
  "exclusions" TEXT,
  "claim_conditions" TEXT,
  "document_urls" JSONB NOT NULL DEFAULT '[]',
  "is_active" BOOLEAN NOT NULL DEFAULT true,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "vehicle_warranties_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "vehicle_warranties_vehicle_id_fkey" FOREIGN KEY ("vehicle_id") REFERENCES "garage_vehicles"("id") ON DELETE CASCADE ON UPDATE CASCADE
);
CREATE INDEX IF NOT EXISTS "idx_veh_warranty_vehicle" ON "vehicle_warranties"("vehicle_id", "expires_at");
CREATE INDEX IF NOT EXISTS "idx_veh_warranty_owner" ON "vehicle_warranties"("owner_user_id", "is_active");

CREATE TABLE IF NOT EXISTS "vehicle_warranty_claims" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "claim_number" VARCHAR(40) NOT NULL,
  "warranty_id" UUID NOT NULL,
  "vehicle_id" UUID NOT NULL,
  "owner_user_id" UUID NOT NULL,
  "status" "VehicleWarrantyClaimStatus" NOT NULL DEFAULT 'SUBMITTED',
  "issue_summary" VARCHAR(250) NOT NULL,
  "issue_description" TEXT NOT NULL,
  "claimed_amount" DECIMAL(14,2),
  "approved_amount" DECIMAL(14,2),
  "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
  "attachment_urls" JSONB NOT NULL DEFAULT '[]',
  "reviewer_notes" TEXT,
  "reviewed_by_admin_id" UUID,
  "reviewed_at" TIMESTAMPTZ,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "vehicle_warranty_claims_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "vehicle_warranty_claims_claim_number_key" UNIQUE ("claim_number"),
  CONSTRAINT "vehicle_warranty_claims_warranty_id_fkey" FOREIGN KEY ("warranty_id") REFERENCES "vehicle_warranties"("id") ON DELETE CASCADE ON UPDATE CASCADE
);
CREATE INDEX IF NOT EXISTS "idx_veh_claim_owner" ON "vehicle_warranty_claims"("owner_user_id", "status", "created_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_veh_claim_warranty" ON "vehicle_warranty_claims"("warranty_id", "status");
