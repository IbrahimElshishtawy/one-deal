import {
  BuyerRequestAcceptanceMode,
  BuyerRequestStatus,
  OfferStatus,
  PrismaClient,
} from '@prisma/client';
import { randomUUID } from 'crypto';
import { BuyerRequestsService } from '../src/modules/buyer-requests/buyer-requests.service';
import { OffersService } from '../src/modules/offers/offers.service';
import { WorkflowsService } from '../src/modules/workflows/workflows.service';
import { ChatTransactionConversionService } from '../src/modules/chat/chat-transaction-conversion.service';

const REPETITIONS = 5;

describe('Phase 2.2 — Isolated PostgreSQL Concurrency Verification (2 Independent Connections)', () => {
  let clientA: PrismaClient;
  let clientB: PrismaClient;
  let buyerReqA: BuyerRequestsService;
  let buyerReqB: BuyerRequestsService;
  let offersA: OffersService;
  let offersB: OffersService;
  let chatConvA: ChatTransactionConversionService;
  let chatConvB: ChatTransactionConversionService;

  let buyerId: string;
  let seller1UserId: string;
  let seller2UserId: string;
  let seller1AccountId: string;
  let seller2AccountId: string;
  let sectionId: string;
  const sectionSlug = 'cars';

  beforeAll(async () => {
    const testUrl = process.env.TEST_DATABASE_URL;
    if (!testUrl || !testUrl.includes('deal_one_phase2_concurrency_test')) {
      throw new Error(
        'SAFETY ABORT: TEST_DATABASE_URL must point exclusively to deal_one_phase2_concurrency_test',
      );
    }

    clientA = new PrismaClient({ datasources: { db: { url: testUrl } } });
    clientB = new PrismaClient({ datasources: { db: { url: testUrl } } });
    await Promise.all([clientA.$connect(), clientB.$connect()]);

    buyerReqA = new BuyerRequestsService(clientA as any);
    buyerReqB = new BuyerRequestsService(clientB as any);
    offersA = new OffersService(clientA as any, new WorkflowsService(clientA as any));
    offersB = new OffersService(clientB as any, new WorkflowsService(clientB as any));
    chatConvA = new ChatTransactionConversionService(
      clientA as any,
      new WorkflowsService(clientA as any),
    );
    chatConvB = new ChatTransactionConversionService(
      clientB as any,
      new WorkflowsService(clientB as any),
    );

    // Seed isolated test actors once
    const suffix = randomUUID().slice(0, 8);
    const buyer = await clientA.user.create({
      data: {
        phone: `+2010${Math.floor(10000000 + Math.random() * 89999999)}`,
        email: `buyer-${suffix}@test.local`,
        fullName: 'Test Buyer',
      },
    });
    const seller1 = await clientA.user.create({
      data: {
        phone: `+2011${Math.floor(10000000 + Math.random() * 89999999)}`,
        email: `seller1-${suffix}@test.local`,
        fullName: 'Test Seller 1',
      },
    });
    const seller2 = await clientA.user.create({
      data: {
        phone: `+2012${Math.floor(10000000 + Math.random() * 89999999)}`,
        email: `seller2-${suffix}@test.local`,
        fullName: 'Test Seller 2',
      },
    });
    buyerId = buyer.id;
    seller1UserId = seller1.id;
    seller2UserId = seller2.id;

    const acc1 = await clientA.account.create({
      data: {
        ownerUserId: seller1UserId,
        accountType: 'store',
        displayName: `Store 1 ${suffix}`,
        slug: `store-1-${suffix}`,
      },
    });
    const acc2 = await clientA.account.create({
      data: {
        ownerUserId: seller2UserId,
        accountType: 'store',
        displayName: `Store 2 ${suffix}`,
        slug: `store-2-${suffix}`,
      },
    });
    seller1AccountId = acc1.id;
    seller2AccountId = acc2.id;

    await clientA.accountMember.createMany({
      data: [
        { accountId: seller1AccountId, userId: seller1UserId, role: 'owner' },
        { accountId: seller2AccountId, userId: seller2UserId, role: 'owner' },
      ],
    });

    const sec = await clientA.section.upsert({
      where: { slug: sectionSlug },
      create: {
        slug: sectionSlug,
        nameEn: 'Cars',
        nameAr: 'السيارات',
      },
      update: {},
    });
    sectionId = sec.id;

    const actType = await clientA.businessActivityType.create({
      data: {
        sectionId,
        slug: `cars-dealer-${suffix}`,
        nameEn: 'Dealer',
        nameAr: 'معرض',
      },
    });

    await clientA.sectionMembership.createMany({
      data: [
        {
          userId: seller1UserId,
          sectionId,
          activityTypeId: actType.id,
          accountId: seller1AccountId,
          status: 'APPROVED',
        },
        {
          userId: seller2UserId,
          sectionId,
          activityTypeId: actType.id,
          accountId: seller2AccountId,
          status: 'APPROVED',
        },
      ],
    });
  }, 30000);

  afterAll(async () => {
    await Promise.all([clientA?.$disconnect(), clientB?.$disconnect()]);
  });

  it(`Scenario A (x${REPETITIONS}): Simultaneous EXCLUSIVE offer acceptances — exactly 1 wins`, async () => {
    for (let i = 0; i < REPETITIONS; i++) {
      const req = await buyerReqA.create(buyerId, {
        sectionSlug,
        title: `Exclusive Req ${i}`,
        description: 'Exclusive concurrency test',
        acceptanceMode: BuyerRequestAcceptanceMode.EXCLUSIVE,
      });

      const off1 = await offersA.submitSellerOffer(seller1UserId, req.id, {
        subtotalAmount: 1000,
      });
      const off2 = await offersB.submitSellerOffer(seller2UserId, req.id, {
        subtotalAmount: 950,
      });

      const results = await Promise.allSettled([
        offersA.acceptOffer(buyerId, off1.id),
        offersB.acceptOffer(buyerId, off2.id),
      ]);

      const fulfilled = results.filter((r) => r.status === 'fulfilled');
      const rejected = results.filter((r) => r.status === 'rejected');

      expect(fulfilled).toHaveLength(1);
      expect(rejected).toHaveLength(1);

      const txCount = await clientA.commerceTransaction.count({
        where: { buyerRequestId: req.id },
      });
      expect(txCount).toBe(1);

      const dbOffers = await clientA.offer.findMany({
        where: { buyerRequestId: req.id },
      });
      expect(dbOffers.filter((o) => o.status === OfferStatus.ACCEPTED)).toHaveLength(1);
      expect(dbOffers.filter((o) => o.status === OfferStatus.REJECTED)).toHaveLength(1);
    }
  }, 30000);

  it(`Scenario B (x${REPETITIONS}): Simultaneous MULTI_SUPPLIER acceptances — both succeed`, async () => {
    for (let i = 0; i < REPETITIONS; i++) {
      const req = await buyerReqA.create(buyerId, {
        sectionSlug,
        title: `Multi Req ${i}`,
        description: 'Multi-supplier concurrency test',
        acceptanceMode: BuyerRequestAcceptanceMode.MULTI_SUPPLIER,
      });

      const off1 = await offersA.submitSellerOffer(seller1UserId, req.id, {
        subtotalAmount: 500,
      });
      const off2 = await offersB.submitSellerOffer(seller2UserId, req.id, {
        subtotalAmount: 600,
      });

      const results = await Promise.allSettled([
        offersA.acceptOffer(buyerId, off1.id),
        offersB.acceptOffer(buyerId, off2.id),
      ]);

      expect(results.filter((r) => r.status === 'fulfilled')).toHaveLength(2);

      const txCount = await clientA.commerceTransaction.count({
        where: { buyerRequestId: req.id },
      });
      expect(txCount).toBe(2);
    }
  }, 30000);

  it(`Scenario C (x${REPETITIONS}): Simultaneous chat conversions — 1 transaction & 1 thread`, async () => {
    for (let i = 0; i < REPETITIONS; i++) {
      const conv = await clientA.conversation.create({
        data: {
          buyerUserId: buyerId,
          sellerAccountId: seller1AccountId,
          contextType: 'GENERAL_STORE',
        },
      });
      const idemKey = `chat-idem-${randomUUID()}`;

      const results = await Promise.allSettled([
        chatConvA.startTransactionFromConversation(
          buyerId,
          conv.id,
          { sectionSlug },
          idemKey,
        ),
        chatConvB.startTransactionFromConversation(
          buyerId,
          conv.id,
          { sectionSlug },
          idemKey,
        ),
      ]);

      // At least 1 succeeds; both converge on the single transaction
      const fulfilled = results.filter((r) => r.status === 'fulfilled');
      expect(fulfilled.length).toBeGreaterThanOrEqual(1);

      const txCount = await clientA.commerceTransaction.count({
        where: { conversationId: conv.id },
      });
      const threadCount = await clientA.negotiationThread.count({
        where: { conversationId: conv.id },
      });
      const updatedConv = await clientA.conversation.findUnique({
        where: { id: conv.id },
      });

      expect(txCount).toBe(1);
      expect(threadCount).toBe(1);
      expect(updatedConv?.activeTransactionId).toBeTruthy();
    }
  }, 30000);

  it(`Scenario D (x${REPETITIONS}): Simultaneous buyer request closure — 1 wins, 1 gets 409`, async () => {
    for (let i = 0; i < REPETITIONS; i++) {
      const req = await buyerReqA.create(buyerId, {
        sectionSlug,
        title: `Close Race ${i}`,
        description: 'Closure race test',
      });

      const results = await Promise.allSettled([
        buyerReqA.close(buyerId, req.id),
        buyerReqB.close(buyerId, req.id),
      ]);

      expect(results.filter((r) => r.status === 'fulfilled')).toHaveLength(1);
      expect(results.filter((r) => r.status === 'rejected')).toHaveLength(1);

      const finalReq = await clientA.buyerRequest.findUnique({
        where: { id: req.id },
      });
      expect(finalReq?.status).toBe(BuyerRequestStatus.CLOSED);
      expect(finalReq?.version).toBe(2);
    }
  }, 30000);

  it(`Scenario E (x${REPETITIONS}): Concurrent duplicate idempotency keys — 1 logical record`, async () => {
    for (let i = 0; i < REPETITIONS; i++) {
      const reqKey = `req-idem-${randomUUID()}`;
      const reqResults = await Promise.allSettled([
        buyerReqA.create(
          buyerId,
          { sectionSlug, title: `Idem Req ${i}`, description: 'Idem test' },
          reqKey,
        ),
        buyerReqB.create(
          buyerId,
          { sectionSlug, title: `Idem Req ${i}`, description: 'Idem test' },
          reqKey,
        ),
      ]);

      const reqCount = await clientA.buyerRequest.count({
        where: { buyerUserId: buyerId, idempotencyKey: reqKey },
      });
      expect(reqCount).toBe(1);
      expect(reqResults.some((r) => r.status === 'fulfilled')).toBe(true);

      const savedReq = await clientA.buyerRequest.findFirstOrThrow({
        where: { buyerUserId: buyerId, idempotencyKey: reqKey },
      });

      const offKey = `off-idem-${randomUUID()}`;
      await Promise.allSettled([
        offersA.submitSellerOffer(
          seller1UserId,
          savedReq.id,
          { subtotalAmount: 777 },
          offKey,
        ),
        offersB.submitSellerOffer(
          seller1UserId,
          savedReq.id,
          { subtotalAmount: 777 },
          offKey,
        ),
      ]);

      const offCount = await clientA.offer.count({
        where: { proposerUserId: seller1UserId, idempotencyKey: offKey },
      });
      expect(offCount).toBe(1);
    }
  }, 30000);

  it(`Scenario F (x${REPETITIONS}): Transaction rollback on injected failure — zero orphans`, async () => {
    for (let i = 0; i < REPETITIONS; i++) {
      const markerKey = `rollback-test-${randomUUID()}`;

      await expect(
        clientA.$transaction(async (tx) => {
          const created = await tx.commerceTransaction.create({
            data: {
              transactionType: 'CHAT_INITIATED',
              buyerUserId: buyerId,
              sellerAccountId: seller1AccountId,
              sectionSlug,
              currentStatus: 'INITIATED',
              idempotencyKey: markerKey,
            },
          });
          await tx.transactionParticipant.create({
            data: {
              transactionId: created.id,
              userId: buyerId,
              role: 'BUYER',
            },
          });
          await tx.outboxEvent.create({
            data: {
              aggregateType: 'CommerceTransaction',
              aggregateId: created.id,
              eventType: 'rollback.injected',
              payload: { markerKey },
            },
          });
          throw new Error('INJECTED_POST_TX_FAILURE');
        }),
      ).rejects.toThrow('INJECTED_POST_TX_FAILURE');

      const orphanTx = await clientA.commerceTransaction.count({
        where: { idempotencyKey: markerKey },
      });
      const orphanOutbox = await clientA.outboxEvent.count({
        where: { eventType: 'rollback.injected' },
      });
      expect(orphanTx).toBe(0);
      expect(orphanOutbox).toBe(0);
    }
  }, 30000);
});
