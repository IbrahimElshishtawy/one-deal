# 56 — Phase 16: Payments & Financial Integrity Report (F-05 + F-06)

**Date:** 2026-12-15  
**Status:** `ACCEPTED_WITH_RISK` (Unit & Build Verified; Live PostgreSQL integration/concurrency tests and live online payment gateway integration remain explicit blockers)

---

## 1. Previous Phase Revalidation (Part A)
- **Phase 14:** Confirmed `inventoryReserved` defaults to `false`, is explicitly set `true` inside `$transaction` in `OrdersService.createCheckout()`, and `restoreOrderInventoryOnce()` aggregates per `listingId` atomically.
- **Phase 15:** Confirmed `ShippingQuoteService.calculateQuote()` runs before `$transaction`, persists `quotedAmount` and `quoteSnapshot`, rejects invalid zones/weights/unavailable provider quotes before any DB write, and uses `Prisma.Decimal` exclusively.

## 2. F-05 Resolution — Payment Service Consolidation
- Removed ~208 lines of duplicated inline payment and outbox logic from `backend/src/modules/orders/orders.service.ts`.
- `OrdersService` now injects and delegates all payment operations (`submitTransferProof`, `reviewTransferPaymentBySeller`, `reviewPaymentByAdmin`, `refundPaymentByAdmin`, `confirmCodCollectionByAdmin`) to the single authoritative `OrderPaymentsService` (`services/order-payments.service.ts`) and `OrderOutboxService` (`services/order-outbox.service.ts`).

## 3. F-06 Resolution — Persistent Refund Ledger (`OrderRefund`)
- Added additive `OrderRefundStatus` enum (`PENDING`, `COMPLETED`, `FAILED`) and `OrderRefund` model (`order_refunds`) with unique `(order_id, idempotency_key)` and `request_hash`.
- Enforces:
  - Server-side `Prisma.Decimal` validation and currency equality check.
  - Cumulative balance check summing all prior `COMPLETED` and `PENDING` refunds against `payment.amount`.
  - Idempotent replay for identical `(orderId, idempotencyKey, requestHash)` and `ConflictException` for mismatched payload hashes.
  - Optimistic locking (`version`) on `OrderPayment` + immutable `AdminOrderAction` + transactional `OutboxEvent` (`ORDER_PAYMENT_REFUNDED`).

## 4. Append-Only Payment Review History (`OrderPaymentReview`)
- Added additive `OrderPaymentReview` model (`order_payment_reviews`).
- Every seller or admin review (`APPROVE`/`REJECT`) appends a new immutable record (`reviewerActorType`, `reviewerActorId`, `decision`, `previousStatus`, `newStatus`, `reason`, `paymentVersion`) inside the same `$transaction` as the optimistic-locked `OrderPayment` update.
- Buyer transfer proof submission always transitions to `AWAITING_VERIFICATION`, never `PAID`.

## 5. COD Collection Integrity (Part E)
- Added additive COD collection columns (`cod_collected_at`, `cod_collected_by_actor_type`, `cod_collected_by_actor_id`, `cod_collection_note`) on `order_payments`.
- Added `POST /api/v1/admin/orders/:id/payment/cod-collect` (`@Permissions('payments.review')`) distinct from shipment delivery.
- Prevents duplicate collection confirmation (`codCollectedAt !== null` → `ConflictException`) and emits `ORDER_COD_COLLECTED` via transactional outbox.

## 6. Online Payment Gateway Boundary (Part F)
- No live payment provider is configured yet; **no fake webhook verification or live credentials were added**.
- Future provider adapter contract requires: provider transaction reference, amount & currency verification, HMAC/RSA webhook signature verification, unique `provider_event_id` replay protection, idempotent event processing, persistent attempt tracking, and reconciliation.

## 7. Database Schema & Migration Changes (Additive Only)
- `backend/prisma/schema.prisma`: added `OrderRefundStatus`, `OrderRefund`, `OrderPaymentReview`, and COD columns on `OrderPayment`.
- `backend/prisma/migrations/20261215140000_add_payment_refund_ledger_and_review_history/migration.sql` (strictly additive; **not applied to any database**).

## 8. Remaining Limitations & Blockers
- **Blocked Tests:** Real PostgreSQL concurrency integration tests for parallel refunds/reviews/COD collection are `BLOCKED` until migrations are applied to an isolated test DB.
- **Admin Dashboard UI:** Refund & COD collection UI buttons in `admin-web/src/features/orders/OrdersPage.tsx` are deferred to a focused UI phase.
- **Online Gateway:** No live provider selected yet.

## 9. Safety Confirmations
- **No database migration was applied to any database.**
- **No real payment or refund was performed.**
