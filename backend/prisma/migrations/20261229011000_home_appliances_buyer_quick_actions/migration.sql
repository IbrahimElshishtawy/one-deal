-- Home Appliances & Decor: Buyer Quick Actions (Additive Migration)
-- Safe, non-destructive, additive-only schema changes.

-- 1. Extend support_tickets with order/warranty/section/responsible_party metadata
ALTER TABLE "support_tickets"
  ADD COLUMN IF NOT EXISTS "related_order_id" UUID,
  ADD COLUMN IF NOT EXISTS "related_warranty_id" UUID,
  ADD COLUMN IF NOT EXISTS "section_slug" VARCHAR(80),
  ADD COLUMN IF NOT EXISTS "issue_type" VARCHAR(50),
  ADD COLUMN IF NOT EXISTS "responsible_party" VARCHAR(40) NOT NULL DEFAULT 'DEAL_ONE_SUPPORT';

CREATE INDEX IF NOT EXISTS "idx_support_tickets_user_section" ON "support_tickets"("user_id", "section_slug", "created_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_support_tickets_order" ON "support_tickets"("related_order_id");

-- 2. Module 03: Saved Designs & Items
CREATE TABLE IF NOT EXISTS "saved_designs" (
  "id" UUID NOT NULL,
  "user_id" UUID NOT NULL,
  "source_look_design_id" UUID,
  "section_slug" VARCHAR(80) NOT NULL DEFAULT 'home-appliances',
  "room_slug" VARCHAR(80),
  "title" VARCHAR(200) NOT NULL,
  "description" TEXT,
  "image_url" VARCHAR(600),
  "is_public" BOOLEAN NOT NULL DEFAULT false,
  "share_token" VARCHAR(64),
  "notes" TEXT,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "deleted_at" TIMESTAMPTZ,
  CONSTRAINT "saved_designs_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX IF NOT EXISTS "saved_designs_share_token_key" ON "saved_designs"("share_token");
CREATE INDEX IF NOT EXISTS "idx_saved_designs_user_section" ON "saved_designs"("user_id", "section_slug", "created_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_saved_designs_source_look" ON "saved_designs"("source_look_design_id");

CREATE TABLE IF NOT EXISTS "saved_design_items" (
  "id" UUID NOT NULL,
  "saved_design_id" UUID NOT NULL,
  "listing_id" UUID,
  "store_account_id" UUID,
  "category_id" UUID,
  "snapshot_title" VARCHAR(200) NOT NULL,
  "snapshot_price" DECIMAL(14, 2),
  "snapshot_image_url" VARCHAR(600),
  "snapshot_store" VARCHAR(160),
  "quantity" INTEGER NOT NULL DEFAULT 1,
  "sort_order" INTEGER NOT NULL DEFAULT 0,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "saved_design_items_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "saved_design_items_saved_design_id_fkey" FOREIGN KEY ("saved_design_id") REFERENCES "saved_designs"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "idx_saved_design_items_design" ON "saved_design_items"("saved_design_id", "sort_order");
CREATE INDEX IF NOT EXISTS "idx_saved_design_items_listing" ON "saved_design_items"("listing_id");

-- 3. Module 05: Order Invoices & Buyer Warranties
DO $$ BEGIN
  CREATE TYPE "BuyerWarrantyStatus" AS ENUM ('ACTIVE', 'EXPIRING_SOON', 'EXPIRED', 'CLAIMED', 'VOID');
EXCEPTION
  WHEN duplicate_object THEN NULL;
END $$;

CREATE TABLE IF NOT EXISTS "order_invoices" (
  "id" UUID NOT NULL,
  "order_id" UUID NOT NULL,
  "buyer_user_id" UUID NOT NULL,
  "seller_account_id" UUID NOT NULL,
  "invoice_number" VARCHAR(64) NOT NULL,
  "section_slug" VARCHAR(80) NOT NULL DEFAULT 'home-appliances',
  "subtotal" DECIMAL(14, 2) NOT NULL,
  "discount_amount" DECIMAL(14, 2) NOT NULL DEFAULT 0,
  "tax_amount" DECIMAL(14, 2) NOT NULL DEFAULT 0,
  "shipping_amount" DECIMAL(14, 2) NOT NULL DEFAULT 0,
  "total_amount" DECIMAL(14, 2) NOT NULL,
  "currency" VARCHAR(3) NOT NULL DEFAULT 'EGP',
  "pdf_storage_key" VARCHAR(500),
  "snapshot_json" JSONB NOT NULL DEFAULT '{}'::jsonb,
  "issued_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "order_invoices_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX IF NOT EXISTS "order_invoices_order_id_key" ON "order_invoices"("order_id");
CREATE UNIQUE INDEX IF NOT EXISTS "order_invoices_invoice_number_key" ON "order_invoices"("invoice_number");
CREATE INDEX IF NOT EXISTS "idx_order_invoices_buyer" ON "order_invoices"("buyer_user_id", "issued_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_order_invoices_seller" ON "order_invoices"("seller_account_id", "issued_at" DESC);

CREATE TABLE IF NOT EXISTS "buyer_warranties" (
  "id" UUID NOT NULL,
  "order_id" UUID NOT NULL,
  "order_item_id" UUID NOT NULL,
  "listing_id" UUID NOT NULL,
  "buyer_user_id" UUID NOT NULL,
  "seller_account_id" UUID NOT NULL,
  "section_slug" VARCHAR(80) NOT NULL DEFAULT 'home-appliances',
  "warranty_type" VARCHAR(80) NOT NULL,
  "provider_name" VARCHAR(160) NOT NULL,
  "starts_at" TIMESTAMPTZ NOT NULL,
  "expires_at" TIMESTAMPTZ NOT NULL,
  "terms_text" TEXT,
  "document_storage_key" VARCHAR(500),
  "status" "BuyerWarrantyStatus" NOT NULL DEFAULT 'ACTIVE',
  "claim_ticket_id" UUID,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "buyer_warranties_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX IF NOT EXISTS "buyer_warranties_order_item_id_key" ON "buyer_warranties"("order_item_id");
CREATE INDEX IF NOT EXISTS "idx_buyer_warranties_buyer_status" ON "buyer_warranties"("buyer_user_id", "status", "expires_at");
CREATE INDEX IF NOT EXISTS "idx_buyer_warranties_order" ON "buyer_warranties"("order_id");
CREATE INDEX IF NOT EXISTS "idx_buyer_warranties_listing" ON "buyer_warranties"("listing_id");

-- 4. Module 06: Order Return Requests & Status History
DO $$ BEGIN
  CREATE TYPE "OrderReturnStatus" AS ENUM (
    'REQUESTED',
    'UNDER_REVIEW',
    'APPROVED',
    'REJECTED',
    'PICKUP_SCHEDULED',
    'ITEM_RECEIVED',
    'INSPECTION',
    'REFUND_PENDING',
    'REFUND_PROCESSING',
    'REFUNDED',
    'CLOSED',
    'CANCELLED'
  );
EXCEPTION
  WHEN duplicate_object THEN NULL;
END $$;

CREATE TABLE IF NOT EXISTS "order_return_requests" (
  "id" UUID NOT NULL,
  "reference_number" VARCHAR(40) NOT NULL,
  "order_id" UUID NOT NULL,
  "order_item_id" UUID NOT NULL,
  "buyer_user_id" UUID NOT NULL,
  "seller_account_id" UUID NOT NULL,
  "transaction_id" UUID,
  "refund_id" UUID,
  "section_slug" VARCHAR(80) NOT NULL DEFAULT 'home-appliances',
  "quantity" INTEGER NOT NULL,
  "reason_code" VARCHAR(60) NOT NULL,
  "description" TEXT NOT NULL,
  "evidence_urls" JSONB NOT NULL DEFAULT '[]'::jsonb,
  "policy_snapshot_json" JSONB NOT NULL DEFAULT '{}'::jsonb,
  "status" "OrderReturnStatus" NOT NULL DEFAULT 'REQUESTED',
  "pickup_method" VARCHAR(60),
  "seller_response" TEXT,
  "admin_decision" TEXT,
  "idempotency_key" VARCHAR(128) NOT NULL,
  "version" INTEGER NOT NULL DEFAULT 1,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "order_return_requests_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX IF NOT EXISTS "order_return_requests_reference_number_key" ON "order_return_requests"("reference_number");
CREATE UNIQUE INDEX IF NOT EXISTS "uq_order_return_idempotency" ON "order_return_requests"("order_id", "idempotency_key");
CREATE INDEX IF NOT EXISTS "idx_order_returns_buyer" ON "order_return_requests"("buyer_user_id", "status", "created_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_order_returns_seller" ON "order_return_requests"("seller_account_id", "status", "created_at" DESC);
CREATE INDEX IF NOT EXISTS "idx_order_returns_order_item" ON "order_return_requests"("order_item_id", "status");

CREATE TABLE IF NOT EXISTS "order_return_status_history" (
  "id" UUID NOT NULL,
  "return_request_id" UUID NOT NULL,
  "from_status" "OrderReturnStatus",
  "to_status" "OrderReturnStatus" NOT NULL,
  "actor_type" VARCHAR(20) NOT NULL,
  "actor_id" UUID NOT NULL,
  "note" TEXT,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "order_return_status_history_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "order_return_status_history_return_request_id_fkey" FOREIGN KEY ("return_request_id") REFERENCES "order_return_requests"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "idx_order_return_history_req" ON "order_return_status_history"("return_request_id", "created_at" DESC);

-- 5. Module 07: User Recently Viewed
CREATE TABLE IF NOT EXISTS "user_recently_viewed" (
  "id" UUID NOT NULL,
  "user_id" UUID NOT NULL,
  "listing_id" UUID NOT NULL,
  "section_slug" VARCHAR(80) NOT NULL DEFAULT 'home-appliances',
  "viewed_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "view_count" INTEGER NOT NULL DEFAULT 1,
  CONSTRAINT "user_recently_viewed_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX IF NOT EXISTS "uq_user_recently_viewed" ON "user_recently_viewed"("user_id", "listing_id");
CREATE INDEX IF NOT EXISTS "idx_user_recently_viewed_section" ON "user_recently_viewed"("user_id", "section_slug", "viewed_at" DESC);
