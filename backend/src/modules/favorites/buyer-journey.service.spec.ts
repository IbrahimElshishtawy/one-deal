import {
  BadRequestException,
  ConflictException,
  HttpException,
  HttpStatus,
  NotFoundException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { Prisma } from '@prisma/client';
import { FavoritesService } from './favorites.service';
import {
  BuyerCollectionsService,
  normalizeCollectionName,
} from './buyer-collections.service';
import {
  BuyerComparisonService,
  computeComparisonAdvisoryLockKey,
  computeComparisonSetKey,
  computeViewerHmac,
} from './buyer-comparison.service';
import {
  ComparisonEventsRetentionProcessor,
  computeUtcRetentionCutoffDate,
} from '../../workers/comparison-events-retention.processor';
import { AdminIntelligenceController } from '../admin-operations/controllers/admin-intelligence.controller';
import { PERMISSIONS_KEY } from '../admin-auth/decorators/permissions.decorator';

describe('Phase 2 Buyer Journey & Intelligence Unit Suite', () => {
  describe('normalizeCollectionName', () => {
    it('trims, collapses whitespace, applies NFC, and lowercases normalizedName while preserving display casing', () => {
      const a = normalizeCollectionName('  My   Favorite   Cars  ');
      const b = normalizeCollectionName('my favorite cars');
      expect(a.displayName).toBe('My Favorite Cars');
      expect(a.normalizedName).toBe('my favorite cars');
      expect(a.normalizedName).toBe(b.normalizedName);
    });

    it('handles Arabic collection names and Unicode NFD vs NFC identically', () => {
      const ar1 = normalizeCollectionName('  شقق   التجمع  الخامس  ');
      const ar2 = normalizeCollectionName('شقق التجمع الخامس');
      expect(ar1.displayName).toBe('شقق التجمع الخامس');
      expect(ar1.normalizedName).toBe(ar2.normalizedName);

      // e + combining acute accent (NFD) vs precomposed é (NFC)
      const nfd = normalizeCollectionName('Cafe\u0301 Listings');
      const nfc = normalizeCollectionName('Caf\u00e9 Listings');
      expect(nfd.normalizedName).toBe(nfc.normalizedName);
    });

    it('rejects empty or whitespace-only collection names', () => {
      expect(() => normalizeCollectionName('    ')).toThrow(BadRequestException);
    });
  });

  describe('FavoritesService (Option A1 + Private Notes)', () => {
    const mockPrisma: any = {
      listing: { findUnique: jest.fn() },
      favorite: {
        upsert: jest.fn(),
        findUnique: jest.fn(),
        update: jest.fn(),
      },
      buyerListingNote: {
        findUnique: jest.fn(),
        upsert: jest.fn(),
        delete: jest.fn(),
      },
    };
    const service = new FavoritesService(mockPrisma);

    beforeEach(() => jest.clearAllMocks());

    it('creates new favorites with interestStatus = null (Option A1)', async () => {
      mockPrisma.listing.findUnique.mockResolvedValue({
        id: 'l-1',
        deletedAt: null,
        publicationStatus: 'published',
        moderationStatus: 'approved',
        availabilityStatus: 'available',
      });
      mockPrisma.favorite.upsert.mockResolvedValue({
        id: 'fav-1',
        interestStatus: null,
      });

      const res = await service.addFavorite('user-1', 'l-1');
      expect(res.isFavorite).toBe(true);
      expect(res.interestStatus).toBeNull();
      expect(mockPrisma.favorite.upsert).toHaveBeenCalledWith(
        expect.objectContaining({
          create: { userId: 'user-1', listingId: 'l-1' },
        }),
      );
    });

    it('rejects private notes exceeding 1000 characters', async () => {
      await expect(
        service.upsertPrivateNote('user-1', 'l-1', 'a'.repeat(1001)),
      ).rejects.toThrow(BadRequestException);
    });

    it('deletes private note when passed null or whitespace-only', async () => {
      mockPrisma.buyerListingNote.delete.mockResolvedValue({});
      const res = await service.upsertPrivateNote('user-1', 'l-1', '   ');
      expect(res.privateNote).toBeNull();
      expect(mockPrisma.buyerListingNote.delete).toHaveBeenCalledWith({
        where: {
          uq_buyer_listing_note_user_listing: {
            userId: 'user-1',
            listingId: 'l-1',
          },
        },
      });
    });

    it('throws NotFoundException when updating interest status on unfavorited listing', async () => {
      mockPrisma.favorite.findUnique.mockResolvedValue(null);
      await expect(
        service.updateInterestStatus('user-1', 'l-1', 'SHORTLISTED' as any),
      ).rejects.toThrow(NotFoundException);
    });
  });

  describe('BuyerCollectionsService', () => {
    const mockPrisma: any = {
      buyerCollection: {
        create: jest.fn(),
        findFirst: jest.fn(),
      },
    };
    const service = new BuyerCollectionsService(mockPrisma);

    it('maps Prisma P2002 unique violation to 409 ConflictException', async () => {
      mockPrisma.buyerCollection.create.mockRejectedValue(
        new Prisma.PrismaClientKnownRequestError('Unique constraint failed', {
          code: 'P2002',
          clientVersion: '5.22.0',
        }),
      );

      await expect(
        service.createCollection('user-1', { name: 'My Cars' }),
      ).rejects.toThrow(ConflictException);
    });
  });

  describe('BuyerComparisonService (Deduplication, Rate Limit, Lock Key)', () => {
    const mockPrisma: any = {
      listing: { findMany: jest.fn() },
      favorite: { findMany: jest.fn() },
      $transaction: jest.fn(),
    };
    const mockConfig = {
      get: jest.fn(),
    } as unknown as ConfigService;
    const mockRedis: any = {
      checkRateLimit: jest.fn(),
    };

    const service = new BuyerComparisonService(
      mockPrisma,
      mockConfig,
      mockRedis,
    );

    beforeEach(() => jest.clearAllMocks());

    it('produces identical comparisonKey for [A, B] and [B, A]', () => {
      expect(computeComparisonSetKey(['id-a', 'id-b'])).toBe(
        computeComparisonSetKey(['id-b', 'id-a']),
      );
    });

    it('produces stable advisory lock key independent of HMAC secret/version', () => {
      const k1 = computeComparisonAdvisoryLockKey('u-1', 'set-1', '2026-12-17');
      const k2 = computeComparisonAdvisoryLockKey('u-1', 'set-1', '2026-12-17');
      expect(k1).toBe(k2);
      expect(typeof k1).toBe('bigint');
    });

    it('computes keyed HMAC without exposing raw userId', () => {
      const hash = computeViewerHmac('secret-v1-32bytes-minimum-value', 'user-uuid-123');
      expect(hash).toHaveLength(64);
      expect(hash).not.toContain('user-uuid-123');
    });

    it('deduplicates input IDs before validating 2..4 count', async () => {
      await expect(
        service.compareListings('user-1', ['id-1', 'id-1']),
      ).rejects.toThrow(BadRequestException);
    });

    it('enforces 30 req/min/user Redis rate limit with 429 using { allowed, remaining, resetSeconds }', async () => {
      mockRedis.checkRateLimit.mockResolvedValue({
        allowed: false,
        remaining: 0,
        resetSeconds: 42,
      });
      try {
        await service.compareListings('user-1', ['id-1', 'id-2']);
        fail('Expected 429');
      } catch (err) {
        expect(err).toBeInstanceOf(HttpException);
        expect((err as HttpException).getStatus()).toBe(
          HttpStatus.TOO_MANY_REQUESTS,
        );
      }
      expect(mockRedis.checkRateLimit).toHaveBeenCalledWith(
        'compare:rl:user-1',
        30,
        60,
      );
    });
  });

  describe('ComparisonEventsRetentionProcessor (UTC & Bounded Batches)', () => {
    it('computes explicit UTC cutoff 180 days prior regardless of local timezone', () => {
      const now = new Date('2026-12-17T00:30:00.000Z');
      expect(computeUtcRetentionCutoffDate(now, 180)).toBe('2026-06-20');
    });

    it('stops early when deleted batch is smaller than batchSize and respects maxBatches', async () => {
      const mockPrisma: any = {
        $executeRaw: jest
          .fn()
          .mockResolvedValueOnce(500)
          .mockResolvedValueOnce(120),
      };
      const processor = new ComparisonEventsRetentionProcessor(mockPrisma);
      const res = await processor.processRetentionCleanup({
        now: new Date('2026-12-17T12:00:00.000Z'),
        batchSize: 500,
        maxBatches: 10,
      });

      expect(res.cutoffDateUtc).toBe('2026-06-20');
      expect(res.totalDeleted).toBe(620);
      expect(res.batchesExecuted).toBe(2);
      expect(res.hasMore).toBe(false);
    });
  });

  describe('AdminIntelligenceController RBAC Metadata', () => {
    it('requires analytics.read permission on all 4 intelligence endpoints', () => {
      const methods: Array<keyof AdminIntelligenceController> = [
        'getMarketOverview',
        'getProducts',
        'getProductDetail',
        'getAudienceInsights',
      ];
      for (const method of methods) {
        const perms = Reflect.getMetadata(
          PERMISSIONS_KEY,
          AdminIntelligenceController.prototype[method],
        );
        expect(perms).toEqual(['analytics.read']);
      }
    });
  });
});
