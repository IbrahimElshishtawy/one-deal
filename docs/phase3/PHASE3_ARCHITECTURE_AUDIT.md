# Deal One — Phase 3.0 Architecture Audit
## Agreements, Payments, Fulfillment, Disputes & Notifications

---

## 1. Repository & Git Safety Snapshot
- **Branch:** `main` (synced with `origin/main`)
- **Untracked Files (Preserved Untouched):** `backend/test/phase2-concurrency.e2e-spec.ts`
- **Audit Mode:** Read-only code inspection; zero production files, Prisma schema, or migrations modified in Phase 3.0.

---

## 2. Capability Audit Matrix (`EXISTS` / `PARTIAL` / `MISSING` / `CONFLICT`)

| Capability | Status | Existing Evidence & Gap Analysis |
| --- | --- | --- |
| **CommerceTransaction Core & Workflow Engine** | `EXISTS` | `CommerceTransaction`, `WorkflowDefinition/Version/Step/Transition`, `TransactionParticipant`, `TransactionEvent` are in production schema (Phases 1 & 2). |
| **Agreements & Versioned Contract Snapshots** | `MISSING` | No `TransactionAgreement`, `AgreementVersion`, or `AgreementAcceptance` models or services exist. Accepted offers currently transition straight to `AGREEMENT_PENDING` without an immutable agreement record. |
| **Payment Orchestration (Unified Transactions)** | `PARTIAL` | `orders/services/order-payments.service.ts` and `payment-gateway-webhook.service.ts` implement HMAC-SHA256 webhook verification (`PAYMENT_WEBHOOK_SECRET`), `providerEventId` deduplication, and `OrderRefund` for e-commerce `Order`s, and `payments/` handles promotion payments. No unified `TransactionPaymentIntent` / `PaymentAttempt` / `PaymentWebhookEvent` / `TransactionRefund` exists for `CommerceTransaction` (including external/hybrid payments). **No live payment gateway credentials are configured** — provider adapter interface + safe mock/test adapter required. |
| **Fulfillment & Shipping (Multi-Domain)** | `PARTIAL` | `Order` has `Shipment` and `ShipmentEvent` for physical e-commerce orders only. No unified `TransactionFulfillment` / `TransactionShipment` / `DeliveryConfirmation` supporting non-shipping domains (Services milestones, Real Estate/Car handover, Pickup, Building Materials partial supply). |
| **Disputes & Evidence Resolution** | `PARTIAL` | `CommerceTransaction.isDisputed` boolean flag and `AdminCommerceController` (`MARK_DISPUTED` / `RESOLVE_DISPUTE`) exist, plus `transactions.dispute.read` & `transactions.dispute.manage` RBAC keys. Missing structured `TransactionDispute`, `DisputeEvidence`, `DisputeMessage`, assignment, escalation, and resolution history. |
| **Notifications & Transactional Outbox** | `EXISTS` | `OutboxEvent` table, `OutboxPublisherProcessor`, `NotificationProcessor`, `NotificationsService`, `Notification`, `NotificationTemplate`, `UserNotificationPreference`, and BullMQ `WorkerModule` are already built and operational. Needs Phase 3 lifecycle event handlers wired into `OutboxPublisherProcessor`. |
| **Admin RBAC & AuditLog** | `EXISTS` | `AdminJwtAuthGuard`, `PermissionsGuard`, `@Permissions(...)`, `AuditLog`, and all 13 `transactions.*` permission keys (including `transactions.agreement.manage`, `transactions.payment.read/review`, `transactions.refund.manage`, `transactions.dispute.read/manage`) already exist. |
| **Schema Conflicts** | `CONFLICT` (Avoided) | Existing `OrderPayment`, `OrderRefund`, `Shipment`, `ShipmentEvent`, and `Payment` must **NOT** be altered or replaced. New Phase 3 models must use distinct table/model names (`TransactionAgreement`, `TransactionPaymentIntent`, `TransactionRefund`, `TransactionFulfillment`, `TransactionShipment`, `TransactionDispute`) linked via FK to `CommerceTransaction.id` to guarantee 100% backward compatibility. |

---

## 3. Unified Transaction Lifecycle & State Machine

Phase 3 reuses `CommerceTransaction.mainStatus` (`UnifiedTransactionStatus`) and `WorkflowsService` as the single authoritative transaction state machine (no competing state machine):

- **Main Flow:** `INITIATED` → `NEGOTIATING` / `OFFER_PENDING` → `AGREEMENT_PENDING` → `CONFIRMED` (Agreement Accepted) → `PAYMENT_PENDING` → `IN_PROGRESS` (Payment Confirmed / Fulfillment Active) → `AWAITING_ACCEPTANCE` (Delivered / Service Handover) → `COMPLETED`
- **Alternative / Exception States:** `CANCELLED`, `DISPUTED`, `EXPIRED`
- **Domain-Specific Sub-State Machines (Independent Columns/Tables):**
  - `TransactionAgreement.status`: `DRAFT` → `PENDING_ACCEPTANCE` → `REVISED` → `CONFIRMED` (immutable snapshot) / `VOIDED`
  - `TransactionPaymentIntent.status`: `CREATED` → `REQUIRES_ACTION` → `PROCESSING` → `SUCCEEDED` | `FAILED` | `CANCELLED` | `EXPIRED`
  - `TransactionRefund.status`: `REQUESTED` → `PROCESSING` → `SUCCEEDED` | `FAILED` | `CANCELLED`
  - `TransactionFulfillment.status`: `PENDING` → `PREPARING` → `READY_FOR_PICKUP` → `SHIPPED` → `IN_TRANSIT` → `OUT_FOR_DELIVERY` → `DELIVERED` | `FAILED` | `CANCELLED` | `RETURNED`
  - `TransactionDispute.status`: `OPEN` → `UNDER_REVIEW` → `WAITING_FOR_BUYER` | `WAITING_FOR_SELLER` | `ESCALATED` → `RESOLVED` | `REJECTED` → `CLOSED`
- **Domain Flexibility:** Service, Real Estate, and Car transactions may skip carrier shipping steps (`READY_FOR_PICKUP` / `SHIPPED` / `IN_TRANSIT`) and move `PENDING` → `PREPARING` → `DELIVERED` (handover/service completion) → buyer confirmation.

---

## 4. Justified Phase 3 Data Models (Additive Only)

| Subphase | Models | Justification |
| --- | --- | --- |
| **3.1 Agreements** | `TransactionAgreement`, `AgreementVersion`, `AgreementAcceptance` | Captures immutable accepted offer terms, versioned revisions before finalization, and timestamped buyer/seller acceptance records. |
| **3.2 Payments** | `TransactionPaymentIntent`, `TransactionPaymentAttempt`, `PaymentWebhookEvent`, `TransactionRefund` | Provider-independent payment orchestration with `Decimal(14,2)`, explicit currency, HMAC-verified webhook deduplication, and idempotent refunds without breaking `OrderPayment`. |
| **3.3 Fulfillment** | `TransactionFulfillment`, `TransactionShipment`, `TransactionShipmentItem`, `TransactionShipmentEvent` | Supports physical shipping, partial shipments, pickup, and non-shipping service/handover flows with address snapshots and validated transitions. |
| **3.4 Disputes** | `TransactionDispute`, `DisputeEvidence`, `DisputeMessage` | Structured dispute lifecycle, isolated evidence references, participant messaging, and RBAC-audited admin assignment & resolution (never directly mutates payment status). |
| **3.5 Notifications** | *(No new models required)* | Reuses existing `OutboxEvent`, `Notification`, `NotificationTemplate`, `UserNotificationPreference`, and BullMQ `OutboxPublisherProcessor` + `NotificationProcessor`. |

---

## 5. External Dependencies & Constraints
- **Payment Provider:** No live Paymob/Fawry/Stripe credentials exist in this environment. Phase 3.2 will implement a clean `PaymentProviderAdapter` interface + a safe `MockPaymentProviderAdapter` for testing/dev, and will explicitly document that real payment processing requires live provider wiring and verification.
- **Carrier Webhooks:** Manual fulfillment + verified idempotent webhook boundary.
- **Media/Evidence:** References existing secure media keys/URLs; never exposes private evidence publicly.

---

## 6. Subphase Implementation Plan
- **Phase 3.1 — Agreements:** Additive schema + migration, `agreements/` module (`/transactions/:id/agreement/*`), participant BOLA checks, immutable snapshot on dual acceptance, unit & concurrency tests.
- **Phase 3.2 — Payments:** Additive schema + migration, `transaction-payments/` module, `PaymentProviderAdapter` + mock adapter, server-side `Decimal` totals from accepted offer, HMAC webhook verification + deduplication + out-of-order protection, idempotent refunds, unit & concurrency tests.
- **Phase 3.3 — Fulfillment:** Additive schema + migration, `fulfillment/` module, address snapshots, partial shipments, state machine validation, buyer delivery confirmation → transaction completion, tests.
- **Phase 3.4 — Disputes:** Additive schema + migration, `disputes/` module, participant & evidence isolation, Admin RBAC (`transactions.dispute.read` / `transactions.dispute.manage`), `AuditLog`, tests.
- **Phase 3.5 — Notifications & E2E Integration:** Wire all Phase 3 `OutboxEvent` types into `OutboxPublisherProcessor` + `NotificationProcessor`, deduplication, full E2E lifecycle + PostgreSQL concurrency verification, and `docs/phase3/PHASE3_MASTER_IMPLEMENTATION_REPORT.md`.
