-- Phase 18: Database Integrity — Cross-Table Foreign Keys (F-04), CHECK Invariants, and Append-Only Audit Triggers
-- Strictly additive. Preserves all existing data and migrations.

-- 1. Cross-Table Foreign Keys (ON DELETE RESTRICT to prevent orphaned financial/commerce records)
ALTER TABLE "checkout_attempts"
  ADD CONSTRAINT "checkout_attempts_buyer_user_id_fkey"
    FOREIGN KEY ("buyer_user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE,
  ADD CONSTRAINT "checkout_attempts_seller_account_id_fkey"
    FOREIGN KEY ("seller_account_id") REFERENCES "accounts"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE "orders"
  ADD CONSTRAINT "orders_buyer_user_id_fkey"
    FOREIGN KEY ("buyer_user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE,
  ADD CONSTRAINT "orders_seller_account_id_fkey"
    FOREIGN KEY ("seller_account_id") REFERENCES "accounts"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE "order_items"
  ADD CONSTRAINT "order_items_listing_id_fkey"
    FOREIGN KEY ("listing_id") REFERENCES "listings"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE "order_payments"
  ADD CONSTRAINT "order_payments_buyer_user_id_fkey"
    FOREIGN KEY ("buyer_user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE,
  ADD CONSTRAINT "order_payments_seller_account_id_fkey"
    FOREIGN KEY ("seller_account_id") REFERENCES "accounts"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE "admin_order_actions"
  ADD CONSTRAINT "admin_order_actions_staff_user_id_fkey"
    FOREIGN KEY ("staff_user_id") REFERENCES "staff_users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- 2. Database-Level CHECK Constraints (Inventory & Financial Invariants)
-- Note: chk_listings_available_quantity_non_negative already exists from 20261201000002_add_purchase_requests_and_listing_quantity.

ALTER TABLE "orders"
  ADD CONSTRAINT "chk_orders_amounts_non_negative"
    CHECK (
      "subtotal_amount" >= 0
      AND "shipping_amount" >= 0
      AND "discount_amount" >= 0
      AND "total_amount" >= 0
      AND "version" >= 1
    );

ALTER TABLE "order_items"
  ADD CONSTRAINT "chk_order_items_positive_qty_and_amounts"
    CHECK (
      "quantity" > 0
      AND "unit_price_snapshot" >= 0
      AND "line_total_amount" >= 0
    );

ALTER TABLE "order_payments"
  ADD CONSTRAINT "chk_order_payments_positive_amount"
    CHECK ("amount" > 0 AND "version" >= 1);

ALTER TABLE "order_refunds"
  ADD CONSTRAINT "chk_order_refunds_positive_amount"
    CHECK ("amount" > 0);

ALTER TABLE "shipments"
  ADD CONSTRAINT "chk_shipments_quoted_amount_non_negative"
    CHECK ("quoted_amount" >= 0);

-- 3. Append-Only Immutability Trigger for Financial Review & Admin Order Action Logs
CREATE OR REPLACE FUNCTION prevent_immutable_commerce_audit_mutation()
RETURNS TRIGGER AS $$
BEGIN
  RAISE EXCEPTION 'Table % is append-only; UPDATE and DELETE are forbidden.', TG_TABLE_NAME
    USING ERRCODE = 'P0001';
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER "trg_order_payment_reviews_append_only"
  BEFORE UPDATE OR DELETE ON "order_payment_reviews"
  FOR EACH ROW EXECUTE FUNCTION prevent_immutable_commerce_audit_mutation();

CREATE TRIGGER "trg_admin_order_actions_append_only"
  BEFORE UPDATE OR DELETE ON "admin_order_actions"
  FOR EACH ROW EXECUTE FUNCTION prevent_immutable_commerce_audit_mutation();
