-- CreateEnum
CREATE TYPE "TransactionFulfillmentStatus" AS ENUM ('PENDING', 'PREPARING', 'READY_FOR_PICKUP', 'SHIPPED', 'IN_TRANSIT', 'OUT_FOR_DELIVERY', 'DELIVERED', 'FAILED', 'CANCELLED', 'RETURNED');

-- CreateTable
CREATE TABLE "transaction_fulfillments" (
    "id" UUID NOT NULL,
    "transaction_id" UUID NOT NULL,
    "fulfillment_type" VARCHAR(30) NOT NULL DEFAULT 'SHIPPING',
    "status" "TransactionFulfillmentStatus" NOT NULL DEFAULT 'PENDING',
    "shipping_address_snapshot" JSONB,
    "estimated_delivery_date" TIMESTAMPTZ,
    "delivered_at" TIMESTAMPTZ,
    "buyer_confirmed_at" TIMESTAMPTZ,
    "buyer_confirmed_by_user_id" UUID,
    "notes" TEXT,
    "version" INTEGER NOT NULL DEFAULT 1,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "transaction_fulfillments_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "transaction_shipments" (
    "id" UUID NOT NULL,
    "fulfillment_id" UUID NOT NULL,
    "carrier_name" VARCHAR(100),
    "tracking_number" VARCHAR(120),
    "status" "TransactionFulfillmentStatus" NOT NULL DEFAULT 'PREPARING',
    "shipped_at" TIMESTAMPTZ,
    "delivered_at" TIMESTAMPTZ,
    "version" INTEGER NOT NULL DEFAULT 1,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "transaction_shipments_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "transaction_shipment_items" (
    "id" UUID NOT NULL,
    "shipment_id" UUID NOT NULL,
    "name" VARCHAR(200) NOT NULL,
    "quantity" DECIMAL(12,3) NOT NULL,
    "unit" VARCHAR(40) NOT NULL DEFAULT 'unit',

    CONSTRAINT "transaction_shipment_items_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "transaction_shipment_events" (
    "id" UUID NOT NULL,
    "shipment_id" UUID NOT NULL,
    "status" "TransactionFulfillmentStatus" NOT NULL,
    "location" VARCHAR(200),
    "description" TEXT,
    "external_event_id" VARCHAR(140),
    "occurred_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "transaction_shipment_events_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "idx_tx_fulfillment_tx_status" ON "transaction_fulfillments"("transaction_id", "status");

-- CreateIndex
CREATE INDEX "idx_tx_shipment_fulfillment_status" ON "transaction_shipments"("fulfillment_id", "status");

-- CreateIndex
CREATE INDEX "idx_tx_shipment_item_shipment" ON "transaction_shipment_items"("shipment_id");

-- CreateIndex
CREATE INDEX "idx_tx_shipment_event_time" ON "transaction_shipment_events"("shipment_id", "occurred_at" DESC);

-- CreateIndex
CREATE UNIQUE INDEX "transaction_shipment_events_shipment_id_external_event_id_key" ON "transaction_shipment_events"("shipment_id", "external_event_id");

-- AddForeignKey
ALTER TABLE "transaction_fulfillments" ADD CONSTRAINT "transaction_fulfillments_transaction_id_fkey" FOREIGN KEY ("transaction_id") REFERENCES "commerce_transactions"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "transaction_shipments" ADD CONSTRAINT "transaction_shipments_fulfillment_id_fkey" FOREIGN KEY ("fulfillment_id") REFERENCES "transaction_fulfillments"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "transaction_shipment_items" ADD CONSTRAINT "transaction_shipment_items_shipment_id_fkey" FOREIGN KEY ("shipment_id") REFERENCES "transaction_shipments"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "transaction_shipment_events" ADD CONSTRAINT "transaction_shipment_events_shipment_id_fkey" FOREIGN KEY ("shipment_id") REFERENCES "transaction_shipments"("id") ON DELETE CASCADE ON UPDATE CASCADE;

