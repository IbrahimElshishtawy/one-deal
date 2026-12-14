# Welcome Screen Integration — Security & Performance Report

## 1. Security Findings & Controls Verified

1. **No Duplicate Auth System:** Reused existing `AdminJwtAuthGuard` + `PermissionsGuard` (HttpOnly refresh cookie + CSRF `X-Requested-With`) for Dashboard and `JwtAuthGuard` + `SecureTokenProvider` + `AuthInterceptor` for Flutter.
2. **RBAC Enforcement (Backend-Verified):**
   - `GET /api/v1/admin/welcome-screen`, `/preview`, `/versions` require `mobile_config.read`.
   - Component CRUD, reorder, and media attachment require `mobile_config.update`.
   - Publish and rollback require `mobile_config.publish`.
   - Verified in real E2E: unauthenticated → `401`, expired JWT → `401`, read-only admin attempting write → `403`.
3. **Public Data Isolation:** Public `GET /api/v1/welcome-screen` strictly projects only `PUBLISHED`, enabled, visible, in-schedule components. Verified in E2E that newly created draft components never leak before publish.
4. **Tenant Isolation / IDOR Protection:** `WelcomeScreen` is uniquely scoped by `(slug, tenantId)` with partial unique index for global default (`tenant_id IS NULL`). Component reads, updates, and deletes validate tenant ownership and reject foreign component IDs on reorder.
5. **Input & Media Validation:**
   - Navigation targets reject `javascript:`, `data:`, `file:`, and path traversal (`..`). External URLs require `https://`; routes require `^\/[a-zA-Z0-9/_?=&%-]*$`.
   - `styleConfig` hex colors validated against `^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$`.
   - `contentConfig` validated per `WelcomeComponentType` via Zod schemas.
   - Binary image uploads validated via magic-byte inspection (`verifyMagicBytes`) and 6 MB limit; fixed `AdminMediaController` permission catalog mismatch (`cms.manage`, `ad_placements.manage`) and added `folder=welcome`.
6. **Token Lifecycle Security:**
   - Admin access token remains strictly in-memory; refresh token in `HttpOnly`, `SameSite=Strict` cookie.
   - Flutter tokens stored in `FlutterSecureStorage`; single-flight refresh deduplicates concurrent 401s into 1 refresh request, retries at most once, and clears tokens on revoked refresh.

## 2. Performance & Reliability Controls

- **Zero N+1 Queries:** Versions fetch components and media in a single Prisma `include` ordered by indexed `sortOrder`.
- **Database Indexes:** Composite indexes on `(screen_id, status)`, `(version_id, sort_order)`, `(version_id, is_enabled, is_visible)`, and `(component_id, sort_order)`.
- **Atomic Transactions:** `publishDraft`, `rollbackToVersion`, `deleteComponent`, `reorderComponents`, and `attachMedia` execute inside `prisma.$transaction`.
- **Optimistic Concurrency:** `WelcomeComponent.revision` increments on every update and rejects stale writes with `409 Conflict` when `expectedRevision` is supplied.
- **Caching & Bandwidth:** Backend caches published responses in Redis (`cms:welcome:published:<tenant>:<slug>`, invalidated on publish/rollback) and emits deterministic SHA-256 `ETag` + `Cache-Control: public, max-age=60`. Flutter sends `If-None-Match` (`304 Not Modified`) and falls back to persisted cache offline.
- **Fault Isolation:** Flutter's `WelcomeComponentRegistry` isolates each component widget and skips unknown component types gracefully.
