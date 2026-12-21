# Deal One — Seller Center 500 Repair Report

## 1. Root Cause
When opening Seller Center, Flutter called `GET /api/v1/seller-center/dashboard` (`SellerCenterService.getDashboard`). Inside `Promise.all([...])`, Prisma executed `prisma.sellerDeal.findMany(...)`, which threw **Prisma `P2022`**:

```text
The column `seller_deals.version` does not exist in the current database.
```

A full `prisma migrate diff` between the live PostgreSQL database and `backend/prisma/schema.prisma` confirmed that `seller_deals` was missing 4 columns that existed in `schema.prisma` without a corresponding SQL migration:
- `cancellation_reason TEXT`
- `cancelled_at TIMESTAMPTZ`
- `idempotency_key VARCHAR(120)` (with unique index)
- `version INTEGER NOT NULL DEFAULT 1`

Because the backend returned **HTTP 500**, Flutter's `ErrorPresenter` mapped `ServerFailure` to:
`"الخدمة غير متاحة مؤقتاً — نواجه ضغطاً مؤقتاً على الخادم"`.

Additionally, `audit_log` was missing 4 nullable columns (`transaction_id`, `request_id`, `old_status`, `new_status`) causing HTTP 500 on `/api/v1/admin/dashboard/overview`.

## 2. Backend / Database Changes
Added safe, additive-only Prisma migrations and applied them via `npx prisma migrate deploy`:
- `backend/prisma/migrations/20261221000001_add_audit_log_transaction_id/migration.sql`
- `backend/prisma/migrations/20261221000002_add_audit_log_status_and_request_id/migration.sql`
- `backend/prisma/migrations/20261221000003_add_seller_deals_version_and_cancellation/migration.sql`

## 3. Real Seller Data Verification (PostgreSQL)
Verified against live PostgreSQL (`marketspace`) for real approved seller account `02ae1c6e-ba7f-4a4b-9acd-6904a270e301` (`مؤسسة الدلتا لتوزيع الأسمنت ومواد البناء`):
- `listings`: `50`
- `pendingBookings`: `0`
- `dealsCount`: `0` (query succeeds without P2022)
- `conversations`: `0`, `favorites`: `0`, `viewings`: `0`

## 4. Tests & Results
- `npx prisma migrate deploy`: **All 49 migrations applied cleanly**.
- `flutter test test/features/seller_center/seller_center_test.dart`: **5 / 5 passed**.
- `npx jest seller-center --no-coverage`: **3 / 4 suites passed (25 / 26 tests)**; 1 pre-existing mock issue in `seller-center.service.spec.ts` (`sellerDeal.updateMany` not mocked in spec).
