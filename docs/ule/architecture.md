# ULE Architecture Overview

## 1. High-Level Design
The **Universal Listing Experience (ULE)** in Deal One is a hybrid, section-isolated listing details, seller editing, discovery, and admin page-building system built on top of the existing Deal One stack:
- **Backend (`backend/src/modules/universal-listing/`)**: NestJS 10 + Fastify + Prisma 5 + PostgreSQL + Redis.
- **Mobile (`deal one app/lib/features/universal_listing/`)**: Flutter (Riverpod + GoRouter + Dio + Material 3 Dark/RTL).
- **Admin (`admin-web/src/features/ule/`)**: React 18 + Vite + TypeScript + Tailwind CSS + React Query.

## 2. Module Boundaries & Dependencies
- **Reused Core Systems (No Duplication)**:
  - `Listing`, `ListingMedia`, `ListingAttribute`, `ListingReview`, `Favorite` (existing catalog).
  - `CommerceTransaction`, `TransactionEvent`, `WorkflowDefinition`, `TransactionPolicy` (existing Transaction Center).
  - `RedisService` (dual-client cache/queue), `AdminAuthModule` (RBAC), `AuditLog`.
- **Six Isolated Marketplace Sections**:
  `real-estate`, `home-appliances`, `services`, `building-materials`, `cars`, `fashion`.
  Section isolation is enforced in `UleSectionRegistryService` (Backend), `UleSectionExperienceRegistry` (Flutter), and `uleValidation.ts` (Admin Web).

## 3. Data Flow
1. Admin configures `UleAttributeDefinition`, `UlePageTemplate` (whitelisted components only), and `UleActionPolicy` via `/api/v1/admin/ule/*` (RBAC + AuditLog + Redis invalidation).
2. Seller selects a section in `UleSellerListingEditorPage`, loads published attribute definitions, validates and saves attributes via `PUT /api/v1/universal-listings/:id/attributes`.
3. Buyer discovers listings via `GET /api/v1/universal-listings/search` or `/recommendations`, views details via `GET /api/v1/universal-listings/:id/details`, and executes permitted actions via `POST /api/v1/universal-listings/:id/actions/:actionType/execute` which creates a canonical `CommerceTransaction` (`INITIATED`) in Transaction Center.
