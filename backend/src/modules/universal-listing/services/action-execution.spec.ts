import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  NotFoundException,
} from '@nestjs/common';
import { UleActionType } from '@prisma/client';
import { UleActionExecutionService } from './action-execution.service';
import { UleActionPolicyEvaluatorService } from './action-policy-evaluator.service';
import { UleSectionRegistryService } from './section-registry.service';

describe('UleActionExecutionService — Phase 5 & 5.1 Hardening Suite', () => {
  const listingId = '33333333-3333-3333-3333-333333333333';

  const buildFixture = (overrides: Record<string, any> = {}) => {
    let lockHeld = false;
    let redisDown = false;
    const txRows: any[] = [];
    const events: any[] = [];

    const redis: any = {
      get: jest.fn().mockResolvedValue(null),
      set: jest.fn().mockResolvedValue(undefined),
      del: jest.fn().mockResolvedValue(undefined),
      getOrSet: jest.fn(async (_k: string, _ttl: number, fn: () => Promise<any>) => fn()),
      acquireLock: jest.fn(async () => {
        if (redisDown) throw new Error('Redis ECONNREFUSED');
        if (lockHeld) return null;
        lockHeld = true;
        return 'tok-1';
      }),
      releaseLock: jest.fn(async () => {
        lockHeld = false;
      }),
    };

    const listingRow: any = {
      id: listingId,
      accountId: 'acc-seller',
      price: 2500,
      currency: 'EGP',
      listingKind: 'product',
      moderationStatus: 'approved',
      publicationStatus: 'published',
      availabilityStatus: 'available',
      availableQuantity: 3,
      isAdminSuspended: false,
      deletedAt: null,
      attributes: {},
      category: { slug: 'home-appliances', parent: null },
      ...overrides,
    };

    const prisma: any = {
      listing: {
        findUnique: jest.fn(async () => ({ ...listingRow })),
        updateMany: jest.fn(async ({ where, data }: any) => {
          if (
            listingRow.availableQuantity < (where.availableQuantity?.gte ?? 0) ||
            listingRow.isAdminSuspended ||
            listingRow.deletedAt
          ) {
            return { count: 0 };
          }
          listingRow.availableQuantity -= data.availableQuantity.decrement;
          return { count: 1 };
        }),
      },
      uleActionPolicy: {
        findMany: jest.fn().mockResolvedValue([]),
        findFirst: jest.fn().mockResolvedValue(null),
        create: jest.fn(async ({ data }: any) => ({ id: 'pol-1', ...data })),
      },
      commerceTransaction: {
        findFirst: jest.fn(async ({ where }: any) =>
          txRows.find(
            (r) =>
              r.buyerUserId === where.buyerUserId &&
              r.idempotencyKey === where.idempotencyKey,
          ) ?? null,
        ),
        create: jest.fn(async ({ data }: any) => {
          const created = { id: `tx-${txRows.length + 1}`, ...data };
          txRows.push(created);
          return created;
        }),
      },
      transactionEvent: {
        create: jest.fn(async ({ data }: any) => {
          events.push(data);
          return data;
        }),
      },
      auditLog: {
        create: jest.fn().mockResolvedValue({ id: 'audit-1' }),
      },
      $transaction: jest.fn(async (fn: (tx: any) => Promise<any>) => fn(prisma)),
    };

    const sectionRegistry = new UleSectionRegistryService();
    const policyEvaluator = new UleActionPolicyEvaluatorService(prisma, redis);
    const service = new UleActionExecutionService(
      prisma,
      redis,
      sectionRegistry,
      policyEvaluator,
    );

    return {
      listingRow,
      prisma,
      redis,
      events,
      txRows,
      service,
      setLockHeld: (v: boolean) => {
        lockHeld = v;
      },
      setRedisDown: (v: boolean) => {
        redisDown = v;
      },
    };
  };

  it('executes atomically: decrements stock, creates CommerceTransaction + TransactionEvent, invalidates cache, and replays idempotently', async () => {
    const { service, prisma, listingRow, events, redis } = buildFixture();

    const first = await service.executeAction(
      listingId,
      UleActionType.DIRECT_PURCHASE,
      { idempotencyKey: 'idem-key-0001', quantity: 2 },
      { userId: 'buyer-1', accountId: 'acc-buyer' },
    );

    expect(first.transactionId).toBe('tx-1');
    expect(first.transactionType).toBe('ORDER');
    expect(first.authoritativeUnitPrice).toBe(2500);
    expect(first.totalAmount).toBe(5000);
    expect(first.idempotentReplay).toBe(false);
    expect(listingRow.availableQuantity).toBe(1);
    expect(events).toHaveLength(1);
    expect(redis.del).toHaveBeenCalledWith(`ule:listing:details:${listingId}`);

    // Replay returns existing transaction without decrementing stock again
    const replay = await service.executeAction(
      listingId,
      UleActionType.DIRECT_PURCHASE,
      { idempotencyKey: 'idem-key-0001', quantity: 2 },
      { userId: 'buyer-1', accountId: 'acc-buyer' },
    );
    expect(replay.transactionId).toBe('tx-1');
    expect(replay.idempotentReplay).toBe(true);
    expect(listingRow.availableQuantity).toBe(1);
    expect(prisma.commerceTransaction.create).toHaveBeenCalledTimes(1);
  });

  it('generates deterministic 68-char scoped idempotency key fitting VarChar(120) and survives Redis outage', async () => {
    const { service, setRedisDown } = buildFixture();
    const key = service.buildScopedIdempotencyKey(
      '11111111-1111-1111-1111-111111111111',
      listingId,
      UleActionType.DIRECT_PURCHASE,
      'very-long-client-idempotency-key-1234567890',
    );
    expect(key.length).toBe(68);
    expect(key.startsWith('ule:')).toBe(true);

    setRedisDown(true);
    const res = await service.executeAction(
      listingId,
      UleActionType.DIRECT_PURCHASE,
      { idempotencyKey: 'redis-outage-key-1', quantity: 1 },
      { userId: 'buyer-1', accountId: 'acc-buyer' },
    );
    expect(res.transactionId).toBe('tx-1');
  });

  it('prevents negative stock on concurrent last-unit race with ConflictException', async () => {
    const { service, prisma, txRows } = buildFixture({ availableQuantity: 1 });
    // Simulate concurrent decrement winning before our atomic updateMany
    prisma.listing.updateMany.mockResolvedValueOnce({ count: 0 });

    await expect(
      service.executeAction(
        listingId,
        UleActionType.DIRECT_PURCHASE,
        { idempotencyKey: 'last-unit-race-1', quantity: 1 },
        { userId: 'buyer-1', accountId: 'acc-buyer' },
      ),
    ).rejects.toThrow(ConflictException);

    // No partial CommerceTransaction created
    expect(txRows).toHaveLength(0);
  });

  it('rejects concurrent duplicate execution, seller self-tx, guest, suspended listing, and quantity overflow', async () => {
    const { service, setLockHeld } = buildFixture();

    setLockHeld(true);
    await expect(
      service.executeAction(
        listingId,
        UleActionType.DIRECT_PURCHASE,
        { idempotencyKey: 'idem-key-0002', quantity: 1 },
        { userId: 'buyer-1', accountId: 'acc-buyer' },
      ),
    ).rejects.toThrow(ConflictException);
    setLockHeld(false);

    await expect(
      service.executeAction(
        listingId,
        UleActionType.DIRECT_PURCHASE,
        { idempotencyKey: 'idem-key-0003' },
        {},
      ),
    ).rejects.toThrow(ForbiddenException);

    await expect(
      service.executeAction(
        listingId,
        UleActionType.DIRECT_PURCHASE,
        { idempotencyKey: 'idem-key-0004' },
        { userId: 'seller-u', accountId: 'acc-seller' },
      ),
    ).rejects.toThrow(ForbiddenException);

    await expect(
      service.executeAction(
        listingId,
        UleActionType.DIRECT_PURCHASE,
        { idempotencyKey: 'idem-key-0005', quantity: 10 },
        { userId: 'buyer-1', accountId: 'acc-buyer' },
      ),
    ).rejects.toThrow(BadRequestException);

    const { service: suspendedSvc } = buildFixture({ isAdminSuspended: true });
    await expect(
      suspendedSvc.executeAction(
        listingId,
        UleActionType.DIRECT_PURCHASE,
        { idempotencyKey: 'idem-key-0006' },
        { userId: 'buyer-1', accountId: 'acc-buyer' },
      ),
    ).rejects.toThrow(NotFoundException);
  });

  it('rejects incompatible Admin Action-to-Workflow binding and logs valid policy upserts', async () => {
    const { service, prisma, redis } = buildFixture();

    // Incompatible: RENTAL_REQUEST cannot be bound to ORDER
    await expect(
      service.upsertActionPolicy(
        {
          sectionSlug: 'real-estate',
          actionType: UleActionType.RENTAL_REQUEST,
          isEnabled: true,
          workflowCode: 'ORDER',
        },
        'admin-1',
      ),
    ).rejects.toThrow(BadRequestException);

    // Valid: INSPECTION_BOOKING -> BOOKING
    const saved = await service.upsertActionPolicy(
      {
        sectionSlug: 'cars',
        actionType: UleActionType.INSPECTION_BOOKING,
        isEnabled: true,
        workflowCode: 'BOOKING',
      },
      'admin-1',
    );

    expect(saved.id).toBe('pol-1');
    expect(prisma.auditLog.create).toHaveBeenCalledTimes(1);
    expect(redis.del).toHaveBeenCalledWith('ule:policies:section:cars');
  });
});
