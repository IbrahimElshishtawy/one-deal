# Deal One — Seller Property Workspace Flutter Implementation Report

## 1. Original Problems
- Navigating to **Edit Property** from `SellerListingDetailPage` resulted in a GoRouter 404.
- Dedicated **Property Media Management** and **Property Viewing Requests** screens were not implemented or registered in `app_router.dart`.
- `SellerEditListingPage` used a single flat form without organized sections, localized price formatting, or media delegation.
- The three-dot menu in `SellerListingDetailPage` exposed outdated/duplicate actions with low-contrast dark-mode colors.
- `/seller-center/*` subpaths were not explicitly guarded in `SessionRouteGuard.isProtectedPath`.

## 2. Confirmed Root Cause of 404
1. `SellerListingDetailPage._openEdit()` pushed `/seller-center/listings/${widget.listingId}/edit`, whereas `app_router.dart` only registered `/seller-center/my-listings/:id` and `/seller-center/my-listings/:id/edit`.
2. `/seller-center/listings/:listingId/media`, `/seller-center/listings/:listingId/viewings`, and `/seller-center/listings/:listingId/edit` were missing from `app_router.dart`.
3. `RouteNames` lacked segment normalization to strip leading/trailing slashes and prevent duplicate slashes.

## 3. Routes Added / Corrected
Registered under `/seller-center` in `deal one app/lib/app/app_router.dart` and normalized in `route_names.dart`:
- `/seller-center/listings/:listingId/media` (`seller_listing_media`)
- `/seller-center/listings/:listingId/viewings` (`seller_listing_viewings`, supports `?status=pending|confirmed|completed|cancelled`)
- `/seller-center/listings/:listingId/edit` (`seller_listing_workspace_edit`, supports `?resubmit=true`)
- Protected all `/seller-center/*` subroutes in `SessionRouteGuard.isProtectedPath`.

## 4. Screens Implemented
- **Implemented & Tested**: `SellerPropertyMediaPage` (`seller_property_media_page.dart`) — AppBar counter (`X/15`), smart progress banner (`< 6` images), responsive 2/3-column drag-and-drop reorderable grid with `#F59E0B` cover badge (`الغلاف / الرئيسية`), set-as-cover, delete with last-image confirmation, full-screen preview, multi-gallery/camera picker with max-15 enforcement, per-image upload states & retry via `mediaUploadProvider`, optional video/virtual tour URLs, persistent `حفظ التغييرات`, and unsaved-changes `PopScope` dialog.
- **Implemented & Tested**: `SellerPropertyViewingsPage` (`seller_property_viewings_page.dart`) — Listing-isolated viewing requests, property summary header, RTL status filter chips (`معلقة`, `مؤكدة`, `مكتملة`, `ملغاة`) with counts, status-specific actions (Accept, Suggest Time sheet, Reject sheet with reasons, Call/Chat/Complete with confirmation), dedicated empty states, and `+ موعد مفتوح` open viewing slot creation via `LiveViewingsRepository.createViewing`.
- **Implemented & Tested**: `SellerEditListingPage` (`seller_edit_listing_page.dart`) — Organized collapsible dark-mode sections (Basic Info with Arabic/English price formatting & negotiable/status toggles, Specifications & selectable amenities + description counter, Location with graceful missing-GPS handling, Media preview delegating to `/media`, Communication & Viewings toggles, and fixed `حفظ التعديلات` with dirty-state tracking).
- **Implemented**: `SellerListingDetailPage` integration — Smart banners navigate to `/media`, `/viewings?status=pending`, and `/edit`; three-dot menu cleaned up to the exact 4 approved actions (`إيقاف مؤقت`, `نسخ كمسودة`, `أرشفة`, `حذف`) with high-contrast dark-mode styling.

## 5. API Endpoints Reused
- `GET /seller-center/listings/:id` & `GET /seller-center/listings/:id/workspace`
- `PATCH /listings/:id` & `PATCH /listings/:id/publication-status`
- Media presigned upload + confirm via `MediaRepository` / `mediaUploadProvider`
- `GET /bookings?role=provider` & `PATCH /bookings/:id/status`
- `POST /viewings` (`LiveViewingsApiService.createViewing`)

## 6. Missing Backend Capabilities (Documented — Not Mocked)
- **Reschedule / Propose Alternate Viewing Time**: `PATCH /bookings/:id/status` does not expose a dedicated reschedule/proposal endpoint. The "اقتراح موعد آخر" sheet transparently informs the seller and routes to buyer chat.

## 7. Files Created & Modified
- Created: `deal one app/lib/features/seller_center/presentation/pages/seller_property_media_page.dart`
- Created: `deal one app/lib/features/seller_center/presentation/pages/seller_property_viewings_page.dart`
- Created: `deal one app/test/features/seller_center/property_workspace_screens_test.dart`
- Created: `docs/property_workspace_flutter_implementation_report.md`
- Modified: `deal one app/lib/app/app_router.dart`
- Modified: `deal one app/lib/core/routing/route_names.dart`
- Modified: `deal one app/lib/core/routing/route_guards.dart`
- Modified: `deal one app/lib/features/seller_center/presentation/pages/seller_edit_listing_page.dart`
- Modified: `deal one app/lib/features/seller_center/presentation/pages/seller_listing_detail_page.dart`

## 8. Tests Executed & Results
- `flutter analyze` on all 8 modified/created Dart files: **0 issues**.
- `flutter test test/features/seller_center/property_workspace_screens_test.dart`: **7 / 7 passed**.

## 9. Remaining Risks & Production Readiness
- **Ready for Production** for routing, media management, viewing management, and property editing.
- **Follow-up**: Add a backend `PATCH /bookings/:id/reschedule` endpoint when seller-proposed viewing rescheduling is prioritized.
