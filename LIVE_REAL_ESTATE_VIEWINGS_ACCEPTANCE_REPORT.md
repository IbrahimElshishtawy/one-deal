# Live Real Estate Property Viewings — Acceptance Report

**Project:** Deal One (`backend/`, `deal one app/`, `admin-web/`)  
**Date:** 2026-12-08  
**Scope:** End-to-end Production-Ready Live Real Estate Property Viewings System

---

## 1. Summary of What Was Implemented

1. **Database Schema & Safe Additive Migration (PostgreSQL + Prisma 5)**
   - Added `PropertyViewing` (`property_viewings`), `PropertyViewingBooking` (`property_viewing_bookings`), and `PropertyViewingReport` (`property_viewing_reports`) with real foreign keys linking `Listing` (`propertyId`), `User` (`sellerId`, `userId`, `reporterUserId`), and `Account` (`sellerAccountId`).
   - Enforced database-level integrity constraints:
     - `CHECK (capacity > 0)`
     - `CHECK (available_slots >= 0 AND available_slots <= capacity)`
     - `CHECK (ends_at > starts_at)`
     - `UNIQUE (viewing_id, user_id)` preventing duplicate bookings per user per viewing.
   - Applied migration `20261208000001_add_live_property_viewings` directly to local PostgreSQL (`prisma migrate deploy`) and regenerated Prisma Client.
   - **Rollback Plan:** Additive-only migration; rolling back requires only dropping the three newly created tables (`DROP TABLE property_viewing_reports, property_viewing_bookings, property_viewings;`).

2. **NestJS Backend (`backend/`)**
   - Created `ViewingsModule` (`ViewingsService`, `ViewingsController`, `SellerViewingsController`, `UserViewingsController`, `OptionalJwtAuthGuard`, DTOs, enums).
   - **Security & Ownership:**
     - Never trusts `sellerId` or `userId` from client payloads; always extracts actor identity from JWT (`@CurrentUser()`).
     - Verifies `user.sellerStatus === 'APPROVED'`, active verified `Account`, real-estate root category (`real-estate`), published + approved + available listing state, and account ownership/role (`owner | manager | lister`).
     - Enforces row-level `SELECT ... FOR UPDATE` inside `prisma.$transaction` on booking, booking cancellation, viewing update, and viewing cancellation to prevent race conditions and overbooking.
   - **Property Lifecycle Business Rules:**
     - Hooked `ListingsService.updateListingStatus`, `ListingsService.deleteListing`, and `ListingsService.updateAvailability` to automatically cancel active (`SCHEDULED`/`LIVE`) viewings when a property is deleted, unpublished, hidden, archived, expired, sold, rented, or discontinued, notifying the seller and all confirmed buyers.
   - **Notifications & Reminder Worker:**
     - Integrated transactional `OutboxEvent` (`PUSH_NOTIFICATION`) dispatches for: `VIEWING_CREATED`, `VIEWING_BOOKING_CONFIRMED`, `VIEWING_NEW_BOOKING`, `VIEWING_BOOKING_CANCELLED`, `VIEWING_BOOKING_CANCELLED_BY_BUYER`, `VIEWING_RESCHEDULED`, `VIEWING_CANCELLED`, `VIEWING_SUSPENDED`, and `VIEWING_REMINDER`.
     - Added `ViewingRemindersProcessor` registered in `WorkerModule` and `WorkerService` (BullMQ repeatable job `viewing-reminders` + Redis-locked interval fallback every 10 minutes).
   - **Honest Streaming Scope:**
     - No WebRTC/streaming SDK exists in Deal One; `LIVE_VIDEO` and `VIRTUAL_TOUR` support validated HTTPS `meetingUrl` + `meetingInstructions` without fabricating an in-app live broadcast engine.
   - **Admin APIs & Separate RBAC:**
     - Added `viewings.read` and `viewings.manage` to `ADMIN_PERMISSION_CATALOG`.
     - Added `AdminViewingsController` and `AdminViewingsService` under `AdminJwtAuthGuard` + `PermissionsGuard` (completely isolated from seller/user JWTs) with audit logging (`AuditLog`).

3. **Flutter Mobile App (`deal one app/`)**
   - Added `lib/features/live_viewings/` following existing Riverpod + GoRouter + Dio + `DealOneTokens` architecture with full RTL & Arabic/English support.
   - **12+ Reusable Independent Widgets:**
     - `ViewingHeaderWidget`
     - `ViewingSearchWidget`
     - `ViewingFilterWidget`
     - `ViewingCategoryTabsWidget`
     - `ViewingCardWidget` (with Hero animation on property image)
     - `ViewingStatusBadgeWidget` (with `AnimatedSwitcher`)
     - `ViewingDateTimeWidget`
     - `ViewingLocationWidget`
     - `ViewingSellerWidget`
     - `ViewingEmptyStateWidget`
     - `ViewingLoadingWidget`
     - `ViewingErrorWidget`
     - Plus `PropertyUpcomingViewingsSection` and `SellerViewingsTab`.
   - **Screens & State Management:**
     - `LivePropertyViewingsPage` (Initial, Loading, Success, Empty, Error, Refreshing states; search; filters for area, price, property type, viewing type, date range; tabs for Upcoming, Today, All, Completed, Cancelled; seller-gated "إضافة معاينة" CTA).
     - `ViewingDetailsPage` (Hero image, property summary, date/time, type, location, verified meeting/tour link launcher, attendance instructions, seller card, transactional Book/Cancel Booking, Contact Seller via real `ConversationsRepository`, Open Original Property preserving `propertyId`, Report Viewing).
     - `CreateEditViewingPage` (loads seller's own published real estate listings from `SellerCenterRepository`, auto-fills details, creates/updates via Backend API, syncs Riverpod state immediately).
     - `MyViewingBookingsPage` (lists buyer's bookings, statuses, navigation to viewing & property).
   - **App Integrations:**
     - Registered all routes in `RouteNames`, `SessionRouteGuard`, and `AppRouter`.
     - Embedded `PropertyUpcomingViewingsSection` in `RealEstateDetailsPage`.
     - Added `المعاينات الحية` entry in `RealEstateDrawer`.
     - Added `المعاينات` (`SellerViewingsTab`) tab in `SellerCenterPage` with KPIs, attendee list sheet, edit, cancel, and property navigation.

4. **Admin Dashboard (`admin-web/`)**
   - Built `ViewingsPage.tsx` at `/viewings` with KPI `StatCard`s, search & filters (status, viewing type), bookings & details modal, suspend-viewing confirmation with mandatory reason, and reports moderation tab (resolve + suspend / dismiss).
   - Wired route in `App.tsx`, sidebar navigation in `AppShell.tsx`, and Arabic/English labels in `I18nContext.tsx`.

---

## 2. Files Created & Modified

### Backend (`backend/`)
- **Modified:**
  - `backend/prisma/schema.prisma`
  - `backend/src/app.module.ts`
  - `backend/src/workers/worker.module.ts`
  - `backend/src/workers/worker.service.ts`
  - `backend/src/modules/listings/listings.module.ts`
  - `backend/src/modules/listings/listings.service.ts`
  - `backend/src/modules/admin-auth/constants/admin-permissions.constant.ts`
  - `backend/src/modules/admin-operations/admin-operations.module.ts`
- **Created:**
  - `backend/prisma/migrations/20261208000001_add_live_property_viewings/migration.sql`
  - `backend/src/modules/viewings/viewings.enums.ts`
  - `backend/src/modules/viewings/guards/optional-jwt-auth.guard.ts`
  - `backend/src/modules/viewings/dto/create-viewing.dto.ts`
  - `backend/src/modules/viewings/dto/update-viewing.dto.ts`
  - `backend/src/modules/viewings/dto/get-viewings-query.dto.ts`
  - `backend/src/modules/viewings/dto/booking-actions.dto.ts`
  - `backend/src/modules/viewings/viewings.service.ts`
  - `backend/src/modules/viewings/viewings.controller.ts`
  - `backend/src/modules/viewings/seller-viewings.controller.ts`
  - `backend/src/modules/viewings/user-viewings.controller.ts`
  - `backend/src/modules/viewings/viewings.module.ts`
  - `backend/src/modules/viewings/viewings.service.spec.ts`
  - `backend/src/workers/viewing-reminders.processor.ts`
  - `backend/src/modules/admin-operations/services/admin-viewings.service.ts`
  - `backend/src/modules/admin-operations/controllers/admin-viewings.controller.ts`

### Flutter Mobile App (`deal one app/`)
- **Modified:**
  - `deal one app/lib/core/network/api_endpoints.dart`
  - `deal one app/lib/core/routing/route_names.dart`
  - `deal one app/lib/core/routing/route_guards.dart`
  - `deal one app/lib/app/app_router.dart`
  - `deal one app/lib/features/real_estate/presentation/pages/real_estate_details_page.dart`
  - `deal one app/lib/features/seller_center/presentation/pages/seller_center_page.dart`
  - `deal one app/lib/core/navigation/drawer/config/categories/real_estate_drawer.dart`
- **Created:**
  - `deal one app/lib/features/live_viewings/domain/models/property_viewing_models.dart`
  - `deal one app/lib/features/live_viewings/data/services/live_viewings_api_service.dart`
  - `deal one app/lib/features/live_viewings/data/repositories/live_viewings_repository.dart`
  - `deal one app/lib/features/live_viewings/application/providers/live_viewings_providers.dart`
  - `deal one app/lib/features/live_viewings/presentation/widgets/viewing_header_widget.dart`
  - `deal one app/lib/features/live_viewings/presentation/widgets/viewing_search_widget.dart`
  - `deal one app/lib/features/live_viewings/presentation/widgets/viewing_filter_widget.dart`
  - `deal one app/lib/features/live_viewings/presentation/widgets/viewing_category_tabs_widget.dart`
  - `deal one app/lib/features/live_viewings/presentation/widgets/viewing_card_widget.dart`
  - `deal one app/lib/features/live_viewings/presentation/widgets/viewing_status_badge_widget.dart`
  - `deal one app/lib/features/live_viewings/presentation/widgets/viewing_date_time_widget.dart`
  - `deal one app/lib/features/live_viewings/presentation/widgets/viewing_location_widget.dart`
  - `deal one app/lib/features/live_viewings/presentation/widgets/viewing_seller_widget.dart`
  - `deal one app/lib/features/live_viewings/presentation/widgets/viewing_empty_state_widget.dart`
  - `deal one app/lib/features/live_viewings/presentation/widgets/viewing_loading_widget.dart`
  - `deal one app/lib/features/live_viewings/presentation/widgets/viewing_error_widget.dart`
  - `deal one app/lib/features/live_viewings/presentation/widgets/property_upcoming_viewings_section.dart`
  - `deal one app/lib/features/live_viewings/presentation/widgets/seller_viewings_tab.dart`
  - `deal one app/lib/features/live_viewings/presentation/screens/live_property_viewings_page.dart`
  - `deal one app/lib/features/live_viewings/presentation/screens/viewing_details_page.dart`
  - `deal one app/lib/features/live_viewings/presentation/screens/create_edit_viewing_page.dart`
  - `deal one app/lib/features/live_viewings/presentation/screens/my_viewing_bookings_page.dart`
  - `deal one app/test/features/live_viewings/live_viewings_test.dart`

### Admin Web (`admin-web/`)
- **Modified:**
  - `admin-web/src/App.tsx`
  - `admin-web/src/components/AppShell.tsx`
  - `admin-web/src/core/i18n/I18nContext.tsx`
- **Created:**
  - `admin-web/src/features/viewings/ViewingsPage.tsx`
  - `admin-web/src/tests/viewings.test.tsx`

---

## 3. API Endpoints Reference (`/api/v1`)

| Method | Path | Auth / Role | Purpose |
| --- | --- | --- | --- |
| `GET` | `/viewings` | Optional JWT | List viewings with search, timeframe tabs, filters, sorting, pagination |
| `GET` | `/viewings/:id` | Optional JWT | Viewing details + property + seller + `myBooking` + `isOwner` |
| `POST` | `/viewings` | Verified Seller (`CAN_CREATE_LISTING`) | Create viewing for owned published real estate property |
| `PATCH` | `/viewings/:id` | Owner Seller | Update viewing details/schedule/capacity/status + notify buyers |
| `DELETE` | `/viewings/:id` | Owner Seller | Cancel viewing + notify confirmed buyers |
| `POST` | `/viewings/:id/book` | Authenticated Buyer | Transactional slot booking (`FOR UPDATE`) |
| `DELETE` | `/viewings/:id/book` | Authenticated Buyer | Transactional booking cancellation & slot release |
| `GET` | `/viewings/:id/bookings` | Owner Seller | List attendees for a viewing |
| `POST` | `/viewings/:id/report` | Authenticated User | Submit moderation report for a viewing |
| `GET` | `/seller/viewings` | Verified Seller (`CAN_ACCESS_SELLER_DASHBOARD`) | Seller Center viewings list + KPI summary |
| `GET` | `/users/me/viewings` | Authenticated User | User's booked viewings list |
| `GET` | `/admin/viewings` | Admin (`viewings.read` / `listings.read`) | Admin oversight list of all viewings |
| `GET` | `/admin/viewings/stats` | Admin (`viewings.read` / `listings.read` / `analytics.read`) | Aggregated viewings KPIs & occupancy |
| `GET` | `/admin/viewings/:id` | Admin (`viewings.read` / `listings.read`) | Full viewing detail + bookings + reports |
| `PATCH` | `/admin/viewings/:id/suspend` | Admin (`viewings.manage` / `listings.hide`) | Suspend violating viewing + notify seller & buyers + AuditLog |
| `GET` | `/admin/viewings/reports` | Admin (`viewings.read` / `reports.read` / `listings.read`) | List viewing moderation reports |
| `PATCH` | `/admin/viewings/reports/:reportId/resolve` | Admin (`viewings.manage` / `reports.resolve` / `listings.hide`) | Resolve/dismiss report (optional viewing suspension) + AuditLog |

---

## 4. Verification & Test Results (Executed)

| Layer | Command | Result |
| --- | --- | --- |
| Prisma Schema & Migration | `cd backend && npx prisma validate && npx prisma migrate deploy && npx prisma generate` | **PASSED** (`20261208000001_add_live_property_viewings` applied, Prisma Client v5.22.0 generated) |
| Backend Unit Tests | `cd backend && npx jest src/modules/viewings/viewings.service.spec.ts` | **PASSED** (1 suite, **9/9 tests passed**: seller create, non-seller forbidden, other-seller property forbidden, transactional booking, duplicate booking 409, full capacity 409, cancel booking & slot restore, property unavailable auto-cancel, invalid time range) |
| Backend Build | `cd backend && npm run build` | **PASSED** (`nest build`, exit code 0) |
| Flutter Static Analysis | `cd "deal one app" && flutter analyze lib/features/live_viewings ...` | **PASSED** (`No issues found!`) |
| Flutter Live Viewings Tests | `cd "deal one app" && flutter test test/features/live_viewings/live_viewings_test.dart` | **PASSED** (**6/6 tests passed**: controller loading/success/empty/error states, `ViewingCardWidget`, `ViewingCategoryTabsWidget`, `ViewingStatusBadgeWidget`) |
| Flutter Seller Center Regression | `cd "deal one app" && flutter test test/features/seller_center/seller_center_test.dart` | **PASSED** (**4/4 tests passed**, zero regressions from adding 9th `Viewings` tab) |
| Admin Web Unit/Component Tests | `cd admin-web && npm test` | **PASSED** (5 test files, **11/11 tests passed**, including `src/tests/viewings.test.tsx`) |
| Admin Web Production Build | `cd admin-web && npm run build` | **PASSED** (`tsc -b && vite build`, exit code 0, built in 17.19s) |

---

## 5. Remaining Notes & What Was Not Verified Live

- **Verified:** Database migration against local PostgreSQL, Prisma Client generation, NestJS TypeScript build, `ViewingsService` Jest unit tests, Flutter static analysis (`0 issues`), Flutter unit/widget tests + Seller Center regression tests, Admin Web Vitest suite + TypeScript/Vite production build.
- **Not Executed Live in This Session:**
  - Live HTTP E2E tests against a running NestJS server + live Flutter emulator/device interactive run + Playwright browser click-through against a live `admin-web` dev server.
  - Note for local environments with HTTP proxy variables set: running `flutter test` required unsetting loopback proxy env vars (`NO_PROXY=127.0.0.1,localhost`).
