# Deal One — Real Estate Live Integration Scenario Report

## 1. Accounts Verified in PostgreSQL
- **Buyer**: `+201012732095` (`ahmad khaled`) — `userId: cb512113-037d-4496-b7ce-bdd232c04269`, `sellerStatus: NOT_REQUESTED`, `moderationStatus: active`.
- **Real Estate Seller**: `+201223070571` (`ibrahim elshishtawy`) — `userId: 2b167afb-d626-4586-8abb-b735862f86c5`, `accountId: 44eea31c-764b-4884-b648-30c1d4185bce`, `sellerStatus: APPROVED`, `moderationStatus: active`.

## 2. Seed Script & Created Records
- **Script**: `backend/prisma/seeds/seed-re-live-scenario.ts` (idempotent, safe to re-run, tagged with `isDemo: true` where supported).
- **Seller Listings**: **12 total** (`8` pre-existing + `4` new diverse scenario listings: sale apartment, rent apartment, villa, commercial unit) with real `latitude`/`longitude`, PostGIS `physical_location`/`display_location`, and existing `listing_media` keys.
- **Favorites**: 2 buyer favorites upserted (`uq_user_favorite`).
- **View Events**: 4 daily view events upserted (`uq_listing_view_daily_viewer`).
- **Conversation & Messages**: 1 real conversation (`15d41fe4-c7c5-4f06-bcdf-e3ba5fd9c6e4`) with 2 exchanged messages between buyer and seller.

## 3. How to Re-Run
```bash
cd backend && npx ts-node prisma/seeds/seed-re-live-scenario.ts
```

## 4. Remaining Scope (Not Automated in This Run)
- Real-time WebSocket monitoring UI, Admin Web unified activity monitoring screen, and full E2E rental/inquiry/negotiation/viewing workflows were not modified in this pass to keep changes minimal and safe.
