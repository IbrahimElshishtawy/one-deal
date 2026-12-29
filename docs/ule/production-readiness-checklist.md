# ULE Production Readiness Checklist

| Category | Item | Status | Notes |
| :--- | :--- | :---: | :--- |
| **Security** | IDOR & visibility checks (draft/pending/rejected/suspended/deleted) | ✅ Verified | `universal-listing-details.spec.ts`, `cache-security-hardening.spec.ts`, `attribute-engine.spec.ts` |
| **Security** | Whitelist-only template components & XSS/HTML sanitization | ✅ Verified | `template-builder.spec.ts`, `uleValidation.test.ts`, `universal_listing_core_test.dart` |
| **Security** | OptionalJwtAuthGuard on public ULE read routes (`SEC-06`) | ⚠️ Pending | Recommended before live rollout for personalized `viewerState` |
| **Commerce** | Atomic stock decrement + SHA-256 idempotency + Transaction Center handoff | ✅ Verified | `action-execution.spec.ts` (no real payment/settlement executed) |
| **Database** | Additive Prisma schema validated & client generated | ✅ Verified | `npx prisma validate` Exit Code 0 |
| **Database** | SQL migration applied to Staging PostgreSQL | ⚠️ Pending | Must be generated & applied on Staging before Prod |
| **Database** | Partial unique index on `commerce_transactions(buyer_user_id, idempotency_key)` (`SEC-07`) | ⚠️ Pending | Recommended additive index |
| **Performance** | Bounded pagination, zero N+1, Redis caching & auto-invalidation | ✅ Verified | Unit/hardening suites pass |
| **Performance** | Live 2M-listing Staging `EXPLAIN ANALYZE` benchmark | ⚠️ Unverified | Requires Staging dataset |
| **Builds & Tests** | Backend Jest (57/57), `nest build`, Flutter analyze (0 issues) & tests (15/15), Admin Vitest (2/2) & `vite build` | ✅ Verified | All green |
| **Operations** | Deployment, Backup/Recovery, Monitoring & Admin docs in `docs/ule/` | ✅ Verified | 13 documents created |

## Production Readiness Assessment
- **Codebase Status**: **Staging-Ready** (all automated tests, security checks, and production builds pass with zero Critical/High findings).
- **Production Gate**: Complete the 3 Staging items above (`SEC-06` OptionalJwtAuthGuard, Staging SQL migration + E2E smoke test, and 2M-row query plan verification) before enabling Production traffic.
