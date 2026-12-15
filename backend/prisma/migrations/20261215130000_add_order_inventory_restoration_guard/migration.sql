-- Phase 14 (Hardened in Phase 15 Part A): Atomic Inventory Restoration Guard (Strictly Additive)
-- Default is FALSE so only orders that explicitly decremented stock during checkout
-- (setting inventory_reserved = true inside the transaction) can ever restore inventory.

ALTER TABLE "orders"
  ADD COLUMN IF NOT EXISTS "inventory_reserved" BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS "inventory_restored_at" TIMESTAMPTZ;
