# 00 — Design Reference Index

**Date:** 2026-12-15  
**Workspace Root:** `/home/ibrahim-elshishtawy/flutter project/deal one`

## 1. Primary Plan Document

- **`Deal_One_Enterprise_System_Completion_Plan.md`** (`CONFIRMED`, 1,064 lines, read in full)
  - Defines Phases 0–12, non-negotiable architectural/security rules, execution protocol, and approval gates.

## 2. System Design Diagrams & Tables Found (`system desigen/`)

All 12 newly added PNG files in `system desigen/` were inspected directly:

| File | Content | Status |
| --- | --- | --- |
| `system desigen/image.png` & `mermaid-diagram (1).png` | **Commerce ERD**: `USER`, `SELLER`, `CART`, `CART_ITEM`, `PRODUCT`, `CHECKOUT_ATTEMPT`, `ORDER`, `ORDER_ITEM`, `PAYMENT`, `ORDER_ADDRESS`, `SHIPMENT`, `SHIPMENT_EVENT`, `ORDER_STATUS_HISTORY`, `ADMIN_ORDER_ACTION` | `CONFIRMED` |
| `system desigen/image copy.png` | **Admin Commerce RBAC Matrix (Suggested)**: `Super Admin`, `Finance`, `Operations`, `Admin Support` vs View Orders, Hold Order, Review Payment, Manage Disputes, Admin Cancellation, Change Settings | `CONFIRMED` |
| `system desigen/image copy 2.png` | **Cancellation Rules 2.4**: Order-state-dependent cancellation policy (`Pending Seller`, `Confirmed`, `Processing`, `Ready for Shipment`, `Shipped`, `Delivered`, `Completed`, `Rejected`, `Cancelled`) | `CONFIRMED` |
| `system desigen/image copy 3.png` | **Security & Performance Contract .7**: Actor permissions matrix (`Buyer`, `Seller`, `Admin`) for Cart, Checkout, View Order, Accept Order, Review Transfer, Cancel Order, Change Shipping Policy | `CONFIRMED` |
| `system desigen/mermaid-diagram.png` | **Checkout Transaction Flow**: Single-seller selection → validate seller approval → validate products/stock → recalculate prices → payment & shipping selection → atomic DB transaction (reserve stock, create order, order items, payment, shipment, remove purchased cart items, commit) | `CONFIRMED` |
| `system desigen/mermaid-diagram (2).png` & `(3).png` | **Order State Machine**: `PENDING_SELLER` → `CONFIRMED` / `REJECTED` / `CANCELLED`; `CONFIRMED` → `PROCESSING` / `CANCELLED`; `PROCESSING` → `READY_FOR_SHIPMENT` / `CANCELLED`; `READY_FOR_SHIPMENT` → `SHIPPED` / `CANCELLED`; `SHIPPED` → `DELIVERED` / `DISPUTED`; `DELIVERED` → `COMPLETED` / `DISPUTED`; `COMPLETED` → `DISPUTED`; `DISPUTED` → `COMPLETED` / `CANCELLED` | `CONFIRMED` |
| `system desigen/mermaid-diagram (4).png` & `(5).png` | **Payment State Machine**: `PENDING` → `AWAITING_VERIFICATION` / `PROCESSING`; `AWAITING_VERIFICATION` → `PAID` / `FAILED`; `PROCESSING` → `PAID` / `FAILED` / `EXPIRED`; `PAID` → `REFUND_PENDING` → `REFUNDED` / `PARTIALLY_REFUNDED` | `CONFIRMED` |
| `system desigen/mermaid-diagram (6).png` | **Cancellation / Refund Request State Machine**: `REQUESTED` → `APPROVED` / `REJECTED`; `APPROVED` → `EXECUTED` / `REJECTED` (execution failed) | `CONFIRMED` |
| `system desigen/mermaid-diagram (7).png` | **Shipping Calculation & Quote Flow**: Checkout Request → Determine Responsibility (`Seller` vs `Platform`) → Pricing Strategy (`Fixed`, `Zone`, `Weight`, `Provider` Carrier API Quote) → Validate Quote → Create Quote Snapshot → Checkout | `CONFIRMED` |

*(4 older SVGs from Nov 26 also exist in `system desigen/`: `mermaid-diagram.svg`, `mermaid-diagram-1.svg`, `mermaid-diagram_2.svg`, `mermaid-diagram_3.svg`.)*

## 3. Missing / Unlocated Design Artifacts (`UNKNOWN`)

- **Full Prose / PDF / Markdown System Design Document**: No standalone `Deal_One_System_Design.md` / `.pdf` / `.docx` file was found in the workspace root, `docs/`, or `system desigen/`.
- **Action Needed**: Confirm whether the 12 PNGs in `system desigen/` are the complete latest System Design reference, or if there is an additional text/PDF document to place in the workspace.
