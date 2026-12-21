# Phase 1 — Unified Commerce Architecture Design

**Date:** 2026-12-21  
**Status:** DESIGN READY FOR APPROVAL (No Prisma Migrations Applied Yet)

---

## 1. Design Principle: Domain Independence + Unified Commerce Transaction Index

We **do not** merge `Order`, `PurchaseRequest`, `Booking`, `PropertyViewingBooking`, `RealEstateWorkflowSession`, `RfqRequest`, `Quotation`, and `SellerDeal` into a single monolithic table. Each domain retains its own schema, business rules, and primary ID.

Instead, we introduce a lightweight, indexed **`CommerceTransaction`** anchor table (1 UUID per commercial journey) that links existing domain records and serves as the single source of truth for:
- Cross-domain correlation (`transactionId: UUID`)
- Seller Center unified Requests/Deals pipeline
- Admin Dashboard **Commerce Operations -> Transaction Explorer & Details**
- Unified `AuditLog` correlation (`transactionId`, `requestId`, `correlationId`)

```mermaid
erDiagram
  CommerceTransaction {
    uuid id PK
    string transactionType
    uuid buyerUserId
    uuid sellerAccountId
    uuid listingId
    uuid conversationId
    string currentStatus
    string previousStatus
    int version
    string idempotencyKey
    datetime createdAt
    datetime updatedAt
    datetime completedAt
    datetime cancelledAt
    string cancellationReason
  }
  CommerceTransaction ||--o| Order : "orderId"
  CommerceTransaction ||--o| PurchaseRequest : "purchaseRequestId"
  CommerceTransaction ||--o| Booking : "bookingId"
  CommerceTransaction ||--o| PropertyViewingBooking : "viewingBookingId"
  CommerceTransaction ||--o| RealEstateWorkflowSession : "workflowSessionId"
  CommerceTransaction ||--o| RfqRequest : "rfqRequestId"
  CommerceTransaction ||--o| SellerDeal : "sellerDealId"
  CommerceTransaction ||--o{ AuditLog : "transactionId"
```

---

## 2. Performance & Read Architecture (2M+ Listings Scale)

1. **Composite Indexes on `CommerceTransaction`**:
   - `(sellerAccountId, currentStatus, updatedAt DESC)` — Seller Center Requests & KPIs
   - `(buyerUserId, currentStatus, updatedAt DESC)` — Buyer Journey tracking
   - `(listingId, currentStatus)` — Listing-level active transaction checks (e.g. before listing archive/delete)
   - `(transactionType, currentStatus, createdAt DESC)` — Admin Transaction Explorer
   - `UNIQUE (buyerUserId, transactionType, idempotencyKey)` — Duplicate submission prevention
2. **Cursor Pagination**:
   - Admin Transaction Explorer and Seller Inbox/Requests use `(updatedAt, id)` keyset cursor pagination instead of deep `OFFSET` scans.
3. **Redis Caching & Invalidation**:
   - Cache only derived aggregates (Seller Dashboard KPIs, Admin Live Overview) with short TTL (30–60s) + explicit invalidation on Outbox event publication.
   - **Never** use Redis or in-memory maps as the source of truth for transaction state.
4. **Transactional Outbox Reuse**:
   - Reuse existing `outbox_events` + `OutboxPublisherProcessor` (atomic claim, stale lock recovery, exponential backoff).
   - Add deduplication key (`eventKey = "${transactionId}:${toStatus}:${version}"`) to prevent duplicate Outbox events.
   - Route permanently failed events (`attempts >= maxAttempts`) to a `DEAD_LETTER` status with Admin visibility and replay capability.

---

## 3. Cross-Cutting Enterprise Requirements (Part 5 Coverage)

| # | Requirement | Design Decision |
| --- | --- | --- |
| 1 | **Request ID & Correlation ID** | Propagate `X-Request-Id` / `X-Correlation-Id` from Flutter Dio interceptor & Admin `apiClient` -> NestJS Fastify middleware -> Prisma `AuditLog` -> Outbox -> BullMQ Workers. |
| 2 | **Business Audit vs Technical Logs** | Immutable `AuditLog` table for business state transitions (`actorId`, `action`, `targetEntity`, `transactionId`, `requestId`, `oldStatus`, `newStatus`); structured Pino/Fastify logs for technical diagnostics. |
| 3 | **PII Protection in Logs** | Redact passwords, OTPs, JWTs, phone numbers, and payment proofs from technical logs and `AuditLog.diffPayload`. |
| 4 | **Retention Policy** | `AuditLog` immutable for 7 years (compliance); technical logs 30 days; Outbox `PUBLISHED` events archived/pruned after 30 days. |
| 5 | **Account/Listing Deactivation Guards** | Before suspending/deleting a seller account or listing, query `CommerceTransaction` for active non-terminal statuses; block hard delete and require admin dispute/cancellation resolution. |
| 6 | **Disputed Transactions & Reconciliation** | Add `DISPUTED` / `ON_HOLD` admin governance flags + scheduled BullMQ reconciliation job detecting mismatched `CommerceTransaction.currentStatus` vs domain record status. |
| 7 | **Zero Mock Data in Production** | Replace `CommercialOperationsPage.tsx` (`intelligenceMockData`) with live `/admin/commerce/overview` in Phase 4. |

## 4. Remaining Work
- Awaiting explicit user approval for the Prisma schema migration defined in [phase1-database-migration-plan.md](file:///home/ibrahim-elshishtawy/flutter%20project/deal%20one/docs/phase1-database-migration-plan.md).
