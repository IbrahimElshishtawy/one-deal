# ULE Action Execution & Transaction Center Integration

## 1. Execution Flow (`POST /api/v1/universal-listings/:id/actions/:actionType/execute`)
1. Requires `JwtAuthGuard` (Guests rejected with `401/403`).
2. Computes deterministic 68-char SHA-256 `scopedIdempotencyKey` (`ule:<sha256>`).
3. Checks for existing `CommerceTransaction` with same `(buyerUserId, idempotencyKey)` → returns `idempotentReplay: true` if found.
4. Acquires Redis concurrency lock (`ule:lock:exec:{userId}:{listingId}:{actionType}`) — returns `409 Conflict` on parallel duplicate submission.
5. Loads authoritative `Listing` from DB (client price/stock/permissions are never trusted) and re-evaluates `UleActionPolicyEvaluatorService`.
6. Inside `prisma.$transaction`:
   - Re-checks idempotency.
   - For stock-consuming actions (`DIRECT_PURCHASE`, `RESERVATION` on quantity-enabled sections), executes atomic conditional `listing.updateMany({ where: { availableQuantity: { gte: qty }, ... }, data: { availableQuantity: { decrement: qty } } })`.
   - Creates canonical `CommerceTransaction` (`currentStatus: 'INITIATED'`) and `TransactionEvent` (`ULE_ACTION_INITIATED`).
7. Invalidates `ule:listing:details:{id}` if stock changed.

## 2. Actual Status & Scope
- All 9 supported actions currently operate in **`REQUEST CREATED / AWAITING NEXT STEP`** mode (creating a canonical `CommerceTransaction` in `INITIATED` state for handoff to Transaction Center).
- **No real payment or settlement** is executed by ULE directly.
- Admin policy upserts enforce `ALLOWED_WORKFLOWS_BY_ACTION` compatibility.
