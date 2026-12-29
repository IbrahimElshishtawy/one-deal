-- Additive Migration: Engineering Appointments & Inspections with Double-Booking Guard (Phase 6)

CREATE TYPE "EngineeringAppointmentType" AS ENUM (
  'SITE_INSPECTION', 'CONSULTATION', 'HANDOVER_INSPECTION', 'SUPERVISION_VISIT'
);

CREATE TYPE "EngineeringAppointmentStatus" AS ENUM (
  'PENDING_CONFIRMATION', 'CONFIRMED', 'RESCHEDULE_REQUESTED', 'RESCHEDULED',
  'COMPLETED', 'CANCELLED', 'NO_SHOW'
);

CREATE TABLE "engineering_appointments" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "buyer_user_id" UUID NOT NULL,
  "provider_account_id" UUID NOT NULL,
  "project_id" UUID,
  "transaction_id" UUID,
  "listing_id" UUID,
  "saved_location_id" UUID,
  "section_slug" VARCHAR(40) NOT NULL DEFAULT 'services',
  "appointment_type" "EngineeringAppointmentType" NOT NULL DEFAULT 'SITE_INSPECTION',
  "address" VARCHAR(500) NOT NULL,
  "latitude" DOUBLE PRECISION,
  "longitude" DOUBLE PRECISION,
  "scheduled_at" TIMESTAMPTZ NOT NULL,
  "duration_minutes" INTEGER NOT NULL DEFAULT 60,
  "status" "EngineeringAppointmentStatus" NOT NULL DEFAULT 'PENDING_CONFIRMATION',
  "notes" TEXT,
  "cancellation_reason" TEXT,
  "report_file_id" UUID,
  "version" INTEGER NOT NULL DEFAULT 1,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "engineering_appointments_pkey" PRIMARY KEY ("id")
);

CREATE INDEX "idx_eng_appointments_buyer"
  ON "engineering_appointments" ("buyer_user_id", "status", "scheduled_at" DESC);

CREATE INDEX "idx_eng_appointments_provider_slot"
  ON "engineering_appointments" ("provider_account_id", "scheduled_at");

CREATE INDEX "idx_eng_appointments_project"
  ON "engineering_appointments" ("project_id");

-- DB-level Double-Booking Guard for active provider appointment slots
CREATE UNIQUE INDEX "uq_eng_appointments_provider_slot_active"
  ON "engineering_appointments" ("provider_account_id", "scheduled_at")
  WHERE "status" IN ('PENDING_CONFIRMATION', 'CONFIRMED', 'RESCHEDULED');
