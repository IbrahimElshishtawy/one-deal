# Deal One — Engineering Services Buyer Drawer (Phase 1 Report)

**Date:** 2026-12-29  
**Branch:** `main` (base commit `4fdea35`)  
**Scope:** Phase 1 ONLY — Buyer Drawer Hub, Dedicated Engineering Buyer Routes, Auth Guards, Foundational Pages, and Automated Tests.

---

## 1. Drawer Before vs. After

| Aspect | Before Phase 1 | After Phase 1 |
|---|---|---|
| **Header Card** | User avatar, name, location selector, Amber CTA (no explicit mode/section badges) | User avatar, real profile name, **Buyer Mode badge (`وضع المشتري`)**, **Section badge (`الخدمات الهندسية`)**, saved location trigger, and Amber CTA (`انضم كمقدم خدمات هندسية`) |
| **Buyer Groups** | 4 groups, 11 items (missing Projects, Appointments, Budget, Library, Disputes, Security) | **5 structured groups, 17 Buyer items** + Deal One Navigation: `حسابي` (3), `إدارة التعاملات` (6), `إدارة مشاريعي` (2), `المساعدة والإعدادات` (5), `تبديل الوضع` (1) |
| **Bottom Sheet Fallbacks** | `عناويني ومواقعي` opened `LocationSelectorSheet`; `إعدادات القسم` opened `ProfileSettingsSheet` | Both now navigate to dedicated full pages (`RouteNames.engineeringSavedLocations`, `RouteNames.engineeringSettings`) |
| **Cross-Section Fallbacks** | `الاتفاقات والمستندات` → generic `buyerTransactionCenter`; `تقييماتي` → generic `myActivity`; `إعدادات الإشعارات` → `globalNotifications` | Every single Buyer item navigates to a dedicated `/home-services/buyer/*` section-isolated route |
| **Active State & UX** | No active route highlight | Active route highlighted in Amber (`isActive`), drawer auto-closes on navigation, `SafeArea` + scrollable `ListView` with bottom clearance, Seller tools strictly hidden in Buyer Mode |

---

## 2. All Buyer Drawer Items & Routes

| Group | Item (AR) | Route Path | Route Name | Auth Protected | Destination Type |
|---|---|---|---|---|---|
| **حسابي** | الملف الشخصي | `/home-services/buyer/profile` | `engineering_profile` | Yes | Reused (`ProfileScreen`) |
| **حسابي** | عناويني ومواقعي | `/home-services/buyer/locations` | `engineering_saved_locations` | Yes | Foundational (`EngineeringBuyerFoundationPage`) |
| **حسابي** | المفضلة | `/home-services/buyer/favorites` | `engineering_favorites` | Yes | Reused (`FavoritesScreen(scope: CategoryScope.services)`) |
| **إدارة التعاملات** | سجل التعاملات | `/home-services/buyer/transactions` | `engineering_transactions` | Yes | Reused (`BuyerTransactionCenterScreen`) |
| **إدارة التعاملات** | مشاريعي الهندسية | `/home-services/buyer/projects` | `engineering_projects` | Yes | Foundational (`EngineeringBuyerFoundationPage`) |
| **إدارة التعاملات** | المعاينات والمواعيد | `/home-services/buyer/appointments` | `engineering_appointments` | Yes | Reused (`EngineeringConsultationsPage`) |
| **إدارة التعاملات** | الاتفاقات والمستندات | `/home-services/buyer/documents` | `engineering_documents` | Yes | Foundational (`EngineeringBuyerFoundationPage`) |
| **إدارة التعاملات** | مقارنة الخدمات | `/home-services/buyer/comparison` | `engineering_comparison` | Yes | Reused (`ProductComparisonScreen`) |
| **إدارة التعاملات** | تقييماتي ومراجعاتي | `/home-services/buyer/reviews` | `engineering_reviews` | Yes | Foundational (`EngineeringBuyerFoundationPage`) |
| **إدارة مشاريعي** | ميزانية وتكاليف مشاريعي | `/home-services/buyer/projects/budget` (+ `?projectId=`) | `engineering_project_budget` | Yes | Foundational (`EngineeringBuyerFoundationPage`) |
| **إدارة مشاريعي** | مكتبتي الهندسية | `/home-services/buyer/projects/library` (+ `?projectId=`) | `engineering_project_library` | Yes | Foundational (`EngineeringBuyerFoundationPage`) |
| **المساعدة والإعدادات** | الدعم والمساعدة | `/home-services/buyer/support` | `engineering_support` | Yes | Reused (`HelpCenterPage`) |
| **المساعدة والإعدادات** | النزاعات والشكاوى | `/home-services/buyer/disputes` | `engineering_disputes` | Yes | Foundational (`EngineeringBuyerFoundationPage`) |
| **المساعدة والإعدادات** | إعدادات القسم | `/home-services/buyer/settings` | `engineering_settings` | Yes | Foundational (`EngineeringBuyerFoundationPage`) |
| **المساعدة والإعدادات** | إعدادات الإشعارات | `/home-services/buyer/notifications/settings` | `engineering_notification_settings` | Yes | Reused (`NotificationSettingsPage`) |
| **المساعدة والإعدادات** | الأمان والخصوصية | `/home-services/buyer/security` | `engineering_security` | Yes | Reused (`AccountSecurityPage`) |
| **تبديل الوضع** | التحويل إلى وضع البائع | `RouteNames.sectionOnboardingFor('services')` or `RouteNames.engineeringSellerDashboard` | — | Yes | Reused (RBAC-gated) |

---

## 3. Reused vs. New Foundational Screens

- **Reused Existing Screens (8):** `ProfileScreen`, `FavoritesScreen(scope: CategoryScope.services)`, `BuyerTransactionCenterScreen`, `EngineeringConsultationsPage`, `ProductComparisonScreen`, `HelpCenterPage`, `NotificationSettingsPage`, `AccountSecurityPage`.
- **New Non-Mocked Foundational Page (1 reusable widget backing 8 routes):** `EngineeringBuyerFoundationPage` (`deal one app/lib/features/services_engineering/presentation/pages/buyer/engineering_buyer_foundation_page.dart`) — zero fake data, RTL Dark M3, supports optional `projectId` deep-linking for Budget & Library.

---

## 4. Modified & Created Files (Phase 1)

- **Modified:**
  - `deal one app/lib/core/navigation/drawer/config/categories/services_drawer.dart`
  - `deal one app/lib/core/routing/route_names.dart`
  - `deal one app/lib/core/routing/route_guards.dart`
  - `deal one app/lib/app/app_router.dart`
  - `deal one app/lib/features/services_engineering/presentation/navigation/engineering_navigation_config.dart`
- **Created:**
  - `deal one app/lib/features/services_engineering/presentation/pages/buyer/engineering_buyer_foundation_page.dart`
  - `deal one app/test/features/services_engineering/services_buyer_drawer_phase1_test.dart`
  - `ENGINEERING_BUYER_PHASE_1_REPORT.md`
- **Preserved Untouched (4 pre-existing local modified files):**
  - `home_living_cart_screen.dart`, `checkout_sheet.dart`, `services_hero_sliver_app_bar.dart`, `space_planner_home_screen.dart`

---

## 5. Verification Results

- **`flutter analyze` (7 target files):** `No issues found! (ran in 3.9s)`
- **`flutter test` (`services_buyer_drawer_phase1_test.dart` + `engineering_services_navigation_test.dart`):** **19 / 19 passed (`All tests passed!`)**
  - Route registration & `SessionRouteGuard` auth protection for all 16 buyer routes
  - Deep-link `projectId` helpers for Budget & Library
  - Header Card badges, Amber CTA, and Seller-tool isolation in Buyer Mode
  - Tap verification for all 16 Buyer Drawer tiles
  - RTL & responsive rendering (`360x640` and `430x932`) with zero overflow exceptions
  - Existing Buyer/Seller bottom navigation & Seller Drawer tests (zero regressions)

---

## 6. Remaining Items (Scheduled for Subsequent Phases)

- Full CRUD + Google Maps for Saved Engineering Locations (**Phase 2**)
- 3-Tab Engineering Favorites (Services / Engineers / Offices) (**Phase 2**)
- Backend `sectionSlug=services` enforcement on Transactions, Document Center, Engineering Comparison & Reviews (**Phase 3**)
- Engineering Projects, Milestones, Budget, Library, Appointments, Support/Disputes, Section Settings, Onboarding & Admin (**Phases 4–11**)
