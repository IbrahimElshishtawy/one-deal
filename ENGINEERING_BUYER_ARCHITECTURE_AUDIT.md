# Deal One — Engineering Services Buyer Experience: Architecture Audit (Phase 0)

**Date:** 2026-12-29  
**Git Branch:** `main` (`origin/main` @ `4fdea35`)  
**Uncommitted Local Changes (Preserved Untouched):**
- `deal one app/lib/features/appliances_decor/presentation/screens/home_living_cart_screen.dart`
- `deal one app/lib/features/orders/presentation/widgets/checkout_sheet.dart`
- `deal one app/lib/features/services_engineering/presentation/widgets/services_hero_sliver_app_bar.dart`
- `deal one app/lib/features/space_planner/presentation/screens/space_planner_home_screen.dart`

---

## 1. Current Architecture Overview

Deal One is a **Modular Monolith** with three active surfaces:

| Layer | Stack | API / Data Boundary |
|---|---|---|
| **Mobile (`deal one app/`)** | Flutter + Riverpod + GoRouter + Dio + `material_ui` | Clean Architecture (`domain / data / application / presentation`) under `lib/features/*`, section slug `services` (`MapCategoryRegistry.servicesSlug`). |
| **Backend (`backend/`)** | NestJS 10 + Fastify + Prisma 5 + PostgreSQL + Redis + BullMQ | Global prefix `/api/v1`. 58+ feature modules including unified Transaction Center (`workflows`, `buyer-requests`, `offers`, `negotiations`, `agreements`, `transaction-payments`, `fulfillment`, `disputes`), `bookings`, `favorites`, `locations`, `support`, `notifications`, `section-memberships`, `seller-center`, `accounts`. |
| **Admin Web (`admin-web/`)** | React 18 + Vite + TypeScript + Tailwind + React Query + React Router + Vitest | 38 feature folders under `src/features/`, granular RBAC via `PermissionGate` & `ADMIN_PERMISSION_CATALOG`. |

### Key Architectural Finding: What Already Exists vs. What Is Missing
1. **Strong Shared Commerce Core (REUSE — DO NOT DUPLICATE):**
   - `CommerceTransaction`, `BuyerRequest`, `Offer`, `NegotiationThread`, `TransactionAgreement` (+ `AgreementVersion`, `AgreementAcceptance`), `TransactionPaymentIntent` (+ `TransactionPaymentAttempt`, `TransactionRefund`), `TransactionFulfillment`, `TransactionDispute` (+ `DisputeEvidence`, `DisputeMessage`), `SupportTicket`, `Favorite`, `ListingReview`, `ListingComparisonEvent`, `Booking`, `UserNotificationPreference`, `SellerApplication`, `SectionMembership`, `MembershipApplication`.
2. **Engineering Services Buyer Surface (PARTIAL → NEEDS COMPLETION):**
   - `EngineeringServicesShellPage` (5-tab Buyer / 5-tab Seller shell), `ServicesEngineeringHomePage`, `EngineeringBuyerRequestsPage`, `EngineeringConsultationsPage`, and `ServicesDrawer` already exist and are wired to real APIs (`GET /home/sections/services`, `GET /listings`, `myBuyerRequestsProvider`, `bookingsProvider`).
   - However, several Buyer Drawer items currently route to **generic cross-section screens** or **location picker sheets** instead of dedicated Engineering Buyer workflows (e.g., `عناويني ومواقعي` opens `showLocationSelectorSheet` instead of a Saved Engineering Locations manager; `الاتفاقات والمستندات` routes to generic `buyerTransactionCenter`; `تقييماتي ومراجعاتي` routes to generic `myActivity`; `إعدادات القسم` opens `showProfileSettingsSheet`).
3. **Engineering Projects & Dedicated Engineering Domain (MISSING):**
   - There is **no** `backend/src/modules/engineering-services/` module.
   - `model Project` in `schema.prisma` (line 605) is **Real Estate Developer Projects** (`under_construction`, `ready_to_move`, linked to `Area` & `Listing`) — **must NOT be overloaded**.
   - `model SpaceProject` (line 5990) is **Appliances & Decor Space Planner** — **must NOT be overloaded**.
   - Therefore, Engineering Projects (`EngineeringProject`, `EngineeringProjectMember`, `EngineeringProjectMilestone`, `EngineeringProjectBudget`, `EngineeringProjectExpense`, `EngineeringProjectFile`, `EngineeringAppointment`, `EngineeringBuyerPreference`, `EngineeringSavedLocation`) are a **net-new additive domain** that links cleanly to existing `CommerceTransaction`, `TransactionPaymentIntent`, `TransactionAgreement`, `Booking`, and `User`/`Account`.
4. **Admin Web Engineering Management (MISSING):**
   - `admin-web` has `/transactions/*`, `/verification`, `/support-tickets`, `/notifications`, `/navigation-experience`, `/categories`, `/roles`, and `/automotive-ops` (which touches `services.featured.manage`), but has **no dedicated Engineering Services Operations page** and **zero `engineering.*` RBAC permissions** in `ADMIN_PERMISSION_CATALOG`.

---

## 2. Flutter Screens Audit

Status Legend: `VERIFIED` | `PARTIAL` | `MISSING` | `BROKEN` | `NEEDS_REFACTOR`

| Screen / Component | Location | Exists | Design | Real API | Repo/Provider | Loading/Empty/Error | Nav | RTL | Tests | Status |
|---|---|---|---|---|---|---|---|---|---|---|
| **Engineering Services Shell (5-tab Buyer/Seller)** | `services_engineering/presentation/pages/engineering_services_shell_page.dart` | Yes | Dark M3 | N/A | `sectionNavigationConfigProvider` | N/A | Yes | Yes | Yes (`engineering_services_navigation_test.dart`) | **VERIFIED** |
| **Engineering Services Home** | `services_engineering/presentation/pages/services_engineering_home_page.dart` | Yes | Dark M3 | Yes (`GET /home/sections/services`, `GET /listings`) | `HomeServicesRepositoryImpl` | Yes (Shimmer/Empty/Retry) | Yes | Yes | Partial | **PARTIAL** |
| **Buyer Drawer (`ServicesDrawer`)** | `core/navigation/drawer/config/categories/services_drawer.dart` | Yes | Dark M3 | Partial (Profile, Location, Capabilities) | `userProfileProvider`, `accountCapabilitiesProvider` | Partial | Partial (several generic fallbacks) | Yes | Yes (nav test) | **NEEDS_REFACTOR** |
| **Service Discovery & Search** | `search/presentation/screens/search_screen.dart` (`lockRootCategory: true`) | Yes | Dark M3 | Yes | `SearchRepository` | Yes | Yes | Yes | Yes | **VERIFIED** |
| **Engineer / Office Profiles & Service Details** | `seller_profile/`, `listings/` | Yes | Shared | Yes | Shared | Yes | Yes | Yes | Shared | **PARTIAL** |
| **Buyer Requests (9 buckets)** | `services_engineering/presentation/pages/engineering_buyer_requests_page.dart` | Yes | Dark M3 | Yes (`myBuyerRequestsProvider`) | `TransactionCenterRepository` | Yes | Yes | Yes | Yes | **VERIFIED** |
| **Offers / Negotiations / Transaction Details** | `transactions/presentation/screens/buyer_transaction_center_screen.dart`, `request_offers_screen.dart`, `transaction_detail_screen.dart` | Yes | Shared | Yes (`/api/v1/workflows`, `/offers`, `/negotiations`, `/agreements`, `/transaction-payments`) | `TransactionCenterRepository` | Yes | Yes (needs `sectionSlug=services` isolation) | Yes | Shared | **PARTIAL** |
| **Chat / Conversations** | `conversations/presentation/pages/conversations_page.dart` (`sectionSlug: services`) | Yes | Shared | Yes | `ConversationsRepository` | Yes | Yes | Yes | Shared | **VERIFIED** |
| **Consultations / Appointments** | `services_engineering/presentation/pages/engineering_consultations_page.dart` | Yes | Dark M3 | Yes (`bookingsProvider`) | `BookingsRepository` | Yes | Yes | Yes | No | **PARTIAL** (lacks project link, double-booking guard, reschedule/report flow) |
| **Profile & Security / Sessions** | `accounts/`, `settings/presentation/pages/account_security_page.dart`, `active_sessions_page.dart` | Yes | Shared | Yes (`/users`, `/auth/sessions`) | Shared | Yes | Yes | Yes | Shared | **PARTIAL** (needs unified Engineering Buyer Profile entry) |
| **My Addresses & Engineering Locations** | None (Drawer opens `showLocationSelectorSheet`) | **No** | — | Missing CRUD API | — | — | — | — | No | **MISSING** |
| **Favorites (3-Tab: Services / Engineers / Offices)** | `favorites/presentation/screens/favorites_screen.dart` (generic) | Partial | Shared | Yes (`/favorites`) | `FavoritesRepository` | Yes | Generic | Yes | No | **PARTIAL** (needs 3-tab Engineering-scoped view) |
| **Agreements & Document Center** | None (Drawer routes to generic `buyerTransactionCenter`) | **No** | — | Agreements API exists; unified Buyer Document Center missing | — | — | — | — | No | **MISSING** |
| **Service / Engineer / Office / Offer Comparison** | `comparison/presentation/screens/product_comparison_screen.dart` (product-focused) | Partial | Shared | Partial (`ListingComparisonEvent`) | Shared | Partial | Generic | Yes | No | **PARTIAL** (needs Engineering fields + Offer comparison) |
| **My Ratings & Reviews** | None (Drawer routes to `myActivity`) | **No** | — | `ListingReview` exists; pending/submitted engineering reviews screen missing | — | — | — | — | No | **MISSING** |
| **Engineering Projects Center & Dashboard** | None (only Seller `engineering_seller_projects_page.dart` exists) | **No** | — | Missing | — | — | — | — | No | **MISSING** |
| **Project Milestones** | None | **No** | — | Missing | — | — | — | — | No | **MISSING** |
| **Project Budget & Costs** | None | **No** | — | Missing | — | — | — | — | No | **MISSING** |
| **Engineering Library (Project Files)** | None | **No** | — | Missing | — | — | — | — | No | **MISSING** |
| **Support & Help Center (Engineering-linked)** | `settings/presentation/pages/help_center_page.dart`, `support_ticket_page.dart` | Partial | Shared | Yes (`/support`) | Shared | Yes | Generic | Yes | Shared | **PARTIAL** (needs project/transaction linking & engineering categories) |
| **Dispute Center (Engineering-scoped)** | Inside `transaction_detail_screen.dart` | Partial | Shared | Yes (`/disputes`) | Shared | Partial | Indirect | Yes | No | **PARTIAL** (needs dedicated Buyer Dispute Center entry) |
| **Engineering Section Settings & Notification Prefs** | `settings/presentation/pages/notification_settings_page.dart` (global); Section settings missing | Partial | Shared | Global prefs exist; section-scoped prefs missing | Shared | Partial | Generic | Yes | No | **PARTIAL** |
| **Buyer → Seller Onboarding** | `seller_verification/presentation/pages/seller_verification_wizard_page.dart` & `sectionOnboardingFor('services')` | Yes | Shared | Yes (`/seller-applications`, `/membership-applications`) | Shared | Yes | Yes | Yes | Shared | **PARTIAL** (verify engineering-specific specialties, coverage, status tracking) |

---

## 3. Backend APIs & Modules Audit

| Domain | Existing Modules / Endpoints (`/api/v1/...`) | Status | Gaps to Address |
|---|---|---|---|
| **Transactions & Workflows** | `workflows`, `buyer-requests`, `offers`, `negotiations`, `agreements`, `transaction-payments`, `fulfillment`, `disputes` | **VERIFIED / PARTIAL** | Enforce `sectionSlug=services` filter on buyer lists; add unified Buyer Document Center aggregation endpoint; link transactions to `EngineeringProject`. |
| **Bookings / Appointments** | `bookings` (`/bookings`), `viewings` (`/viewings`) | **PARTIAL** | No `projectId` link, no DB-level double-booking constraint (`providerAccountId + scheduledAt` exclusion/unique guard inside serializable transaction), no inspection report attachment link to Project Library. |
| **Engineering Projects, Milestones, Members, Budget, Library** | **None** | **MISSING** | Create `backend/src/modules/engineering-services/` with full CRUD, ownership/member RBAC, milestone review workflow, change-order approval for budget, and signed/authorized file access. |
| **Engineering Saved Locations** | `locations` (governorates/cities lookup only); `OrderAddress` (orders only) | **MISSING** | Add `EngineeringSavedLocation` CRUD (`/engineering-services/locations`) with `lat/lng`, `locationType`, `isDefault`, notes. |
| **Engineering Buyer Preferences** | `UserNotificationPreference` (global) | **PARTIAL** | Add `EngineeringBuyerPreference` (`/engineering-services/preferences`) + enforce notification channel/category preferences in notification dispatch. |
| **Favorites** | `favorites` (`/favorites`) | **PARTIAL** | Verify/extend section isolation (`sectionSlug=services`) and entity-type filtering (service listing, engineer, office). |
| **Comparisons** | `ListingComparisonEvent` | **PARTIAL** | Add Engineering comparison endpoint supporting services, engineers, offices, and offers with real backend fields. |
| **Reviews** | `ListingReview` (in `listings`) | **PARTIAL** | Add buyer endpoints for `submitted` & `pending` reviews tied strictly to completed, owned `CommerceTransaction`s; prevent duplicates. |
| **Support & Disputes** | `support` (`/support`), `disputes` (`/disputes`) | **VERIFIED / PARTIAL** | Support optional `engineeringProjectId` metadata on tickets; enforce transaction ownership & eligibility on disputes. |
| **Buyer → Seller Onboarding** | `accounts/seller-application`, `section-memberships/membership-applications` | **VERIFIED / PARTIAL** | Verify full state machine (`DRAFT`, `SUBMITTED`, `UNDER_REVIEW`, `REQUIRES_CHANGES`, `APPROVED`, `REJECTED`, `SUSPENDED`) and engineering-specific metadata. |

---

## 4. Database Models & Missing Relations

### Existing Models to Reuse
- `User`, `Account`, `AccountMember`, `AccountVerification`, `SellerBusinessProfile`
- `SectionMembership`, `MembershipApplication`, `MembershipDocument`, `SellerApplication`
- `CommerceTransaction`, `BuyerRequest`, `Offer`, `OfferItem`, `NegotiationThread`, `NegotiationMessage`
- `TransactionAgreement`, `AgreementVersion`, `AgreementAcceptance`
- `TransactionPaymentIntent`, `TransactionPaymentAttempt`, `TransactionRefund`
- `TransactionFulfillment`, `TransactionDispute`, `DisputeEvidence`, `DisputeMessage`
- `Booking`, `Favorite`, `ListingReview`, `SupportTicket`, `Notification`, `UserNotificationPreference`, `AuditLog`

### New Additive Models Required (Additive Prisma Migrations Only)
1. `EngineeringSavedLocation` (`userId`, `label`, `locationType`, `address`, `latitude`, `longitude`, `placeId`, `governorateName`, `cityName`, `notes`, `isDefault`, timestamps)
2. `EngineeringProject` (`ownerUserId`, `name`, `projectType`, `description`, `savedLocationId?`, `address`, `latitude`, `longitude`, `propertyInfo` JSON, `startDate`, `expectedEndDate`, `status`, `coverImageUrl`, `originalBudget`, `approvedBudget`, `currency`, `deletedAt?`, timestamps)
3. `EngineeringProjectTransaction` (join table linking `EngineeringProject` ↔ `CommerceTransaction` with `@@unique([projectId, transactionId])`)
4. `EngineeringProjectMember` (`projectId`, `accountId`, `userId?`, `transactionId`, `role`, `permissions` JSON, `status` [INVITED/ACTIVE/REVOKED], timestamps) — **requires valid `transactionId` or accepted invitation**
5. `EngineeringProjectMilestone` (`projectId`, `transactionId?`, `assignedAccountId?`, `title`, `description`, `startDate`, `expectedEndDate`, `completedAt?`, `progressPercent`, `status`, `attachments` JSON, `notes`, `sortOrder`, timestamps)
6. `EngineeringProjectChangeOrder` / `EngineeringProjectExpense` (`projectId`, `transactionId?`, `milestoneId?`, `type` [ADDITIONAL_COST/VARIATION/EXPENSE], `amount`, `currency`, `reason`, `status` [PENDING_APPROVAL/APPROVED/REJECTED], `requestedByUserId`, `decidedByUserId?`, `decidedAt?`, timestamps)
7. `EngineeringProjectFile` (`projectId`, `milestoneId?`, `transactionId?`, `uploadedByUserId`, `category`, `title`, `fileUrl`, `mimeType`, `sizeBytes`, `version`, `visibility` [OWNER_ONLY/PROJECT_MEMBERS/SPECIFIC_TRANSACTION], timestamps)
8. `EngineeringAppointment` (`projectId?`, `transactionId?`, `buyerUserId`, `providerAccountId`, `listingId?`, `appointmentType`, `savedLocationId?`, `address`, `latitude`, `longitude`, `scheduledAt`, `durationMinutes`, `status`, `notes`, `reportFileId?`, `cancellationReason?`, timestamps + DB uniqueness/exclusion protection against double-booking)
9. `EngineeringBuyerPreference` (`userId @unique`, `preferredSpecialties` String[], `preferredServiceTypes` String[], `searchRadiusKm`, `providerVisibilityPrefs` JSON, `contactPrefs` JSON, `privacyPrefs` JSON, `notificationPrefs` JSON, timestamps)

---

## 5. Admin Web & RBAC Audit

- **Existing (Reusable):** `/transactions/*` (Workflows, Statuses, Agreements, Payments, Disputes), `/verification` & `/seller-permissions`, `/support-tickets`, `/notifications`, `/navigation-experience`, `/categories`, `/roles`, `/audit-logs`.
- **Missing:**
  - Dedicated **Engineering Operations** Admin module (`admin-web/src/features/engineering-ops/`) covering: Projects overview, Appointments/Inspections, Engineering Providers & Applications, Section Config (service types, specialties ordering, cancellation/review/attachment policies).
  - Granular RBAC permissions in `backend/src/modules/admin-auth/constants/admin-permissions.constant.ts`:
    - `engineering.projects.read`, `engineering.projects.manage`
    - `engineering.appointments.read`, `engineering.appointments.manage`
    - `engineering.providers.review`
    - `engineering.documents.read`
    - `engineering.disputes.manage`
    - `engineering.section_config.manage`

---

## 6. Security, Isolation & Performance Risks

1. **Cross-Section Data Leakage (HIGH):** `buyerTransactionCenter` and `favorites` currently allow viewing non-`services` items unless `sectionSlug=services` is enforced **on the Backend** as well as Flutter.
2. **IDOR on Documents & Project Files (HIGH):** Every project, milestone, budget, file, and appointment endpoint must validate `ownerUserId === req.user.id` OR active `EngineeringProjectMember` with matching permission.
3. **Double Booking Race Condition (MEDIUM-HIGH):** `Booking` has no DB-level uniqueness constraint on `(providerAccountId, scheduledAt)` for active statuses; `EngineeringAppointment` must use a Prisma `$transaction` + partial unique index / advisory lock.
4. **Unilateral Budget / Progress Tampering (MEDIUM):** Buyers must not directly mutate agreed contract values (`CommerceTransaction` / `TransactionAgreement`); additional costs must go through `EngineeringProjectChangeOrder` approval, and milestone completion must be audited.
5. **Unbounded Queries / N+1 (MEDIUM):** All new list endpoints (projects, milestones, files, appointments, transactions, documents) must enforce cursor/page pagination (`limit <= 50`) and indexed Prisma queries.

---

## 7. Phased Implementation Plan (Reuse / Complete / Create)

| Phase | Scope | Reuse | Complete | Create | Gate / Verification |
|---|---|---|---|---|---|
| **0 (Done)** | Architecture Audit | — | — | `ENGINEERING_BUYER_ARCHITECTURE_AUDIT.md` | User approval of audit & plan |
| **1** | Buyer Drawer & Navigation | `ServicesDrawer`, `EngineeringServicesShellPage` | Refactor Buyer Drawer (Header Card, 4 structured groups, RTL Dark M3, Amber Seller Onboarding CTA) | New routes in `RouteNames` & `AppRouter` | Flutter nav & drawer widget tests |
| **2** | Profile, Saved Locations & 3-Tab Favorites | `accounts`, `settings`, `favorites`, Google Maps | 3-tab Engineering Favorites (Services/Engineers/Offices), Profile/Security entry | `EngineeringSavedLocation` API + Flutter Addresses screen | Backend Jest + Flutter widget tests |
| **3** | Transactions, Documents, Comparison & Reviews | `workflows`, `offers`, `negotiations`, `agreements`, `transaction-payments`, `comparison`, `ListingReview` | Section-isolated Transaction History, Engineering Comparison, Reviews | Buyer Document Center API + Flutter screens | Backend Jest + Flutter tests |
| **4** | Engineering Projects & Milestones | `CommerceTransaction`, `Account` | Link Buyer Requests/Transactions to Projects | `EngineeringProject`, `EngineeringProjectMember`, `EngineeringProjectMilestone` (Prisma + NestJS + Flutter Dashboard) | Workflow A/B/C tests |
| **5** | Project Budget & Engineering Library | `TransactionPaymentIntent` | Aggregate Paid/Pending from existing payments | `EngineeringProjectChangeOrder`, `EngineeringProjectFile` (API + Flutter Budget & Library) | Financial & file auth tests |
| **6** | Appointments & Inspections | `Bookings`, `Notifications`, `AuditLog` | Upgrade `EngineeringConsultationsPage` | `EngineeringAppointment` with DB double-booking guard & report attachment | Concurrency & booking tests |
| **7** | Support, Disputes & Section Settings | `support`, `disputes`, `notifications` | Engineering-linked Support & Disputes, Notification prefs backend enforcement | `EngineeringBuyerPreference` API + Section Settings UI | Workflow G & pref tests |
| **8** | Buyer → Seller Onboarding | `seller_verification`, `section-memberships` | Wire Amber CTA to full Engineering Onboarding & status tracking | Engineering specialty/coverage step if missing | Workflow H E2E test |
| **9** | Admin Dashboard & RBAC | `admin-auth`, `transactions`, `verification` | Add `engineering.*` permissions to `ADMIN_PERMISSION_CATALOG` | `admin-web/src/features/engineering-ops/` | Admin Vitest + `npm run build` |
| **10** | Security & Section Isolation | `backend_tests/security/` | Enforce backend `sectionSlug=services` & ownership checks | IDOR, BOLA, double-booking, cross-section security tests | Pytest security suite |
| **11** | E2E & Production Acceptance | All suites | Run Backend Jest, Flutter analyze/test, Admin build/test | Final reports (`IMPLEMENTATION_PLAN`, `WORKFLOW_SPEC`, `API_CONTRACTS`, `DATABASE_DESIGN`, `SECURITY_REPORT`, `TEST_REPORT`, `FINAL_ACCEPTANCE`) | All checks green |
