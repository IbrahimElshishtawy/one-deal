# Deal One — My Ads Management API Contract

Base URL: `https://one-deal-cjjt-production.up.railway.app/api/v1` (Local dev: `http://127.0.0.1:3000/api/v1`)

All Seller Center endpoints require:
- `Authorization: Bearer <accessToken>` (`JwtAuthGuard`)
- Approved Seller status + `CAN_ACCESS_SELLER_DASHBOARD` capability (`SellerAuthorizationGuard`)
- Strict object-level ownership scoping via `accountId IN getAuthorizedSellerAccountIds(user.id)`

---

## 1. List Seller Advertisements
- **Method & URL:** `GET /seller-center/listings`
- **Query Params:**
  - `status`: `all | published | pending | draft | rejected | changes_required | hidden | archived | expired` (Note: `rejected` includes both `rejected` and `changes_required`)
  - `availability`: `all | available | reserved | sold | rented | out_of_stock | discontinued`
  - `search`: `string` (max 100 chars — searches title, description, and exact UUID)
  - `sort`: `newest | oldest | most_viewed | least_viewed` (default `newest`)
  - `page`: `int >= 1` (default `1`)
  - `limit`: `int 1..50` (default `20`)
- **Response (`200 OK`):**
```json
{
  "success": true,
  "data": {
    "items": [
      {
        "id": "uuid",
        "title": "string",
        "description": "string | null",
        "price": 2500000,
        "currency": "EGP",
        "listingKind": "sale | rent | product | service | buy",
        "moderationStatus": "draft | pending | changes_required | approved | rejected",
        "publicationStatus": "unpublished | published | hidden | archived | expired",
        "availabilityStatus": "available | reserved | sold | rented | out_of_stock | discontinued",
        "rejectionReason": "string | null",
        "moderationNotes": "string | null",
        "categorySlug": "real-estate",
        "categoryNameAr": "شقق للبيع",
        "categoryNameEn": "Apartments for Sale",
        "parentCategoryNameAr": "عقارات",
        "parentCategoryNameEn": "Real Estate",
        "thumbnailUrl": "string | null",
        "viewsCount": 140,
        "favoritesCount": 12,
        "contactRevealsCount": 4,
        "inquiriesCount": 5,
        "createdAt": "2026-11-29T18:00:00.000Z",
        "updatedAt": "2026-11-29T18:00:00.000Z",
        "expiresAt": "2026-12-29T18:00:00.000Z"
      }
    ],
    "meta": { "total": 12, "page": 1, "limit": 20, "totalPages": 1 }
  }
}
```
- **Errors:** `401 Unauthorized`, `403 Forbidden` (unverified/suspended seller).

---

## 2. Get My Ads Statistics
- **Method & URL:** `GET /seller-center/listings/stats`
- **Cache:** Redis per-user cache (20s TTL), invalidated on duplicate, bulk action, and renewal.
- **Response (`200 OK`):**
```json
{
  "success": true,
  "data": {
    "all": 12,
    "published": 6,
    "pending": 2,
    "draft": 1,
    "rejected": 1,
    "archived": 1,
    "expired": 1,
    "paused": 0
  }
}
```

---

## 3. Get Per-Listing Analytics & Moderation History
- **Method & URL:** `GET /seller-center/listings/:id/analytics`
- **Authorization:** Returns `404 Not Found` if listing does not exist or is owned by another seller.
- **View Deduplication Policy:** `GET /listings/:id` records a SHA-256 hashed `(listingId, viewer)` entry in `listing_view_events` with unique constraint `(listing_id, viewer_hash, view_day)` so page refreshes never inflate `viewsCount`.
- **Response (`200 OK`):**
```json
{
  "success": true,
  "data": {
    "listingId": "uuid",
    "title": "string",
    "totalViews": 140,
    "uniqueViews": 95,
    "viewsLast7Days": 24,
    "viewsLast30Days": 88,
    "favoritesCount": 12,
    "inquiriesCount": 5,
    "contactRevealsCount": 4,
    "dailyViews": [
      { "date": "2026-11-23", "views": 3 },
      { "date": "2026-11-24", "views": 5 }
    ],
    "moderationHistory": [
      {
        "id": "uuid",
        "reviewerId": "uuid | null",
        "decision": "SUBMITTED | RESUBMITTED | APPROVED | REJECTED | CHANGES_REQUIRED",
        "rejectionReason": "string | null",
        "adminNotes": "string | null",
        "previousStatus": "pending",
        "newStatus": "rejected",
        "createdAt": "2026-11-29T18:00:00.000Z"
      }
    ]
  }
}
```

---

## 4. Copy Advertisement as New Draft
- **Method & URL:** `POST /seller-center/listings/:id/duplicate`
- **Authorization:** Verifies listing ownership AND re-verifies seller category authorization (`SellerCategoryPermissionsService`).
- **Behavior:** Creates a brand-new `draft` / `unpublished` listing copying allowed fields and media references; resets views, contact reveals, rejection reason, and moderation history.
- **Response (`201 Created`):** `{ "id": "new-uuid", "title": "...", "moderationStatus": "draft", "publicationStatus": "unpublished", "availabilityStatus": "available", "createdAt": "..." }`

---

## 5. Bulk Listing Actions
- **Method & URL:** `POST /seller-center/listings/bulk`
- **Request Body:**
```json
{
  "action": "archive | delete_drafts",
  "listingIds": ["uuid-1", "uuid-2"]
}
```
- **Validation:** `listingIds` 1..50 valid UUIDv4 values; ownership verified for every ID; `delete_drafts` rejects non-draft ads per item without failing the entire batch.
- **Response (`200 OK`):**
```json
{
  "success": true,
  "data": {
    "action": "delete_drafts",
    "succeeded": 1,
    "failed": 1,
    "results": [
      { "id": "uuid-1", "success": true },
      { "id": "uuid-2", "success": false, "error": "Only draft listings can be deleted in bulk" }
    ]
  }
}
```

---

## 6. Renew Advertisement
- **Method & URL:** `POST /seller-center/listings/:id/renew`
- **Authorization & Rules:** Ownership required. Only `moderationStatus === 'approved'` and non-archived listings may be renewed. Rejected, draft, pending, or archived listings return `400 Bad Request`. Extends `expiresAt` by `LISTING_RENEWAL_DAYS` (default 30), writes `AuditLog`, and creates a `listing_renewed` notification.
- **Response (`200 OK`):** `{ "id": "uuid", "publicationStatus": "published", "refreshedAt": "...", "expiresAt": "..." }`

---

## 7. Existing Listing Lifecycle Endpoints (Reused)
- `PATCH /listings/:id` — Edit listing details (preserving media; editing a published listing resets `moderationStatus` to `pending`).
- `POST /listings/:id/submit` — Submit draft or resubmit rejected/changes_required listing for admin moderation (appends `SUBMITTED`/`RESUBMITTED` to `listing_moderation_history` and emits `listing_submitted` notification).
- `PATCH /listings/:id/status` — Publication transitions (`hidden`, `published`, `archived`) validated by `listings-state-machine.ts`.
- `PATCH /listings/:id/availability` — Availability transitions (`available`, `reserved`, `sold`, `rented`, `out_of_stock`, `discontinued`).
- `DELETE /listings/:id` — Soft-delete owned listing.
