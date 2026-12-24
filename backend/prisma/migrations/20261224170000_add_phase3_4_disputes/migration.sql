-- CreateEnum
CREATE TYPE "TransactionDisputeStatus" AS ENUM ('OPEN', 'UNDER_REVIEW', 'WAITING_FOR_BUYER', 'WAITING_FOR_SELLER', 'ESCALATED', 'RESOLVED', 'REJECTED', 'CLOSED');

-- CreateTable
CREATE TABLE "transaction_disputes" (
    "id" UUID NOT NULL,
    "reference" VARCHAR(40) NOT NULL,
    "transaction_id" UUID NOT NULL,
    "opened_by_role" VARCHAR(20) NOT NULL,
    "opened_by_user_id" UUID NOT NULL,
    "category" VARCHAR(50) NOT NULL,
    "reason" TEXT NOT NULL,
    "status" "TransactionDisputeStatus" NOT NULL DEFAULT 'OPEN',
    "assigned_staff_id" UUID,
    "resolution_decision" VARCHAR(40),
    "resolution_notes" TEXT,
    "refund_recommended" BOOLEAN NOT NULL DEFAULT false,
    "resolved_by_staff_id" UUID,
    "resolved_at" TIMESTAMPTZ,
    "version" INTEGER NOT NULL DEFAULT 1,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "transaction_disputes_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "dispute_evidences" (
    "id" UUID NOT NULL,
    "dispute_id" UUID NOT NULL,
    "uploaded_by_role" VARCHAR(20) NOT NULL,
    "uploaded_by_user_id" UUID NOT NULL,
    "media_key" VARCHAR(300) NOT NULL,
    "mime_type" VARCHAR(80),
    "description" TEXT,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "dispute_evidences_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "dispute_messages" (
    "id" UUID NOT NULL,
    "dispute_id" UUID NOT NULL,
    "sender_role" VARCHAR(20) NOT NULL,
    "sender_user_id" UUID NOT NULL,
    "body" TEXT NOT NULL,
    "is_internal" BOOLEAN NOT NULL DEFAULT false,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "dispute_messages_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "transaction_disputes_reference_key" ON "transaction_disputes"("reference");

-- CreateIndex
CREATE INDEX "idx_tx_dispute_tx_status" ON "transaction_disputes"("transaction_id", "status");

-- CreateIndex
CREATE INDEX "idx_tx_dispute_status_created" ON "transaction_disputes"("status", "created_at" DESC);

-- CreateIndex
CREATE INDEX "idx_dispute_evidence_dispute" ON "dispute_evidences"("dispute_id", "created_at");

-- CreateIndex
CREATE INDEX "idx_dispute_msg_dispute" ON "dispute_messages"("dispute_id", "created_at");

-- AddForeignKey
ALTER TABLE "transaction_disputes" ADD CONSTRAINT "transaction_disputes_transaction_id_fkey" FOREIGN KEY ("transaction_id") REFERENCES "commerce_transactions"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "dispute_evidences" ADD CONSTRAINT "dispute_evidences_dispute_id_fkey" FOREIGN KEY ("dispute_id") REFERENCES "transaction_disputes"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "dispute_messages" ADD CONSTRAINT "dispute_messages_dispute_id_fkey" FOREIGN KEY ("dispute_id") REFERENCES "transaction_disputes"("id") ON DELETE CASCADE ON UPDATE CASCADE;

