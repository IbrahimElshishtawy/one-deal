-- CreateEnum
CREATE TYPE "AgreementStatus" AS ENUM ('DRAFT', 'PENDING_ACCEPTANCE', 'REVISED', 'CONFIRMED', 'VOIDED');

-- CreateTable
CREATE TABLE "transaction_agreements" (
    "id" UUID NOT NULL,
    "transaction_id" UUID NOT NULL,
    "status" "AgreementStatus" NOT NULL DEFAULT 'PENDING_ACCEPTANCE',
    "current_version_number" INTEGER NOT NULL DEFAULT 1,
    "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
    "total_amount" DECIMAL(14,2) NOT NULL,
    "finalized_snapshot" JSONB,
    "confirmed_at" TIMESTAMPTZ,
    "version" INTEGER NOT NULL DEFAULT 1,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "transaction_agreements_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "agreement_versions" (
    "id" UUID NOT NULL,
    "agreement_id" UUID NOT NULL,
    "version_number" INTEGER NOT NULL,
    "created_by_role" VARCHAR(20) NOT NULL,
    "created_by_user_id" UUID,
    "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
    "total_amount" DECIMAL(14,2) NOT NULL,
    "items_snapshot" JSONB NOT NULL,
    "payment_terms" TEXT,
    "delivery_terms" TEXT,
    "cancellation_terms" TEXT,
    "additional_terms" TEXT,
    "revision_reason" TEXT,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "agreement_versions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "agreement_acceptances" (
    "id" UUID NOT NULL,
    "agreement_id" UUID NOT NULL,
    "version_number" INTEGER NOT NULL,
    "actor_role" VARCHAR(20) NOT NULL,
    "actor_user_id" UUID NOT NULL,
    "ip_address" VARCHAR(64),
    "accepted_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "agreement_acceptances_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "transaction_agreements_transaction_id_key" ON "transaction_agreements"("transaction_id");

-- CreateIndex
CREATE INDEX "idx_tx_agreement_status_updated" ON "transaction_agreements"("status", "updated_at" DESC);

-- CreateIndex
CREATE INDEX "idx_agreement_version_created" ON "agreement_versions"("agreement_id", "created_at" DESC);

-- CreateIndex
CREATE UNIQUE INDEX "agreement_versions_agreement_id_version_number_key" ON "agreement_versions"("agreement_id", "version_number");

-- CreateIndex
CREATE INDEX "idx_agreement_acceptance_ver" ON "agreement_acceptances"("agreement_id", "version_number");

-- CreateIndex
CREATE UNIQUE INDEX "agreement_acceptances_agreement_id_version_number_actor_rol_key" ON "agreement_acceptances"("agreement_id", "version_number", "actor_role");

-- AddForeignKey
ALTER TABLE "transaction_agreements" ADD CONSTRAINT "transaction_agreements_transaction_id_fkey" FOREIGN KEY ("transaction_id") REFERENCES "commerce_transactions"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "agreement_versions" ADD CONSTRAINT "agreement_versions_agreement_id_fkey" FOREIGN KEY ("agreement_id") REFERENCES "transaction_agreements"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "agreement_acceptances" ADD CONSTRAINT "agreement_acceptances_agreement_id_fkey" FOREIGN KEY ("agreement_id") REFERENCES "transaction_agreements"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "agreement_acceptances" ADD CONSTRAINT "agreement_acceptances_actor_user_id_fkey" FOREIGN KEY ("actor_user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

