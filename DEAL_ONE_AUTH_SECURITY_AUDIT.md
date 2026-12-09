# Deal One — Authentication & Security Audit Report

## 1. Existing Security Baseline Audited
- **Password Hashing**: `argon2` (`^0.40.1`) used for both user (`AuthService`) and admin (`AdminAuthService`) credentials with timing-equalized dummy Argon2 hashing when an account is not found.
- **Access & Refresh Tokens**: HS256 short-lived JWT access tokens bound to `sid` + `jti` + strict `iss`/`aud` separation (`deal-one-mobile` vs `deal-one-admin`); 40-byte CSPRNG refresh tokens stored strictly as SHA-256 hashes in `user_sessions` / `staff_sessions`.
- **Refresh Token Rotation & Reuse Detection**: Atomic conditional `updateMany` with `familyId` revocation + Redis denylists (`auth:revoked:sid:*`, `auth:revoked:jti:*`).
- **Admin Cookies & CSRF**: `httpOnly`, `sameSite: 'strict'`, `secure` (prod) refresh cookie with mandatory `X-Requested-With: dealone-admin-web` / `X-CSRF-Token` anti-CSRF validation.
- **RBAC & Guards**: `AdminJwtAuthGuard` + `PermissionsGuard` (`@Permissions` / `@AnyPermissions`), `JwtAuthGuard`, `AccountTenantGuard`, and Redis Lua `RateLimitGuard`.
- **Audit Logging & Redaction**: `SecurityAuditService` recursively redacts passwords, secrets, tokens, OTPs, national/tax IDs, and signed URLs before writing immutable `audit_log` rows.

## 2. Hardening Implemented
- **Backend-Enforced Dynamic Auth Policy (`AuthPolicyModule` + `auth_policy_configs`)**:
  - Enforced server-side in `AuthService` and `SessionService` (never trusted from Flutter):
    - `authMaintenanceMode` → `503 AUTH_MAINTENANCE`
    - `registrationEnabled` → `403 REGISTRATION_DISABLED`
    - `phoneOtpLoginEnabled` / `passwordLoginEnabled` → `403 AUTH_METHOD_DISABLED`
    - Dynamic password complexity validation (`passwordMinLength`, uppercase, lowercase, digit, symbol) → `400 PASSWORD_POLICY_VIOLATION`
    - Dynamic brute-force threshold & lockout window (`maxFailedLoginAttempts`, `lockoutDurationMinutes`) → `429 ACCOUNT_LOCKED` with `retryAfterSeconds`
    - Dynamic `accessTokenTtlMinutes`, `refreshTokenTtlDays`, and `maxActiveSessionsPerUser` (automatically revoking oldest active sessions when exceeded)
  - Public endpoint `GET /api/v1/auth/policy/public` exposes only non-sensitive UI capabilities; full policy is restricted to `AdminJwtAuthGuard` + `settings.read` / `settings.update`.
- **Authoritative Account Status Separation & Anti-Enumeration**:
  - Distinct structured codes: `INVALID_CREDENTIALS` (401), `ACCOUNT_LOCKED` (429), `ACCOUNT_SUSPENDED` (403), `ACCOUNT_BANNED` (403), `ACCOUNT_PENDING_VERIFICATION` (403), `AUTH_MAINTENANCE` (503), `REGISTRATION_DISABLED` (403).
  - Password login checks account ban/suspension status **only after** Argon2 verification passes so invalid passwords never reveal whether an account exists or is banned.
  - `discloseBlockReasonToUser` toggle lets administrators redact internal moderation reasons when needed.
- **Media Upload Security**:
  - `POST /api/v1/admin/media/upload` enforces `AdminJwtAuthGuard` + `PermissionsGuard`, strict MIME allowlist (`image/jpeg`, `image/png`, `image/webp`), 5 MB size cap, server-side magic-bytes verification (`verifyMagicBytes`), SHA-256 hashing, and `ADMIN_MEDIA_UPLOADED` audit logging.

## 3. Dependency Vulnerability Audit (`npm audit --omit=dev`)
Executed in `backend/`:
- **Total**: 19 vulnerabilities (`info: 0`, `low: 0`, `moderate: 8`, `high: 9`, `critical: 2`).
- **Action Required**: Schedule a dedicated dependency-upgrade PR to remediate transitive production advisories after regression-testing NestJS 10 / Fastify / Prisma compatibility (not auto-mutated during this task to preserve lockfile stability).

## 4. Residual Risks & Security Limitations
- No system is unhackable. Remaining residual risks include:
  1. **Production dependency advisories** (19 transitive findings reported above) pending planned package upgrades.
  2. **Local media fallback in development**: When Cloudflare R2 credentials are absent in dev, CMS uploads write to local `backend/public/uploads`; production deployments MUST configure Cloudflare R2 and CDN origin rules.
  3. **Distributed credential stuffing**: IP + per-account Redis rate limiting mitigates brute force, but production should also sit behind Cloudflare WAF / bot mitigation.
  4. **Native client reverse-engineering**: Client-side route guards and UI states are UX conveniences only; all authorization and account-status enforcement remains strictly server-side.
