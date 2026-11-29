# Deal One — Seller Settings & Business Management API Contract

Base URL: `https://one-deal-cjjt-production.up.railway.app/api/v1`

## 1. Business Profile
- **`GET /seller-settings/business-profile`**
  - Auth: `JwtAuthGuard` + `SellerAuthorizationGuard` (`CAN_ACCESS_SELLER_DASHBOARD`)
  - Returns seller's `SellerBusinessProfile` (strictly isolated from `User` personal identity) + `approvedCategories` + `verificationStatus`.
- **`PUT /seller-settings/business-profile`**
  - Auth: Same as above.
  - Body: `{ businessName?, businessType? ('individual'|'company'), description?, logoUrl?, coverImageUrl?, contactPhone?, contactEmail?, country?, city?, district?, address?, latitude?, longitude?, workingHours?, socialLinks?, websiteUrl? }`
  - Rules: Changes to verified `businessName`/`businessType` log `SELLER_VERIFIED_BUSINESS_DATA_CHANGED` in `audit_logs` and return `requiresReverificationReview: true`. Never mutates `User.fullName`, `User.email`, or `verificationStatus`.
- **`PATCH /seller-settings/business-profile/category-settings`**
  - Auth: Same as above.
  - Body: `{ categorySlug: 'real-estate'|'building-materials'|'home-services'|'home-appliances'|'cars'|'fashion', settings: Record<string, unknown> }`
  - Rules: Returns `403 Forbidden` if `categorySlug` is not `APPROVED` for the seller. Rejects forbidden admin/permission keys with `400 Bad Request`.

## 2. Notification Preferences
- **`GET /seller-settings/notifications`** (`JwtAuthGuard`)
- **`PATCH /seller-settings/notifications`** (`JwtAuthGuard`)
  - Body: boolean toggles for `inAppEnabled`, `pushEnabled`, `emailEnabled`, `adApproved`, `adRejected`, `adChangesRequired`, `adExpiring`, `adExpired`, `newMessage`, `newConversation`, `conversationUpdates`, `newFavorite`, `newInteraction`, `adActivity`, `verificationUpdates`, `categoryPermissionUpdates`, `systemAnnouncements`.
  - Rule: `securityAlerts` is always enforced `true` server-side.

## 3. Communication & Privacy Settings
- **`GET /seller-settings/communication`** (`JwtAuthGuard` + `SellerAuthorizationGuard`)
- **`PATCH /seller-settings/communication`** (`JwtAuthGuard` + `SellerAuthorizationGuard`)
  - Body: `{ allowMessages?, showPhone?, showContactOnListings?, showEmail?, autoWelcomeMessage? (<=500), quickReplies? (<=10 items), accountVisibility? ('public'|'limited'), businessProfileVisibility? ('public'|'hidden'), contactVisibility? ('all'|'verified_only'|'hidden') }`

## 4. Security, Sessions & Account Closure
- **`POST /auth/password/change`** *(existing, reused)* — verifies current password before hashing new password.
- **`GET /auth/sessions`** *(existing, reused)* — lists active sessions (never exposes tokens).
- **`DELETE /auth/sessions/:sessionId`** *(new)* — revokes a single session strictly owned by `user.id` (`404` otherwise) + logs `SESSION_REVOKED_INDIVIDUAL`.
- **`POST /auth/sessions/terminate-all`** *(existing, reused)* — revokes all active sessions.
- **`GET /seller-settings/account-closure`** (`JwtAuthGuard`) — returns pending closure request + `coolingOffDays: 14`.
- **`POST /seller-settings/account-closure`** (`JwtAuthGuard`) — Body `{ confirmUnderstood: true, reason? }` -> creates 14-day pending closure request + audit log (never hard-deletes immediately).
- **`DELETE /seller-settings/account-closure`** (`JwtAuthGuard`) — cancels pending closure request.

## 5. Reused Existing Endpoints (No Duplication)
- Verification & Category Permissions: `GET /seller-application/me`, `GET /seller-application/category-permissions`, `POST /seller-application/category-permissions`
- Branches: `GET/POST/PUT/DELETE /accounts/:id/branches`
- Team Members (future-ready): `GET/POST/DELETE /accounts/:id/members`
- Media Uploads: `POST /media/images/upload-url`, `POST /media/confirm`
