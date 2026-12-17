import { execSync } from 'child_process';
import { ConflictException, NotFoundException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { PrismaClient } from '@prisma/client';
import { FavoritesService } from '../src/modules/favorites/favorites.service';
import { BuyerCollectionsService } from '../src/modules/favorites/buyer-collections.service';
import { BuyerComparisonService } from '../src/modules/favorites/buyer-comparison.service';
import { SellerCenterService } from '../src/modules/seller-center/seller-center.service';
import { AdminIntelligenceService } from '../src/modules/admin-operations/services/admin-intelligence.service';
import { ComparisonEventsRetentionProcessor } from '../src/workers/comparison-events-retention.processor';

const TEMP_DB = 'deal_one_phase2_e2e_test';

describe('Phase 2 Real PostgreSQL Integration & Concurrency Suite', () => {
  let adminPrisma: PrismaClient;
  let prisma: PrismaClient;
  let favoritesService: FavoritesService;
  let collectionsService: BuyerCollectionsService;
  let comparisonService: BuyerComparisonService;
  let sellerCenterService: SellerCenterService;
  let intelligenceService: AdminIntelligenceService;
  let retentionProcessor: ComparisonEventsRetentionProcessor;

  let buyerAId: string;
  let buyerBId: string;
  let sellerUserId: string;
  let sellerAccountId: string;
  let categoryId: string;
  let areaId: string;
  let listing1Id: string;
  let listing2Id: string;
  let listing3Id: string;

  beforeAll(async () => {
    const baseUrl = new URL(process.env.DATABASE_URL!);
    const adminUrl = new URL(baseUrl.toString());
    adminUrl.pathname = '/postgres';
    const tempUrl = new URL(baseUrl.toString());
    tempUrl.pathname = `/${TEMP_DB}`;

    adminPrisma = new PrismaClient({
      datasources: { db: { url: adminUrl.toString() } },
    });
    await adminPrisma.$executeRawUnsafe(
      `DROP DATABASE IF EXISTS "${TEMP_DB}" WITH (FORCE)`,
    );
    await adminPrisma.$executeRawUnsafe(`CREATE DATABASE "${TEMP_DB}"`);

    const bootstrapPrisma = new PrismaClient({
      datasources: { db: { url: tempUrl.toString() } },
    });
    await bootstrapPrisma.$executeRawUnsafe(
      `CREATE EXTENSION IF NOT EXISTS postgis`,
    );
    await bootstrapPrisma.$executeRawUnsafe(
      `CREATE EXTENSION IF NOT EXISTS pgcrypto`,
    );
    await bootstrapPrisma.$disconnect();

    execSync('npx prisma migrate deploy', {
      env: { ...process.env, DATABASE_URL: tempUrl.toString() },
      stdio: 'pipe',
    });

    prisma = new PrismaClient({
      datasources: { db: { url: tempUrl.toString() } },
    });
    await prisma.$connect();
    // Pre-existing schema drift in older listings migrations (moderation_notes in schema.prisma)
    await prisma.$executeRawUnsafe(
      `ALTER TABLE "listings" ADD COLUMN IF NOT EXISTS "moderation_notes" TEXT`,
    );

    const mockConfig = {
      get: (key: string) => {
        if (key === 'ANALYTICS_HMAC_SECRET') return 'test-hmac-secret-v1-32-chars-minimum';
        if (key === 'ANALYTICS_HMAC_KEY_VERSION') return '1';
        return undefined;
      },
    } as unknown as ConfigService;

    favoritesService = new FavoritesService(prisma as any);
    collectionsService = new BuyerCollectionsService(prisma as any);
    comparisonService = new BuyerComparisonService(prisma as any, mockConfig);
    sellerCenterService = new SellerCenterService(prisma as any);
    intelligenceService = new AdminIntelligenceService(prisma as any);
    retentionProcessor = new ComparisonEventsRetentionProcessor(prisma as any);

    // Seed minimal isolated relational graph
    const gov = await prisma.governorate.create({
      data: { nameAr: 'القاهرة', nameEn: 'Cairo', slug: 'cairo' },
    });
    const city = await prisma.city.create({
      data: {
        governorateId: gov.id,
        nameAr: 'القاهرة الجديدة',
        nameEn: 'New Cairo',
        slug: 'new-cairo',
      },
    });
    const area = await prisma.area.create({
      data: { cityId: city.id, nameAr: 'التجمع الخامس', nameEn: 'Fifth Settlement' },
    });
    areaId = area.id;

    const category = await prisma.category.create({
      data: {
        nameAr: 'عقارات',
        nameEn: 'Real Estate',
        slug: 'real-estate',
        fields: {
          create: [
            {
              fieldKey: 'area_sqm',
              labelAr: 'المساحة',
              labelEn: 'Area (sqm)',
              fieldType: 'number',
              sortOrder: 1,
            },
          ],
        },
      },
    });
    categoryId = category.id;

    const [buyerA, buyerB, sellerUser] = await Promise.all([
      prisma.user.create({
        data: {
          phone: '+201000000001',
          fullName: 'Buyer Alpha',
          preferredLanguage: 'ar',
        },
      }),
      prisma.user.create({
        data: {
          phone: '+201000000002',
          fullName: 'Buyer Beta',
          preferredLanguage: 'en',
        },
      }),
      prisma.user.create({
        data: {
          phone: '+201000000003',
          fullName: 'Seller One',
          preferredLanguage: 'ar',
        },
      }),
    ]);
    buyerAId = buyerA.id;
    buyerBId = buyerB.id;
    sellerUserId = sellerUser.id;

    const sellerAccount = await prisma.account.create({
      data: {
        ownerUserId: sellerUserId,
        accountType: 'individual',
        displayName: 'Seller Store',
        slug: 'seller-store-phase2',
        verificationStatus: 'approved',
      },
    });
    sellerAccountId = sellerAccount.id;

    const createListing = (title: string, price: number, areaSqm: number) =>
      prisma.listing.create({
        data: {
          accountId: sellerAccountId,
          categoryId,
          areaId,
          title,
          description: `Description for ${title}`,
          price,
          currency: 'EGP',
          listingKind: 'sale',
          moderationStatus: 'approved',
          publicationStatus: 'published',
          availabilityStatus: 'available',
          expiresAt: new Date(Date.now() + 30 * 24 * 60 * 60 * 1000),
          attributes: { area_sqm: areaSqm },
        },
      });

    const [l1, l2, l3] = await Promise.all([
      createListing('شقة التجمع 180م', 4500000, 180),
      createListing('شقة مدينتي 150م', 3800000, 150),
      createListing('فيلا الشيخ زايد 320م', 9500000, 320),
    ]);
    listing1Id = l1.id;
    listing2Id = l2.id;
    listing3Id = l3.id;
  }, 60000);

  afterAll(async () => {
    if (prisma) await prisma.$disconnect();
    if (adminPrisma) {
      await adminPrisma
        .$executeRawUnsafe(`DROP DATABASE IF EXISTS "${TEMP_DB}" WITH (FORCE)`)
        .catch(() => {});
      await adminPrisma.$disconnect();
    }
  });

  it('1. Option A1: new favorites start NULL (UNCLASSIFIED), can be updated and reset to NULL', async () => {
    const added = await favoritesService.addFavorite(buyerAId, listing1Id);
    expect(added.interestStatus).toBeNull();

    const listUnclassified = await favoritesService.getMyFavorites(buyerAId, {
      interestStatus: 'UNCLASSIFIED',
    });
    expect(listUnclassified.data).toHaveLength(1);
    expect(listUnclassified.data[0].interestStatus).toBeNull();

    const updated = await favoritesService.updateInterestStatus(
      buyerAId,
      listing1Id,
      'SHORTLISTED',
    );
    expect(updated.interestStatus).toBe('SHORTLISTED');

    const reset = await favoritesService.updateInterestStatus(
      buyerAId,
      listing1Id,
      null,
    );
    expect(reset.interestStatus).toBeNull();
  });

  it('2. Private notes isolation: owner-only CRUD, cross-user BOLA blocked, zero serialization leak in Seller Center & Admin Intelligence', async () => {
    const secretNote = 'TOP_SECRET_BUYER_BUDGET_3.9M_EGP';
    await favoritesService.upsertPrivateNote(buyerAId, listing1Id, secretNote);

    const ownerRead = await favoritesService.getPrivateNote(buyerAId, listing1Id);
    expect(ownerRead.privateNote).toBe(secretNote);

    // Cross-user BOLA: Buyer B sees null and never learns Buyer A has a note
    const otherRead = await favoritesService.getPrivateNote(buyerBId, listing1Id);
    expect(otherRead.privateNote).toBeNull();

    // Serialization leak check: Seller Center interactions
    const sellerInteractions = await sellerCenterService.getInteractions(
      sellerUserId,
      { type: 'all' } as any,
    );
    const sellerJson = JSON.stringify(sellerInteractions);
    expect(sellerJson).not.toContain(secretNote);
    expect(sellerJson).not.toContain('privateNote');

    // Serialization leak check: Admin Intelligence
    const [market, products, productDetail, audience] = await Promise.all([
      intelligenceService.getMarketOverview({ timeframe: '30d' }),
      intelligenceService.getProductsIntelligence({ timeframe: '30d' }),
      intelligenceService.getProductDetailIntelligence(listing1Id, '30d'),
      intelligenceService.getAudienceInsights({ timeframe: '30d' }),
    ]);
    const intelJson = JSON.stringify({ market, products, productDetail, audience });
    expect(intelJson).not.toContain(secretNote);
    expect(intelJson).not.toContain('"privateNote":');
  });

  it('3. Collection normalized uniqueness: casing, whitespace, Arabic, concurrent duplicates, and direct SQL CHECK enforcement', async () => {
    // Concurrent parallel duplicate creation with different casing & whitespace
    const results = await Promise.allSettled([
      collectionsService.createCollection(buyerAId, { name: '  My   Cars  ' }),
      collectionsService.createCollection(buyerAId, { name: 'my cars' }),
      collectionsService.createCollection(buyerAId, { name: 'MY   CARS' }),
    ]);

    const fulfilled = results.filter((r) => r.status === 'fulfilled');
    const rejected = results.filter((r) => r.status === 'rejected');
    expect(fulfilled).toHaveLength(1);
    expect(rejected).toHaveLength(2);
    for (const r of rejected) {
      expect((r as PromiseRejectedResult).reason).toBeInstanceOf(
        ConflictException,
      );
    }

    // Arabic normalized duplicate
    const arCol = await collectionsService.createCollection(buyerAId, {
      name: '  شقق   التجمع  ',
    });
    await expect(
      collectionsService.createCollection(buyerAId, { name: 'شقق التجمع' }),
    ).rejects.toThrow(ConflictException);

    // Cross-user isolation: Buyer B gets 404 on Buyer A's collection
    await expect(
      collectionsService.getCollectionDetails(buyerBId, arCol.id),
    ).rejects.toThrow(NotFoundException);

    // Direct SQL invalid normalized_name rejected by PostgreSQL CHECK constraint (23514)
    await expect(
      prisma.$executeRawUnsafe(
        `INSERT INTO buyer_collections (id, user_id, name, normalized_name) VALUES (gen_random_uuid(), '${buyerAId}', 'Bad', 'NOT_LOWERCASED')`,
      ),
    ).rejects.toThrow(/chk_buyer_collections_norm_canonical|23514/);
  });

  it('4. Comparison HMAC rotation concurrency: simultaneous current(v2) and previous(v1) requests create ZERO duplicate daily events and store NO raw userId', async () => {
    const secretV1 = 'hmac-secret-v1-for-rotation-concurrency-test';
    const secretV2 = 'hmac-secret-v2-for-rotation-concurrency-test';

    // Simulate two backend instances during 2-phase rolling key rotation:
    // Instance A (v1 with next=v2) and Instance B (v2 with prev=v1) execute concurrently
    const instanceAConfig = {
      secret: secretV1,
      keyVersion: 1,
      nextSecret: secretV2,
      nextKeyVersion: 2,
    };
    const instanceBConfig = {
      secret: secretV2,
      keyVersion: 2,
      previousSecret: secretV1,
      previousKeyVersion: 1,
    };

    const fixedNow = new Date('2026-12-17T12:00:00.000Z');
    await Promise.all([
      comparisonService.recordDailyComparisonSetEvents(
        buyerAId,
        [listing1Id, listing2Id],
        fixedNow,
        instanceAConfig,
      ),
      comparisonService.recordDailyComparisonSetEvents(
        buyerAId,
        [listing2Id, listing1Id], // Reversed order = same unordered set!
        fixedNow,
        instanceBConfig,
      ),
      comparisonService.recordDailyComparisonSetEvents(
        buyerAId,
        [listing1Id, listing2Id],
        fixedNow,
        instanceBConfig,
      ),
    ]);

    const rows = await prisma.listingComparisonEvent.findMany({
      where: { listingId: { in: [listing1Id, listing2Id] } },
    });

    // Exactly 1 row for listing1 and 1 row for listing2 (zero duplicates!)
    expect(rows).toHaveLength(2);
    expect(rows.map((r) => r.listingId).sort()).toEqual(
      [listing1Id, listing2Id].sort(),
    );
    // Zero raw userId persisted
    for (const row of rows) {
      expect(row.viewerHash).not.toContain(buyerAId);
      expect(row.viewerHash).toHaveLength(64);
    }
  });

  it('5. Comparison 180-day UTC retention deletes expired rows in bounded batches without touching recent rows', async () => {
    // Insert 1 expired row (200 days old)
    await prisma.$executeRaw`
      INSERT INTO listing_comparison_events (id, listing_id, viewer_hash, comparison_key, key_version, compared_day)
      VALUES (gen_random_uuid(), ${listing3Id}::uuid, 'a'.repeat(64), 'b'.repeat(64), 1, '2026-01-01'::date)
    `.catch(async () => {
      // fallback with literal 64-char hex
      await prisma.$executeRaw`
        INSERT INTO listing_comparison_events (id, listing_id, viewer_hash, comparison_key, key_version, compared_day)
        VALUES (
          gen_random_uuid(),
          ${listing3Id}::uuid,
          ${'a'.repeat(64)},
          ${'b'.repeat(64)},
          1,
          '2026-01-01'::date
        )
      `;
    });

    const result = await retentionProcessor.processRetentionCleanup({
      now: new Date('2026-12-17T12:00:00.000Z'),
      retentionDays: 180,
      batchSize: 50,
      maxBatches: 5,
    });

    expect(result.cutoffDateUtc).toBe('2026-06-20');
    expect(result.totalDeleted).toBe(1);

    // Recent rows from test 4 remain untouched
    const remaining = await prisma.listingComparisonEvent.count();
    expect(remaining).toBe(2);
  });

  it('6. Admin Intelligence accuracy: first-message timestamp, contact deduplication, separated interest rates, and unavailable metrics', async () => {
    const now = new Date();
    const tenDaysAgo = new Date(now.getTime() - 10 * 24 * 60 * 60 * 1000);
    const fortyDaysAgo = new Date(now.getTime() - 40 * 24 * 60 * 60 * 1000);

    // Seed Buyer A: SHORTLISTED on listing1, CONTACTED on listing2; Buyer B: PURCHASED on listing3
    await favoritesService.updateInterestStatus(buyerAId, listing1Id, 'SHORTLISTED');
    await favoritesService.addFavorite(buyerAId, listing2Id);
    await favoritesService.updateInterestStatus(buyerAId, listing2Id, 'CONTACTED');
    await favoritesService.addFavorite(buyerBId, listing3Id);
    await favoritesService.updateInterestStatus(buyerBId, listing3Id, 'PURCHASED');
    await favoritesService.addFavorite(buyerBId, listing1Id); // remains NULL (UNCLASSIFIED)

    // Contact deduplication: Buyer A BOTH reveals phone AND starts a conversation on listing1 inside 30d window
    await prisma.auditLog.create({
      data: {
        actorType: 'user',
        actorId: buyerAId,
        action: 'CONTACT_REVEALED',
        targetEntity: 'Listing',
        targetId: listing1Id,
        createdAt: tenDaysAgo,
      },
    });
    const convInWindow = await prisma.conversation.create({
      data: {
        listingId: listing1Id,
        buyerUserId: buyerAId,
        sellerAccountId,
        createdAt: tenDaysAgo,
      },
    });
    await prisma.message.create({
      data: {
        conversationId: convInWindow.id,
        senderUserId: buyerAId,
        body: 'First buyer message inside 30d',
        sentAt: tenDaysAgo,
      },
    });

    // Old conversation: first buyer message was 40 days ago (outside 30d window),
    // follow-up buyer message is today (inside 30d window) -> MUST NOT count as first-message conversion in 30d!
    const oldConv = await prisma.conversation.create({
      data: {
        listingId: listing2Id,
        buyerUserId: buyerBId,
        sellerAccountId,
        createdAt: fortyDaysAgo,
      },
    });
    await prisma.message.create({
      data: {
        conversationId: oldConv.id,
        senderUserId: buyerBId,
        body: 'Old first message 40d ago',
        sentAt: fortyDaysAgo,
      },
    });
    await prisma.message.create({
      data: {
        conversationId: oldConv.id,
        senderUserId: buyerBId,
        body: 'Follow-up message today',
        sentAt: now,
      },
    });

    const market = await intelligenceService.getMarketOverview({ timeframe: '30d' });

    // Contact deduplication: 1 phone reveal + 1 conversation by SAME Buyer A on listing1 => 1 uniqueContactPair!
    expect(market.kpis.contacts.uniquePhoneRevealPairs).toBe(1);
    expect(market.kpis.contacts.conversationsStarted).toBe(1);
    expect(market.kpis.contacts.uniqueContactPairs).toBe(1);
    // First-message conversion: only convInWindow counts (oldConv follow-up excluded!)
    expect(market.kpis.contacts.conversationsWithFirstMessage).toBe(1);

    // Separated interest conversion stages (3 classified: 1 SHORTLISTED, 1 CONTACTED, 1 PURCHASED; 1 UNCLASSIFIED)
    expect(market.interestConversion.totalFavorites).toBe(4);
    expect(market.interestConversion.classifiedCount).toBe(3);
    expect(market.interestConversion.unclassifiedCount).toBe(1);
    expect(market.interestConversion.stages.SHORTLISTED).toBe(1);
    expect(market.interestConversion.stages.CONTACTED).toBe(1);
    expect(market.interestConversion.stages.PURCHASED).toBe(1);
    expect(market.interestConversion.rates.interestContactRatePct).toBeCloseTo(33.33, 1);
    expect(market.interestConversion.rates.purchaseIntentRatePct).toBeCloseTo(33.33, 1);
    expect(market.interestConversion.rates.purchasedStatusRatePct).toBeCloseTo(33.33, 1);
    expect(market.interestConversion.disclaimers.purchasedStatus).toContain('buyer-selected');

    // Unavailable metrics explicitly reported
    expect(market.metricAvailability.crossListingUniqueViewers.available).toBe(false);

    const audience = await intelligenceService.getAudienceInsights({ timeframe: '30d' });
    expect(audience.ageCohorts.available).toBe(false);
    expect(audience.privacyGuardrails.privateNotesExcluded).toBe(true);
  });
});
