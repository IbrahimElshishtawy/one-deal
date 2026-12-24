-- CreateEnum
CREATE TYPE "PaymentIntentStatus" AS ENUM ('CREATED', 'REQUIRES_ACTION', 'PROCESSING', 'SUCCEEDED', 'FAILED', 'CANCELLED', 'EXPIRED');

-- CreateEnum
CREATE TYPE "TransactionRefundStatus" AS ENUM ('REQUESTED', 'PROCESSING', 'SUCCEEDED', 'FAILED', 'CANCELLED');

-- CreateTable
CREATE TABLE "transaction_payment_intents" (
    "id" UUID NOT NULL,
    "transaction_id" UUID NOT NULL,
    "provider" VARCHAR(40) NOT NULL DEFAULT 'mock',
    "provider_intent_id" VARCHAR(140),
    "payment_mode" VARCHAR(20) NOT NULL DEFAULT 'IN_APP',
    "amount" DECIMAL(14,2) NOT NULL,
    "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
    "status" "PaymentIntentStatus" NOT NULL DEFAULT 'CREATED',
    "idempotency_key" VARCHAR(120) NOT NULL,
    "expires_at" TIMESTAMPTZ,
    "succeeded_at" TIMESTAMPTZ,
    "failed_at" TIMESTAMPTZ,
    "failure_reason" TEXT,
    "version" INTEGER NOT NULL DEFAULT 1,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "transaction_payment_intents_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "transaction_payment_attempts" (
    "id" UUID NOT NULL,
    "payment_intent_id" UUID NOT NULL,
    "provider" VARCHAR(40) NOT NULL,
    "provider_reference" VARCHAR(140),
    "status" VARCHAR(30) NOT NULL,
    "error_code" VARCHAR(60),
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "transaction_payment_attempts_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "payment_webhook_events" (
    "id" UUID NOT NULL,
    "provider" VARCHAR(40) NOT NULL,
    "provider_event_id" VARCHAR(140) NOT NULL,
    "event_type" VARCHAR(80) NOT NULL,
    "payment_intent_id" UUID,
    "payload" JSONB NOT NULL,
    "processed_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "payment_webhook_events_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "transaction_refunds" (
    "id" UUID NOT NULL,
    "payment_intent_id" UUID NOT NULL,
    "amount" DECIMAL(14,2) NOT NULL,
    "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
    "reason" TEXT NOT NULL,
    "status" "TransactionRefundStatus" NOT NULL DEFAULT 'REQUESTED',
    "idempotency_key" VARCHAR(120) NOT NULL,
    "requested_by_id" UUID NOT NULL,
    "provider_refund_id" VARCHAR(140),
    "processed_at" TIMESTAMPTZ,
    "version" INTEGER NOT NULL DEFAULT 1,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "transaction_refunds_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "transaction_payment_intents_provider_intent_id_key" ON "transaction_payment_intents"("provider_intent_id");

-- CreateIndex
CREATE INDEX "idx_tx_pay_intent_tx_status" ON "transaction_payment_intents"("transaction_id", "status", "created_at" DESC);

-- CreateIndex
CREATE UNIQUE INDEX "transaction_payment_intents_transaction_id_idempotency_key_key" ON "transaction_payment_intents"("transaction_id", "idempotency_key");

-- CreateIndex
CREATE INDEX "idx_tx_pay_attempt_intent" ON "transaction_payment_attempts"("payment_intent_id", "created_at" DESC);

-- CreateIndex
CREATE INDEX "idx_payment_webhook_intent" ON "payment_webhook_events"("payment_intent_id");

-- CreateIndex
CREATE UNIQUE INDEX "payment_webhook_events_provider_provider_event_id_key" ON "payment_webhook_events"("provider", "provider_event_id");

-- CreateIndex
CREATE INDEX "idx_tx_refund_intent_status" ON "transaction_refunds"("payment_intent_id", "status");

-- CreateIndex
CREATE UNIQUE INDEX "transaction_refunds_payment_intent_id_idempotency_key_key" ON "transaction_refunds"("payment_intent_id", "idempotency_key");

-- AddForeignKey
ALTER TABLE "transaction_payment_intents" ADD CONSTRAINT "transaction_payment_intents_transaction_id_fkey" FOREIGN KEY ("transaction_id") REFERENCES "commerce_transactions"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "transaction_payment_attempts" ADD CONSTRAINT "transaction_payment_attempts_payment_intent_id_fkey" FOREIGN KEY ("payment_intent_id") REFERENCES "transaction_payment_intents"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "transaction_refunds" ADD CONSTRAINT "transaction_refunds_payment_intent_id_fkey" FOREIGN KEY ("payment_intent_id") REFERENCES "transaction_payment_intents"("id") ON DELETE CASCADE ON UPDATE CASCADE;

