# 55 — Phase 15: Checkout & Shipping Integration Report (F-02 + Phase 14 Hardening)

**Date:** 2026-12-15  
**Status:** `ACCEPTED_WITH_RISK` (Unit & Build Verified; Live PostgreSQL integration/concurrency tests blocked until migrations are applied to an isolated test DB)

---

## 1. Phase 14 Focused Revalidation & Corrections (Part A)
1. **Permissive Default Fixed (`inventoryReserved`):** `schema.prisma` and `20261215130000_add_order_inventory_restoration_guard/migration.sql` previously defaulted `inventory_reserved` to `true`. Changed to `DEFAULT false` (`@default(false)`), and `OrdersService.createCheckout()` now explicitly sets `inventoryReserved: true` inside `$transaction` only after stock is decremented.
2. **Duplicate Listing Aggregation:** `restoreOrderInventoryOnce()` now aggregates quantities per `listingId` before issuing `tx.listing.update(...)`, safely handling multiple `OrderItem` rows referencing the same listing in one transaction.

## 2. Files Changed / Added
- `backend/prisma/schema.prisma` (`inventoryReserved @default(false)`)
- `backend/prisma/migrations/20261215130000_add_order_inventory_restoration_guard/migration.sql` (`DEFAULT false`)
- `backend/src/modules/orders/orders.service.ts` (injected `ShippingQuoteService`, replaced hardcoded `0` shipping, persisted `shippingQuote.quotedAmount` & `shippingQuote.quoteSnapshot`, set explicit `inventoryReserved: true`, aggregated listing restoration)
- `backend/src/modules/orders/orders-phase15-checkout-shipping.spec.ts` (8 unit tests)
- `docs/enterprise-completion/PROGRESS.md`

## 3. ShippingQuoteService Integration & Transaction Boundary
- `OrdersService` injects `ShippingQuoteService` via NestJS DI.
- During `createCheckout()`, `shippingQuoteService.calculateQuote(...)` runs **before** `this.prisma.$transaction(...)`:
  - Uses `dto.address.governorate`, `shippingOwner` (`SELLER`/`PLATFORM`), `shippingStrategy` (`FIXED`/`ZONE`/`WEIGHT`/`PROVIDER`), and total weight derived from `cartItems.variantAttributes.weightKg * quantity`.
  - Any failure (unsupported zone, missing/zero weight, unavailable provider quote) throws `BadRequestException` **before** any DB transaction opens — zero stock reserved, zero partial order created.
  - Persists `shippingQuote.quotedAmount` on `CheckoutAttempt`, `Order`, and `Shipment`, and stores the immutable `shippingQuote.quoteSnapshot` JSON on `Shipment`.

## 4. Financial Calculation & Rounding Rules
- All monetary arithmetic uses `Prisma.Decimal` (zero floating-point arithmetic).
- `subtotal = Σ (listing.price × ci.quantity)` from DB records.
- `shippingAmount = shippingQuote.quotedAmount` (2 decimal places, `DECIMAL(14,2)`).
- `totalAmount = subtotal.add(shippingAmount).sub(discountAmount)`.
- Client-supplied `shippingAmount`, `subtotalAmount`, or `totalAmount` are never trusted or accepted.

## 5. Security & Authorization Verification
- Buyer cart query strictly scoped by `userId: buyerUserId` and `listing.accountId: dto.sellerAccountId`.
- Seller approval (`verificationStatus === 'approved'`) and non-self-purchase enforced server-side.
- Existing API response shape (`{ idempotentReplay, checkoutAttemptId, order }`) preserved for Flutter compatibility.

## 6. Tests Executed & Actual Exit Codes
- **Command:** `cd backend && npx prisma validate && npx prisma generate && npx jest src/modules/orders/ src/modules/admin-auth/ --no-coverage && npm run build`
- **Result:** **PASS** — `7 suites, 45 tests passed`, `nest build` OK, **Exit Code: `0`**.

## 7. Tests Blocked & Remaining Limitations
- **Blocked:** Real PostgreSQL integration/concurrency tests (`BLOCKED` — migrations not applied to any DB).
- **Remaining Limitations:** Checkout remains single-seller per request (multi-vendor cart splitting orchestration is deferred to a dedicated phase); `PROVIDER` mode requires a live carrier adapter when a shipping carrier is configured.

## 8. Database Safety Confirmation
- **No database migration was applied and no production, staging, or local database was modified.**
