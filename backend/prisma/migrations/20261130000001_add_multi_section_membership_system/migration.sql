-- Multi-Section Business Membership, Application, Verification & Permission System

CREATE TABLE IF NOT EXISTS "sections" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "slug" VARCHAR(60) NOT NULL,
  "name_ar" VARCHAR(120) NOT NULL,
  "name_en" VARCHAR(120) NOT NULL,
  "description_ar" TEXT,
  "description_en" TEXT,
  "join_cta_ar" VARCHAR(180) NOT NULL DEFAULT 'قدّم طلب للانضمام كبائع',
  "join_cta_en" VARCHAR(180) NOT NULL DEFAULT 'Apply to join as a seller',
  "is_active" BOOLEAN NOT NULL DEFAULT true,
  "onboarding_enabled" BOOLEAN NOT NULL DEFAULT true,
  "resubmission_cooldown_hrs" INTEGER NOT NULL DEFAULT 24,
  "max_resubmissions" INTEGER NOT NULL DEFAULT 5,
  "sort_order" INTEGER NOT NULL DEFAULT 0,
  "configuration" JSONB NOT NULL DEFAULT '{}'::jsonb,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT "sections_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "sections_slug_key" UNIQUE ("slug")
);

CREATE INDEX IF NOT EXISTS "sections_is_active_sort_order_idx"
  ON "sections" ("is_active", "sort_order");

CREATE TABLE IF NOT EXISTS "business_activity_types" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "section_id" UUID NOT NULL,
  "slug" VARCHAR(80) NOT NULL,
  "name_ar" VARCHAR(120) NOT NULL,
  "name_en" VARCHAR(120) NOT NULL,
  "description_ar" TEXT,
  "description_en" TEXT,
  "is_active" BOOLEAN NOT NULL DEFAULT true,
  "sort_order" INTEGER NOT NULL DEFAULT 0,
  "configuration" JSONB NOT NULL DEFAULT '{}'::jsonb,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT "business_activity_types_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "uq_section_activity_slug" UNIQUE ("section_id", "slug"),
  CONSTRAINT "business_activity_types_section_id_fkey"
    FOREIGN KEY ("section_id") REFERENCES "sections"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "business_activity_types_section_id_is_active_sort_order_idx"
  ON "business_activity_types" ("section_id", "is_active", "sort_order");

CREATE TABLE IF NOT EXISTS "section_permissions" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "code" VARCHAR(80) NOT NULL,
  "name_en" VARCHAR(120) NOT NULL,
  "name_ar" VARCHAR(120) NOT NULL,
  "description" TEXT,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT "section_permissions_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "section_permissions_code_key" UNIQUE ("code")
);

CREATE TABLE IF NOT EXISTS "activity_permissions" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "activity_type_id" UUID NOT NULL,
  "permission_id" UUID NOT NULL,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT "activity_permissions_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "uq_activity_permission" UNIQUE ("activity_type_id", "permission_id"),
  CONSTRAINT "activity_permissions_activity_type_id_fkey"
    FOREIGN KEY ("activity_type_id") REFERENCES "business_activity_types"("id") ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT "activity_permissions_permission_id_fkey"
    FOREIGN KEY ("permission_id") REFERENCES "section_permissions"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "activity_permissions_activity_type_id_idx"
  ON "activity_permissions" ("activity_type_id");

CREATE TABLE IF NOT EXISTS "section_memberships" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "user_id" UUID NOT NULL,
  "section_id" UUID NOT NULL,
  "activity_type_id" UUID NOT NULL,
  "account_id" UUID,
  "status" VARCHAR(30) NOT NULL DEFAULT 'PENDING',
  "verification_level" VARCHAR(30) NOT NULL DEFAULT 'BASIC',
  "approved_at" TIMESTAMPTZ,
  "rejected_at" TIMESTAMPTZ,
  "suspended_at" TIMESTAMPTZ,
  "suspension_reason" TEXT,
  "expires_at" TIMESTAMPTZ,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT "section_memberships_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "uq_user_section_activity_membership" UNIQUE ("user_id", "section_id", "activity_type_id"),
  CONSTRAINT "section_memberships_user_id_fkey"
    FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT "section_memberships_section_id_fkey"
    FOREIGN KEY ("section_id") REFERENCES "sections"("id") ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT "section_memberships_activity_type_id_fkey"
    FOREIGN KEY ("activity_type_id") REFERENCES "business_activity_types"("id") ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT "section_memberships_account_id_fkey"
    FOREIGN KEY ("account_id") REFERENCES "accounts"("id") ON DELETE SET NULL ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "section_memberships_user_id_section_id_status_idx"
  ON "section_memberships" ("user_id", "section_id", "status");

CREATE INDEX IF NOT EXISTS "section_memberships_section_id_status_idx"
  ON "section_memberships" ("section_id", "status");

CREATE TABLE IF NOT EXISTS "membership_applications" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "user_id" UUID NOT NULL,
  "section_id" UUID NOT NULL,
  "activity_type_id" UUID NOT NULL,
  "membership_id" UUID,
  "status" VARCHAR(30) NOT NULL DEFAULT 'DRAFT',
  "application_data" JSONB NOT NULL DEFAULT '{}'::jsonb,
  "requested_info_fields" JSONB NOT NULL DEFAULT '[]'::jsonb,
  "requested_info_message" TEXT,
  "submitted_at" TIMESTAMPTZ,
  "reviewed_at" TIMESTAMPTZ,
  "reviewed_by_staff_id" UUID,
  "rejection_reason" TEXT,
  "admin_notes" TEXT,
  "resubmission_count" INTEGER NOT NULL DEFAULT 0,
  "idempotency_key" VARCHAR(120),
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT "membership_applications_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "membership_applications_idempotency_key_key" UNIQUE ("idempotency_key"),
  CONSTRAINT "membership_applications_user_id_fkey"
    FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT "membership_applications_section_id_fkey"
    FOREIGN KEY ("section_id") REFERENCES "sections"("id") ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT "membership_applications_activity_type_id_fkey"
    FOREIGN KEY ("activity_type_id") REFERENCES "business_activity_types"("id") ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT "membership_applications_membership_id_fkey"
    FOREIGN KEY ("membership_id") REFERENCES "section_memberships"("id") ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT "membership_applications_reviewed_by_staff_id_fkey"
    FOREIGN KEY ("reviewed_by_staff_id") REFERENCES "staff_users"("id") ON DELETE SET NULL ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "membership_applications_user_id_section_id_status_idx"
  ON "membership_applications" ("user_id", "section_id", "status");

CREATE INDEX IF NOT EXISTS "membership_applications_section_id_status_submitted_at_idx"
  ON "membership_applications" ("section_id", "status", "submitted_at");

CREATE INDEX IF NOT EXISTS "membership_applications_activity_type_id_status_idx"
  ON "membership_applications" ("activity_type_id", "status");

CREATE TABLE IF NOT EXISTS "membership_documents" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "application_id" UUID NOT NULL,
  "document_type" VARCHAR(60) NOT NULL,
  "storage_key" VARCHAR(500) NOT NULL,
  "file_url" VARCHAR(500) NOT NULL,
  "original_file_name" VARCHAR(255) NOT NULL,
  "mime_type" VARCHAR(100) NOT NULL,
  "file_size_bytes" INTEGER NOT NULL,
  "status" VARCHAR(25) NOT NULL DEFAULT 'UPLOADED',
  "review_notes" TEXT,
  "uploaded_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT "membership_documents_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "membership_documents_application_id_fkey"
    FOREIGN KEY ("application_id") REFERENCES "membership_applications"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "membership_documents_application_id_document_type_idx"
  ON "membership_documents" ("application_id", "document_type");

CREATE TABLE IF NOT EXISTS "membership_audit_logs" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "membership_id" UUID,
  "application_id" UUID,
  "section_slug" VARCHAR(60) NOT NULL,
  "actor_type" VARCHAR(20) NOT NULL,
  "actor_user_id" UUID,
  "actor_staff_id" UUID,
  "action" VARCHAR(60) NOT NULL,
  "previous_status" VARCHAR(30),
  "new_status" VARCHAR(30),
  "reason" TEXT,
  "metadata" JSONB NOT NULL DEFAULT '{}'::jsonb,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT "membership_audit_logs_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "membership_audit_logs_membership_id_fkey"
    FOREIGN KEY ("membership_id") REFERENCES "section_memberships"("id") ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT "membership_audit_logs_application_id_fkey"
    FOREIGN KEY ("application_id") REFERENCES "membership_applications"("id") ON DELETE SET NULL ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "membership_audit_logs_application_id_created_at_idx"
  ON "membership_audit_logs" ("application_id", "created_at" DESC);

CREATE INDEX IF NOT EXISTS "membership_audit_logs_membership_id_created_at_idx"
  ON "membership_audit_logs" ("membership_id", "created_at" DESC);

CREATE INDEX IF NOT EXISTS "membership_audit_logs_section_slug_created_at_idx"
  ON "membership_audit_logs" ("section_slug", "created_at" DESC);
