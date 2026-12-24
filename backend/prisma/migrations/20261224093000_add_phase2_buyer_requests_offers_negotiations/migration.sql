-- CreateEnum
CREATE TYPE "BuyerRequestStatus" AS ENUM ('DRAFT', 'PUBLISHED', 'RECEIVING_OFFERS', 'NEGOTIATING', 'AWARDED', 'CLOSED', 'CANCELLED', 'EXPIRED');

-- CreateEnum
CREATE TYPE "BuyerRequestAcceptanceMode" AS ENUM ('EXCLUSIVE', 'MULTI_SUPPLIER');

-- CreateEnum
CREATE TYPE "OfferStatus" AS ENUM ('DRAFT', 'SUBMITTED', 'COUNTERED', 'ACCEPTED', 'REJECTED', 'WITHDRAWN', 'EXPIRED');

-- AlterTable
ALTER TABLE "conversations" ADD COLUMN     "active_transaction_id" UUID;

-- AlterTable
ALTER TABLE "commerce_transactions" ADD COLUMN     "accepted_offer_id" UUID,
ADD COLUMN     "buyer_request_id" UUID,
ADD COLUMN     "offer_status" "OfferStatus";

-- CreateTable
CREATE TABLE "buyer_requests" (
    "id" UUID NOT NULL,
    "reference" VARCHAR(40) NOT NULL,
    "buyer_user_id" UUID NOT NULL,
    "section_slug" VARCHAR(60) NOT NULL,
    "section_id" UUID,
    "category_id" UUID,
    "listing_id" UUID,
    "title" VARCHAR(200) NOT NULL,
    "description" TEXT NOT NULL,
    "budget_min" DECIMAL(14,2),
    "budget_max" DECIMAL(14,2),
    "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
    "location_text" TEXT,
    "required_by_date" TIMESTAMPTZ,
    "visibility" VARCHAR(20) NOT NULL DEFAULT 'PUBLIC',
    "acceptance_mode" "BuyerRequestAcceptanceMode" NOT NULL DEFAULT 'EXCLUSIVE',
    "status" "BuyerRequestStatus" NOT NULL DEFAULT 'PUBLISHED',
    "accepted_offer_id" UUID,
    "idempotency_key" VARCHAR(120),
    "cancellation_reason" TEXT,
    "expires_at" TIMESTAMPTZ,
    "published_at" TIMESTAMPTZ,
    "domain_attributes" JSONB,
    "version" INTEGER NOT NULL DEFAULT 1,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "buyer_requests_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "buyer_request_items" (
    "id" UUID NOT NULL,
    "buyer_request_id" UUID NOT NULL,
    "name" VARCHAR(200) NOT NULL,
    "specification" TEXT,
    "quantity" DECIMAL(12,3) NOT NULL DEFAULT 1,
    "unit" VARCHAR(40) NOT NULL DEFAULT 'unit',
    "attributes" JSONB,
    "sort_order" INTEGER NOT NULL DEFAULT 0,

    CONSTRAINT "buyer_request_items_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "offers" (
    "id" UUID NOT NULL,
    "reference" VARCHAR(40) NOT NULL,
    "buyer_request_id" UUID,
    "transaction_id" UUID,
    "parent_offer_id" UUID,
    "offer_version" INTEGER NOT NULL DEFAULT 1,
    "seller_account_id" UUID NOT NULL,
    "buyer_user_id" UUID NOT NULL,
    "proposer_role" VARCHAR(20) NOT NULL,
    "proposer_user_id" UUID NOT NULL,
    "subtotal_amount" DECIMAL(14,2) NOT NULL,
    "delivery_fee" DECIMAL(12,2) NOT NULL DEFAULT 0,
    "total_amount" DECIMAL(14,2) NOT NULL,
    "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
    "estimated_days" INTEGER,
    "terms" TEXT,
    "notes" TEXT,
    "status" "OfferStatus" NOT NULL DEFAULT 'SUBMITTED',
    "rejection_reason" TEXT,
    "valid_until" TIMESTAMPTZ,
    "idempotency_key" VARCHAR(120),
    "version" INTEGER NOT NULL DEFAULT 1,
    "responded_at" TIMESTAMPTZ,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "offers_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "offer_items" (
    "id" UUID NOT NULL,
    "offer_id" UUID NOT NULL,
    "name" VARCHAR(200) NOT NULL,
    "quantity" DECIMAL(12,3) NOT NULL DEFAULT 1,
    "unit" VARCHAR(40) NOT NULL DEFAULT 'unit',
    "unit_price" DECIMAL(14,2) NOT NULL,
    "line_total" DECIMAL(14,2) NOT NULL,
    "notes" TEXT,

    CONSTRAINT "offer_items_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "negotiation_threads" (
    "id" UUID NOT NULL,
    "transaction_id" UUID,
    "buyer_request_id" UUID,
    "conversation_id" UUID,
    "buyer_user_id" UUID NOT NULL,
    "seller_account_id" UUID NOT NULL,
    "status" VARCHAR(20) NOT NULL DEFAULT 'OPEN',
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "negotiation_threads_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "negotiation_messages" (
    "id" UUID NOT NULL,
    "thread_id" UUID NOT NULL,
    "sender_role" VARCHAR(20) NOT NULL,
    "sender_user_id" UUID,
    "client_message_id" VARCHAR(100),
    "message_type" VARCHAR(30) NOT NULL DEFAULT 'TEXT',
    "offer_id" UUID,
    "body" TEXT NOT NULL,
    "payload" JSONB,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "negotiation_messages_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "transaction_participants" (
    "id" UUID NOT NULL,
    "transaction_id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "account_id" UUID,
    "role" VARCHAR(30) NOT NULL,
    "joined_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "transaction_participants_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "transaction_events" (
    "id" UUID NOT NULL,
    "transaction_id" UUID NOT NULL,
    "event_type" VARCHAR(80) NOT NULL,
    "actor_type" VARCHAR(30) NOT NULL,
    "actor_id" UUID,
    "from_step_key" VARCHAR(80),
    "to_step_key" VARCHAR(80),
    "from_status" VARCHAR(40),
    "to_status" VARCHAR(40),
    "summary" TEXT,
    "payload" JSONB,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "transaction_events_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "buyer_requests_reference_key" ON "buyer_requests"("reference");

-- CreateIndex
CREATE UNIQUE INDEX "buyer_requests_accepted_offer_id_key" ON "buyer_requests"("accepted_offer_id");

-- CreateIndex
CREATE INDEX "idx_buyer_req_section_status" ON "buyer_requests"("section_slug", "status", "created_at" DESC);

-- CreateIndex
CREATE INDEX "idx_buyer_req_buyer_status" ON "buyer_requests"("buyer_user_id", "status", "created_at" DESC);

-- CreateIndex
CREATE INDEX "idx_buyer_req_status_expires" ON "buyer_requests"("status", "expires_at");

-- CreateIndex
CREATE UNIQUE INDEX "buyer_requests_buyer_user_id_idempotency_key_key" ON "buyer_requests"("buyer_user_id", "idempotency_key");

-- CreateIndex
CREATE INDEX "idx_buyer_req_item_req" ON "buyer_request_items"("buyer_request_id");

-- CreateIndex
CREATE UNIQUE INDEX "offers_reference_key" ON "offers"("reference");

-- CreateIndex
CREATE INDEX "idx_offer_req_seller_status" ON "offers"("buyer_request_id", "seller_account_id", "status");

-- CreateIndex
CREATE INDEX "idx_offer_tx_status" ON "offers"("transaction_id", "status", "created_at" DESC);

-- CreateIndex
CREATE INDEX "idx_offer_seller_status" ON "offers"("seller_account_id", "status", "created_at" DESC);

-- CreateIndex
CREATE UNIQUE INDEX "offers_proposer_user_id_idempotency_key_key" ON "offers"("proposer_user_id", "idempotency_key");

-- CreateIndex
CREATE INDEX "idx_offer_item_offer" ON "offer_items"("offer_id");

-- CreateIndex
CREATE INDEX "idx_neg_thread_buyer_updated" ON "negotiation_threads"("buyer_user_id", "updated_at" DESC);

-- CreateIndex
CREATE INDEX "idx_neg_thread_seller_updated" ON "negotiation_threads"("seller_account_id", "updated_at" DESC);

-- CreateIndex
CREATE INDEX "idx_neg_thread_tx" ON "negotiation_threads"("transaction_id");

-- CreateIndex
CREATE UNIQUE INDEX "negotiation_threads_buyer_request_id_seller_account_id_key" ON "negotiation_threads"("buyer_request_id", "seller_account_id");

-- CreateIndex
CREATE INDEX "idx_neg_msg_thread_created" ON "negotiation_messages"("thread_id", "created_at");

-- CreateIndex
CREATE UNIQUE INDEX "negotiation_messages_thread_id_sender_user_id_client_messag_key" ON "negotiation_messages"("thread_id", "sender_user_id", "client_message_id");

-- CreateIndex
CREATE INDEX "idx_tx_participant_user_role" ON "transaction_participants"("user_id", "role");

-- CreateIndex
CREATE INDEX "idx_tx_participant_account_role" ON "transaction_participants"("account_id", "role");

-- CreateIndex
CREATE UNIQUE INDEX "transaction_participants_transaction_id_role_user_id_key" ON "transaction_participants"("transaction_id", "role", "user_id");

-- CreateIndex
CREATE INDEX "idx_tx_event_tx_created" ON "transaction_events"("transaction_id", "created_at" DESC);

-- CreateIndex
CREATE UNIQUE INDEX "conversations_active_transaction_id_key" ON "conversations"("active_transaction_id");

-- CreateIndex
CREATE UNIQUE INDEX "commerce_transactions_accepted_offer_id_key" ON "commerce_transactions"("accepted_offer_id");

-- CreateIndex
CREATE INDEX "idx_commerce_tx_buyer_request" ON "commerce_transactions"("buyer_request_id");

-- CreateIndex
CREATE INDEX "idx_commerce_tx_conversation" ON "commerce_transactions"("conversation_id");

-- AddForeignKey
ALTER TABLE "conversations" ADD CONSTRAINT "conversations_active_transaction_id_fkey" FOREIGN KEY ("active_transaction_id") REFERENCES "commerce_transactions"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "commerce_transactions" ADD CONSTRAINT "commerce_transactions_buyer_request_id_fkey" FOREIGN KEY ("buyer_request_id") REFERENCES "buyer_requests"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "buyer_requests" ADD CONSTRAINT "buyer_requests_buyer_user_id_fkey" FOREIGN KEY ("buyer_user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "buyer_requests" ADD CONSTRAINT "buyer_requests_section_id_fkey" FOREIGN KEY ("section_id") REFERENCES "sections"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "buyer_requests" ADD CONSTRAINT "buyer_requests_category_id_fkey" FOREIGN KEY ("category_id") REFERENCES "categories"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "buyer_requests" ADD CONSTRAINT "buyer_requests_listing_id_fkey" FOREIGN KEY ("listing_id") REFERENCES "listings"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "buyer_request_items" ADD CONSTRAINT "buyer_request_items_buyer_request_id_fkey" FOREIGN KEY ("buyer_request_id") REFERENCES "buyer_requests"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "offers" ADD CONSTRAINT "offers_buyer_request_id_fkey" FOREIGN KEY ("buyer_request_id") REFERENCES "buyer_requests"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "offers" ADD CONSTRAINT "offers_transaction_id_fkey" FOREIGN KEY ("transaction_id") REFERENCES "commerce_transactions"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "offers" ADD CONSTRAINT "offers_parent_offer_id_fkey" FOREIGN KEY ("parent_offer_id") REFERENCES "offers"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "offers" ADD CONSTRAINT "offers_seller_account_id_fkey" FOREIGN KEY ("seller_account_id") REFERENCES "accounts"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "offers" ADD CONSTRAINT "offers_buyer_user_id_fkey" FOREIGN KEY ("buyer_user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "offers" ADD CONSTRAINT "offers_proposer_user_id_fkey" FOREIGN KEY ("proposer_user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "offer_items" ADD CONSTRAINT "offer_items_offer_id_fkey" FOREIGN KEY ("offer_id") REFERENCES "offers"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "negotiation_threads" ADD CONSTRAINT "negotiation_threads_transaction_id_fkey" FOREIGN KEY ("transaction_id") REFERENCES "commerce_transactions"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "negotiation_threads" ADD CONSTRAINT "negotiation_threads_buyer_request_id_fkey" FOREIGN KEY ("buyer_request_id") REFERENCES "buyer_requests"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "negotiation_threads" ADD CONSTRAINT "negotiation_threads_conversation_id_fkey" FOREIGN KEY ("conversation_id") REFERENCES "conversations"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "negotiation_threads" ADD CONSTRAINT "negotiation_threads_buyer_user_id_fkey" FOREIGN KEY ("buyer_user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "negotiation_threads" ADD CONSTRAINT "negotiation_threads_seller_account_id_fkey" FOREIGN KEY ("seller_account_id") REFERENCES "accounts"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "negotiation_messages" ADD CONSTRAINT "negotiation_messages_thread_id_fkey" FOREIGN KEY ("thread_id") REFERENCES "negotiation_threads"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "negotiation_messages" ADD CONSTRAINT "negotiation_messages_sender_user_id_fkey" FOREIGN KEY ("sender_user_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "negotiation_messages" ADD CONSTRAINT "negotiation_messages_offer_id_fkey" FOREIGN KEY ("offer_id") REFERENCES "offers"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "transaction_participants" ADD CONSTRAINT "transaction_participants_transaction_id_fkey" FOREIGN KEY ("transaction_id") REFERENCES "commerce_transactions"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "transaction_participants" ADD CONSTRAINT "transaction_participants_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "transaction_participants" ADD CONSTRAINT "transaction_participants_account_id_fkey" FOREIGN KEY ("account_id") REFERENCES "accounts"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "transaction_events" ADD CONSTRAINT "transaction_events_transaction_id_fkey" FOREIGN KEY ("transaction_id") REFERENCES "commerce_transactions"("id") ON DELETE CASCADE ON UPDATE CASCADE;

