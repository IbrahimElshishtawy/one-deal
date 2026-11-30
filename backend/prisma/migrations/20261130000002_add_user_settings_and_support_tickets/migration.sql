-- Add preferred_theme to users
ALTER TABLE "users"
ADD COLUMN IF NOT EXISTS "preferred_theme" VARCHAR(15) NOT NULL DEFAULT 'system';

-- Add appointment_updates and promotional_notifications to user_notification_preferences
ALTER TABLE "user_notification_preferences"
ADD COLUMN IF NOT EXISTS "appointment_updates" BOOLEAN NOT NULL DEFAULT true,
ADD COLUMN IF NOT EXISTS "promotional_notifications" BOOLEAN NOT NULL DEFAULT true;

-- Create support_tickets table
CREATE TABLE IF NOT EXISTS "support_tickets" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "user_id" UUID NOT NULL,
    "subject" VARCHAR(200) NOT NULL,
    "description" TEXT NOT NULL,
    "category" VARCHAR(30) NOT NULL DEFAULT 'general',
    "related_listing_id" UUID,
    "attachments" JSONB NOT NULL DEFAULT '[]'::jsonb,
    "status" VARCHAR(20) NOT NULL DEFAULT 'OPEN',
    "admin_notes" TEXT,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "support_tickets_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "support_tickets_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "support_tickets_related_listing_id_fkey" FOREIGN KEY ("related_listing_id") REFERENCES "listings"("id") ON DELETE SET NULL ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "idx_support_tickets_user_created" ON "support_tickets"("user_id", "created_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_support_tickets_status_category" ON "support_tickets"("status", "category");
