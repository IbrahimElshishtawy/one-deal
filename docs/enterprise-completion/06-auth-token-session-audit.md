# 06 — Auth, Token & Session Audit

**Date:** 2026-12-15  
**Status:** `VERIFIED` (Backend & Admin Web baseline)

## 1. Customer Authentication (`backend/src/modules/auth/`)
- **Session Model**: `UserSession` (`id` UUID, `userId`, `familyId` UUID, `refreshTokenHash`, `ipAddress`, `userAgent`, `isRevoked`, `expiresAt`).
- **Token Lifecycle** (`backend/src/modules/auth/services/session.service.ts`):
  - Short-lived Access Token (`15m` default, configurable via `AuthPolicyService`), `iss: 'deal-one.eg'`, `aud: 'deal-one-mobile'`.
  - 40-byte cryptographically random Refresh Token stored hashed (`refreshTokenHash`).
  - Refresh Token Rotation + Reuse Detection (revokes entire `familyId` on reuse + logs security alert).
  - Max active sessions per user (`maxActiveSessionsPerUser`, default 5) with oldest-session eviction + Redis denylist.
- **Verification**: `npx jest src/modules/auth/ --no-coverage` passed (100% of auth suites, 111 total tests with `admin-auth`).

## 2. Admin Authentication (`backend/src/modules/admin-auth/`)
- **Session Model**: `StaffSession` (`id` UUID, `staffId`, `familyId`, `refreshTokenHash`, `mfaVerified`, `isRevoked`, `expiresAt`).
- **Strict Boundary Separation** (`backend/src/modules/admin-auth/services/staff-session.service.ts`):
  - `iss: 'deal-one.eg'`, `aud: 'deal-one-admin'` (distinct from `deal-one-mobile`).
  - Separate `ADMIN_JWT_ACCESS_SECRET` support, `actorType: 'staff'`, `mfa`, `sid`, `jti` claims.
  - Account lockout after 5 failed attempts in 15 minutes (`StaffLoginAttempt`).
  - TOTP MFA challenge flow (`aud: 'deal-one-admin-mfa'`).

## 3. Admin Web Client (`admin-web/src/core/api/client.ts`)
- Access token stored **strictly in memory** (`inMemoryAccessToken`) — never in `localStorage` or `sessionStorage`.
- Refresh token uses HttpOnly cookie (`credentials: 'include'`, `POST /admin/auth/refresh`, `X-Requested-With: dealone-admin-web`).
- **Single-flight refresh** implemented via shared `refreshPromise`.
