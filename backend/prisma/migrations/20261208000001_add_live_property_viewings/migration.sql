-- CreateTable: property_viewings
CREATE TABLE "property_viewings" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "property_id" UUID NOT NULL,
    "seller_id" UUID NOT NULL,
    "seller_account_id" UUID NOT NULL,
    "title" VARCHAR(200) NOT NULL,
    "description" TEXT,
    "viewing_type" VARCHAR(30) NOT NULL,
    "scheduled_date" DATE NOT NULL,
    "start_time" VARCHAR(10) NOT NULL,
    "end_time" VARCHAR(10) NOT NULL,
    "starts_at" TIMESTAMPTZ NOT NULL,
    "ends_at" TIMESTAMPTZ NOT NULL,
    "location" VARCHAR(300) NOT NULL,
    "meeting_url" VARCHAR(500),
    "meeting_instructions" TEXT,
    "capacity" INTEGER NOT NULL,
    "available_slots" INTEGER NOT NULL,
    "status" VARCHAR(25) NOT NULL DEFAULT 'SCHEDULED',
    "cancellation_reason" TEXT,
    "cancelled_at" TIMESTAMPTZ,
    "suspended_by_staff_id" UUID,
    "suspension_reason" TEXT,
    "reminder_sent_at" TIMESTAMPTZ,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "property_viewings_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "chk_property_viewings_capacity_positive" CHECK ("capacity" > 0),
    CONSTRAINT "chk_property_viewings_slots_bounds" CHECK ("available_slots" >= 0 AND "available_slots" <= "capacity"),
    CONSTRAINT "chk_property_viewings_time_order" CHECK ("ends_at" > "starts_at")
);

-- CreateTable: property_viewing_bookings
CREATE TABLE "property_viewing_bookings" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "viewing_id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "status" VARCHAR(25) NOT NULL DEFAULT 'CONFIRMED',
    "notes" TEXT,
    "cancellation_reason" TEXT,
    "cancelled_at" TIMESTAMPTZ,
    "booked_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "property_viewing_bookings_pkey" PRIMARY KEY ("id")
);

-- CreateTable: property_viewing_reports
CREATE TABLE "property_viewing_reports" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "viewing_id" UUID NOT NULL,
    "reporter_user_id" UUID NOT NULL,
    "reason" VARCHAR(40) NOT NULL,
    "details" TEXT,
    "status" VARCHAR(20) NOT NULL DEFAULT 'OPEN',
    "resolution_notes" TEXT,
    "resolved_by_staff_id" UUID,
    "resolved_at" TIMESTAMPTZ,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "property_viewing_reports_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "idx_property_viewings_property_status_starts" ON "property_viewings"("property_id", "status", "starts_at");
CREATE INDEX "idx_property_viewings_account_status_starts" ON "property_viewings"("seller_account_id", "status", "starts_at");
CREATE INDEX "idx_property_viewings_seller_starts" ON "property_viewings"("seller_id", "starts_at");
CREATE INDEX "idx_property_viewings_status_starts" ON "property_viewings"("status", "starts_at");
CREATE INDEX "idx_property_viewings_date_status" ON "property_viewings"("scheduled_date", "status");
CREATE INDEX "idx_property_viewings_type_status" ON "property_viewings"("viewing_type", "status");

CREATE UNIQUE INDEX "property_viewing_bookings_viewing_id_user_id_key" ON "property_viewing_bookings"("viewing_id", "user_id");
CREATE INDEX "idx_property_viewing_bookings_user_status" ON "property_viewing_bookings"("user_id", "status", "booked_at" DESC);
CREATE INDEX "idx_property_viewing_bookings_viewing_status" ON "property_viewing_bookings"("viewing_id", "status");

CREATE INDEX "idx_property_viewing_reports_viewing_status" ON "property_viewing_reports"("viewing_id", "status");
CREATE INDEX "idx_property_viewing_reports_status_created" ON "property_viewing_reports"("status", "created_at" DESC);

-- AddForeignKey
ALTER TABLE "property_viewings" ADD CONSTRAINT "property_viewings_property_id_fkey" FOREIGN KEY ("property_id") REFERENCES "listings"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "property_viewings" ADD CONSTRAINT "property_viewings_seller_id_fkey" FOREIGN KEY ("seller_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE "property_viewings" ADD CONSTRAINT "property_viewings_seller_account_id_fkey" FOREIGN KEY ("seller_account_id") REFERENCES "accounts"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE "property_viewing_bookings" ADD CONSTRAINT "property_viewing_bookings_viewing_id_fkey" FOREIGN KEY ("viewing_id") REFERENCES "property_viewings"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "property_viewing_bookings" ADD CONSTRAINT "property_viewing_bookings_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "property_viewing_reports" ADD CONSTRAINT "property_viewing_reports_viewing_id_fkey" FOREIGN KEY ("viewing_id") REFERENCES "property_viewings"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "property_viewing_reports" ADD CONSTRAINT "property_viewing_reports_reporter_user_id_fkey" FOREIGN KEY ("reporter_user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;
