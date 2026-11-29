-- Non-destructive incremental migration for Full-Stack My Ads Management:
-- 1. ListingModerationHistory table (full decision & rejection audit trail)
-- 2. ListingViewEvent table (deduplicated daily views for 7d/30d analytics)
-- 3. Performance indexes on listings for seller filtering & expiration sweeps

CREATE TABLE IF NOT EXISTS "listing_moderation_history" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "listing_id" UUID NOT NULL,
    "reviewer_id" UUID,
    "decision" VARCHAR(30) NOT NULL,
    "rejection_reason" TEXT,
    "admin_notes" TEXT,
    "previous_status" VARCHAR(30) NOT NULL,
    "new_status" VARCHAR(30) NOT NULL,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "listing_moderation_history_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "listing_moderation_history_listing_id_fkey"
        FOREIGN KEY ("listing_id") REFERENCES "listings"("id")
        ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "idx_listing_mod_history_listing_created"
    ON "listing_moderation_history"("listing_id", "created_at" DESC);

CREATE TABLE IF NOT EXISTS "listing_view_events" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "listing_id" UUID NOT NULL,
    "viewer_hash" VARCHAR(64) NOT NULL,
    "view_day" DATE NOT NULL,
    "viewed_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "listing_view_events_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "listing_view_events_listing_id_fkey"
        FOREIGN KEY ("listing_id") REFERENCES "listings"("id")
        ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE UNIQUE INDEX IF NOT EXISTS "uq_listing_view_daily_viewer"
    ON "listing_view_events"("listing_id", "viewer_hash", "view_day");

CREATE INDEX IF NOT EXISTS "idx_listing_views_listing_day"
    ON "listing_view_events"("listing_id", "view_day" DESC);

CREATE INDEX IF NOT EXISTS "idx_listing_views_listing_at"
    ON "listing_view_events"("listing_id", "viewed_at" DESC);

CREATE INDEX IF NOT EXISTS "idx_listings_account_active_updated"
    ON "listings"("account_id", "deleted_at", "updated_at" DESC);

CREATE INDEX IF NOT EXISTS "idx_listings_account_status"
    ON "listings"("account_id", "moderation_status", "publication_status", "deleted_at");

CREATE INDEX IF NOT EXISTS "idx_listings_pub_expires"
    ON "listings"("publication_status", "expires_at");
