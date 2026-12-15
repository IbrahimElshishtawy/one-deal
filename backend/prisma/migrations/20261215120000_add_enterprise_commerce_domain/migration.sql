-- Phase 4: Enterprise Commerce Domain (Strictly Additive — Zero Changes to Existing Tables)

CREATE TYPE "OrderStatus" AS ENUM (
  'PENDING_SELLER', 'CONFIRMED', 'PROCESSING', 'READY_FOR_SHIPMENT',
  'SHIPPED', 'DELIVERED', 'COMPLETED', 'DISPUTED', 'REJECTED', 'CANCELLED'
);

CREATE TYPE "OrderPaymentMethod" AS ENUM (
  'CASH_ON_DELIVERY', 'BANK_TRANSFER', 'WALLET_TRANSFER', 'ONLINE_GATEWAY'
);

CREATE TYPE "OrderPaymentStatus" AS ENUM (
  'PENDING', 'AWAITING_VERIFICATION', 'PROCESSING', 'PAID', 'FAILED',
  'EXPIRED', 'REFUND_PENDING', 'REFUNDED', 'PARTIALLY_REFUNDED'
);

CREATE TYPE "ShippingOwner" AS ENUM ('SELLER', 'PLATFORM');
CREATE TYPE "ShippingPricingStrategy" AS ENUM ('FIXED', 'ZONE', 'WEIGHT', 'PROVIDER');
CREATE TYPE "ShipmentStatus" AS ENUM (
  'PENDING', 'LABEL_CREATED', 'PICKED_UP', 'IN_TRANSIT',
  'OUT_FOR_DELIVERY', 'DELIVERED', 'FAILED', 'RETURNED'
);
CREATE TYPE "CancellationRequestStatus" AS ENUM ('REQUESTED', 'APPROVED', 'EXECUTED', 'REJECTED');

CREATE TABLE "checkout_attempts" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "buyer_user_id" UUID NOT NULL,
  "seller_account_id" UUID NOT NULL,
  "idempotency_key" VARCHAR(128) NOT NULL,
  "request_hash" VARCHAR(64) NOT NULL,
  "payment_method" "OrderPaymentMethod" NOT NULL,
  "shipping_owner" "ShippingOwner" NOT NULL DEFAULT 'SELLER',
  "shipping_strategy" "ShippingPricingStrategy" NOT NULL DEFAULT 'FIXED',
  "subtotal_amount" DECIMAL(14,2) NOT NULL,
  "shipping_amount" DECIMAL(14,2) NOT NULL DEFAULT 0,
  "discount_amount" DECIMAL(14,2) NOT NULL DEFAULT 0,
  "total_amount" DECIMAL(14,2) NOT NULL,
  "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
  "status" VARCHAR(30) NOT NULL DEFAULT 'INITIATED',
  "failure_reason" TEXT,
  "expires_at" TIMESTAMPTZ NOT NULL,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "checkout_attempts_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "uq_checkout_attempt_buyer_idempotency" ON "checkout_attempts"("buyer_user_id", "idempotency_key");
CREATE INDEX "idx_checkout_attempts_buyer_created" ON "checkout_attempts"("buyer_user_id", "created_at");
CREATE INDEX "idx_checkout_attempts_seller_created" ON "checkout_attempts"("seller_account_id", "created_at");

CREATE TABLE "orders" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "order_number" VARCHAR(40) NOT NULL,
  "buyer_user_id" UUID NOT NULL,
  "seller_account_id" UUID NOT NULL,
  "checkout_attempt_id" UUID NOT NULL,
  "status" "OrderStatus" NOT NULL DEFAULT 'PENDING_SELLER',
  "payment_status" "OrderPaymentStatus" NOT NULL DEFAULT 'PENDING',
  "payment_method" "OrderPaymentMethod" NOT NULL,
  "shipping_owner" "ShippingOwner" NOT NULL DEFAULT 'SELLER',
  "subtotal_amount" DECIMAL(14,2) NOT NULL,
  "shipping_amount" DECIMAL(14,2) NOT NULL DEFAULT 0,
  "discount_amount" DECIMAL(14,2) NOT NULL DEFAULT 0,
  "total_amount" DECIMAL(14,2) NOT NULL,
  "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
  "is_held" BOOLEAN NOT NULL DEFAULT false,
  "hold_reason" TEXT,
  "notes" TEXT,
  "version" INTEGER NOT NULL DEFAULT 1,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "orders_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "orders_checkout_attempt_id_fkey" FOREIGN KEY ("checkout_attempt_id") REFERENCES "checkout_attempts"("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE UNIQUE INDEX "orders_order_number_key" ON "orders"("order_number");
CREATE UNIQUE INDEX "orders_checkout_attempt_id_key" ON "orders"("checkout_attempt_id");
CREATE INDEX "idx_orders_buyer_created" ON "orders"("buyer_user_id", "created_at");
CREATE INDEX "idx_orders_seller_status_created" ON "orders"("seller_account_id", "status", "created_at");
CREATE INDEX "idx_orders_status_created" ON "orders"("status", "created_at");

CREATE TABLE "order_items" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "order_id" UUID NOT NULL,
  "listing_id" UUID NOT NULL,
  "title_snapshot" VARCHAR(250) NOT NULL,
  "variant_key" VARCHAR(100) NOT NULL DEFAULT 'default',
  "variant_attributes" JSONB NOT NULL DEFAULT '{}',
  "unit_price_snapshot" DECIMAL(14,2) NOT NULL,
  "quantity" INTEGER NOT NULL,
  "line_total_amount" DECIMAL(14,2) NOT NULL,
  "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "order_items_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "order_items_order_id_fkey" FOREIGN KEY ("order_id") REFERENCES "orders"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX "idx_order_items_order" ON "order_items"("order_id");
CREATE INDEX "idx_order_items_listing" ON "order_items"("listing_id");

CREATE TABLE "order_addresses" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "order_id" UUID NOT NULL,
  "recipient_name" VARCHAR(150) NOT NULL,
  "recipient_phone" VARCHAR(30) NOT NULL,
  "governorate" VARCHAR(100) NOT NULL,
  "city" VARCHAR(100) NOT NULL,
  "area" VARCHAR(100),
  "street_address" VARCHAR(300) NOT NULL,
  "building" VARCHAR(50),
  "floor" VARCHAR(30),
  "apartment" VARCHAR(30),
  "postal_code" VARCHAR(20),
  "notes" TEXT,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "order_addresses_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "order_addresses_order_id_fkey" FOREIGN KEY ("order_id") REFERENCES "orders"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE UNIQUE INDEX "order_addresses_order_id_key" ON "order_addresses"("order_id");

CREATE TABLE "order_payments" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "order_id" UUID NOT NULL,
  "buyer_user_id" UUID NOT NULL,
  "seller_account_id" UUID NOT NULL,
  "payment_session_id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "method" "OrderPaymentMethod" NOT NULL,
  "status" "OrderPaymentStatus" NOT NULL DEFAULT 'PENDING',
  "amount" DECIMAL(14,2) NOT NULL,
  "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
  "provider_name" VARCHAR(60),
  "provider_reference" VARCHAR(150),
  "provider_event_id" VARCHAR(150),
  "transfer_proof_storage_key" VARCHAR(500),
  "transfer_reference" VARCHAR(120),
  "reviewed_by_actor_type" VARCHAR(20),
  "reviewed_by_actor_id" UUID,
  "reviewed_at" TIMESTAMPTZ,
  "review_note" TEXT,
  "expires_at" TIMESTAMPTZ,
  "version" INTEGER NOT NULL DEFAULT 1,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "order_payments_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "order_payments_order_id_fkey" FOREIGN KEY ("order_id") REFERENCES "orders"("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE UNIQUE INDEX "order_payments_payment_session_id_key" ON "order_payments"("payment_session_id");
CREATE UNIQUE INDEX "order_payments_provider_event_id_key" ON "order_payments"("provider_event_id");
CREATE INDEX "idx_order_payments_order_status" ON "order_payments"("order_id", "status");
CREATE INDEX "idx_order_payments_seller_status" ON "order_payments"("seller_account_id", "status");
CREATE INDEX "idx_order_payments_buyer_created" ON "order_payments"("buyer_user_id", "created_at");

CREATE TABLE "shipments" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "order_id" UUID NOT NULL,
  "shipping_owner" "ShippingOwner" NOT NULL,
  "pricing_strategy" "ShippingPricingStrategy" NOT NULL,
  "carrier_name" VARCHAR(100),
  "tracking_number" VARCHAR(120),
  "status" "ShipmentStatus" NOT NULL DEFAULT 'PENDING',
  "quoted_amount" DECIMAL(14,2) NOT NULL DEFAULT 0,
  "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
  "quote_snapshot" JSONB NOT NULL DEFAULT '{}',
  "estimated_delivery_at" TIMESTAMPTZ,
  "shipped_at" TIMESTAMPTZ,
  "delivered_at" TIMESTAMPTZ,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "shipments_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "shipments_order_id_fkey" FOREIGN KEY ("order_id") REFERENCES "orders"("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE INDEX "idx_shipments_order" ON "shipments"("order_id");
CREATE INDEX "idx_shipments_tracking" ON "shipments"("tracking_number");

CREATE TABLE "shipment_events" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "shipment_id" UUID NOT NULL,
  "status" "ShipmentStatus" NOT NULL,
  "description" TEXT NOT NULL,
  "location" VARCHAR(150),
  "actor_type" VARCHAR(20) NOT NULL,
  "actor_id" UUID,
  "occurred_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "shipment_events_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "shipment_events_shipment_id_fkey" FOREIGN KEY ("shipment_id") REFERENCES "shipments"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX "idx_shipment_events_shipment_occurred" ON "shipment_events"("shipment_id", "occurred_at");

CREATE TABLE "order_status_history" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "order_id" UUID NOT NULL,
  "from_status" "OrderStatus",
  "to_status" "OrderStatus" NOT NULL,
  "actor_type" VARCHAR(20) NOT NULL,
  "actor_id" UUID,
  "reason" TEXT,
  "metadata" JSONB NOT NULL DEFAULT '{}',
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "order_status_history_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "order_status_history_order_id_fkey" FOREIGN KEY ("order_id") REFERENCES "orders"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX "idx_order_status_history_order_created" ON "order_status_history"("order_id", "created_at");

CREATE TABLE "admin_order_actions" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "order_id" UUID NOT NULL,
  "staff_user_id" UUID NOT NULL,
  "action_type" VARCHAR(50) NOT NULL,
  "reason" TEXT NOT NULL,
  "previous_state" JSONB NOT NULL DEFAULT '{}',
  "new_state" JSONB NOT NULL DEFAULT '{}',
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "admin_order_actions_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "admin_order_actions_order_id_fkey" FOREIGN KEY ("order_id") REFERENCES "orders"("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE INDEX "idx_admin_order_actions_order_created" ON "admin_order_actions"("order_id", "created_at");
CREATE INDEX "idx_admin_order_actions_staff_created" ON "admin_order_actions"("staff_user_id", "created_at");

CREATE TABLE "order_cancellation_requests" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "order_id" UUID NOT NULL,
  "requested_by_actor_type" VARCHAR(20) NOT NULL,
  "requested_by_actor_id" UUID NOT NULL,
  "status" "CancellationRequestStatus" NOT NULL DEFAULT 'REQUESTED',
  "reason" TEXT NOT NULL,
  "decision_by_actor_type" VARCHAR(20),
  "decision_by_actor_id" UUID,
  "decision_note" TEXT,
  "decided_at" TIMESTAMPTZ,
  "executed_at" TIMESTAMPTZ,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "order_cancellation_requests_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "order_cancellation_requests_order_id_fkey" FOREIGN KEY ("order_id") REFERENCES "orders"("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE INDEX "idx_order_cancellations_order_status" ON "order_cancellation_requests"("order_id", "status");
