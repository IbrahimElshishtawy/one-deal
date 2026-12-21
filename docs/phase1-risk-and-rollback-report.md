# Phase 1 — Risk & Rollback Report

**Date:** 2026-12-21

---

## 1. Risk Register

| ID | Risk | Severity | Mitigation |
| --- | --- | --- | --- |
| R1 | Orphaned UUIDs in `Booking.workflowSessionId` or `RealEstateWorkflowSession.*` fail FK creation | High | Run read-only orphan SQL check first; null out verified orphans into audit archive; use `NOT VALID` + `VALIDATE CONSTRAINT`. |
| R2 | Table lock during index creation on large tables | High | Always use `CREATE INDEX CONCURRENTLY` outside a transaction block. |
| R3 | Dual-write drift between domain tables (`Order`, `Booking`) and `CommerceTransaction` | Medium | Update `CommerceTransaction` inside the **same Prisma `$transaction`** as the domain mutation, backed by a scheduled BullMQ reconciliation job. |
| R4 | Expired JWT / suspended seller mid-transaction | Medium | Backend guards re-check account active status on every mutation; Flutter `ErrorPresenter` prompts re-auth without losing form state. |
| R5 | Seller deletes/archives listing with active offers or bookings | High | Add pre-archive check against `CommerceTransaction` non-terminal statuses in Phase 2. |

---

## 2. Rollback Plan

### P0 Code Rollback
- All P0 changes are isolated, non-schema code changes. Rollback via `git revert <commit>` with zero database impact.

### Phase 1 Database Migration Rollback (When Approved & Executed)
1. **Before Backfill / Cutover**:
   - `DROP TABLE IF EXISTS commerce_transactions;`
   - Drop added nullable columns (`version`, `idempotency_key`, `cancelled_at`, `cancellation_reason`, `transaction_id`, `request_id`, `old_status`, `new_status`) if unused.
2. **After Backfill**:
   - Because Migration 1 is strictly additive, application code can be rolled back to the previous release **without** dropping `commerce_transactions` (existing columns and APIs remain untouched).
   - Foreign keys added in Migration 3 can be dropped instantly via `ALTER TABLE ... DROP CONSTRAINT IF EXISTS ...`.
