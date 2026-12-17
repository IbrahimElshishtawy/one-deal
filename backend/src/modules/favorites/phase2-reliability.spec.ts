import { ConfigService } from '@nestjs/config';
import { RedisService } from '../../core/redis/redis.service';
import { BuyerComparisonService } from './buyer-comparison.service';
import {
  ComparisonEventsRetentionProcessor,
  computeUtcRetentionCutoffDate,
} from '../../workers/comparison-events-retention.processor';
import { WorkerService } from '../../workers/worker.service';

describe('Phase 2.1 Reliability & Failure Recovery Suite', () => {
  describe('Redis Temporary Disconnection, Bounded Fallback & Cache Expiry', () => {
    const createRedisService = (nodeEnv = 'test') => {
      const cfg = {
        get: (key: string, def?: any) => (key === 'NODE_ENV' ? nodeEnv : def),
      } as unknown as ConfigService;
      return new RedisService(cfg);
    };

    it('degrades rate limiting safely to bounded inMemoryRateLimits when Redis is disconnected and recovers cleanly', async () => {
      const redis = createRedisService('test');
      // Simulate Redis offline (isCacheHealthy = false)
      for (let i = 1; i <= 3; i++) {
        const res = await redis.checkRateLimit('compare:rl:test-u1', 3, 60);
        expect(res.allowed).toBe(true);
        expect(res.remaining).toBe(3 - i);
      }
      const blocked = await redis.checkRateLimit('compare:rl:test-u1', 3, 60);
      expect(blocked.allowed).toBe(false);
      expect(blocked.remaining).toBe(0);
      expect(blocked.resetSeconds).toBeGreaterThan(0);

      // Reset / invalidation restores allowance
      await redis.del('compare:rl:test-u1');
      const afterReset = await redis.checkRateLimit('compare:rl:test-u1', 3, 60);
      expect(afterReset.allowed).toBe(true);
    });

    it('enforces bounded max size (5,000 keys) on inMemoryFallback during non-prod Redis outage', async () => {
      const redis = createRedisService('test');
      for (let i = 0; i < 5010; i++) {
        await redis.set(`k:${i}`, i, 60);
      }
      const mapSize = (redis as any).inMemoryFallback.size;
      expect(mapSize).toBeLessThanOrEqual(5000);
    });

    it('supports getOrSet single-flight caching and delByPattern invalidation', async () => {
      const redis = createRedisService('test');
      let calls = 0;
      const factory = async () => {
        calls++;
        return { totalFavorites: 42 };
      };

      const [a, b] = await Promise.all([
        redis.getOrSet('intel:v1:market:30d:all:all', 60, factory),
        redis.getOrSet('intel:v1:market:30d:all:all', 60, factory),
      ]);
      expect(calls).toBe(1);
      expect(a).toEqual({ totalFavorites: 42 });
      expect(b).toEqual({ totalFavorites: 42 });

      // Pattern invalidation clears cached entry
      await redis.delByPattern('intel:v1:market:*');
      const afterInvalidation = await redis.getOrSet(
        'intel:v1:market:30d:all:all',
        60,
        factory,
      );
      expect(calls).toBe(2);
      expect(afterInvalidation).toEqual({ totalFavorites: 42 });
    });

    it('never writes to inMemoryFallback in NODE_ENV=production when Redis is offline', async () => {
      const redis = createRedisService('production');
      await redis.set('intel:v1:market:30d', { ok: true }, 60);
      expect((redis as any).inMemoryFallback.size).toBe(0);
      expect(await redis.get('intel:v1:market:30d')).toBeNull();
    });
  });

  describe('PostgreSQL Interruption / Lock Timeout Graceful Degradation', () => {
    it('returns comparison results even if optional analytics DB transaction fails or times out', async () => {
      const mockPrisma: any = {
        listing: {
          findMany: jest.fn().mockResolvedValue([
            {
              id: '11111111-1111-4111-8111-111111111111',
              title: 'Listing A',
              price: 100000,
              currency: 'EGP',
              listingKind: 'sale',
              availabilityStatus: 'available',
              attributes: {},
              media: [],
              normalizedAttributes: [],
              category: {
                id: 'c1',
                slug: 'cars',
                nameAr: 'سيارات',
                nameEn: 'Cars',
                parentId: null,
                fields: [],
              },
              area: {
                nameAr: 'التجمع',
                city: { nameAr: 'القاهرة الجديدة', governorate: { nameAr: 'القاهرة', nameEn: 'Cairo' } },
              },
              account: {
                id: 'acc1',
                displayName: 'Seller A',
                accountType: 'individual',
                verificationStatus: 'approved',
              },
              createdAt: new Date(),
              refreshedAt: new Date(),
            },
            {
              id: '22222222-2222-4222-8222-222222222222',
              title: 'Listing B',
              price: 120000,
              currency: 'EGP',
              listingKind: 'sale',
              availabilityStatus: 'available',
              attributes: {},
              media: [],
              normalizedAttributes: [],
              category: {
                id: 'c1',
                slug: 'cars',
                nameAr: 'سيارات',
                nameEn: 'Cars',
                parentId: null,
                fields: [],
              },
              area: {
                nameAr: 'التجمع',
                city: { nameAr: 'القاهرة الجديدة', governorate: { nameAr: 'القاهرة', nameEn: 'Cairo' } },
              },
              account: {
                id: 'acc2',
                displayName: 'Seller B',
                accountType: 'individual',
                verificationStatus: 'approved',
              },
              createdAt: new Date(),
              refreshedAt: new Date(),
            },
          ]),
        },
        favorite: { findMany: jest.fn().mockResolvedValue([]) },
        $transaction: jest
          .fn()
          .mockRejectedValue(new Error('canceling statement due to lock timeout')),
      };
      const mockConfig = {
        get: (k: string) =>
          k === 'ANALYTICS_HMAC_SECRET' ? 'secret-for-reliability-test-32bytes' : '1',
      } as unknown as ConfigService;

      const svc = new BuyerComparisonService(mockPrisma, mockConfig);
      const res = await svc.compareListings('user-1', [
        '11111111-1111-4111-8111-111111111111',
        '22222222-2222-4222-8222-222222222222',
      ]);

      expect(res.items).toHaveLength(2);
      expect(mockPrisma.$transaction).toHaveBeenCalledTimes(1);
    });
  });

  describe('BullMQ Worker Lifecycle, Locked-Interval Fallback & Retention Boundaries', () => {
    it('initializes locked-interval fallback including comparison-events-retention and cleans up timers on shutdown', async () => {
      const noop = {
        processExpiredListings: jest.fn(),
        processAbandonedMedia: jest.fn(),
        processStaleTransactions: jest.fn(),
        processRetentionCleanup: jest.fn(),
      } as any;

      const offlineRedis = {
        isQueueClientConnected: () => false,
        acquireLock: jest.fn().mockResolvedValue('tok-1'),
        releaseLock: jest.fn().mockResolvedValue(undefined),
      } as any;

      const cfg = {
        get: (_k: string, def?: any) => def ?? true,
      } as unknown as ConfigService;

      const worker = new WorkerService(
        noop,
        noop,
        noop,
        noop,
        undefined,
        offlineRedis,
        cfg,
        undefined,
        undefined,
        undefined,
        noop,
      );

      await worker.onModuleInit();
      expect(worker.isHealthy()).toBe(true);
      expect((worker as any).intervals.length).toBeGreaterThanOrEqual(10);

      await worker.onModuleDestroy();
      expect(worker.isHealthy()).toBe(false);
      expect((worker as any).intervals.length).toBe(0);
    });

    it('enforces exact 180-day UTC boundary (keeps 180d, deletes < cutoff)', () => {
      const now = new Date('2026-12-17T23:59:59.000Z');
      const cutoff = computeUtcRetentionCutoffDate(now, 180);
      expect(cutoff).toBe('2026-06-20');
      // 180 days ago ('2026-06-20') is NOT < '2026-06-20', so it is retained.
      // 181 days ago ('2026-06-19') IS < '2026-06-20', so it is deleted.
      expect('2026-06-20' < cutoff).toBe(false);
      expect('2026-06-19' < cutoff).toBe(true);
    });

    it('halts cleanly at maxBatches and reports hasMore=true when backlog exceeds batch cap', async () => {
      const mockPrisma: any = {
        $executeRaw: jest.fn().mockResolvedValue(500),
      };
      const proc = new ComparisonEventsRetentionProcessor(mockPrisma);
      const res = await proc.processRetentionCleanup({
        now: new Date('2026-12-17T00:00:00.000Z'),
        batchSize: 500,
        maxBatches: 3,
      });
      expect(res.batchesExecuted).toBe(3);
      expect(res.totalDeleted).toBe(1500);
      expect(res.hasMore).toBe(true);
    });
  });
});
