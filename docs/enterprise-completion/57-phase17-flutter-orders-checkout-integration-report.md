# 57 — Phase 17: Flutter Orders & Checkout Integration Report (F-03)

**Date:** 2026-12-16  
**Final Acceptance Status:** `ACCEPTED_WITH_RISK` (Routing, guards, repository contracts, unit & widget tests verified with 0 analyzer issues; live backend E2E integration tests blocked until migrations are applied to an isolated test DB)

---

## 1. Initial Pre-Implementation Audit Table

| Existing Functionality | Connection Status Before Phase 17 | Missing Integration | Backend Dependency | Files Modified |
| --- | --- | --- | --- | --- |
| `MyOrdersScreen` (`/orders`) | Orphaned (no GoRouter route) | Route registration + `SessionRouteGuard` protection | `GET /api/v1/orders/my`, `POST /orders/:id/cancel` | `route_names.dart`, `route_guards.dart`, `app_router.dart` |
| `SellerOrdersScreen` (`/seller/orders`) | Orphaned (no GoRouter route) | Seller-protected route registration | `GET /api/v1/orders/seller/incoming`, `POST /orders/:id/seller/transition`, `POST /orders/:id/seller/payment/review` | `route_names.dart`, `route_guards.dart`, `app_router.dart` |
| `OrdersRepository` | Partial (missing shipping quote & seller cancellation decision) | `POST /orders/shipping/quote`, `POST /orders/:id/cancellations/:reqId/seller/decision` | Phase 7 & Phase 14 endpoints | `orders_repository.dart` |
| `OrderEntity` | Basic DTO parsing | Cancellation Rules 2.4 action eligibility helpers | `ORDER_CANCELLATION_POLICY` | `order_entity.dart` |

## 2. Architecture Reused
- **GoRouter + `SessionRouteGuard`** (`lib/app/app_router.dart`, `lib/core/routing/route_guards.dart`, `lib/core/routing/route_names.dart`).
- **Centralized `ApiClient` (`apiClientProvider`)** — single-flight token refresh and secure storage reused with zero duplicated auth logic.
- **Riverpod `StateNotifierProvider`** (`buyerOrdersNotifierProvider`, `sellerOrdersNotifierProvider`).

## 3. Routes Connected & Protected
- `/orders` (`RouteNames.myOrders` → `MyOrdersScreen`) — added to `SessionRouteGuard.protectedRoutes`.
- `/seller/orders` (`RouteNames.sellerOrders` → `SellerOrdersScreen`) — added to `SessionRouteGuard.protectedRoutes` (and covered by `path.startsWith('/seller/')`).

## 4. API Endpoints Integrated
- `POST /api/v1/orders/shipping/quote`
- `POST /api/v1/orders/checkout` (with per-session `Random.secure()` `idempotencyKey`)
- `GET /api/v1/orders/my`, `GET /api/v1/orders/:id`
- `POST /api/v1/orders/:id/payment/transfer-proof` (never marks `PAID`)
- `POST /api/v1/orders/:id/cancel`
- `GET /api/v1/orders/seller/incoming`
- `POST /api/v1/orders/:id/seller/transition`
- `POST /api/v1/orders/:id/seller/payment/review`
- `POST /api/v1/orders/:id/cancellations/:requestId/seller/decision`
- `POST /api/v1/orders/:id/shipment/events`
- *(Admin-only endpoints `/admin/orders/*` and `/admin/orders/:id/payment/cod-collect` are strictly excluded from the customer Flutter app.)*

## 5. Tests Executed & Actual Exit Codes
- **Command:** `cd "deal one app" && flutter analyze lib/core/routing/route_names.dart lib/core/routing/route_guards.dart lib/app/app_router.dart lib/features/orders/ test/features/orders/ && flutter test test/features/orders/ --no-pub`
- **Result:** **PASS** — `No issues found!`, `6/6 All tests passed!`, **Exit Code: `0`**.

## 6. Blocked Tests & Remaining Risks
- **Blocked:** Live Flutter-to-Backend E2E integration tests (`BLOCKED` — commerce migrations have not been applied to a local test DB yet).
- **Remaining Risks:**
  - `activity_hub` Cart still uses `local_cart_repository.dart` in legacy flows; full multi-vendor cart grouping UI wiring into `CheckoutSheet` should be connected once live DB migrations are applied.
  - Phase 16 open risks (PostgreSQL concurrency tests for refunds/COD, append-only DB enforcement, live Outbox delivery) remain tracked as open blockers.
  - 7 pre-existing baseline failures in `test/features/auth/` remain unchanged.

## 7. Safety Confirmation
- **No database migration was applied, no production/staging DB was modified, and no real payment or refund was executed.**
