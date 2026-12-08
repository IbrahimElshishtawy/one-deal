# Seller Listings Management Center ("المنشورات – My Listings") — Final Acceptance Report

**Project:** Deal One  
**Date:** 2026-12-08  
**Scope:** End-to-End Seller Listings Management System across NestJS Backend (`backend/`), PostgreSQL/Prisma (`backend/prisma/`), Admin Dashboard (`admin-web/`), and Flutter Mobile App (`deal one app/`).

---

## 1. Architecture Audit (Phase 1)

The existing repository already operated on a modular monolith (`backend/`), React 18 + Vite SPA (`admin-web/`), and Flutter + Riverpod + GoRouter + Dio mobile app (`deal one app/`).  
Listings use an **orthogonal 3-axis lifecycle**:
- **Moderation Axis (`moderationStatus`)**: `draft | pending | changes_required | approved | rejected`
- **Publication Axis (`publicationStatus`)**: `unpublished | published | hidden | archived | expired`
- **Availability Axis (`availabilityStatus`)**: `available | reserved | sold | rented | out_of_stock | discontinued`

Instead of duplicating the listings module, we extended and hardened the canonical `listings/`, `seller-center/`, and `admin-operations/` modules in `backend/`, `ListingsPage.tsx` in `admin-web/`, and `lib/features/seller_center/` in `deal one app/`.

---

## 2. Previous Issues Identified & Resolved

1. **Admin Suspension Bypass Vulnerability**: `Listing` previously had no distinction between seller-initiated pause (`hidden`) and admin-initiated suspension (`PATCH /admin/listings/:id/hide`), allowing sellers to reactivate admin-hidden violating listings.
2. **Broken `status=paused` Filter**: `GET /seller-center/listings?status=paused` previously fell through to `publicationStatus = 'paused'` and returned 0 results.
3. **Missing Seller Detail Endpoint**: `GET /listings/:id` returned `404` for drafts, pending, rejected, paused, and archived listings, leaving sellers unable to inspect or fully edit non-published ads.
4. **Broken `ListingsService.updateListing`**: Previously attempted to write to a non-existent `condition` column on `Listing`, ignored existing media preservation on edits, and checked only `ownerUserId` (blocking authorized `AccountMember` managers/listers).
5. **Stale Seller Stats Cache & Incomplete Metrics**: Mutations in `ListingsService` and `AdminMarketplaceService` did not invalidate `seller:ads:stats:${userId}`, and stats omitted `sold`, `changesRequired`, and `adminSuspended`.
6. **Admin Moderation Sync Gaps**: `AdminMarketplaceService.transitionListing` did not write to `ListingModerationHistory`, did not notify sellers, and `admin-web` did not display `rejectionReason`, `moderationNotes`, `staff`, or require a reason when suspending/hiding a listing.
7. **Flutter Edit, Navigation & State Loss Gaps**:
   - Editing was limited to a 3-field bottom sheet (`title`, `price`, `description`) with no image management.
   - `SellerAdsTab` lacked `AutomaticKeepAliveClientMixin` and used `.autoDispose`, resetting scroll, search, and filters on tab switch or detail navigation.
   - `mediaUploadProvider` leaked uploaded images across listing creation sessions.

---

## 3. New Design & Architecture

- **Single Source of Truth**: All listing counts, filters, sorting, pagination, allowed actions, and completeness scores are computed server-side in `SellerCenterService` and `listings-state-machine.ts`.
- **State Preservation**: `SellerAdsTab` uses `AutomaticKeepAliveClientMixin`, `myAdsControllerProvider` is kept alive per authenticated user session (`sessionProvider`), and Seller Detail/Edit routes live under Branch 4 (`/seller-center/my-listings/:id` and `/seller-center/my-listings/:id/edit`) so back-navigation preserves filters, search, and scroll position.
- **No Mock Data**: Every statistic, card metric, moderation history record, interested buyer list, and action is backed by live backend APIs.

---

## 4. New & Upgraded Flutter Widgets (Phase 4 & 5)

All UI components are independent, reusable, testable, and decoupled from API calls (`lib/features/seller_center/presentation/widgets/my_ads/`):

| Widget | File | Responsibility |
| --- | --- | --- |
| `SellerListingsHeaderWidget` | `seller_listings_header_widget.dart` | Header, total server badge, refresh, bulk select toggle, Create CTA |
| `ListingStatisticsWidget` & `ListingStatCardWidget` | `listing_statistics_widget.dart` | Real server-side KPI strip (Total, Active, Pending, Rejected, Paused, Sold, Expired, Drafts) |
| `ListingSearchWidget` | `listing_search_widget.dart` | Debounced search across title, ID, category, and city/location |
| `ListingStatusFilterWidget` | `listing_status_filter_widget.dart` | Status filter chips with real server-side counts |
| `ListingCategoryFilterWidget` | `listing_category_filter_widget.dart` | Category, Price Range, Creation Date, and Expiration Date modal filter sheet |
| `ListingSortWidget` | `listing_sort_widget.dart` | Sort menu (Newest, Oldest, Highest/Lowest Price, Most Viewed, Recently Updated) |
| `ListingListWidget` | `listing_list_widget.dart` | Paginated Sliver list + pagination footer |
| `ListingCardWidget` | `listing_card_widget.dart` | Composed listing card with rejection/suspension banner and dates |
| `ListingImageWidget` | `listing_card_parts.dart` | Cover thumbnail + photo count badge |
| `ListingTitleWidget` | `listing_card_parts.dart` | Title, parent › subcategory breadcrumb, and city/location |
| `ListingPriceWidget` | `listing_card_parts.dart` | Formatted price + currency |
| `ListingStatusBadgeWidget` | `listing_card_parts.dart` | Color-coded badge for all statuses including `Admin Suspended` |
| `ListingMetricsWidget` | `listing_card_parts.dart` | Views, favorites, inquiries, and data completeness percentage |
| `ListingActionsWidget` | `listing_card_parts.dart` | Uncluttered overflow trigger + busy indicator |
| `ListingEmptyStateWidget` | `listing_states_widgets.dart` | Context-aware empty state with Reset Filters or Create First Listing CTA |
| `ListingLoadingWidget` | `listing_states_widgets.dart` | Skeleton loading cards |
| `ListingErrorWidget` | `listing_states_widgets.dart` | Network/API error state with Retry action |
| `ListingPaginationWidget` | `listing_states_widgets.dart` | Server-side pagination progress & Load More trigger |
| `DeleteListingConfirmationWidget` | `delete_listing_confirmation_widget.dart` | Clear soft-delete confirmation explaining history preservation |
| `ListingActionBottomSheetWidget` | `listing_action_bottom_sheet_widget.dart` | Bottom sheet displaying ONLY actions permitted for current status |

**Pages & Orchestration**:
- `SellerListingDetailPage` (`presentation/pages/seller_listing_detail_page.dart`) — Works for all listing statuses via `GET /seller-center/listings/:id`.
- `SellerEditListingPage` (`presentation/pages/seller_edit_listing_page.dart`) — Full edit flow with existing image preservation, photo removal, new photo upload (`MediaPickerUploadSection`), validation, and save/resubmit.
- `SellerListingActionHandler` (`presentation/controllers/seller_listing_action_handler.dart`) — Centralized confirmation dialogs, backend calls, interested buyers sheet, and snackbar feedback.

---

## 5. Backend APIs (Phase 9)

All existing `/api/v1/listings/*` contracts were preserved while extending `/api/v1/seller-center/listings*`:

- `GET /api/v1/seller-center/listings` — Full server-side pagination, search (title, UUID, category, city/governorate/area), filters (`status`, `availability`, `categoryId`, `categorySlug`, `subcategoryId`, `minPrice`, `maxPrice`, `createdFrom`, `createdTo`, `expiresBefore`), sorting (`newest`, `oldest`, `recently_updated`, `highest_price`, `lowest_price`, `most_viewed`, `least_viewed`), `allowedActions`, and `completenessScore`.
- `GET /api/v1/seller-center/listings/stats` — Authoritative server-side counts across all seller listings (`all`, `published`, `pending`, `draft`, `rejected`, `changesRequired`, `paused`, `sold`, `expired`, `archived`, `adminSuspended`) with immediate Redis cache invalidation on mutations.
- `GET /api/v1/seller-center/listings/:id` — Full seller-owned listing details across all statuses, including full `media[]`, attributes, engagement counts, viewings count, moderation history, and `allowedActions`.
- `PATCH /api/v1/seller-center/listings/:id` — Delegates to `ListingsService.updateListing` (fixes `condition` JSONB storage, preserves existing media keys while validating new uploads, enforces re-moderation on published edits).
- `PATCH /api/v1/seller-center/listings/:id/status` — Delegates to `ListingsService.updateListingStatus` with centralized state machine & admin suspension block.
- `PATCH /api/v1/seller-center/listings/:id/availability` — Delegates to `ListingsService.updateAvailability` (supports `available | reserved | sold | rented | out_of_stock | discontinued`, validates availability state machine, cancels active `PropertyViewing`s).
- `POST /api/v1/seller-center/listings/:id/renew` — Blocks admin-suspended and non-publishable listings, extends `expiresAt`, logs `AuditLog`, sends notification, invalidates feed & stats caches.
- `POST /api/v1/seller-center/listings/bulk` — Supports `archive`, `delete_drafts`, `pause`, and `resume` with per-item ownership & suspension validation.
- `DELETE /api/v1/seller-center/listings/:id` — Soft-deletes (`deletedAt` + `archived`), cancels active viewings, preserves conversations/bookings, logs `AuditLog`.

---

## 6. Database Changes (Phase 11)

- **Schema**: `backend/prisma/schema.prisma` (`Listing` model)
- **Migration**: `backend/prisma/migrations/20261208000003_add_seller_listing_management_fields/migration.sql`
  - Added additive nullable/default columns:
    - `is_admin_suspended BOOLEAN NOT NULL DEFAULT false`
    - `admin_suspension_reason TEXT`
    - `admin_suspended_at TIMESTAMPTZ`
  - Added composite indexes for frequent seller queries:
    - `idx_listings_account_active_created (account_id, deleted_at, created_at DESC)`
    - `idx_listings_account_category (account_id, category_id, deleted_at)`
    - `idx_listings_account_availability (account_id, availability_status, deleted_at)`
- **Rollback Plan**: Drop the 3 indexes and `ALTER TABLE "listings" DROP COLUMN IF EXISTS "is_admin_suspended", "admin_suspension_reason", "admin_suspended_at"` without affecting existing listing records.

---

## 7. Status Lifecycle & Seller vs. Admin Separation (Phase 3)

Centralized in `backend/src/modules/listings/listings-state-machine.ts` (`assertValidModerationTransition`, `assertValidPublicationTransition`, `assertValidAvailabilityTransition`, `assertCanPublish`, `computeSellerAllowedActions`):
- `DRAFT` → `PENDING_REVIEW` (`submit`)
- `PENDING_REVIEW` → `APPROVED` / `REJECTED` / `CHANGES_REQUIRED` (Admin only)
- `APPROVED + PUBLISHED` → `PAUSED (HIDDEN)` / `SOLD` / `RENTED` / `ARCHIVED`
- `PAUSED (HIDDEN)` → `ACTIVE (PUBLISHED)` **only if `isAdminSuspended == false`**
- `REJECTED` / `CHANGES_REQUIRED` → Edit → `PENDING_REVIEW` (never direct publish)
- `EXPIRED` → `ACTIVE (PUBLISHED)` via Renew **only if `approved`, not `sold/discontinued`, and not `isAdminSuspended`**
- `ADMIN_SUSPENDED` → Locked from seller edit, resume, renew, and submit until Admin calls `PATCH /admin/listings/:id/restore` or `approve`.

---

## 8. Admin Integration (Phase 10)

- **`backend/src/modules/admin-operations/services/admin-marketplace.service.ts`**:
  - Admin `hide` sets `isAdminSuspended = true`, `adminSuspensionReason`, and `adminSuspendedAt`.
  - Admin `restore` / `approve` clears the admin suspension flags.
  - Synchronizes `ListingModerationHistory`, `ModerationLog`, `AuditLog`, seller in-app `Notification`, and invalidates `seller:ads:stats:${ownerUserId}`.
- **`admin-web/src/features/listings/ListingsPage.tsx` & `admin-web/src/components/ui.tsx`**:
  - Added status badge styling for `changes_required`, `paused`, `available`, `reserved`, `sold`, `rented`, `expired`, `admin_suspended`.
  - Added `changes_required`, `draft`, `unpublished`, `expired` filter options and `?q=` URL search param support.
  - Required explicit reason text when Admin suspends/hides a listing.
  - Rendered `rejectionReason`, `adminSuspensionReason`, `moderationNotes`, full Seller Account & Owner details, `staff.fullName`, `reasonCode`, and mutation error banners.

---

## 9. Security Checks

- **No Client-Trusted `sellerId`**: Every seller endpoint extracts `user.id` strictly from `JwtAuthGuard` (`@CurrentUser()`) and resolves authorized accounts via `getAuthorizedSellerAccountIds(userId)` / `assertSellerCanManageListing`.
- **BOLA / IDOR Protection**: Cross-seller reads (`getSellerListingDetail`, `getListingAnalytics`) return `404 NotFoundException`; cross-seller mutations return `403 ForbiddenException`.
- **Media Ownership Protection**: `updateListing` verifies every submitted `mediaKey` either belongs to `/${userId}/` or already exists on that listing's `ListingMedia`.
- **Admin Authority Enforcement**: Sellers cannot reactivate, edit, or renew admin-suspended listings (`403 ForbiddenException`).

---

## 10. Verification & Test Results (Phase 14)

All verification suites were executed fresh after final edits:

| Layer | Command | Result |
| --- | --- | --- |
| **Prisma** | `npx prisma validate && npx prisma generate` | Valid schema & Prisma Client v5.22.0 generated |
| **Backend Build** | `npm run build` (`backend/`) | Passed (0 errors) |
| **Backend Unit Tests** | `npx jest src/modules/listings/ src/modules/seller-center/` | **4 suites, 39/39 tests passed** |
| **Admin Web Build** | `npm run build` (`tsc -b && vite build`) | Passed (0 TypeScript/Vite errors) |
| **Admin Web Tests** | `npm test` (`vitest run`) | **6 files, 12/12 tests passed** |
| **Flutter Static Analysis** | `flutter analyze lib/features/seller_center ...` | **No issues found (0 errors, 0 warnings, 0 infos)** |
| **Flutter Unit & Widget Tests** | `flutter test test/features/seller_center/` | **4 files, 26/26 tests passed** |

---

## 11. Remaining Notes / Operational Follow-ups

1. **Apply Migration to Target DB**: Run `npx prisma migrate deploy` against your local/staging PostgreSQL database when bringing up the environment so the 3 new columns and 3 new indexes in `20261208000003_add_seller_listing_management_fields` are applied.
2. **Legacy `SellerManagementPage`**: `/seller/:categorySlug/:mode` remains untouched for backward compatibility with legacy entry points; all Seller Center traffic uses the upgraded `SellerAdsTab` + `SellerListingDetailPage` + `SellerEditListingPage`.
3. **Full Live E2E Testing**: Running `backend_tests/` Pytest security/functional suites requires a live running PostgreSQL + Redis + NestJS backend instance.
