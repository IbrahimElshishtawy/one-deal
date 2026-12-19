# Deal One — Real Estate Live Scenario Phase 2 Report

## 1. Accounts Used
- **Buyer**: `+201012732095` (`cb512113-037d-4496-b7ce-bdd232c04269`)
- **Seller**: `+201223070571` (`2b167afb-d626-4586-8abb-b735862f86c5`), `accountId: 44eea31c-764b-4884-b648-30c1d4185bce`

## 2. Records Seeded & Verified (Idempotent)
Extended `backend/prisma/seeds/seed-re-live-scenario.ts` and ran it **twice** in a row with identical counts:
- **Seller Listings**: `12` (`published` / `approved`)
- **Favorites**: `10` (`uq_user_favorite`)
- **View Events**: `30` (6 listings × 5 days, `uq_listing_view_daily_viewer`)
- **Conversations**: `3` (with exchanged messages in `messages`)
- **Viewing Bookings**: `3` (`DL-TEST-2001` `pending`, `DL-TEST-2002` `confirmed`, `DL-TEST-2003` `completed`)

## 3. Re-Run Command
```bash
cd backend && npx ts-node prisma/seeds/seed-re-live-scenario.ts
```

## 4. Not Automated / Remaining
- Manual mobile device testing switching between Buyer (`01012732095`) and Seller (`01223070571`).
- Admin Web unified scenario monitoring dashboard screen and WebSocket real-time updates were not modified in this pass.
- Rental requests, project inquiries, and negotiation offers were not added to the seed script in this pass.
