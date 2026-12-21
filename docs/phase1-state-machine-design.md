# Phase 1 — Domain State Machine Design

**Date:** 2026-12-21  
**Principle:** Each commerce domain owns its own strict state machine. Flutter never decides legal transitions; Backend validates actor, ownership, current state, and concurrency version inside a DB transaction.

---

## 1. Individual Booking (`Booking` — `bookings-state-machine.ts`)

| Current State | Allowed Next States | Authorized Actor | Audit Event |
| --- | --- | --- | --- |
| `PENDING` | `CONFIRMED`, `REJECTED` | Seller (listing owner) | `BOOKING_CONFIRMED` / `BOOKING_REJECTED` |
| `PENDING` | `CANCELLED` | Buyer (requester) / Admin | `BOOKING_CANCELLED` |
| `CONFIRMED` | `COMPLETED` | Seller / Admin | `BOOKING_COMPLETED` |
| `CONFIRMED` | `CANCELLED` | Buyer / Seller / Admin | `BOOKING_CANCELLED` |
| `REJECTED` / `CANCELLED` / `COMPLETED` | *(Terminal)* | None | — |

## 2. Purchase Request / Offer (`PurchaseRequest`)

| Current State | Allowed Next States | Authorized Actor | Audit Event |
| --- | --- | --- | --- |
| `PENDING` | `CONFIRMED`, `REJECTED` | Seller | `PURCHASE_REQUEST_CONFIRMED` / `REJECTED` |
| `PENDING` | `CANCELLED`, `EXPIRED` | Buyer / System Worker | `PURCHASE_REQUEST_CANCELLED` / `EXPIRED` |
| `CONFIRMED` | `COMPLETED` | Seller / Admin | `PURCHASE_REQUEST_COMPLETED` |
| `CONFIRMED` | `CANCELLED` | Buyer / Seller / Admin | `PURCHASE_REQUEST_CANCELLED` |
| `REJECTED` / `CANCELLED` / `COMPLETED` / `EXPIRED` | *(Terminal)* | None | — |

## 3. Seller CRM Deal (`SellerDeal` — Hardened in P0-03)

| Current State | Allowed Next States | Authorized Actor | Audit Event |
| --- | --- | --- | --- |
| `NEW_INQUIRY` | `CONTACTED`, `NEGOTIATING`, `AGREED`, `CANCELLED` | Seller | `SELLER_CRM_DEAL_UPDATED` / `CANCELLED` |
| `CONTACTED` | `NEGOTIATING`, `AGREED`, `CANCELLED` | Seller | `SELLER_CRM_DEAL_UPDATED` / `CANCELLED` |
| `NEGOTIATING` | `AGREED`, `COMPLETED`, `CANCELLED` | Seller | `SELLER_CRM_DEAL_UPDATED` / `CANCELLED` |
| `AGREED` | `COMPLETED`, `CANCELLED` | Seller | `SELLER_CRM_DEAL_UPDATED` / `CANCELLED` |
| `COMPLETED` / `CANCELLED` | *(Terminal)* | None (hard delete blocked) | — |

## 4. Real Estate Workflow (`RealEstateWorkflowSession`) & Orders (`Order`)
- Reuse existing `real-estate-workflow.state-machine.ts` and `order-state-machine.ts` (already enforce strict transitions + `version` optimistic locking).
- Phase 2 will mirror every transition to `CommerceTransaction.currentStatus` and emit a unified `AuditLog` entry with `transactionId` and `requestId`.

## 5. Failure & Concurrency Handling
- Illegal transition -> `400 BadRequestException`
- Unauthorized actor / BOLA -> `403 ForbiddenException`
- Stale version / concurrent mutation -> `409 ConflictException`
- Duplicate `idempotencyKey` -> Return original resource (`200 OK`) without re-executing side effects.
