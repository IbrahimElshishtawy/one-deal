-- AlterTable
ALTER TABLE "support_tickets" ADD COLUMN "priority" VARCHAR(20) NOT NULL DEFAULT 'medium',
ADD COLUMN "assigned_staff_id" UUID,
ADD COLUMN "resolved_at" TIMESTAMPTZ,
ADD COLUMN "closed_at" TIMESTAMPTZ;

CREATE INDEX "idx_support_tickets_priority_status" ON "support_tickets"("priority", "status");
CREATE INDEX "idx_support_tickets_assigned_staff" ON "support_tickets"("assigned_staff_id");
