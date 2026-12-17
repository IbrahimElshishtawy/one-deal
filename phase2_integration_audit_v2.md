# Deal One — Phase 2 Integration Audit v2 & Migration Approval Gate

**Date:** 2026-12-17  
**Status:** `AWAITING_APPROVAL` (Audit & Documentation Only — zero source code, Prisma schema, or database edits performed)  
**Scope:** Backend (`backend/`), Flutter App (`deal one app/`), Admin Web (`admin-web/`)

---

## 1. Corrected Integration Map

| Feature | Existing Implementation (Verified) | Missing Functionality / Verified Gaps | Integration Approach |
| --- | --- | --- | --- |
| **Buyer Favorites** | Backend `FavoritesModule` (`favorites.controller.ts`, `favorites.service.ts`) with `GET/POST/DELETE /favorites`, `POST /favorites/:listingId`, `GET /favorites/:listingId/status`, `GET /listings/favorites`, `POST /listings/:listingId/favorite`. Pagination, category (`categoryId`/`categorySlug`), Arabic-normalized search, `includeUnavailable`. Flutter `favoritesProvider` (`lib/features/favorites/`) used by Home, Search, Listing Details, Reels, Profile, Activity Hub. | Sorting (`newest`, `price_asc`, `price_desc`, `status_priority`, `recently_updated`), filtering by `interestStatus` and `collectionId`, bidirectional sync between `favoritesProvider` and `buyerJourneyProvider`, session-change reset. | Reuse & extend `FavoritesModule` with additive query params and additive response fields. Keep existing routes and response keys 100% backward-compatible. |
| **Buyer Interest Status** | Flutter `BuyerInterestStatus` enum (6 values: `INTERESTED`, `REVIEWING`, `CONTACTED`, `SHORTLISTED`, `PURCHASED`, `NOT_INTERESTED`). Not in PostgreSQL or NestJS. | Prisma enum + nullable column `favorites.interest_status`, `favorites.updated_at`, DTO validation, ownership-checked `PATCH /favorites/:listingId/interest`, filter support. | Add **nullable** `interest_status` on `favorites` (`DEFAULT NULL` so legacy records are NOT silently relabeled — see §4 & §10) and `updated_at`. Completely independent of `Listing` lifecycle statuses. |
| **Private Buyer Notes** | In-memory mock string in Flutter `buyer_journey_provider.dart`. Not in PostgreSQL or NestJS. | Owner-only persistence, length validation (max 1000 chars), safe handling of deleted/unavailable listings, schema-level isolation from sellers & admins. | Store in a **dedicated table `buyer_listing_notes`** (NOT on `favorites` or `listings`) so no seller/admin/listing query can accidentally serialize it via `include: { favorites: true }`. Also harden `SellerCenterService.getSellerInteractions` from `include:` to explicit `select:`. |
| **Buyer Collections** | In-memory mock list in Flutter (create-only, no rename/delete). Not in PostgreSQL or NestJS. | Persistence, CRUD (create, rename, delete, details, add/remove listing), strict per-user ownership checks, per-user name uniqueness. | Add `buyer_collections` & `buyer_collection_items` tables + endpoints under `FavoritesModule` (`/favorites/collections/*`), registered **before** parameterized `:listingId` routes. |
| **Buyer Comparison** | In-memory mock comparison in Flutter (up to 3 items). Not in backend. | Live listing fetch (2–4 listings), category-specific attributes (`CategoryField` + `Listing.attributes` / `ListingAttribute`), unavailable/deleted listing handling, anti-inflation comparison event tracking. | Stateless `POST /favorites/compare` (no duplicate listing table). Record HMAC-pseudonymized, session-deduplicated comparison events in `listing_comparison_events` with Redis rate limiting. |
| **Market Intelligence** | `AdminDashboardAnalyticsService` (`GET /admin/dashboard/overview`, `/charts`, `/admin/analytics/summary`). Admin `MarketOverviewPage.tsx` is 100% synthetic. | Real aggregated favorites, per-listing unique viewer reach, contact actions (with explicit deduplication), category demand, trending listings, regional demand, historical series, Redis `getOrSet` caching. | Extend `AdminOperationsModule` with `AdminIntelligenceController` (`GET /admin/intelligence/market-overview`, `@Permissions('analytics.read')`) + 60s Redis cache. |
| **Product Intelligence** | `Listing.viewsCount`, `Listing.contactRevealsCount`, `ListingViewEvent` (`viewerHash`, `viewDay`), `Favorite`, `Conversation`, `AuditLog` (`CONTACT_REVEALED`). Admin `ProductIntelligencePage.tsx` is 100% synthetic (6 hardcoded items). | Per-listing analytics endpoint (views, unique viewers, favorites, comparison sessions, contact actions, category rank, regional demand, daily history) + search/pagination. | Add `GET /admin/intelligence/products` & `GET /admin/intelligence/products/:listingId`. Use real event tables; explicitly mark untracked metrics as `available: false`. |
| **Audience Insights** | `User` (`preferredLanguage`; **no** DOB/age column), `UserDevice` (`platform`; currently 0 rows in local DB), `Favorite`, `ListingViewEvent`, `Area/City/Governorate`. Admin `AudienceInsightsPage.tsx` is 100% synthetic. | Privacy-safe aggregated regional distribution, category interests, engagement patterns, platform/language breakdown; explicit `ageCohorts: { available: false }`. | Add `GET /admin/intelligence/audience` returning anonymized aggregates only (minimum cohort threshold where applicable, zero PII, zero private notes, no inferred age). |
| **Commercial Operations** | Admin `CommercialOperationsPage.tsx` is demo-only (`useState` mocks). | SOLID component split (`CampaignOverview`, `FeaturedListingsPreview`, `SponsoredPlacementsPreview`, `RegionalCampaignPreview`, `CommercialReportsPreview`) + full EN/AR localization. | **Remain DEMO-ONLY** in Phase 2 (no ad billing, charges, or real campaign mutations). |

---

## 2. Exact Prisma Schema Changes

### 2.1 Verified Existing `favorites` Table State (Live PostgreSQL Inspection)

Queried directly from `information_schema.columns`, `pg_indexes`, and `pg_constraint` on the local PostgreSQL database (`marketspace`):

- **Existing columns on `public.favorites`**:
  - `id` (`uuid`, `NOT NULL`, default none — UUID generated by Prisma)
  - `user_id` (`uuid`, `NOT NULL`)
  - `listing_id` (`uuid`, `NOT NULL`)
  - `created_at` (`timestamp with time zone`, `NOT NULL`, default `CURRENT_TIMESTAMP`)
  - **Confirmed:** `updated_at` does **NOT** exist on `favorites`.
- **Existing constraints on `public.favorites`**:
  - `favorites_pkey`: `PRIMARY KEY (id)`
  - `favorites_user_id_fkey`: `FOREIGN KEY (user_id) REFERENCES users(id) ON UPDATE CASCADE ON DELETE CASCADE`
  - `favorites_listing_id_fkey`: `FOREIGN KEY (listing_id) REFERENCES listings(id) ON UPDATE CASCADE ON DELETE CASCADE`
- **Existing indexes on `public.favorites`**:
  - `favorites_pkey` (`UNIQUE (id)`)
  - `favorites_user_id_listing_id_key` (`UNIQUE (user_id, listing_id)`) — Prisma `@@unique([userId, listingId], name: "uq_user_favorite")`
  - `favorites_user_id_created_at_idx` (`(user_id, created_at DESC)`)
  - `favorites_listing_id_idx` (`(listing_id)`)
- **Existing indexes on `public.listing_view_events`**:
  - `listing_view_events_pkey` (`UNIQUE (id)`)
  - `uq_listing_view_daily_viewer` (`UNIQUE (listing_id, viewer_hash, view_day)`)
  - `idx_listing_views_listing_day` (`(listing_id, view_day DESC)`)
  - `idx_listing_views_listing_at` (`(listing_id, viewed_at DESC)`)
  - **Gap:** No leading `view_day` index for cross-listing time-windowed analytics scans (`WHERE view_day >= $1`).

### 2.2 Exact Prisma Schema Diff (`backend/prisma/schema.prisma`)

> Naming conventions verified against existing migrations (`20261215120000`–`20261216120000`): snake_case table/column names via `@map`/`@@map`, `idx_<table>_<cols>` for explicit indexes, `uq_<table>_<cols>` for explicit uniques, `@db.Uuid`, `@db.Timestamptz`, `@db.Date`.

```prisma
// --- ADD ENUM (near MODULE 6: USER ENGAGEMENT, FAVORITES & REPORTS) ---

enum BuyerInterestStatus {
  INTERESTED
  REVIEWING
  CONTACTED
  SHORTLISTED
  PURCHASED
  NOT_INTERESTED
}

// --- MODIFY model Favorite (lines 776–789) ---
model Favorite {
  id             String               @id @default(uuid()) @db.Uuid
  userId         String               @map("user_id") @db.Uuid
  listingId      String               @map("listing_id") @db.Uuid
  interestStatus BuyerInterestStatus? @map("interest_status")
  createdAt      DateTime             @default(now()) @map("created_at") @db.Timestamptz
  updatedAt      DateTime             @default(now()) @updatedAt @map("updated_at") @db.Timestamptz

  user    User    @relation(fields: [userId], references: [id], onDelete: Cascade)
  listing Listing @relation(fields: [listingId], references: [id], onDelete: Cascade)

  @@unique([userId, listingId], name: "uq_user_favorite")
  @@index([userId, createdAt(sort: Desc)])
  @@index([listingId])
  @@index([userId, interestStatus], name: "idx_favorites_user_interest_status")
  @@index([createdAt(sort: Desc)], name: "idx_favorites_created_at")
  @@map("favorites")
}

// --- ADD DEDICATED PRIVATE NOTES MODEL (Schema-Level Isolation) ---
model BuyerListingNote {
  id        String   @id @default(uuid()) @db.Uuid
  userId    String   @map("user_id") @db.Uuid
  listingId String   @map("listing_id") @db.Uuid
  note      String   @db.Text
  createdAt DateTime @default(now()) @map("created_at") @db.Timestamptz
  updatedAt DateTime @default(now()) @updatedAt @map("updated_at") @db.Timestamptz

  user    User    @relation(fields: [userId], references: [id], onDelete: Cascade)
  listing Listing @relation(fields: [listingId], references: [id], onDelete: Cascade)

  @@unique([userId, listingId], name: "uq_buyer_listing_note_user_listing")
  @@index([userId, updatedAt(sort: Desc)], name: "idx_buyer_listing_notes_user_updated")
  @@map("buyer_listing_notes")
}

// --- ADD BUYER COLLECTIONS MODELS ---
model BuyerCollection {
  id          String   @id @default(uuid()) @db.Uuid
  userId      String   @map("user_id") @db.Uuid
  name        String   @db.VarChar(100)
  description String?  @db.VarChar(240)
  colorHex    String?  @map("color_hex") @db.VarChar(16)
  createdAt   DateTime @default(now()) @map("created_at") @db.Timestamptz
  updatedAt   DateTime @default(now()) @updatedAt @map("updated_at") @db.Timestamptz

  user  User                  @relation(fields: [userId], references: [id], onDelete: Cascade)
  items BuyerCollectionItem[]

  @@unique([userId, name], name: "uq_buyer_collection_user_name")
  @@index([userId, createdAt(sort: Desc)], name: "idx_buyer_collections_user_created")
  @@map("buyer_collections")
}

model BuyerCollectionItem {
  id           String   @id @default(uuid()) @db.Uuid
  collectionId String   @map("collection_id") @db.Uuid
  listingId    String   @map("listing_id") @db.Uuid
  addedAt      DateTime @default(now()) @map("added_at") @db.Timestamptz

  collection BuyerCollection @relation(fields: [collectionId], references: [id], onDelete: Cascade)
  listing    Listing         @relation(fields: [listingId], references: [id], onDelete: Cascade)

  @@unique([collectionId, listingId], name: "uq_buyer_collection_item")
  @@index([listingId], name: "idx_buyer_collection_items_listing")
  @@map("buyer_collection_items")
}

// --- ADD COMPARISON EVENT MODEL (Pseudonymized, Deduplicated) ---
model ListingComparisonEvent {
  id            String   @id @default(uuid()) @db.Uuid
  listingId     String   @map("listing_id") @db.Uuid
  viewerHash    String   @map("viewer_hash") @db.VarChar(64)
  comparisonKey String   @map("comparison_key") @db.VarChar(64)
  keyVersion    Int      @default(1) @map("key_version") @db.SmallInt
  comparedDay   DateTime @map("compared_day") @db.Date
  comparedAt    DateTime @default(now()) @map("compared_at") @db.Timestamptz

  listing Listing @relation(fields: [listingId], references: [id], onDelete: Cascade)

  @@unique([listingId, viewerHash, comparisonKey, comparedDay], name: "uq_listing_comparison_daily_session")
  @@index([listingId, comparedDay(sort: Desc)], name: "idx_listing_comp_listing_day")
  @@index([comparedDay(sort: Desc)], name: "idx_listing_comp_day")
  @@map("listing_comparison_events")
}

// --- ADD INDEX TO ListingViewEvent (lines 1478–1491) ---
// Add single line inside model ListingViewEvent:
//   @@index([viewDay(sort: Desc)], name: "idx_listing_views_day")

// --- ADD BACK-RELATIONS ON User AND Listing ---
// On model User:
//   buyerListingNotes BuyerListingNote[]
//   buyerCollections  BuyerCollection[]
// On model Listing:
//   buyerListingNotes BuyerListingNote[]
//   collectionItems   BuyerCollectionItem[]
//   comparisonEvents  ListingComparisonEvent[]
```

---

## 3. Exact Migration SQL

Target migration directory name (following existing `YYYYMMDDHHMMSS_<description>` convention):  
`backend/prisma/migrations/<YYYYMMDDHHMMSS>_add_buyer_journey_and_comparison_events/migration.sql`

```sql
-- Phase 2 Buyer Journey & Comparison Events (Strictly Additive, Forward-Only)

-- 1. Create BuyerInterestStatus enum
CREATE TYPE "BuyerInterestStatus" AS ENUM (
  'INTERESTED',
  'REVIEWING',
  'CONTACTED',
  'SHORTLISTED',
  'PURCHASED',
  'NOT_INTERESTED'
);

-- 2. Extend public.favorites with nullable interest_status and updated_at
-- Note: Adding a nullable column and a constant-default NOT NULL column is metadata-only
-- in PostgreSQL 11+ (no table rewrite, minimal ACCESS EXCLUSIVE lock duration).
ALTER TABLE "favorites"
  ADD COLUMN "interest_status" "BuyerInterestStatus",
  ADD COLUMN "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP;

CREATE INDEX "idx_favorites_user_interest_status"
  ON "favorites" ("user_id", "interest_status");

CREATE INDEX "idx_favorites_created_at"
  ON "favorites" ("created_at" DESC);

-- 3. Add time-window index on listing_view_events for cross-listing analytics
CREATE INDEX "idx_listing_views_day"
  ON "listing_view_events" ("view_day" DESC);

-- 4. Create dedicated buyer_listing_notes table (isolated from favorites/listings)
CREATE TABLE "buyer_listing_notes" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "user_id" UUID NOT NULL,
  "listing_id" UUID NOT NULL,
  "note" TEXT NOT NULL,
  "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT "buyer_listing_notes_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "chk_buyer_listing_notes_len" CHECK (char_length("note") BETWEEN 1 AND 1000)
);

CREATE UNIQUE INDEX "uq_buyer_listing_note_user_listing"
  ON "buyer_listing_notes" ("user_id", "listing_id");

CREATE INDEX "idx_buyer_listing_notes_user_updated"
  ON "buyer_listing_notes" ("user_id", "updated_at" DESC);

ALTER TABLE "buyer_listing_notes"
  ADD CONSTRAINT "buyer_listing_notes_user_id_fkey"
    FOREIGN KEY ("user_id") REFERENCES "users"("id")
    ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT "buyer_listing_notes_listing_id_fkey"
    FOREIGN KEY ("listing_id") REFERENCES "listings"("id")
    ON DELETE CASCADE ON UPDATE CASCADE;

-- 5. Create buyer_collections & buyer_collection_items
CREATE TABLE "buyer_collections" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "user_id" UUID NOT NULL,
  "name" VARCHAR(100) NOT NULL,
  "description" VARCHAR(240),
  "color_hex" VARCHAR(16),
  "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT "buyer_collections_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "chk_buyer_collections_name_nonempty" CHECK (char_length(btrim("name")) >= 1)
);

CREATE UNIQUE INDEX "uq_buyer_collection_user_name"
  ON "buyer_collections" ("user_id", "name");

CREATE INDEX "idx_buyer_collections_user_created"
  ON "buyer_collections" ("user_id", "created_at" DESC);

ALTER TABLE "buyer_collections"
  ADD CONSTRAINT "buyer_collections_user_id_fkey"
    FOREIGN KEY ("user_id") REFERENCES "users"("id")
    ON DELETE CASCADE ON UPDATE CASCADE;

CREATE TABLE "buyer_collection_items" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "collection_id" UUID NOT NULL,
  "listing_id" UUID NOT NULL,
  "added_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT "buyer_collection_items_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "uq_buyer_collection_item"
  ON "buyer_collection_items" ("collection_id", "listing_id");

CREATE INDEX "idx_buyer_collection_items_listing"
  ON "buyer_collection_items" ("listing_id");

ALTER TABLE "buyer_collection_items"
  ADD CONSTRAINT "buyer_collection_items_collection_id_fkey"
    FOREIGN KEY ("collection_id") REFERENCES "buyer_collections"("id")
    ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT "buyer_collection_items_listing_id_fkey"
    FOREIGN KEY ("listing_id") REFERENCES "listings"("id")
    ON DELETE CASCADE ON UPDATE CASCADE;

-- 6. Create listing_comparison_events (HMAC-pseudonymized, session-deduplicated)
CREATE TABLE "listing_comparison_events" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "listing_id" UUID NOT NULL,
  "viewer_hash" VARCHAR(64) NOT NULL,
  "comparison_key" VARCHAR(64) NOT NULL,
  "key_version" SMALLINT NOT NULL DEFAULT 1,
  "compared_day" DATE NOT NULL,
  "compared_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT "listing_comparison_events_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "uq_listing_comparison_daily_session"
  ON "listing_comparison_events" ("listing_id", "viewer_hash", "comparison_key", "compared_day");

CREATE INDEX "idx_listing_comp_listing_day"
  ON "listing_comparison_events" ("listing_id", "compared_day" DESC);

CREATE INDEX "idx_listing_comp_day"
  ON "listing_comparison_events" ("compared_day" DESC);

ALTER TABLE "listing_comparison_events"
  ADD CONSTRAINT "listing_comparison_events_listing_id_fkey"
    FOREIGN KEY ("listing_id") REFERENCES "listings"("id")
    ON DELETE CASCADE ON UPDATE CASCADE;
```

> **Note on existing constraints/indexes:** None of the 4 existing indexes (`favorites_pkey`, `favorites_user_id_listing_id_key`, `favorites_user_id_created_at_idx`, `favorites_listing_id_idx`) or 2 existing FKs on `favorites` are duplicated or altered.

---

## 4. Existing Data Impact & Legacy Favorites Semantics

### 4.1 Live Database Counts (Measured)

| Table / Metric | Local DB Count | Notes |
| --- | ---: | --- |
| `favorites` (total) | 31 | 26 owned by non-demo users, 5 owned by demo users |
| `favorites` (active/available listings) | 31 | All 31 point to published, approved, available listings |
| `listing_view_events` | 635 | Listing-scoped daily deduplicated view rows |
| `conversations` | 13 | 13 unique `(buyer_user_id, listing_id)` pairs; 11 have `>= 1` message |
| `messages` | 28 | Across 11 conversations |
| `audit_log` (`CONTACT_REVEALED`) | 19 | Across 4 listings; 19 distinct `(actor_id, target_id)` pairs |
| `listings.contact_reveals_count` (sum) | 15,232 | Includes seeded/historical counters without matching `audit_log` rows |
| `bookings` / `purchase_requests` / `property_viewing_bookings` | 6 / 9 / 12 | Existing transactional intent tables |
| `user_devices` | 0 | Schema present; currently unpopulated in local DB |

### 4.2 Legacy Favorites Semantics (Requires Explicit Business Decision — see §10)

**Why silent `DEFAULT 'INTERESTED'` was rejected:**  
Existing rows in `favorites` were created before Buyer Interest Status existed. Silently setting `DEFAULT 'INTERESTED'` on historical rows would invent an explicit buyer workflow stage for past saves and distort Admin Intelligence "Interest Conversion" metrics.

**Recommended Option A (Nullable `interest_status`, No Silent Backfill — Proposed in §2 & §3):**
- **DB column:** `interest_status BuyerInterestStatus NULL` (no DB default).
- **Existing 31+ historical records:** Remain `NULL` (unclassified / legacy saved).
- **New favorites created via `POST /favorites` or `POST /favorites/:listingId`:**
  - Option A1: Also start as `NULL` until the buyer explicitly picks a status (strictest semantics — "Saved" ≠ "Interest status set").
  - Option A2: Application layer sets `INTERESTED` only on newly created favorites going forward, while historical rows remain `NULL`.
- **Effect on API responses:** `GET /favorites` returns `"interestStatus": null` for legacy records and `"interestStatus": "SHORTLISTED"` (etc.) once set. Existing `FavoritesRepositoryImpl` in Flutter ignores `interestStatus` safely.
- **Effect on Flutter UI:** Cards for `interestStatus == null` show a neutral `"غير مصنف"` / `"Unclassified"` (or `"تحديد الحالة"` / `"Set Status"`) chip instead of falsely displaying `"مهتم"` / `"Interested"`. The Saved Listings status filter includes an `"Unclassified"` chip when legacy items exist.
- **Effect on Admin Intelligence:** Interest-status distribution reports `classifiedCount` vs `unclassifiedCount` separately so legacy favorites never inflate `INTERESTED`.

**Alternative Option B (Explicit Backfill to `INTERESTED`):**
- Only if product/business explicitly approves treating every legacy favorite as `INTERESTED`, run a separate documented backfill script after migration and annotate the analytics cutover date.

---

## 5. Safe Migration & Recovery Plan

### 5.1 Pre-Migration Backup & Verification Requirements (Mandatory)
1. **Production / Staging Backup:** Take a verified logical snapshot (`pg_dump -Fc`) and confirm WAL/point-in-time recovery (PITR) is active before running `prisma migrate deploy`.
2. **Isolated Dry-Run:** Apply the migration to a fresh clone/temp DB first (`prisma migrate deploy` — never `db push`), verify `prisma migrate status`, and verify existing test suites pass.
3. **Lock & Runtime Impact:**
   - `ALTER TABLE favorites ADD COLUMN ...`: Metadata-only in PostgreSQL 11+ (sub-millisecond lock).
   - `CREATE TABLE ...`: No lock on existing tables except brief `SHARE ROW EXCLUSIVE` on referenced parent tables (`users`, `listings`) when adding FKs.
   - `CREATE INDEX` on `favorites` (31 rows locally; small in staging) and `listing_view_events` (635 rows locally). For high-traffic production tables with `> 100k` rows, schedule during a low-traffic window or run `CREATE INDEX CONCURRENTLY` outside a transaction block.
   - Set `lock_timeout = '5s'` and `statement_timeout = '30s'` in deployment sessions to prevent lock queues.

### 5.2 Forward Migration Safety vs. Rollback Strategy (Explicitly Separated)

- **Forward Migration Safety:** Strictly additive. Existing application binaries running during a rolling deploy continue reading/writing `favorites` without errors because `interest_status` is nullable and `updated_at` has `DEFAULT CURRENT_TIMESTAMP`.
- **Rollback Strategy & Data Loss Warning:**
  - **WARNING — Destructive Rollback Causes Permanent Data Loss:** Once Phase 2 traffic has written rows into `buyer_listing_notes`, `buyer_collections`, `buyer_collection_items`, `listing_comparison_events`, or populated `favorites.interest_status`, **dropping those tables or columns permanently destroys all newly created user data.**
  - **Preferred Production Recovery (Forward-Fix / Application Rollback):** If a bug occurs in Phase 2 application code, **roll back the application deployment only** while keeping the additive schema intact. Old application versions remain 100% compatible with the new columns and tables.
  - **Emergency Schema Rollback (Zero-Data / Pre-Traffic Only, or After Export):** Only if no production user data has been written (or after exporting the new tables via `pg_dump -t buyer_listing_notes -t buyer_collections -t buyer_collection_items`):
    1. Export new tables to an encrypted archive.
    2. Run down-script to drop `listing_comparison_events`, `buyer_collection_items`, `buyer_collections`, `buyer_listing_notes`, `idx_listing_views_day`, `idx_favorites_created_at`, `idx_favorites_user_interest_status`, `favorites.interest_status`, `favorites.updated_at`, and `BuyerInterestStatus`.
    3. For catastrophic failure, restore from pre-migration `pg_dump` / PITR snapshot.

---

## 6. API Contract Compatibility & Route Safety

### 6.1 Existing Favorites Routes (Verified in `favorites.controller.ts` — 100% Preserved)

All routes are prefixed with `/api/v1` and protected by `@UseGuards(JwtAuthGuard)` (`user.id` extracted from verified JWT via `@CurrentUser()`).

| Method | Exact Route | Request DTO / Params | Response Shape (Preserved) | Auth & Ownership | Pagination |
| --- | --- | --- | --- | --- | --- |
| `GET` | `/favorites` | `GetFavoritesQueryDto` (`page=1`, `limit=20` max `100`, `categoryId?`, `categorySlug?`, `search?`, `includeUnavailable=false`) | `{ data: FavoriteItem[], meta: { total, page, limit, totalPages } }` | `JwtAuthGuard`; `where: { userId: user.id }` | Offset (`skip`/`take`), `meta` preserved |
| `GET` | `/listings/favorites` | Same as `GET /favorites` | Same as `GET /favorites` | Same | Same |
| `POST` | `/favorites` | `AddFavoriteDto { listingId: UUID }` | `{ success: true, favoriteId, listingId, isFavorite: true }` | `JwtAuthGuard`; upsert on `(user.id, listingId)` | N/A |
| `POST` | `/favorites/:listingId` | Param `listingId` (`ParseUUIDPipe`) | `{ success: true, favoriteId, listingId, isFavorite: true }` | `JwtAuthGuard`; upsert on `(user.id, listingId)` | N/A |
| `GET` | `/favorites/:listingId/status` | Param `listingId` (`ParseUUIDPipe`) | `{ listingId, isFavorite, favoriteId, savedAt, isListingAvailable }` | `JwtAuthGuard`; lookup `(user.id, listingId)` | N/A |
| `DELETE` | `/favorites/:listingId` | Param `listingId` (`ParseUUIDPipe`) | `{ success: true, listingId, isFavorite: false }` | `JwtAuthGuard`; delete `(user.id, listingId)` | N/A |
| `POST` | `/listings/:listingId/favorite` | Param `listingId` (`ParseUUIDPipe`) | `{ success: true, favoriteId?, listingId, isFavorite }` | `JwtAuthGuard`; toggle `(user.id, listingId)` | N/A |

### 6.2 Additive Extensions to Existing Routes (Backward-Compatible)
- **`GET /favorites` & `GET /listings/favorites`**:
  - Additive optional query params: `interestStatus?` (`BuyerInterestStatus | 'UNCLASSIFIED'`), `collectionId?` (UUID, verified owned by `user.id`), `sortBy?` (`newest | price_asc | price_desc | status_priority | recently_updated`, default `newest`).
  - Additive fields on each item in `data[]`: `interestStatus: BuyerInterestStatus | null`, `updatedAt: string`, `privateNote: string | null`, `collectionIds: string[]`. All existing fields (`favoriteId`, `savedAt`, `isAvailable`, `listing`) remain unchanged.
- **`GET /favorites/:listingId/status`**:
  - Additive optional fields: `interestStatus: BuyerInterestStatus | null`, `hasPrivateNote: boolean`, `collectionIds: string[]`. All existing fields remain unchanged.

### 6.3 Proposed New Buyer Journey Routes & Route Conflict Verification

**Critical Fastify/NestJS Route Ordering Rule:**  
Because `FavoritesController` has parameterized routes `POST /favorites/:listingId`, `DELETE /favorites/:listingId`, and `GET /favorites/:listingId/status`, **all static literal paths MUST be declared BEFORE parameterized `:listingId` routes** in the controller so Fastify's radix router matches literals cleanly and never routes `/favorites/collections` or `/favorites/compare` into `:listingId` (`ParseUUIDPipe`).

| Order | Method | Exact Route | Conflict Check vs Existing Routes | Request DTO | Response Summary |
| --- | --- | --- | --- | --- | --- |
| 1 | `GET` | `/favorites/summary` | Static; no conflict (declared before `:listingId`) | None | KPIs, category breakdown, interest counts (incl. `unclassified`), recent 5 saved, collections preview |
| 2 | `GET` | `/favorites/collections` | Static; no conflict | Pagination (`page`, `limit`) | `{ data: BuyerCollectionSummary[], meta }` |
| 3 | `POST` | `/favorites/collections` | **Must precede `POST /favorites/:listingId`** | `CreateCollectionDto { name, description?, colorHex? }` | Created `BuyerCollectionSummary` (`201`) |
| 4 | `GET` | `/favorites/collections/:collectionId` | Distinct 3-segment static prefix `collections` | `collectionId` UUID + pagination | Collection metadata + paginated listings (`404` if not owned) |
| 5 | `PATCH` | `/favorites/collections/:collectionId` | Distinct prefix + `PATCH` | `UpdateCollectionDto { name?, description?, colorHex? }` | Updated collection (`404` if not owned) |
| 6 | `DELETE` | `/favorites/collections/:collectionId` | Distinct 3-segment path (vs 2-segment `DELETE /favorites/:listingId`) | `collectionId` UUID | `{ success: true, collectionId }` (`404` if not owned) |
| 7 | `POST` | `/favorites/collections/:collectionId/items` | Distinct 4-segment path | `CollectionItemDto { listingId: UUID }` | `{ success: true, collectionId, listingId }` |
| 8 | `DELETE` | `/favorites/collections/:collectionId/items/:listingId` | Distinct 5-segment path | `collectionId` UUID, `listingId` UUID | `{ success: true, collectionId, listingId }` |
| 9 | `POST` | `/favorites/compare` | **Must precede `POST /favorites/:listingId`** | `CompareListingsDto { listingIds: UUID[] (min 2, max 4) }` | `{ items: ComparedListing[], unavailableIds: UUID[], attributeDefinitions: CategoryFieldMeta[] }` |
| 10 | `PATCH` | `/favorites/:listingId/interest` | Distinct suffix `/interest` (vs `/status`) + `PATCH` | `UpdateInterestStatusDto { interestStatus: BuyerInterestStatus \| null }` | `{ listingId, favoriteId, interestStatus, updatedAt }` (`404` if not favorited) |
| 11 | `PATCH` | `/favorites/:listingId/note` | Distinct suffix `/note` + `PATCH` | `UpsertPrivateNoteDto { note: string \| null (max 1000) }` | `{ listingId, privateNote: string \| null, updatedAt }` (empty/null deletes note row) |

> **Verified:** Zero conflicts with `GET /favorites/:listingId/status` or any other existing route.

### 6.4 Proposed New Admin Intelligence Routes (`AdminOperationsModule`)
All guarded by `@UseGuards(AdminJwtAuthGuard, PermissionsGuard)` + `@Permissions('analytics.read')`:
- `GET /api/v1/admin/intelligence/market-overview?timeframe=7d|30d|90d&categorySlug?&governorate?`
- `GET /api/v1/admin/intelligence/products?timeframe=7d|30d|90d&categorySlug?&search?&page=1&limit=20&sortBy?`
- `GET /api/v1/admin/intelligence/products/:listingId?timeframe=7d|30d|90d`
- `GET /api/v1/admin/intelligence/audience?timeframe=7d|30d|90d&categorySlug?`

---

## 7. Privacy, Comparison Integrity & Authorization Strategy

### 7.1 Private Note Isolation Audit (All Verified Response Paths)

Every backend module referencing `favorites` or `listings` was inspected:

| Code Path | Verified Current Behavior | Risk Found & Required Mitigation |
| --- | --- | --- |
| **Seller Center** (`seller-center.service.ts`) | Lines 114, 119, 411, 544, 777, 1731 use `_count.favorites` or `favorite.count()` only. **HOWEVER, line 1285 (`getSellerInteractions`) calls `prisma.favorite.findMany({ include: { listing, user } })`!** | **Mitigation (2 layers):** (1) Store notes in dedicated `buyer_listing_notes` table so `favorite.findMany()` can NEVER fetch notes. (2) Refactor `seller-center.service.ts:1285` to explicit `select: { id: true, listingId: true, createdAt: true, listing: ..., user: ... }`. |
| **Seller Business Analytics** (`business-analytics.service.ts`) | Line 51 uses `_count: { select: { favorites: true } }` only. | Safe — never accesses `buyer_listing_notes`. |
| **General Listing Detail & List** (`listings.service.ts`) | Lines 660, 807 use `_count: { select: { favorites: true } }` only. | Safe — never accesses `buyer_listing_notes`. |
| **Search & Home & Categories** (`search.service.ts`, `home.service.ts`, `categories.service.ts`) | Only `_count.favorites` / ordering by `favorites._count`. | Safe — never accesses `buyer_listing_notes`. |
| **Admin Listing & Analytics APIs** (`admin-operations/*`) | Zero references to `prisma.favorite` (verified via ripgrep). | New `AdminIntelligenceService` will strictly query `favorites` via `count`/`groupBy` on `listingId`, `createdAt`, `interestStatus` only, and will NEVER import or query `buyer_listing_notes`. |
| **Activity Hub** (`activity-hub.service.ts`) | Calls `favoritesService.getMyFavorites(userId, ...)` strictly for the authenticated buyer `user.id`. | Owner-only (`JwtAuthGuard` + `userId`). |
| **Buyer Endpoints** (`favorites.service.ts`) | All queries filter by `userId: user.id` from verified JWT; never accept `userId` from query/body. | `buyer_listing_notes` only queried with `where: { userId: user.id }`. |

### 7.2 Comparison Event Integrity, Keyed HMAC & Retention

1. **Comparison Session Identity (`comparison_key`):**
   - Given a validated set of 2–4 distinct listing UUIDs `L`, sort lexicographically (`sortedIds = [...new Set(L)].sort()`), then compute:
     `comparisonKey = sha256(sortedIds.join(':'))` (64 hex chars).
   - Comparing `[A, B]` and `[B, A]` produces the exact same `comparisonKey`.
2. **Keyed HMAC Viewer Pseudonymization (`viewer_hash`):**
   - Compute `viewerHash = HMAC-SHA256(secret = ANALYTICS_HMAC_SECRET, message = "v${keyVersion}:u:${userId}")` (64 hex chars).
   - **Key management:** Load `ANALYTICS_HMAC_SECRET` (minimum 32 bytes random) and `ANALYTICS_HMAC_KEY_VERSION` (default `1`) via `ConfigService` (separate from `JWT_SECRET`). In production, fail-closed or skip event recording with warning if secret is unset (never fall back to a hardcoded string).
   - **Key rotation:** Increment `ANALYTICS_HMAC_KEY_VERSION` and rotate `ANALYTICS_HMAC_SECRET`. Because `key_version` is stored on each row and deduplication is daily (`compared_day`), rotation only affects same-day overlap at the rotation boundary and never exposes raw `userId`.
3. **Uniqueness & Anti-Inflation Deduplication:**
   - Unique index `uq_listing_comparison_daily_session (listing_id, viewer_hash, comparison_key, compared_day)` using UTC `DATE`.
   - Insert with `createMany({ data: rows, skipDuplicates: true })`. Re-opening or refreshing the same comparison set on the same day creates **zero** duplicate rows.
   - **Redis Rate Limiting:** Enforce `redis.checkRateLimit(\`compare:rl:\${userId}\`, 30, 60)` (max 30 compare API calls per minute per user) to prevent automated metric inflation across synthetic combinations.
4. **Retention & Deletion:**
   - `ON DELETE CASCADE` on `listing_id` removes events if a listing is hard-deleted.
   - No foreign key to `users` and no reversible PII (`viewer_hash` is keyed HMAC); user deletion leaves zero personally identifiable data.
   - **Retention policy:** 180-day rolling retention window (scheduled cleanup job `DELETE FROM listing_comparison_events WHERE compared_day < CURRENT_DATE - INTERVAL '180 days'`), aligned with `90d` max dashboard timeframe + YoY/prior-period comparison buffer.
   - Admin Intelligence aggregates only `COUNT(*)` / `COUNT(DISTINCT comparison_key)` / `COUNT(DISTINCT viewer_hash)` per listing/day — never exposes individual `viewer_hash` or buyer identity.

### 7.3 RBAC & Authorization Enforcement
- **Buyer endpoints:** `@UseGuards(JwtAuthGuard)` on `FavoritesController`. Every read/write on favorites, notes, and collections enforces `userId === req.user.id` (returns `404` on foreign `collectionId` to prevent existence oracle / BOLA).
- **Admin Intelligence endpoints:** `@UseGuards(AdminJwtAuthGuard, PermissionsGuard)` + `@Permissions('analytics.read')`. Direct URL navigation in `admin-web` is also guarded by `<PagePermissionGuard permission="analytics.read">`, and backend enforces `403 Forbidden` independently.

---

## 8. Contact Metrics & Analytics Definitions

### 8.1 Contact Actions Inventory & Anti-Double-Counting Rule

| Contact Action | Existing Table / Source | Current Reliability | Deduplication Rule |
| --- | --- | --- | --- |
| **Phone / WhatsApp Contact Reveal** | `audit_log` (`action = 'CONTACT_REVEALED'`, `target_entity = 'Listing'`, `target_id = listingId`, `actor_id = userId`, `created_at`) | **Reliable for time-windowed events** (19 rows in local DB; indexed by `(action, created_at DESC)` and `(target_entity, target_id, created_at DESC)`). **Note:** `listings.contact_reveals_count` (sum 15,232) is a lifetime cumulative counter that includes seeded data without timestamps — MUST NOT be used for 7d/30d/90d windowed metrics! | Count both **total reveals** (`COUNT(*)`) and **unique buyer-listing reveals** (`COUNT(DISTINCT (actor_id, target_id))`) within `[from, to]`. |
| **Conversation Created** | `conversations` (`listing_id`, `buyer_user_id`, `created_at`) | **Reliable** (13 rows; DB-enforced `UNIQUE (listing_id, buyer_user_id)`). | Naturally deduplicated per `(buyer_user_id, listing_id)`. Filter by `created_at >= from`. |
| **First Message Sent** | `messages` joined to `conversations` (`MIN(sent_at)` per `conversation_id` where `sender_user_id = conversations.buyer_user_id`) | **Reliable** (11 of 13 conversations have messages). | `COUNT(DISTINCT conversation_id)` with at least one buyer message in `[from, to]`. |
| **Other Transactional Intent Actions** | `bookings` (6), `purchase_requests` (9), `property_viewing_bookings` (12), `rfq_requests` (0) | Reliable where used, category-specific. | Reported separately (not silently merged into generic "contact reveals"). |

**Strict Anti-Double-Counting Rule for "Unique Contacted Buyers" / "Contact Conversion":**
- **Never** compute `contactCount = audit_log_reveals + conversations` (a buyer who reveals a seller's phone AND starts an in-app chat on the same listing would be double-counted!).
- Instead, report:
  1. **Phone Reveals (`phoneReveals`)**: distinct `(actor_id, target_id)` from `audit_log` (`action = 'CONTACT_REVEALED'`) in window.
  2. **Conversations Started (`conversationsStarted`)**: `COUNT(*)` from `conversations` in window (already unique per `(buyer_user_id, listing_id)`).
  3. **Active Inquiries / First Message (`conversationsWithFirstMessage`)**: conversations with `>= 1` buyer message in window.
  4. **Deduplicated Unique Contact Pairs (`uniqueContactPairs`)**: SQL `UNION` of `(actor_id::uuid, target_id::uuid)` from `audit_log (CONTACT_REVEALED)` and `(buyer_user_id, listing_id)` from `conversations` within `[from, to]`, then `COUNT(*)`.
  - This guarantees that if Buyer X both reveals the phone AND opens chat on Listing Y, they count as **1** unique buyer-listing contact for conversion rate calculations, while channel-specific counts remain transparent.

### 8.2 Complete Analytics Metric Catalog

| Metric | Page | Data Source | Calculation Definition | Time Window | Deduplication Logic | Available Today? | Query Strategy |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **Total Favorite Actions** | Market Overview | `favorites` | `COUNT(*)` where `created_at >= from` (filtered by active/non-deleted listing, optional category/governorate) | `7d` / `30d` / `90d` | `uq_user_favorite(user_id, listing_id)` | **Yes** | Indexed scan on `idx_favorites_created_at` + join `listings` |
| **Listing Views (Windowed)** | Market & Product | `listing_view_events` | `COUNT(*)` where `view_day >= fromDate` | `7d` / `30d` / `90d` | Daily per `(listing_id, viewer_hash, view_day)` | **Yes** | Indexed scan on `idx_listing_views_day` / `idx_listing_views_listing_day` |
| **Unique Viewers (Per Listing)** | Product Intelligence | `listing_view_events` | `COUNT(DISTINCT viewer_hash)` for a given `listing_id` and `view_day >= fromDate` | `7d` / `30d` / `90d` | Distinct `viewer_hash` per listing | **Yes** | Index scan on `idx_listing_views_listing_day` |
| **Cross-Listing Unique Viewers (Platform-Wide)** | Market Overview | `listing_view_events` | **Not derivable across listings** because `viewer_hash = sha256(listingId + ':' + rawKey)` is listing-scoped. Report as **Listing-Viewer Reach** (`SUM` of per-listing distinct `viewer_hash`) AND set `crossListingUniqueViewers: { available: false, reason: 'viewer_hash is listing-scoped' }`. | `7d` / `30d` / `90d` | Per-listing distinct only | **Partial (explicitly labeled)** | `GROUP BY listing_id` then `SUM(distinct_viewers)` |
| **Contact Actions & Contact Conversion** | Market & Product | `audit_log (CONTACT_REVEALED)` + `conversations` + `messages` | `uniqueContactPairs / NULLIF(listingViewerReach, 0)` (see §8.1) | `7d` / `30d` / `90d` | SQL `UNION` on `(buyer_id, listing_id)` | **Yes** | Indexed CTE on `audit_log_action_created_at_idx` + `conversations` |
| **Interest Conversion** | Market & Product | `favorites.interest_status` | Distribution across 6 statuses + `unclassifiedCount`; progression rate = `(CONTACTED + SHORTLISTED + PURCHASED) / NULLIF(classifiedCount, 0)` | `7d` / `30d` / `90d` (or all active) | `uq_user_favorite` | **After Phase 2 migration** | `GROUP BY interest_status` using `idx_favorites_user_interest_status` |
| **Popular Categories** | Market & Audience | `listings`, `favorites`, `listing_view_events`, `conversations`, `audit_log` | Aggregated views, favorites, and unique contacts per root `Category` | `7d` / `30d` / `90d` | Per-event rules above | **Yes** | SQL CTE joining `listings.category_id` -> root `categories` |
| **Trending Listings (Multi-Signal)** | Market Overview | `listing_view_events`, `favorites`, `listing_comparison_events`, `audit_log`, `conversations` | Weighted multi-signal score (NOT favorites alone): `uniqueContacts * 5 + favorites * 3 + comparisons * 2 + uniqueViewers * 1` within window, returning individual signal counts transparently | `7d` / `30d` / `90d` | Per-event rules above | **Yes** (comparisons start at 0 post-migration) | Single bounded SQL CTE with `LIMIT 10`, cached 60s in Redis |
| **Comparison Activity** | Product Intelligence | `listing_comparison_events` | `COUNT(*)` (daily session comparisons) & `COUNT(DISTINCT comparison_key)` per listing | `7d` / `30d` / `90d` | `uq_listing_comparison_daily_session` | **After Phase 2 migration** | `idx_listing_comp_listing_day` |
| **Regional Demand** | Market, Product, Audience | `listings` -> `areas` -> `cities` -> `governorates` joined with `favorites`, `listing_view_events`, unique contacts | Aggregated by **listing governorate** (supply & demand geography; note: viewer GPS/IP geo is NOT stored, so regional demand reflects demand for listings in each governorate) | `7d` / `30d` / `90d` | Per-event rules above | **Yes** | SQL `GROUP BY governorate.id, name_ar, name_en` |
| **Historical Activity Series** | Market & Product | `listing_view_events`, `favorites`, `conversations`, `audit_log` | Daily time-series via `generate_series(from, to, '1 day')` left-joined to daily counts | `7d` / `30d` / `90d` | Per-event rules above | **Yes** | Bounded `date_trunc('day', ...)` SQL + Redis 60s cache |
| **Device / Platform & Language** | Audience Insights | `users.preferred_language`, `user_devices.platform` | Aggregated counts by language (`ar`/`en`) and device platform (`android`/`ios`) | Active users in window | 1 row per user / device | **Language: Yes; Device: Empty (0 rows in DB — report empty cleanly)** | `GROUP BY` on `users` / `user_devices` |
| **Age Cohorts** | Audience Insights | None (`users` has no DOB/age column) | **Unavailable.** Return `{ available: false, reason: 'Age/DOB is not collected and is never inferred from behavior.' }` | N/A | N/A | **No (explicitly unavailable)** | No DB query |

**Caching Strategy:**  
Use existing `RedisService.getOrSet(key, ttlSeconds = 60, fetcher)` for `market-overview`, `products` list, and `audience` with cache key `intel:v1:<endpoint>:<timeframe>:<categorySlug>:<governorate>`. No unbounded full-table loads into Node.js memory; all aggregations execute in PostgreSQL.

---

## 9. Required Tests (Phase 2 Verification Gate)

### Backend (`backend/` — Jest Unit + Real PostgreSQL Integration)
1. **Favorites Compatibility & Extension:** Existing `GET/POST/DELETE /favorites`, `/favorites/:id/status`, `/listings/:id/favorite` contracts unchanged; sorting, `interestStatus` filter (including `UNCLASSIFIED`), `collectionId` filter, pagination bounds.
2. **Interest Status:** Validation of all 6 enum values + `null` reset; rejects invalid values (`400`); independent of `Listing.availabilityStatus`; `404` when listing not favorited.
3. **Private Notes Isolation & Security (Mandatory):**
   - Owner can create, update, read, delete note; rejects `> 1000` chars (`400`).
   - **Cross-user BOLA test:** Buyer B cannot read, update, or delete Buyer A's note.
   - **Serialization leak test:** Assert `privateNote` / `note` NEVER appears in responses of: Seller Center (`/seller-center/interactions`, `/seller-center/listings`), Listing Detail (`/listings/:id`), Search (`/listings/search`), Admin Listings, and all Admin Intelligence endpoints.
4. **Collections:** Create, rename, delete, list, details, add/remove listing; duplicate name per user handled cleanly; Buyer B receives `404` on Buyer A's collection (read/update/delete/add/remove).
5. **Comparison & Event Integrity:** 2–4 listings validated (rejects `< 2` or `> 4`); returns category-specific `CategoryField` attributes + `unavailableIds` for deleted/unpublished listings; repeated identical compare calls on same day insert **at most 1** row per listing; reversed order `[B, A]` deduplicates with `[A, B]`; Redis rate limit enforced; `viewer_hash` uses HMAC (never raw `userId`).
6. **Admin Intelligence & RBAC:**
   - Unauthenticated -> `401`; staff without `analytics.read` -> `403`; staff with `analytics.read` -> `200`.
   - Contact deduplication test: same buyer doing both `CONTACT_REVEALED` and `Conversation` on the same listing counts as **1** in `uniqueContactPairs`.
   - `ageCohorts.available === false` and `crossListingUniqueViewers.available === false` asserted explicitly.
   - Zero `privateNote` / buyer PII in any analytics payload.

### Flutter (`deal one app/`)
- `flutter analyze` (0 issues).
- Repository & DTO mapping tests (including `interestStatus: null` legacy records, unavailable listings, error mapping).
- Provider tests: bidirectional sync with `favoritesProvider` / `favoriteIdsProvider`, session logout/user-switch reset, Buyer/Seller capability mode preservation, optimistic rollback on API error.
- Auth refresh behavior test & pull-to-refresh / pagination tests.
- Widget tests for all SOLID widgets (Overview, Saved Listings, Collections, Comparison) + loading/error/empty states.
- Responsive tests at `320`, `360`, `375`, `390`, `412`, `430px` + landscape (`844x390`) + Seller Center navigation regression.

### Admin Web (`admin-web/`)
- `npm run build` (`tsc -b && vite build`) + `npm test` (`vitest run`).
- API service + React Query hook tests (date/category/region filters, abort/no duplicate loops).
- RBAC tests (`PagePermissionGuard` blocks users without `analytics.read`).
- Loading, error, empty, and unavailable-metric (`ageCohorts`) state tests.
- Commercial Operations remains explicitly marked Demo-Only with zero backend ad/billing calls.
- Arabic RTL & English LTR rendering tests.

---

## 10. Remaining Decisions Requiring Your Approval

Before any code, schema, or migration is modified, please confirm:

1. **Migration Approval:** Approve the exact Prisma schema diff (§2.2) and migration SQL (§3), including the dedicated `buyer_listing_notes` table, `buyer_collections` / `buyer_collection_items`, `listing_comparison_events`, `idx_listing_views_day`, and nullable `favorites.interest_status` + `favorites.updated_at`.
2. **Legacy Favorites Semantics (§4.2):** Confirm preferred behavior for `favorites.interest_status`:
   - **Option A1 (Recommended):** Nullable `interest_status`; both legacy (31 rows) and newly saved favorites start as `NULL` (unclassified) until the buyer explicitly sets a stage.
   - **Option A2:** Nullable `interest_status`; legacy rows remain `NULL`, newly created favorites default to `INTERESTED` in `FavoritesService.addFavorite()`.
   - **Option B:** Backfill existing 31 rows to `INTERESTED` with an explicit migration note.
3. **HMAC Secret Environment Variable (§7.2):** Approve reading `ANALYTICS_HMAC_SECRET` (and optional `ANALYTICS_HMAC_KEY_VERSION`, default `1`) via `ConfigService` (without modifying `.env` automatically — I will document it in `.env.example` and fall back gracefully in non-production test/dev environments only if approved, or fail-closed in production).
4. **Comparison Rate Limit & Retention (§7.2):** Confirm `30 req/min/user` rate limit on `POST /favorites/compare` and `180-day` retention window for `listing_comparison_events`.
