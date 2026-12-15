# 01 — Requirements Traceability (Preliminary Phase 0 Baseline)

**Date:** 2026-12-15  
**Labels:** `CONFIRMED` | `INFERRED` | `UNKNOWN` | `CONFLICT`  
**Implementation Status:** `EXISTS_AND_VERIFIED` | `EXISTS_BUT_BROKEN` | `PARTIAL` | `MISSING` | `MOCK_ONLY` | `UNKNOWN`

| Domain / Requirement | Design Source | Backend Module / Prisma Model | Admin Web | Flutter App | Status | Target Phase |
| --- | --- | --- | --- | --- | --- | --- |
| Customer Auth & Sessions (`UserSession`, JWT/Refresh) | Completion Plan §5 | `backend/src/modules/auth/` (`User`, `UserSession`) | N/A | `deal one app/lib/features/auth/` | `PARTIAL` (audit pending) | Phase 2 |
| Admin Auth & Separate Boundary (`StaffSession`, MFA) | Completion Plan §5 | `backend/src/modules/admin-auth/` (`StaffUser`, `StaffSession`) | `admin-web/src/core/auth/` | N/A | `PARTIAL` (audit pending) | Phase 2 |
| Admin RBAC & Commerce Roles (`Super Admin`, `Finance`, `Operations`, `Admin Support`) | `system desigen/image copy.png` | `StaffRole`, `seed-admin-rbac.ts` | `RolesPermissionsPage`, `PermissionGate` | N/A | `PARTIAL` (existing roles lack commerce permissions) | Phase 3 |
| Seller Verification & Section-Level Approvals (6 sections) | Completion Plan §1.2, §8 | `section-memberships`, `seller-center`, `SellerApplication`, `SectionMembership` | `VerificationPage` | `seller_verification`, `membership` | `PARTIAL` (needs checkout approval check) | Phase 3 / 5 |
| Cart (Multi-vendor, single-seller checkout selection) | `mermaid-diagram.png`, `image copy 3.png` | `backend/src/modules/cart/` (`CartItem`) | Read-only oversight missing | `activity_hub` | `PARTIAL` | Phase 5 |
| Checkout Attempt & Atomic Stock Reservation | `mermaid-diagram.png`, `mermaid-diagram (1).png` | Missing (`CheckoutAttempt`) | N/A | Missing | `MISSING` | Phase 4 / 5 |
| Orders, Order Items Snapshot, Order Address, Status History, Admin Actions | `mermaid-diagram (1).png`, `(2).png`, `(3).png` | Missing (`Order`, `OrderItem`, `OrderAddress`, `OrderStatusHistory`, `AdminOrderAction`) | Missing | Missing | `MISSING` | Phase 4 / 5 / 8 / 9 |
| Commerce Payments, Payment Sessions, Manual Transfer Review, Gateway Webhooks, Refunds | `mermaid-diagram (4).png`, `(5).png`, Completion Plan §9 | `payments` currently only covers `PromotionPackage` | Missing | Missing | `MISSING` (existing `Payment` is promotion-only) | Phase 4 / 6 / 8 / 9 |
| Shipping Policies (`Seller` vs `Platform`, `Fixed`/`Zone`/`Weight`/`Provider`) & Shipments | `mermaid-diagram (7).png`, `(1).png` | Missing (`Shipment`, `ShipmentEvent`, shipping policies) | Missing | Missing | `MISSING` | Phase 4 / 7 / 8 / 9 |
| Cancellation Rules (by Order State), Returns & Disputes | `image copy 2.png`, `mermaid-diagram (6).png` | Missing | Missing | Missing | `MISSING` | Phase 5 / 7 / 8 / 9 |
| Transactional Outbox & Notifications | Completion Plan §13 | `OutboxEvent`, `notifications` | `NotificationsPage` | `notifications` | `PARTIAL` | Phase 10 |
