# Deal One — Phase 2 Integration Audit v3 (Final Pre-Migration Gate)

**Date:** 2026-12-17  
**Status:** `AWAITING_MIGRATION_APPROVAL` (Audit & Documentation Only — zero source code, Prisma schema, migration, or database changes performed)  
**Supersedes:** `phase2_integration_audit_v2.md`  
**Scope:** Backend (`backend/`), Flutter App (`deal one app/`), Admin Web (`admin-web/`)

---

## 1. Locked Product & Architecture Decisions

All product decisions for Phase 2 are now explicitly locked:

| Decision Area | Locked Rule |
| --- | --- |
| **Legacy & New Favorites `interest_status`** | **Option A1:** `favorites.interest_status` is **nullable** (`NULL` = `UNCLASSIFIED`). All existing (`31` locally) and newly created favorites start with `interest_status = NULL` until the buyer explicitly selects one of the 6 statuses. No silent backfill. |
| **Private Buyer Notes** | Dedicated `buyer_listing_notes` table (schema-level isolation from `favorites` and `listings`) + explicit `select:` hardening on `SellerCenterService.getSellerInteractions`. |
| **HMAC Pseudonymization** | `ANALYTICS_HMAC_SECRET` and `ANALYTICS_HMAC_KEY_VERSION` independently managed via NestJS `ConfigService` (separate from `JWT_SECRET`, never hardcoded, never written to `.env` automatically). Optional ephemeral `ANALYTICS_HMAC_PREVIOUS_SECRET` supported strictly during 24h key rotation overlap windows. |
| **Comparison Rate Limit** | `30` requests per minute per authenticated user (Redis sliding/fixed window). |
| **Comparison Retention** | `180` days rolling retention (`compared_day < CURRENT_DATE - INTERVAL '180 days'`). |
| **Commercial Operations** | **DEMO-ONLY** in Phase 2 (no real ad campaigns, billing, or seller charges). |
| **Age Cohorts** | **Explicitly unavailable** (`available: false`); never inferred from behavior, images, or indirect signals. |

---

## 2. Corrected Integration Map

| Feature | Existing Implementation (Verified) | Missing Functionality / Verified Gaps | Integration Approach |
| --- | --- | --- | --- |
| **Buyer Favorites** | Backend `FavoritesModule` (`GET/POST/DELETE /favorites`, `POST /favorites/:listingId`, `GET /favorites/:listingId/status`, `GET /listings/favorites`, `POST /listings/:listingId/favorite`). Flutter `favoritesProvider` used across Home, Search, Details, Reels, Profile, Activity Hub. | Sorting, `interestStatus` (incl. `UNCLASSIFIED`) & `collectionId` filters, bidirectional sync with `buyerJourneyProvider`, session-change reset. | Reuse & extend `FavoritesModule` with additive query params and response fields; preserve all existing routes and contracts. |
| **Buyer Interest Status** | Flutter `BuyerInterestStatus` enum (`INTERESTED`, `REVIEWING`, `CONTACTED`, `SHORTLISTED`, `PURCHASED`, `NOT_INTERESTED`). Not in DB or backend. | Prisma enum + nullable `favorites.interest_status`, `favorites.updated_at`, validation, ownership-checked `PATCH /favorites/:listingId/interest`. | Option A1: nullable `interest_status` (`NULL` = `UNCLASSIFIED`) for both legacy and newly saved favorites until buyer selects a status. Independent of `Listing` status. |
| **Private Buyer Notes** | In-memory mock string in Flutter. Not in DB or backend. | Owner-only persistence, 1–1000 char validation, deleted/unavailable listing safety, schema-level isolation. | Dedicated `buyer_listing_notes` table + `PATCH /favorites/:listingId/note` (`JwtAuthGuard`, `userId` ownership check) + `SellerCenterService` `select:` hardening. |
| **Buyer Collections** | In-memory mock list in Flutter (create-only). Not in DB or backend. | Persistence, full CRUD (create, rename, delete, details, add/remove listing), normalized per-user uniqueness, ownership checks. | `buyer_collections` (with `normalized_name` + DB unique index & `CHECK` constraints) & `buyer_collection_items` under `FavoritesModule` (`/favorites/collections/*`). |
| **Buyer Comparison** | In-memory mock comparison in Flutter (up to 3 items). Not in backend. | Live listing fetch (2–4 listings), category-specific attributes (`CategoryField` + `Listing.attributes`), unavailable listing handling, daily comparison-set deduplication. | Stateless `POST /favorites/compare` (no duplicate listing table) + `listing_comparison_events` with keyed HMAC, daily comparison-set deduplication, rotation-safe overlap check, and 30 req/min Redis rate limit. |
| **Market Intelligence** | `AdminDashboardAnalyticsService` (basic totals). Admin `MarketOverviewPage.tsx` is 100% synthetic. | Real favorites, per-listing viewer reach, deduplicated contacts, category demand, multi-signal trending listings, regional demand, daily series, 60s Redis cache. | `AdminIntelligenceController` (`GET /admin/intelligence/market-overview`, `@Permissions('analytics.read')`) + Redis `getOrSet`. |
| **Product Intelligence** | `ListingViewEvent`, `Favorite`, `Conversation`, `Message`, `AuditLog (CONTACT_REVEALED)`. Admin `ProductIntelligencePage.tsx` is synthetic. | Per-listing metrics (views, unique viewers, favorites, daily comparison-set events, contact actions, category rank, regional demand, daily history). | `GET /admin/intelligence/products` & `GET /admin/intelligence/products/:listingId`. Untracked metrics reported as `available: false`. |
| **Audience Insights** | `User.preferredLanguage`, `UserDevice.platform` (0 rows locally), `Favorite`, `ListingViewEvent`, `Area/City/Governorate`. Admin `AudienceInsightsPage.tsx` is synthetic. | Privacy-safe regional distribution, category interests, engagement patterns, platform/language split; explicit `ageCohorts: { available: false }`. | `GET /admin/intelligence/audience` (anonymized aggregates only, zero PII, zero private notes). |
| **Commercial Operations** | Admin `CommercialOperationsPage.tsx` is demo-only. | SOLID component modularization + full EN/AR localization. | **Remain DEMO-ONLY**. |

---

## 3. Corrected Prisma Schema Diff (`backend/prisma/schema.prisma`)

> Verified against live PostgreSQL `public.favorites` (4 existing columns: `id`, `user_id`, `listing_id`, `created_at`; **no** `updated_at`; 4 existing indexes; 2 existing FKs) and `public.listing_view_events` (4 existing indexes; no leading `view_day` index). Zero existing columns, constraints, or indexes are duplicated or altered.

```prisma
// --- ADD ENUM (MODULE 6: USER ENGAGEMENT, FAVORITES & REPORTS) ---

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

// --- ADD BUYER COLLECTIONS MODELS (Normalized DB-Enforced Uniqueness) ---
model BuyerCollection {
  id             String   @id @default(uuid()) @db.Uuid
  userId         String   @map("user_id") @db.Uuid
  name           String   @db.VarChar(100)
  normalizedName String   @map("normalized_name") @db.VarChar(100)
  description    String?  @db.VarChar(240)
  colorHex       String?  @map("color_hex") @db.VarChar(16)
  createdAt      DateTime @default(now()) @map("created_at") @db.Timestamptz
  updatedAt      DateTime @default(now()) @updatedAt @map("updated_at") @db.Timestamptz

  user  User                  @relation(fields: [userId], references: [id], onDelete: Cascade)
  items BuyerCollectionItem[]

  @@unique([userId, normalizedName], name: "uq_buyer_collection_user_normalized_name")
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

// --- ADD COMPARISON EVENT MODEL (Daily Comparison-Set Deduplication, Keyed HMAC) ---
model ListingComparisonEvent {
  id            String   @id @default(uuid()) @db.Uuid
  listingId     String   @map("listing_id") @db.Uuid
  viewerHash    String   @map("viewer_hash") @db.VarChar(64)
  comparisonKey String   @map("comparison_key") @db.VarChar(64)
  keyVersion    Int      @default(1) @map("key_version") @db.SmallInt
  comparedDay   DateTime @map("compared_day") @db.Date
  comparedAt    DateTime @default(now()) @map("compared_at") @db.Timestamptz

  listing Listing @relation(fields: [listingId], references: [id], onDelete: Cascade)

  @@unique([listingId, viewerHash, comparisonKey, comparedDay, keyVersion], name: "uq_listing_comparison_daily_set")
  @@index([listingId, comparisonKey, comparedDay], name: "idx_listing_comp_dedup_lookup")
  @@index([listingId, comparedDay(sort: Desc)], name: "idx_listing_comp_listing_day")
  @@index([comparedDay(sort: Desc)], name: "idx_listing_comp_day")
  @@map("listing_comparison_events")
}

// --- ADD INDEX TO ListingViewEvent (lines 1478–1491) ---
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

## 4. Corrected Migration SQL

Target path: `backend/prisma/migrations/<YYYYMMDDHHMMSS>_add_buyer_journey_and_comparison_events/migration.sql`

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

-- 2. Extend public.favorites with nullable interest_status (Option A1: NULL = UNCLASSIFIED) and updated_at
-- Metadata-only operation in PostgreSQL 11+ (no table rewrite).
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

-- 4. Create dedicated buyer_listing_notes table (schema-level isolation)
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

-- 5. Create buyer_collections with DB-enforced normalized name uniqueness
CREATE TABLE "buyer_collections" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "user_id" UUID NOT NULL,
  "name" VARCHAR(100) NOT NULL,
  "normalized_name" VARCHAR(100) NOT NULL,
  "description" VARCHAR(240),
  "color_hex" VARCHAR(16),
  "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT "buyer_collections_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "chk_buyer_collections_name_nonempty" CHECK (char_length(btrim("name")) >= 1),
  CONSTRAINT "chk_buyer_collections_norm_nonempty" CHECK (char_length("normalized_name") >= 1),
  CONSTRAINT "chk_buyer_collections_norm_canonical"
    CHECK ("normalized_name" = lower(btrim("normalized_name")))
);

CREATE UNIQUE INDEX "uq_buyer_collection_user_normalized_name"
  ON "buyer_collections" ("user_id", "normalized_name");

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

-- 6. Create listing_comparison_events (daily comparison-set deduplication, keyed HMAC)
CREATE TABLE "listing_comparison_events" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "listing_id" UUID NOT NULL,
  "viewer_hash" VARCHAR(64) NOT NULL,
  "comparison_key" VARCHAR(64) NOT NULL,
  "key_version" SMALLINT NOT NULL DEFAULT 1,
  "compared_day" DATE NOT NULL,
  "compared_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT "listing_comparison_events_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "chk_listing_comp_key_version_pos" CHECK ("key_version" >= 1)
);

CREATE UNIQUE INDEX "uq_listing_comparison_daily_set"
  ON "listing_comparison_events" (
    "listing_id",
    "viewer_hash",
    "comparison_key",
    "compared_day",
    "key_version"
  );

CREATE INDEX "idx_listing_comp_dedup_lookup"
  ON "listing_comparison_events" ("listing_id", "comparison_key", "compared_day");

CREATE INDEX "idx_listing_comp_listing_day"
  ON "listing_comparison_events" ("listing_id", "compared_day" DESC);

CREATE INDEX "idx_listing_comp_day"
  ON "listing_comparison_events" ("compared_day" DESC);

ALTER TABLE "listing_comparison_events"
  ADD CONSTRAINT "listing_comparison_events_listing_id_fkey"
    FOREIGN KEY ("listing_id") REFERENCES "listings"("id")
    ON DELETE CASCADE ON UPDATE CASCADE;
```

---

## 5. Final Comparison Deduplication & HMAC Key Rotation Strategy

### 5.1 Accurate Terminology: Daily Comparison-Set Deduplication
- This mechanism implements **daily comparison-set deduplication**, **NOT** true browser/app session deduplication:
  - Multiple requests by the same authenticated buyer on the same UTC day (`compared_day`) for the same unordered listing set (`[A, B]` or `[B, A]`) collapse to **1 event per listing per UTC day**.
  - Comparing `[A, B]` at 23:59 UTC and again at 00:01 UTC the next day counts as 2 daily comparison-set events (one per UTC day).
  - Comparing `[A, B]` and `[A, C]` on the same day produces two distinct `comparison_key` values, recording 2 daily comparison-set events for listing `A` (1 for `{A, B}` and 1 for `{A, C}`).
- `comparison_key` = `sha256([...new Set(listingIds)].sort().join(':'))` (64 hex chars).

### 5.2 Keyed HMAC Pseudonymization & Zero-Duplicate Rotation Strategy
- **Never store raw `userId`** in `listing_comparison_events`.
- **Hash formula:** `viewerHash = HMAC-SHA256(key = ANALYTICS_HMAC_SECRET, message = "u:${userId}")` (64 hex chars), tagged with `key_version = ANALYTICS_HMAC_KEY_VERSION` (positive `SMALLINT`, default `1`).
- **Why `key_version` alone is not sufficient for mid-day rotation:**
  - Including `key_version` in `uq_listing_comparison_daily_set (listing_id, viewer_hash, comparison_key, compared_day, key_version)` namespaces each key cleanly in the schema, **but** rotating `ANALYTICS_HMAC_SECRET` mid-day changes `viewer_hash` for the same user on the same `compared_day`. Without a rotation-overlap guard, the same user comparing `[A, B]` before and after a mid-day rotation would insert a second row on the same day.
- **Rotation-Safe Zero-Duplicate Protocol (Two-Layer Guarantee):**
  1. **Preferred Operational Window:** Schedule `ANALYTICS_HMAC_SECRET` + `ANALYTICS_HMAC_KEY_VERSION` rotations at `00:00 UTC` (aligned with `compared_day` rollover).
  2. **Mid-Day Rotation Overlap Guard (Enforced in Code):** During any rotation, set `ANALYTICS_HMAC_PREVIOUS_SECRET` (and `ANALYTICS_HMAC_PREVIOUS_KEY_VERSION`) alongside the new `ANALYTICS_HMAC_SECRET` / `ANALYTICS_HMAC_KEY_VERSION` for 24 hours. When `ANALYTICS_HMAC_PREVIOUS_SECRET` is configured, the write path computes both `currentViewerHash` and `previousViewerHash` and executes an atomic conditional insert per listing:
     ```sql
     INSERT INTO listing_comparison_events
       (id, listing_id, viewer_hash, comparison_key, key_version, compared_day)
     SELECT gen_random_uuid(), $listingId, $currentViewerHash, $comparisonKey, $keyVersion, $comparedDay
     WHERE NOT EXISTS (
       SELECT 1
       FROM listing_comparison_events
       WHERE listing_id = $listingId
         AND comparison_key = $comparisonKey
         AND compared_day = $comparedDay
         AND (
           (viewer_hash = $currentViewerHash AND key_version = $keyVersion)
           OR
           (viewer_hash = $previousViewerHash AND key_version = $previousKeyVersion)
         )
     )
     ON CONFLICT (listing_id, viewer_hash, comparison_key, compared_day, key_version) DO NOTHING;
     ```
     - Supported by `idx_listing_comp_dedup_lookup (listing_id, comparison_key, compared_day)` — fast index-only/index probe.
     - Guarantees **zero duplicate daily comparison counts** even if rotation happens mid-day, without ever persisting raw `userId`.
     - After 24 hours (next UTC day), remove `ANALYTICS_HMAC_PREVIOUS_SECRET` from environment config.
  3. **Production Fail-Closed Rule:** If `ANALYTICS_HMAC_SECRET` is unset in `NODE_ENV=production`, log a structured error and skip writing comparison events (never fall back to a hardcoded secret and never fail the buyer's `POST /favorites/compare` response).
- **Rate Limiting:** `redis.checkRateLimit(\`compare:rl:\${userId}\`, 30, 60)` — max 30 compare requests/minute per authenticated user.
- **Retention & Deletion:** `180-day` rolling purge (`DELETE FROM listing_comparison_events WHERE compared_day < CURRENT_DATE - INTERVAL '180 days'`); `ON DELETE CASCADE` on `listing_id`; no FK to `users` and no PII.

---

## 6. Normalized Collection Name Uniqueness Strategy

- **Application Normalization (`normalizeCollectionName(input)`):**
  1. Trim leading/trailing whitespace (`input.trim()`).
  2. Collapse internal runs of whitespace into a single space (`replace(/\s+/g, ' ')`) -> stored as display `name` (1–100 chars).
  3. Normalize Unicode to NFC (`normalize('NFC')`), apply `.toLowerCase()` (handles Latin case-folding; Arabic letters are unaffected by `.toLowerCase()`), and apply `normalizeArabicText()` **only** if we want Arabic alef/taa-marbuta folding — or keep canonical `NFC + trim + collapse-whitespace + lower()` so Arabic characters remain exact and match PostgreSQL's `CHECK ("normalized_name" = lower(btrim("normalized_name")))`.
     - **Selected Canonical Rule (Exact DB/App Parity):** `displayName = raw.trim().replace(/\s+/g, ' ')`; `normalizedName = displayName.normalize('NFC').toLowerCase()`.
     - This guarantees `"  My Cars  "`, `"my cars"`, and `"MY   CARS"` all normalize to `"my cars"`, while preserving `"My Cars"` for display and never corrupting Arabic text.
- **Database-Level Enforcement (Not Application-Only):**
  - `UNIQUE INDEX uq_buyer_collection_user_normalized_name ON buyer_collections (user_id, normalized_name)` prevents duplicates even under parallel concurrent requests.
  - `CHECK (char_length(btrim(name)) >= 1)`, `CHECK (char_length(normalized_name) >= 1)`, and `CHECK (normalized_name = lower(btrim(normalized_name)))` enforce invariants even for direct SQL writes.
  - Prisma `P2002` unique violation maps cleanly to `409 Conflict` ("A collection with this name already exists").
- **Existing Data Impact:** `buyer_collections` is a new table; zero existing user data or unrelated names are modified.

---

## 7. Corrected Analytics & Contact Conversion Definitions

### 7.1 Contact Actions & First-Message Definition

| Metric | Data Source | Exact Calculation & Deduplication Rule |
| --- | --- | --- |
| **Phone / WhatsApp Contact Reveals (`phoneReveals`)** | `audit_log` (`action = 'CONTACT_REVEALED'`, `target_entity = 'Listing'`) | Windowed `[from, to]`: report both `totalPhoneReveals = COUNT(*)` and `uniquePhoneRevealPairs = COUNT(DISTINCT (actor_id, target_id))`. Never use cumulative `listings.contact_reveals_count` (15,232 seeded sum) for windowed metrics. |
| **Conversations Started (`conversationsStarted`)** | `conversations` (`created_at BETWEEN from AND to`) | `COUNT(*)` — naturally unique per `(buyer_user_id, listing_id)` via `conversations_listing_id_buyer_user_id_key`. |
| **First-Message Conversions (`conversationsWithFirstMessage`)** | `conversations c` joined to `messages m` (`messages_conversation_id_sent_at_idx`) | Compute `first_buyer_msg_at = MIN(m.sent_at)` per `conversation_id` where `m.sender_user_id = c.buyer_user_id`. Count conversations where `first_buyer_msg_at >= from AND first_buyer_msg_at <= to`. **A later follow-up message in `[from, to]` on a conversation whose first buyer message occurred before `from` is NEVER counted as a first-message conversion.** |
| **Deduplicated Unique Buyer-Listing Contacts (`uniqueContactPairs`)** | `audit_log (CONTACT_REVEALED)` `UNION` `conversations` | `COUNT(*)` of SQL `UNION` of `(actor_id::uuid, target_id::uuid)` from `audit_log` (in `[from, to]`) and `(buyer_user_id, listing_id)` from `conversations` (in `[from, to]`). Guarantees a buyer who reveals a phone AND opens chat on the same listing counts as **1**. |
| **Per-Listing Contact Rate (`perListingContactRate`)** | `uniqueContactPairs` / `listingViewerReach` | `uniqueContactPairs / NULLIF(listingViewerReach, 0)`. **Explicitly labeled in API & UI as "Per-Listing Contact Rate (Contacts ÷ Sum of Per-Listing Unique Viewers)"** — never "Platform Unique User Conversion Rate". |

### 7.2 Viewer Reach Limitation (Explicitly Labeled)
- `listing_view_events.viewer_hash` is computed as `sha256(listingId + ':' + rawKey)` — it is **listing-scoped**.
- Therefore:
  - **Per-Listing Unique Viewers** (`Product Intelligence`): `COUNT(DISTINCT viewer_hash)` for a specific `listing_id` — **exact and available**.
  - **Market-Level `listingViewerReach`** (`Market Overview`): `SUM(per_listing_unique_viewers)` across listings — **explicitly documented and labeled in API & UI as the sum of per-listing unique viewer counts, NOT platform-wide unique users**.
  - **Platform-Wide Cross-Listing Unique Users**: `{ available: false, reason: 'viewer_hash is listing-scoped; cross-listing unique user count is not tracked.' }`.

### 7.3 Interest Conversion Metrics (Separated — No Conflation)

All 6 `BuyerInterestStatus` values are reported **individually**, plus `unclassifiedCount` (`interest_status IS NULL`, preserving all historical & newly-unclassified records):

- **Individual Stage Breakdown (exact counts + share of `totalFavorites` and share of `classifiedCount`):**
  - `INTERESTED`
  - `REVIEWING`
  - `CONTACTED`
  - `SHORTLISTED`
  - `PURCHASED`
  - `NOT_INTERESTED`
  - `UNCLASSIFIED` (`interest_status IS NULL`)
- **Three Distinct, Non-Overlapping Conversion Rates** (denominator `classifiedCount = totalFavorites - unclassifiedCount`, returning `null` when `classifiedCount === 0`; also returning `classificationCoverage = classifiedCount / NULLIF(totalFavorites, 0)`):
  1. **Buyer-Marked Contact Rate (`interestContactRate`):** `contactedCount / NULLIF(classifiedCount, 0)` — strictly `CONTACTED` only (kept separate from system-tracked `uniqueContactPairs`).
  2. **Purchase Intent Rate (`purchaseIntentRate`):** `shortlistedCount / NULLIF(classifiedCount, 0)` — strictly `SHORTLISTED` only (active shortlist intent; NOT merged with `CONTACTED` or `PURCHASED`).
  3. **Purchased Status Rate (`purchasedStatusRate`):** `purchasedCount / NULLIF(classifiedCount, 0)` — strictly `PURCHASED` only. **API metadata and Admin Web UI MUST display an explicit disclaimer:** *"Buyer-selected status only; does not independently verify a completed marketplace transaction, order, or payment."*

### 7.4 Complete Metric Availability Matrix

| Metric | Source | Window | Deduplication | Available? | Query Strategy |
| --- | --- | --- | --- | --- | --- |
| Total Favorite Actions | `favorites` | `7d`/`30d`/`90d` | `uq_user_favorite` | Yes | `idx_favorites_created_at` |
| Listing Views (Windowed) | `listing_view_events` | `7d`/`30d`/`90d` | Daily `(listing_id, viewer_hash, view_day)` | Yes | `idx_listing_views_day` / `idx_listing_views_listing_day` |
| Per-Listing Unique Viewers | `listing_view_events` | `7d`/`30d`/`90d` | `COUNT(DISTINCT viewer_hash)` per listing | Yes | `idx_listing_views_listing_day` |
| Listing-Viewer Reach (`listingViewerReach`) | `listing_view_events` | `7d`/`30d`/`90d` | `SUM` of per-listing distinct `viewer_hash` (NOT platform-wide unique users) | Yes (labeled) | `GROUP BY listing_id` then `SUM` |
| Platform-Wide Unique Users | N/A | N/A | N/A | **No (`available: false`)** | None |
| Daily Comparison-Set Activity | `listing_comparison_events` | `7d`/`30d`/`90d` | Daily `(listing_id, viewer_hash, comparison_key, compared_day, key_version)` + rotation guard | Post-migration | `idx_listing_comp_listing_day` |
| Phone Reveals / Conversations / First-Message / Unique Contacts | `audit_log`, `conversations`, `messages` | `7d`/`30d`/`90d` | `UNION` on `(buyer_id, listing_id)`; `MIN(sent_at)` for first buyer message | Yes | `audit_log_action_created_at_idx`, `conversations`, `messages_conversation_id_sent_at_idx` |
| Interest Status Breakdown & 3 Separate Rates | `favorites.interest_status` | Windowed / active | `uq_user_favorite`; `UNCLASSIFIED` preserved | Post-migration | `idx_favorites_user_interest_status` |
| Trending Listings (Multi-Signal) | Views + Favorites + Comparisons + Unique Contacts | `7d`/`30d`/`90d` | Per-event rules above; score `uniqueContacts*5 + favorites*3 + comparisons*2 + uniqueViewers*1` | Yes | Bounded SQL CTE (`LIMIT 10`) + 60s Redis cache |
| Regional Demand | `listings` -> `governorates` | `7d`/`30d`/`90d` | Per-event rules (listing governorate demand; viewer GPS/IP geo not tracked) | Yes | SQL `GROUP BY governorate` |
| Language & Device Platform | `users.preferred_language`, `user_devices.platform` | Active in window | 1 row/user, 1 row/device | Language: Yes; Devices: Empty (0 rows locally) | `GROUP BY` |
| Age Cohorts | None | N/A | N/A | **No (`available: false`)** | None |

---

## 8. API Contracts, Privacy & Safe Recovery Summary

- **Existing Favorites API compatibility:** All 7 existing routes (`GET/POST/DELETE /favorites`, `POST /favorites/:listingId`, `GET /favorites/:listingId/status`, `GET /listings/favorites`, `POST /listings/:listingId/favorite`) preserved with zero breaking changes. Static routes (`/favorites/summary`, `/favorites/collections`, `/favorites/compare`) registered **before** parameterized `:listingId` routes.
- **Private Note Isolation:** Dedicated `buyer_listing_notes` table + `SellerCenterService.getSellerInteractions` (`seller-center.service.ts:1285`) hardened to explicit `select:`. Zero seller, public listing, search, or admin analytics endpoints can query or serialize `buyer_listing_notes`.
- **Safe Migration & Recovery:**
  - Mandatory `pg_dump -Fc` backup + PITR verification + isolated dry-run (`prisma migrate deploy`, never `db push`) before production deployment.
  - Forward migration is strictly additive; old app binaries remain compatible during rolling deploys.
  - **Destructive rollback warning:** Dropping populated Phase 2 tables/columns permanently destroys newly created user notes, collections, and interest statuses. Production recovery must prefer **application rollback** (keeping additive schema) or encrypted table export prior to any schema drop.

---

## 9. Updated Required Tests

### Backend (`backend/` — Jest Unit + Real PostgreSQL Integration)
1. **Favorites Compatibility & Option A1 Semantics:** Existing 7 routes preserved; legacy and newly created favorites both have `interestStatus === null` (`UNCLASSIFIED`) until updated; `UNCLASSIFIED` filter works cleanly.
2. **Interest Status:** Validates all 6 enum values + `null` reset; rejects invalid values (`400`); independent of `Listing` status.
3. **Private Notes Isolation (Mandatory):** Owner CRUD + 1–1000 char validation; cross-user BOLA returns `404`; serialization leak test asserting `privateNote`/`note` NEVER appears in Seller Center (`/seller-center/interactions`, `/seller-center/listings`), Listing Detail, Search, Admin Listings, or any Admin Intelligence response.
4. **Collection Normalized Uniqueness:** Creating `"  My Cars  "` then `"my cars"` or `"MY   CARS"` for the same user fails with `409 Conflict` (and DB constraint `uq_buyer_collection_user_normalized_name` rejects direct/concurrent duplicates); different users may share the same collection name; cross-user BOLA returns `404`.
5. **Comparison Daily-Set Deduplication & HMAC Rotation:**
   - Rejects `< 2` or `> 4` listings; returns category-specific `CategoryField` attributes + `unavailableIds`.
   - Repeated `[A, B]` and reversed `[B, A]` on the same UTC day insert **at most 1** row per listing.
   - **Mid-day HMAC rotation test:** Rotating from `v1` (`ANALYTICS_HMAC_PREVIOUS_SECRET`) to `v2` (`ANALYTICS_HMAC_SECRET`) on the same UTC day inserts **0 duplicate rows** for an already-compared set.
   - Redis rate limit (`30/min/user`) returns `429` on excess calls.
   - Asserts raw `userId` never appears in `listing_comparison_events`.
6. **Admin Intelligence Accuracy & RBAC:**
   - `401` unauthenticated, `403` without `analytics.read`, `200` with `analytics.read`.
   - **First-message conversion test:** Conversation with first buyer message *before* window and follow-up message *inside* window is **NOT** counted in `conversationsWithFirstMessage`.
   - **Contact deduplication test:** Buyer doing both `CONTACT_REVEALED` and `Conversation` on same listing counts as **1** in `uniqueContactPairs`.
   - **Interest rates test:** All 6 statuses + `UNCLASSIFIED` reported separately; `interestContactRate`, `purchaseIntentRate`, and `purchasedStatusRate` computed independently without conflation, with self-reported disclaimer on `PURCHASED`.
   - Asserts `ageCohorts.available === false`, `crossListingUniqueViewers.available === false`, and `listingViewerReach` metadata explicitly notes per-listing sum.

### Flutter (`deal one app/`) & Admin Web (`admin-web/`)
- **Flutter:** `flutter analyze` (0 issues), repository/DTO/provider tests (Option A1 `null` unclassified status, bidirectional sync with `favoritesProvider`, session reset, Buyer/Seller mode preservation, auth refresh), SOLID widget tests, responsive tests (`320`–`430px` + landscape `844x390`), Seller Center regression tests.
- **Admin Web:** `npm run build` (`tsc -b && vite build`), `npm test` (`vitest run`), RBAC guard tests, API/React Query hook tests, loading/error/empty/unavailable-metric states, explicit `PURCHASED` & `listingViewerReach` disclaimers, Demo-Only Commercial Operations verification, RTL/LTR tests.

---

## 10. Ready for Migration Approval

All four remaining audit items are resolved and all product decisions are locked in §1.  
Please confirm explicit approval to:
1. Update `backend/prisma/schema.prisma` per §3 and create/deploy the additive migration per §4 (first verified on an isolated DB, then local dev DB).
2. Begin controlled Phase 2 implementation: **Step 2 (Backend) -> Step 3 (Flutter) -> Step 4 (Admin Web) -> Step 5 (Full Verification & Final Report)**.
