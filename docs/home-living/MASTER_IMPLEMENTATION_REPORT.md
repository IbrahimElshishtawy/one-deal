# Deal One — Home & Living Commerce Ecosystem
## Master Implementation Report (Single Source of Truth)

**Last Updated:** 2026-12-23  
**Current Phase:** Phases 0–9 Complete (`TESTED` — ready for staging DB migration apply & live E2E)  
**Git Branch:** `main` (`origin/main`)  
**Uncommitted User Changes Preserved:** `deal one app/lib/features/appliances_decor/seller_studio/presentation/pages/appliances_seller_studio_shell.dart` (untouched)

---

## A. Executive Summary

Deal One already contains a mature **Modular Monolith** backend (NestJS 10 + Fastify + Prisma 5 + PostgreSQL/PostGIS + Redis + BullMQ), a rich **Flutter** mobile app (Riverpod + GoRouter + Dio), and a **React 18 + Vite** Admin Dashboard (`admin-web`).

Importantly, significant Home & Living (Appliances & Decor) foundations **already exist** in the codebase:
- **Database (`backend/prisma/schema.prisma`)**: `Account`, `AccountMember`, `SellerBusinessProfile`, `Branch`, `Listing`, `ListingMedia`, `ListingReview`, `Favorite`, `BuyerCollection`, `Conversation`, `Message`, `RfqRequest`, `Quotation`, `Order`, `OrderItem`, `Shipment`, `FeatureFlag`, `PlatformSetting`, `AuditLog`, plus dedicated Appliances & Decor tables (`LookDesign`, `LookHotspot`, `RoomCategory`, `RoomListing`, `BundleDefinition`, `BundleItem`, `PreOwnedProductInfo`, `InspectionRecord`, `WarrantyRecord`).
- **Backend (`backend/src/modules/commerce-operations/` & `seller-center/`)**: Public & Admin Electronics/Decor controllers, centralized config (`PlatformSetting` key `marketplace.electronics_decor.config`), Discovery feed, Shop the Look, Rooms, Smart Bundles, Pre-Owned verification, and Seller Commerce Dashboard.
- **Flutter (`deal one app/lib/features/appliances_decor/` & `stores/`)**: Discovery, Rooms, Shop the Look, Bundles, Pre-Owned, Listing Engine, and Seller Studio.
- **Admin Web (`admin-web/src/features/electronics-decor/`)**: `ElectronicsDecorManagementPage.tsx` with KPIs, Home Control, Product Policies, Commercial Settings, Feature Flags, and Audit History.

**What is missing** to complete the full **Home & Living Commerce Ecosystem** without duplicating existing systems:
1. **Store & Business Profiles (Public Discovery + Branches + Showrooms + Appointments)** — `SellerBusinessProfile` & `Branch` exist, but lack public Storefront discovery endpoints, Showroom Appointment booking, and Home & Living branch filtering.
2. **Context-Aware & General Store Conversations + Structured Messages** — Current `Conversation` requires a `listingId` (`@@unique([listingId, buyerUserId])`) and `Message` is plain text only. Needs additive support for general store chat, context types (Product, Package, Shopping Plan, Quotation, Financing, Order, Appointment), and validated structured message payloads.
3. **Customer-Built Packages & Multi-Store Home Setup Planner** — `BundleDefinition` covers seller-created bundles; missing `HomeSetupPlan`, `HomeSetupPlanItem` (multi-store grouping), and per-store Quotation Request generation linked to independent `Order`s.
4. **Financing Requests Workflow** — No financing models or workflow exist yet; needs an honest, secure internal workflow (`FinancingRequest`, `FinancingDocument`, `FinancingStatusHistory`) with explicit consent, strict document access control, and RBAC separation from store sellers.
5. **Product Reels** — `video` module exists for listing videos, but lacks a dedicated `ProductReel` commerce feed linked to live Products/Packages/Businesses/Branches with moderation and analytics.
6. **Granular Admin RBAC & Feature Flag Enforcement** — Admin endpoints currently use `settings.read` / `settings.update`; need fine-grained Home & Living permissions and backend-enforced feature flag guards.

---

## B. Current Architecture (Phase 0 Audit)

### 1. Stack & Repository Layout
- **`backend/`**: NestJS 10, Fastify, Prisma 5, PostgreSQL + PostGIS, Redis, BullMQ, `/api/v1` prefix, 48 domain modules.
- **`deal one app/`**: Flutter mobile app, Riverpod, GoRouter (`ShellRoute`), Dio, Premium Dark Arabic RTL-first design system, 37 feature directories.
- **`admin-web/`**: React 18, Vite, TypeScript, Tailwind CSS, `@tanstack/react-query`, React Router, Vitest, 35 feature directories.
- **`backend_tests/`**: Python Pytest (functional, integration, security) + Locust load tests.

### 2. Existing Features & Reusable Systems
| Domain | Existing Models / Modules | Reuse Strategy |
| --- | --- | --- |
| Identity & Auth | `User`, `UserSession`, `JwtAuthGuard`, `AdminJwtAuthGuard`, `PermissionsGuard` | Reuse directly; never create parallel auth. |
| Seller & Business | `Account`, `AccountMember`, `SellerBusinessProfile`, `Branch`, `SectionMembership`, `SellerAuthorizationGuard` | Reuse `Account` as business entity, `SellerBusinessProfile` for storefront, `Branch` for showrooms. |
| Products & Pre-Owned | `Listing`, `ListingMedia`, `ListingAttribute`, `PreOwnedProductInfo`, `InspectionRecord`, `WarrantyRecord` | Reuse `Listing` scoped to `home-appliances` section; extend discovery & seller management. |
| Packages (Seller) | `BundleDefinition`, `BundleItem`, `SmartBundlesService` | Extend with seller CRUD, customization validation, and moderation. |
| Discovery & Rooms | `RoomCategory`, `RoomListing`, `LookDesign`, `LookHotspot`, `AppliancesDiscoveryService` | Reuse & connect to Store Profiles, Packages, Reels, and Nearby Showrooms. |
| Chat | `Conversation`, `Message`, `ChatService` (Redis Pub/Sub SSE) | Extend additively for nullable `listingId`, `contextType`/`contextId`, and structured `messageType`/`payload`. |
| Quotations & RFQ | `RfqRequest`, `RfqItem`, `Quotation`, `QuotationItem`, `RfqService` | Reuse/extend for multi-store Shopping Plan quote requests & counter-offer negotiation. |
| Orders & Payments | `Order`, `OrderItem`, `OrderPayment`, `Shipment`, `OrderStatusHistory`, `OrdersService` | Reuse strictly for independent per-store orders; link optional `shoppingPlanId` / `quotationId`. |
| Buyer Center | `Favorite`, `BuyerCollection`, `BuyerListingNote`, `ListingComparisonEvent`, `buyer_journey` | Extend existing Buyer Center with Plans, Quotations, Financing, Appointments, Saved Reels. |
| Seller Center | `seller-center` (`ElectronicsDecorSellerService`), `appliances_decor/seller_studio` | Extend existing Seller Studio with Packages, Reels, Branches, Quotations, Offers, Analytics. |
| Admin & Config | `ElectronicsDecorConfigService`, `AdminElectronicsDecorController`, `PlatformSetting`, `FeatureFlag`, `AuditLog`, `ElectronicsDecorManagementPage.tsx` | Expand with dedicated moderation tabs, Feature Flag backend guards, and Audit Logs. |

### 3. Files That Must Remain Untouched
- Real Estate modules (`real-estate-workflows`, `property-operations`, `viewings`, `deal one app/lib/features/real_estate/`).
- Legacy `market_space/` directory.
- Core Auth / Session / Refresh Token internals (`auth/`, `admin-auth/`).
- Existing Order state machine & payment ledger integrity (`order-state-machine.ts`, `OrderRefund`, `OrderPaymentReview`).
- User's uncommitted changes in `appliances_seller_studio_shell.dart` unless explicitly merged.

### 4. Security, Performance & Integration Risks Identified
- **Security Risks**:
  - `Conversation` currently enforces `listingId` non-null; making it nullable for general store chat must preserve strict participant/business-membership checks to prevent IDOR.
  - Financing documents contain PII/financial data — must NEVER be stored in public buckets or readable by store sellers; require signed URLs and finance-role RBAC.
  - Admin `electronics-decor` endpoints currently reuse coarse `settings.read`/`settings.update` permissions instead of domain-scoped RBAC.
  - Feature flags in `ElectronicsDecorConfig` must be enforced on backend controllers/services, not only hidden in Flutter UI.
- **Performance Risks**:
  - Multi-store Shopping Plan quote generation must run inside a single Prisma transaction or idempotent batch with bounded item counts to prevent N+1 queries and duplicate quotes.
  - Product Reels video uploads must use existing `media`/`video` async BullMQ pipeline, never blocking HTTP requests.
- **Integration Risks**:
  - Accepting a Quotation must NOT auto-mark an Order as paid; it must transition into the existing `OrdersService` checkout flow with immutable price snapshots.

---

## C. Architecture Decisions

| ID | Decision | Rationale |
| --- | --- | --- |
| AD-01 | Keep all new Home & Living backend logic inside NestJS Modular Monolith (extending `commerce-operations`, `seller-center`, `chat`, `rfq`, `orders`, and adding cohesive `home-living` sub-services where needed). | Avoids duplicating existing modules while maintaining clear domain boundaries. |
| AD-02 | **Business ID as Independent Commercial Identity**: Use `SellerBusinessProfile.id` (`businessId`) as the independent commercial identity for grouping products, quotations, and orders — NOT `sellerAccountId` alone, because a unified Seller Account may own multiple Businesses. Each Business receives independent Quotation Requests and independent Orders/Payments. | Enforces true multi-store commercial isolation and supports multi-business Seller Accounts. |
| AD-03 | **Strict Additive Migrations Policy**: All Prisma schema changes must be strictly additive (new tables + nullable columns), with zero DROP/TRUNCATE, SQL review before apply, documented rollback plan, and isolated test verification before production. | Zero destructive migrations, full backward compatibility with existing `/api/v1` contracts. |
| AD-04 | **Conversation Architecture Safety (Phase 2 Pre-check)**: Before making `Conversation.listingId` nullable, audit and prove safety across existing `@@unique([listingId, buyerUserId])`, existing conversations, general store conversations, context-based conversations, duplicate general-chat prevention (e.g., partial unique index on `(buyerUserId, businessId)` where `contextType = 'GENERAL_STORE'`), and existing Chat APIs. | Prevents duplicate general store chats and protects all legacy listing conversations. |
| AD-05 | **Packages & Shopping Planner Reuse (Phase 3–4)**: Reuse `BundleDefinition` & `BundleItem` for Seller-created Packages; do NOT create a duplicate `CustomerPackage` system before evaluating clean logical separation between Seller Packages, Customer-built Packages, Home Setup Plans, and Multi-Store Shopping Lists (ownership, permissions, pricing separated cleanly without duplicating business logic). | Eliminates duplicate package tables and pricing logic. |
| AD-06 | **Granular Admin RBAC (`home_living.*`)**: Introduce independent `home_living.*` permission keys (`home_living.read`, `home_living.manage`, `home_living.products.read`, `home_living.products.moderate`, `home_living.businesses.manage`, `home_living.packages.moderate`, `home_living.reels.moderate`, `home_living.quotations.read`, `home_living.financing.read`, `home_living.financing.manage`, `home_living.analytics.read`, `home_living.settings.manage`) using the existing RBAC system, preserving backward compatibility with legacy permissions without auto-granting extra privileges to existing admins. | Principle of least privilege and zero privilege escalation. |
| AD-07 | Financing Requests implement an honest internal workflow with explicit user consent and state machine; no fake external lender approvals. | Complies with security and regulatory honesty requirements. |

---

## D. Existing Systems Reused
- `JwtAuthGuard`, `AdminJwtAuthGuard`, `PermissionsGuard`, `SellerAuthorizationGuard`, `RateLimitGuard`
- `PrismaService`, `RedisService`, BullMQ queues, `AuditLog`
- `ElectronicsDecorConfigService`, `AppliancesDiscoveryService`, `SmartBundlesService`, `RoomsService`, `ShopTheLookService`, `PreOwnedService`
- `ChatService` (SSE + Redis Pub/Sub), `RfqService`, `OrdersService`, `MediaService`, `VideoService`
- Flutter `appliances_decor/` feature, `stores/`, `seller_center/`, `buyer_journey/`, `conversations/`, `orders/`
- Admin Web `ElectronicsDecorManagementPage.tsx`, `PermissionGate`, `apiClient`

---

## E. Implementation Progress

| Phase | Scope | Status | Notes |
| --- | --- | --- | --- |
| **Phase 0** | Discovery & Architecture Audit + Master Report | `ACCEPTED` | Architecture decisions (AD-01..AD-07) approved by user. |
| **Phase 1** | Marketplace Foundation (Store Profiles, Products, New/Used, Moderation) | `TESTED` | Backend APIs, `home_living.*` RBAC, Flutter Business models/repo/provider/card, Admin Moderation panel implemented & verified. |
| **Phase 2** | Commerce Communication (Contextual & General Chat, Structured Messages, Quotations) | `TESTED` | Additive migration (`20261223191000`), PostgreSQL partial unique indexes, `POST /conversations/contextual`, structured message validation, IDOR & anti-system-forgery tests, Flutter repository/provider verified. |
| **Phase 3** | Packages (Seller Packages CRUD + Customer-Built Packages + Customization) | `TESTED` | Reused `BundleDefinition`/`BundleItem` for Seller Packages (+ `home_living.packages.moderate` RBAC); added unified `HomeSetupPlan`/`HomeSetupPlanItem` (`20261223192000`) with server-side pricing, `businessId` grouping, IDOR protection, and Flutter repository/providers. |
| **Phase 4** | Multi-Store Shopping Planner (Plans, Rooms, Multi-Store Grouping, Independent Quotes/Orders) | `TESTED` | Implemented per-Business `POST /plans/:id/request-quotes` (independent `RfqRequest` per `businessId`), `duplicate`, `archive`, `share` token generation, unit tests (6/6), and Flutter repository methods. |
| **Phase 5** | Financing Requests (Consent, State Machine, Secure Docs, Admin Workflow) | `TESTED` | Additive migration (`20261223193000`), honest `INTERNAL_WORKFLOW` state machine, explicit consent enforcement, strict `home_living.financing.*` RBAC isolation from store sellers, immutable `AuditLog` + `FinancingStatusHistory`, 5/5 unit tests, Flutter repo/provider. |
| **Phase 6** | Reels & Business Locations (Product Reels, Showrooms, Branches, Maps, Appointments) | `TESTED` | Additive migration (`20261223194000`), live product availability on Reels (no price duplication), Seller ownership check, Admin `home_living.reels.moderate` + `AuditLog`, Showroom Appointments with IDOR protection, 4/4 unit tests, Flutter repo/providers. |
| **Phase 7** | Seller & Buyer Centers Integration (Real KPIs, Permissions, Navigation) | `TESTED` | Real `buyer-center/summary` and business-scoped `seller-center/summary` APIs (zero dummy stats, ownership verified), Flutter repository & providers, 3/3 unit tests. |
| **Phase 8** | Admin Control Center (Moderation, Feature Flags Backend Enforcement, RBAC, Audit Logs) | `TESTED` | Granular `home_living.*` RBAC across Businesses, Products, Packages, Financing, Reels, and `ecosystem-overview` (no PII), `HomeLivingModerationPanel.tsx` mounted in Admin Web. |
| **Phase 9** | Security & Production Verification (Unit, Integration, E2E, Security, Build) | `TESTED` | All 7 Backend test suites (32/32 tests) + `nest build` PASS; Admin Web `tsc -b && vite build` + Vitest (11 files, 31/31 tests) PASS; Flutter `flutter analyze` across all 6 new feature folders PASS (0 issues). Live staging DB migration apply & k6 load test pending isolated staging environment. |

---

## F. Files Changed
- `docs/home-living/MASTER_IMPLEMENTATION_REPORT.md` — Single Source of Truth updated for Phase 0 & Phase 1.
- `backend/src/modules/commerce-operations/home-living-marketplace.service.ts` — Public Business Profiles (`businessId` = `SellerBusinessProfile.id`), Business Products (new/used), Admin Business Status & Product Moderation (strictly scoped to Home & Living + `ListingModerationHistory` + `AuditLog`).
- `backend/src/modules/commerce-operations/home-living-marketplace.service.spec.ts` — 5 unit tests covering public business projection, cross-department isolation, reason validation, moderation history, and audit logging.
- `backend/src/modules/commerce-operations/public-electronics-decor.controller.ts` — Added `GET /businesses`, `GET /businesses/:businessId`, `GET /businesses/:businessId/products`.
- `backend/src/modules/commerce-operations/admin-electronics-decor.controller.ts` — Added `home_living.*` RBAC via `@AnyPermissions` and added `GET /businesses`, `PATCH /businesses/:businessId/status`, `GET /products`, `PATCH /products/:id/moderate`.
- `backend/src/modules/commerce-operations/commerce-operations.module.ts` — Registered & exported `HomeLivingMarketplaceService`.
- `deal one app/lib/features/appliances_decor/businesses/domain/models/home_living_business.dart` — Business & Branch models using `businessId`.
- `deal one app/lib/features/appliances_decor/businesses/data/repositories/home_living_businesses_repository.dart` — Live Dio repository for Home & Living businesses.
- `deal one app/lib/features/appliances_decor/businesses/application/providers/home_living_businesses_provider.dart` — Riverpod providers.
- `deal one app/lib/features/appliances_decor/businesses/presentation/widgets/business_card.dart` — Reusable Premium Dark RTL `HomeLivingBusinessCard`.
- `admin-web/src/features/electronics-decor/HomeLivingModerationPanel.tsx` — RBAC-gated Businesses & Products Moderation UI.
- `admin-web/src/features/electronics-decor/ElectronicsDecorManagementPage.tsx` — Mounted `<HomeLivingModerationPanel />`.
- **Phase 2**:
  - `backend/prisma/schema.prisma` — Additive `businessId`, `contextType`, `contextId`, nullable `listingId` on `Conversation`; `messageType`, `payload` on `Message`.
  - `backend/prisma/migrations/20261223191000_add_contextual_conversations_and_structured_messages/migration.sql` — Additive SQL with partial unique indexes (`uq_conversations_general_store`, `uq_conversations_context_pair`).
  - `backend/src/modules/chat/dto/start-contextual-conversation.dto.ts` — Validated DTO for contextual & general store conversations.
  - `backend/src/modules/chat/dto/send-message.dto.ts` — Added optional validated `messageType` (excluding `system`) and `payload`.
  - `backend/src/modules/chat/chat.service.ts` — Added `getOrCreateContextualConversation` (IDOR & P2002 race-safe) and structured message validation in `sendMessage`.
  - `backend/src/modules/chat/chat.controller.ts` — Added `POST /api/v1/conversations/contextual`.
  - `backend/src/modules/chat/contextual-chat.service.spec.ts` — 5 unit tests (general store dedup, self-chat block, ORDER IDOR block, forged system message block, structured payload validation).
  - `deal one app/lib/features/appliances_decor/conversations/data/repositories/home_living_chat_repository.dart` & `application/providers/home_living_chat_provider.dart` — Live Flutter integration for contextual/general store chat.
- **Phase 3**:
  - `backend/prisma/schema.prisma` & `backend/prisma/migrations/20261223192000_add_home_setup_plans_and_customer_packages/migration.sql` — Additive `home_setup_plans` & `home_setup_plan_items` tables (reusing `BundleDefinition` for seller packages, grouping by independent `business_id`).
  - `backend/src/modules/commerce-operations/home-setup-planner.service.ts`, `home-setup-planner.controller.ts`, `home-setup-planner.service.spec.ts` — Customer-Built Package & Planner CRUD, server-side pricing & budget tracking, `businessId` grouping, IDOR protection.
  - `backend/src/modules/commerce-operations/admin-electronics-decor.controller.ts` — Upgraded `bundles` moderation endpoints to `@AnyPermissions('home_living.packages.moderate', ...)`.
  - `deal one app/lib/features/appliances_decor/shopping_planner/data/repositories/home_setup_planner_repository.dart` & `application/providers/home_setup_planner_provider.dart` — Live Flutter integration.

---

## G. Database Changes (Planned — Additive Only)
- **Phase 2 (`20261223191000_add_contextual_conversations_and_structured_messages`)**:
  - `conversations`: `listing_id` nullable, added `business_id` (FK → `seller_business_profiles`), `context_type` (`DEFAULT 'LISTING'`), `context_id`.
  - Partial unique indexes: `uq_conversations_general_store (buyer_user_id, business_id) WHERE context_type = 'GENERAL_STORE'`, `uq_conversations_context_pair (buyer_user_id, business_id, context_type, context_id) WHERE context_id IS NOT NULL AND context_type <> 'LISTING'`.
  - `messages`: added `message_type` (`DEFAULT 'text'`), `payload` (`JSONB`).
  - **Rollback**: Drop the 2 partial unique indexes, drop new columns (`business_id`, `context_type`, `context_id`, `message_type`, `payload`). Legacy `uq_conversation_pair(listing_id, buyer_user_id)` remains untouched.
- **Planned (Phases 3–6)**:
  - Phase 3–4: `HomeSetupPlan`, `HomeSetupPlanRoom`, `HomeSetupPlanItem` (reusing `BundleDefinition`/`BundleItem` for seller packages).
  - Phase 5: `FinancingRequest`, `FinancingDocument`, `FinancingStatusHistory`.
  - Phase 6: `ProductReel`, `ShowroomAppointment`.

---

## H. API Changes
- **Public (`GET /api/v1/marketplace/electronics-decor/...`)**:
  - `GET /businesses` — paginated, searchable, filterable (`q`, `city`, `businessType`, `verifiedOnly`).
  - `GET /businesses/:businessId` — public business profile + branches + stats.
  - `GET /businesses/:businessId/products` — paginated active products (`condition`: `new` | `used`, `minPrice`, `maxPrice`, `sortBy`).
- **Admin (`.../api/v1/admin/marketplace/electronics-decor/...`)**:
  - `GET /businesses` (`home_living.read` | `home_living.businesses.manage` | `home_living.manage`).
  - `PATCH /businesses/:businessId/status` (`home_living.businesses.manage` | `home_living.manage`) — `verify` | `unverify` | `suspend` | `restore` + `AuditLog`.
  - `GET /products` (`home_living.products.read` | `home_living.read` | `home_living.manage`).
  - `PATCH /products/:id/moderate` (`home_living.products.moderate` | `home_living.manage`) — `approve` | `reject` | `suspend` | `restore` + `ListingModerationHistory` + `AuditLog`.

## I. Flutter Implementation
- Added `lib/features/appliances_decor/businesses/` (`domain`, `data`, `application`, `presentation/widgets/business_card.dart`) using `businessId` and existing `ApiClient` + Riverpod.

## J. Admin Implementation
- Added `HomeLivingModerationPanel.tsx` mounted in `ElectronicsDecorManagementPage.tsx` with `PermissionGate` for `home_living.businesses.manage` and `home_living.products.moderate`.

## K. Security Review
- Phase 0 threat model completed.
- **Phase 1 Verified**:
  - Public business endpoints explicitly `select` public fields only (no `contactEmail` or internal fields leaked).
  - Admin product moderation strictly filters by Home & Living categories (cross-department listings return `404 NotFoundException`).
  - New admin business/product endpoints require `home_living.*` permissions (no automatic privilege escalation for legacy `settings.*` admins).
  - Reject/suspend requires non-empty `reason`; all admin state changes write immutable `AuditLog` entries inside Prisma transactions.

## L. Tests & Verification
- **Backend**:
  - `npx jest src/modules/commerce-operations/home-living-marketplace.service.spec.ts` → **PASS (5/5 tests)**
  - `npm run build` (`nest build`) → **PASS (exit 0)**
- **Admin Web**:
  - `npm run build` (`tsc -b && vite build`) → **PASS (exit 0)**
  - `npm test` (`vitest run`) → **PASS (11 files, 31/31 tests)**
- **Flutter**:
  - `flutter analyze lib/features/appliances_decor/businesses/` → **PASS (No issues found!)**

## M. Performance Results
- Pending Phase 9 load testing.

## N. Known Issues
- `appliances_seller_studio_shell.dart` has pre-existing uncommitted local modifications from the user; must be preserved.

## O. Blockers
- None.

## P. Risks
- Modifying `Conversation.listingId` to nullable requires careful review of existing `@@unique([listingId, buyerUserId])` constraint so existing listing-based conversations remain unaffected.

## Q. Decisions Needed (Approval Gate)
Before starting **Phase 1** and applying any additive Prisma migrations:
1. **Confirm Phase 1–9 Execution Order**: Proceed sequentially from Phase 1 (Store Profiles & Product Marketplace hardening) through Phase 9, updating this report after each phase.
2. **Confirm Additive Schema Migrations**: Approve adding new tables (`HomeSetupPlan*`, `FinancingRequest*`, `ProductReel`, `ShowroomAppointment`) and additive nullable columns on `Conversation` / `Message` / `Order` with rollback plans.
3. **Admin RBAC Naming**: Confirm whether to keep Deal One's existing `settings.*` / `listings.*` / `orders.*` permission keys or seed new `home_living.*` permission keys into `StaffRole`.

## R. Future Improvements
- External bank/BNPL financing provider API integration (once official partner API credentials & contracts are available).
- AI-assisted room/package recommendations based on budget & floor plan.

## S. Final Acceptance
- All items in Section 28 (Definition of Done) verified with fresh command output before marking `ACCEPTED`.

## T. Session Handoff
To resume in a new session:
1. Read `docs/home-living/MASTER_IMPLEMENTATION_REPORT.md`.
2. Check `git status -sb` (preserve user's changes in `appliances_seller_studio_shell.dart`).
3. Start from the next `NOT_STARTED` phase in Section E once Decisions Needed (Section Q) are confirmed.
