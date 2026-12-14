# Welcome Screen Integration — Authentication & Token Flow

This integration reuses Deal One's existing authentication infrastructure without introducing any second token system.

## 1. Public Welcome Screen Access (Unauthenticated)
- `GET /api/v1/welcome-screen` and `GET /api/v1/welcome-screen/components/:componentId` have no auth guard.
- Flutter's `AuthInterceptor` does not require a token to call public endpoints; guests receive the published Welcome Screen immediately on app launch.
- Backend strictly projects only `PUBLISHED`, enabled, visible, in-schedule components — zero draft or admin fields are ever returned.

## 2. Admin Dashboard Token Lifecycle (`admin-web/`)
1. **Login / MFA:** `POST /api/v1/admin/auth/login` (and `/mfa/verify`) returns short-lived HS256 Admin Access JWT (15m, `aud: deal-one-admin`) + sets `HttpOnly`, `SameSite=Strict` refresh cookie (`dealone_admin_rt`, 7d).
2. **In-Memory Storage:** Access token lives strictly in JS memory (`inMemoryAccessToken` in `src/core/api/client.ts`), never in `localStorage`/`sessionStorage`.
3. **CSRF Protection:** Every request sends `X-Requested-With: dealone-admin-web`; backend verifies it whenever the refresh cookie is used.
4. **Single-Flight Refresh:** On `401`, `apiClient` awaits shared `refreshPromise` (`POST /api/v1/admin/auth/refresh` with `credentials: 'include'`), retries the failed request **once**, and calls `onUnauthorizedCallback` (clearing session → redirect to `/login`) if refresh fails.
5. **RBAC:** Backend enforces `AdminJwtAuthGuard` + `PermissionsGuard` (`mobile_config.read`, `mobile_config.update`, `mobile_config.publish`). Marketplace user JWTs (`aud: deal-one-mobile`) are rejected with `403`.

## 3. Flutter Mobile Token Lifecycle (`deal one app/`)
1. **Secure Storage:** Access token, refresh token, and user ID are stored in hardware-backed `FlutterSecureStorage` (`SecureTokenProvider`).
2. **Trusted Origin:** `AuthInterceptor` attaches `Authorization: Bearer <token>` only when request host matches `AppConfig.apiBaseUrl`.
3. **Single-Flight Refresh & Concurrency:**
   - Concurrent `401` responses share a single `_refreshCompleter` (`Completer<String?>`).
   - Refresh executes `POST /auth/refresh` on a raw `Dio` instance (preventing interceptor recursion).
   - Retries eligible requests **at most once** (`extra['is_retry'] = true`).
   - On `400/401/403` (revoked/expired/reused refresh token), clears tokens securely and invokes `onSessionExpired` → `SessionNotifier.logout()` → `SessionRouteGuard` redirects to `/login` only if on a protected route.
   - Network/5xx errors during refresh do NOT wipe valid tokens.
4. **Bootstrap Unification Fix:** `bootstrap.dart` will share the single `DioApiClient` configuration (via `apiClientProvider` with `onSessionExpired`) so session expiration is consistently handled everywhere.
