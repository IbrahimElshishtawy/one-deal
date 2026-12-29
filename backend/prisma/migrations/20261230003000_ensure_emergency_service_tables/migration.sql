-- Additive, idempotent migration to ensure Roadside Emergency, Featured Services,
-- and Section Detail Config tables exist on all environments (including Railway).

DO $$ BEGIN
  CREATE TYPE "EmergencyRequestStatus" AS ENUM (
    'CREATED',
    'PENDING',
    'ACCEPTED',
    'PROVIDER_ASSIGNED',
    'IN_PROGRESS',
    'COMPLETED',
    'CANCELLED'
  );
EXCEPTION WHEN duplicate_object THEN null; END $$;

CREATE TABLE IF NOT EXISTS "emergency_service_types" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "slug" VARCHAR(80) NOT NULL,
  "name_ar" VARCHAR(120) NOT NULL,
  "name_en" VARCHAR(120) NOT NULL,
  "description_ar" TEXT,
  "description_en" TEXT,
  "icon_key" VARCHAR(80),
  "sort_order" INTEGER NOT NULL DEFAULT 0,
  "is_active" BOOLEAN NOT NULL DEFAULT true,
  "availability_config" JSONB NOT NULL DEFAULT '{}',
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "emergency_service_types_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "emergency_service_types_slug_key" UNIQUE ("slug")
);
CREATE INDEX IF NOT EXISTS "idx_emergency_types_active_order" ON "emergency_service_types"("is_active", "sort_order");

CREATE TABLE IF NOT EXISTS "emergency_service_requests" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "reference" VARCHAR(40) NOT NULL,
  "idempotency_key" VARCHAR(120),
  "user_id" UUID NOT NULL,
  "service_type_id" UUID NOT NULL,
  "provider_account_id" UUID,
  "status" "EmergencyRequestStatus" NOT NULL DEFAULT 'PENDING',
  "latitude" DOUBLE PRECISION NOT NULL,
  "longitude" DOUBLE PRECISION NOT NULL,
  "location_accuracy" DOUBLE PRECISION,
  "location_address" VARCHAR(300),
  "vehicle_info" JSONB NOT NULL DEFAULT '{}',
  "problem_type" VARCHAR(120) NOT NULL,
  "notes" TEXT,
  "contact_phone" VARCHAR(40),
  "contact_name" VARCHAR(120),
  "assigned_by_admin_id" UUID,
  "status_history" JSONB NOT NULL DEFAULT '[]',
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "emergency_service_requests_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "emergency_service_requests_reference_key" UNIQUE ("reference"),
  CONSTRAINT "emergency_service_requests_idempotency_key_key" UNIQUE ("idempotency_key"),
  CONSTRAINT "emergency_service_requests_service_type_id_fkey"
    FOREIGN KEY ("service_type_id") REFERENCES "emergency_service_types"("id")
    ON DELETE RESTRICT ON UPDATE CASCADE
);
CREATE INDEX IF NOT EXISTS "idx_emergency_req_user_created" ON "emergency_service_requests"("user_id", "created_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_emergency_req_status_created" ON "emergency_service_requests"("status", "created_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_emergency_req_type_status" ON "emergency_service_requests"("service_type_id", "status");

CREATE TABLE IF NOT EXISTS "featured_service_placements" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "listing_id" UUID NOT NULL,
  "section_slug" VARCHAR(80) NOT NULL DEFAULT 'services',
  "sort_order" INTEGER NOT NULL DEFAULT 0,
  "is_active" BOOLEAN NOT NULL DEFAULT true,
  "starts_at" TIMESTAMPTZ,
  "ends_at" TIMESTAMPTZ,
  "badge_text_ar" VARCHAR(80),
  "badge_text_en" VARCHAR(80),
  "created_by_admin_id" UUID,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "featured_service_placements_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "featured_service_placements_listing_id_key" UNIQUE ("listing_id")
);
CREATE INDEX IF NOT EXISTS "idx_featured_services_section_order" ON "featured_service_placements"("section_slug", "is_active", "sort_order");

CREATE TABLE IF NOT EXISTS "section_detail_configs" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "section_slug" VARCHAR(80) NOT NULL,
  "fields_config" JSONB NOT NULL DEFAULT '[]',
  "actions_config" JSONB NOT NULL DEFAULT '[]',
  "location_config" JSONB NOT NULL DEFAULT '{}',
  "display_config" JSONB NOT NULL DEFAULT '{}',
  "is_active" BOOLEAN NOT NULL DEFAULT true,
  "updated_by_admin_id" UUID,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "section_detail_configs_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "section_detail_configs_section_slug_key" UNIQUE ("section_slug")
);
