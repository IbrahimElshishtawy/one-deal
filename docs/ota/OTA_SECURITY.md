# Deal One — OTA Security Architecture

## 1. Credential Isolation
- `SHOREBIRD_TOKEN` is stored **only** in GitHub Actions Secrets (`secrets.SHOREBIRD_TOKEN`).
- Shorebird publishing credentials are never embedded in Flutter, `shorebird.yaml`, `admin-web`, or returned by any backend API.

## 2. Role-Based Access Control & Audit Trails
- All `/api/v1/admin/ota/*` endpoints require `AdminJwtAuthGuard` + `PermissionsGuard` (`settings.read` for viewing, `settings.update` for registering releases, deploying, rolling back, and cancelling).
- Every release registration, deployment request, cancellation, rollback, and CI/CD callback writes an immutable `AuditLog` record.

## 3. CI/CD Webhook Authentication
- `POST /api/v1/ota/cicd/callback` is protected by `OtaCicdWebhookGuard` and `RateLimitGuard`.
- Requests must include `X-OTA-Signature: sha256=<hex>` computed with HMAC-SHA256 over the raw request body using `OTA_CICD_WEBHOOK_SECRET`, verified with `crypto.timingSafeEqual`.

## 4. Branch Protection, Locking & Idempotency
- **Production Branch Guard**: `environment=production` rejects any `sourceBranch` other than `main`, `master`, or `release/*`.
- **Deployment Locking**: Redis lock `ota:deploy:lock:<platform>:<environment>` prevents concurrent conflicting deployments (`409 Conflict`).
- **Idempotency**: `idempotencyKey` prevents duplicate patch records on retried requests.
- **Fail-Open Client**: Network/Shorebird failures in Flutter never crash or lock users out of Deal One, and user auth tokens/local caches are preserved.
