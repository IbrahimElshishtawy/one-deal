# Phase 1 — Safe Database Migration Plan

**Date:** 2026-12-21  
**Status:** AWAITING EXPLICIT USER APPROVAL (NOT EXECUTED)

---

## 1. Pre-Migration Orphan & Data Integrity Audit (Mandatory SQL Checks)

Before adding any Foreign Key constraints, run read-only validation queries against staging/production:

```sql
-- 1. Orphaned Booking.workflowSessionId
SELECT COUNT(*) FROM bookings b
LEFT JOIN real_estate_workflow_sessions w ON w.id = b.workflow_session_id
WHERE b.workflow_session_id IS NOT NULL AND w.id IS NULL;

-- 2. Orphaned RealEstateWorkflowSession references
SELECT
  COUNT(*) FILTER (WHERE booking_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM bookings b WHERE b.id = w.booking_id)) AS orphan_bookings,
  COUNT(*) FILTER (WHERE purchase_request_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM purchase_requests p WHERE p.id = w.purchase_request_id)) AS orphan_pr,
  COUNT(*) FILTER (WHERE seller_deal_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM seller_deals d WHERE d.id = w.seller_deal_id)) AS orphan_deals
FROM real_estate_workflow_sessions w;
```

**Handling Legacy Inconsistent Rows:**
- Any orphaned nullable reference is logged to an audit export table and set to `NULL` prior to `ADD CONSTRAINT ... FOREIGN KEY ... NOT VALID` -> `VALIDATE CONSTRAINT` (avoids long `ACCESS EXCLUSIVE` table locks).

---

## 2. Expand-and-Contract Migration Steps (Zero Downtime)

### Migration 1 (Expand — Additive Only, Safe)
1. Create `commerce_transactions` table with UUID PK, domain nullable FKs (`order_id`, `purchase_request_id`, `booking_id`, `viewing_booking_id`, `workflow_session_id`, `rfq_request_id`, `seller_deal_id`, `conversation_id`), `current_status`, `previous_status`, `version`, `idempotency_key`, `completed_at`, `cancelled_at`, `cancellation_reason`.
2. Add composite indexes concurrently (`CREATE INDEX CONCURRENTLY`) on:
   - `commerce_transactions (seller_account_id, current_status, updated_at DESC)`
   - `commerce_transactions (buyer_user_id, current_status, updated_at DESC)`
   - `commerce_transactions (listing_id, current_status)`
   - `commerce_transactions (transaction_type, current_status, created_at DESC)`
3. Add nullable columns to existing tables (no table rewrite in PostgreSQL 16):
   - `version Int @default(1)` on `Booking`, `PurchaseRequest`, `PropertyViewing`, `SellerDeal`, `RfqRequest`, `Quotation`
   - `idempotencyKey String?` on `Booking`, `PropertyViewingBooking`, `SellerDeal`
   - `cancelledAt DateTime?`, `cancellationReason String?` on `SellerDeal`
   - `transactionId String?`, `requestId String?`, `oldStatus String?`, `newStatus String?` on `AuditLog`

### Migration 2 (Backfill — Batched Background Job)
- Batched script (1,000 rows/batch, `ON CONFLICT DO NOTHING`) creates `commerce_transactions` rows for existing `Order`, `PurchaseRequest`, `Booking`, `RealEstateWorkflowSession`, and `SellerDeal` records.

### Migration 3 (Constraints — Non-Blocking)
- Add `NOT VALID` foreign keys on `Booking.workflowSessionId` and `RealEstateWorkflowSession.*`, then run `VALIDATE CONSTRAINT` (requires only `SHARE UPDATE EXCLUSIVE` lock).

---

## 3. Approval Gate Checklist
- [ ] Approve Migration 1 (Additive schema & `commerce_transactions` table)
- [ ] Approve Backfill script execution on staging first
- [ ] Approve Migration 3 (`NOT VALID` + `VALIDATE` FK constraints)
