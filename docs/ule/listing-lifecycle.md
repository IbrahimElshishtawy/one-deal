# ULE Listing Lifecycle & Authorization

Listings use the existing 3 orthogonal lifecycle axes in `Listing`:
1. `moderationStatus`: `draft | pending | changes_required | approved | rejected`
2. `publicationStatus`: `unpublished | published | hidden | archived | expired`
3. `availabilityStatus`: `available | reserved | sold | rented | out_of_stock | discontinued`
4. Admin override: `isAdminSuspended` (`Boolean`), `deletedAt` (`Timestamptz`).

## Visibility & Access Rules (Verified in Phase 2 & 2.1)
- **Live Public Listing** (`approved` + `published` + `!isAdminSuspended` + `deletedAt == null`): visible to Guests, Buyers, Owner, and Admins.
- **Non-Live / Draft / Pending / Rejected / Suspended / Deleted**: returns `404 NotFoundException` to Guests and non-owner Buyers (prevents IDOR and existence oracle); visible only to Owner (except deleted) and Admin.
- **Cache-Hit Security**: Every read performs a lightweight PK status + `updatedAt` check in PostgreSQL before serving cached Redis payloads.
- **Mutations**: Seller mutations (`PUT /universal-listings/:id/attributes`, `ListingsService`) enforce `listing.accountId === actorAccountId || isAdmin` and automatically invalidate `ule:listing:details:{id}`.
