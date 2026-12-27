import { Test, TestingModule } from '@nestjs/testing';
import { ConfigService } from '@nestjs/config';
import {
  ForbiddenException,
  BadRequestException,
  HttpException,
  NotFoundException,
  ValidationPipe,
} from '@nestjs/common';
import { FilterListingsDto } from './dto/filter-listings.dto';
import { MapListingsQueryDto } from './dto/map-listings-query.dto';
import { PublicationStatus } from '../../core/enums/domain.enums';
import { ListingsService } from './listings.service';
import { PrismaService } from '../../core/database/prisma.service';
import { RedisService } from '../../core/redis/redis.service';
import { SecurityAuditService } from '../../core/security/security-audit.service';
import { assertValidPublicationTransition } from './listings-state-machine';

describe('Listings Service & Lifecycle (Milestone 3)', () => {
  let service: ListingsService;
  let prisma: PrismaService;

  const mockPrisma: any = {
    category: { findUnique: jest.fn(), findFirst: jest.fn() },
    city: { findUnique: jest.fn() },
    listing: {
      create: jest.fn(),
      findUnique: jest.fn(),
      findMany: jest.fn(),
      update: jest.fn(),
    },
    listingMedia: { createMany: jest.fn() },
    listingViewEvent: { createMany: jest.fn() },
    account: { findFirst: jest.fn() },
    dailyQuota: { findUnique: jest.fn(), upsert: jest.fn() },
    $transaction: jest.fn((callback: (tx: any) => any) => callback(mockPrisma)),
    $queryRaw: jest.fn().mockResolvedValue([]),
  };

  const mockConfig = {
    get: jest.fn().mockReturnValue('https://cdn.marketspace.eg'),
  };

  const mockRedis = {
    checkRateLimit: jest
      .fn()
      .mockResolvedValue({ allowed: true, remaining: 29 }),
  };

  const mockSecurityAudit = {
    logEvent: jest.fn().mockResolvedValue(undefined),
  };

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      providers: [
        ListingsService,
        { provide: PrismaService, useValue: mockPrisma },
        { provide: ConfigService, useValue: mockConfig },
        { provide: RedisService, useValue: mockRedis },
        { provide: SecurityAuditService, useValue: mockSecurityAudit },
      ],
    }).compile();

    service = module.get<ListingsService>(ListingsService);
    prisma = module.get<PrismaService>(PrismaService);
    expect(prisma).toBeDefined();
    jest.clearAllMocks();
  });

  describe('Publication Lifecycle Transitions', () => {
    it('should allow valid transition from PUBLISHED to HIDDEN', () => {
      expect(() =>
        assertValidPublicationTransition(
          PublicationStatus.PUBLISHED,
          PublicationStatus.HIDDEN,
        ),
      ).not.toThrow();
    });

    it('should throw BadRequestException when transitioning from ARCHIVED (terminal state)', () => {
      expect(() =>
        assertValidPublicationTransition(
          PublicationStatus.ARCHIVED,
          PublicationStatus.PUBLISHED,
        ),
      ).toThrow(BadRequestException);
    });
  });

  describe('createListing - Media Ownership Enforcement', () => {
    it('should throw ForbiddenException if user attempts to attach another user media key', async () => {
      mockPrisma.category.findUnique.mockResolvedValue({
        id: 'cat-1',
        isActive: true,
        fields: [],
      });
      mockPrisma.city.findUnique.mockResolvedValue({ id: 1, isActive: true });

      const stolenMediaDto = {
        categoryId: 'cat-1',
        cityId: 1,
        title: 'سيارة تويوتا بحالة ممتازة للبيع',
        description:
          'سيارة تويوتا كورولا 2020 فابريكا بالكامل صيانات منتظمة...',
        price: 600000,
        mediaKeys: ['uploads/images/2026-10/VICTIM_USER_ID/photo.jpg'], // Not belonging to user-123
      };

      await expect(
        service.createListing('user-123', stolenMediaDto),
      ).rejects.toThrow(ForbiddenException);
    });
  });

  describe('updateListingStatus - IDOR Protection & Audit Logging', () => {
    it('should throw ForbiddenException if non-owner user attempts to alter status', async () => {
      mockPrisma.listing.findUnique.mockResolvedValue({
        id: 'listing-1',
        account: { ownerUserId: 'owner-user-id' },
        publicationStatus: PublicationStatus.PUBLISHED,
      });

      await expect(
        service.updateListingStatus(
          'listing-1',
          'attacker-user-id',
          PublicationStatus.ARCHIVED,
          'USER',
        ),
      ).rejects.toThrow(ForbiddenException);
    });

    it('should update status and emit security audit event when authorized', async () => {
      mockPrisma.listing.findUnique.mockResolvedValue({
        id: 'listing-1',
        account: { ownerUserId: 'owner-123' },
        publicationStatus: PublicationStatus.PUBLISHED,
      });
      mockPrisma.listing.update.mockResolvedValue({
        id: 'listing-1',
        publicationStatus: PublicationStatus.HIDDEN,
      });

      const result = await service.updateListingStatus(
        'listing-1',
        'owner-123',
        PublicationStatus.HIDDEN,
        'USER',
      );

      expect(result.publicationStatus).toBe(PublicationStatus.HIDDEN);
      expect(mockSecurityAudit.logEvent).toHaveBeenCalledWith(
        expect.objectContaining({
          action: 'LISTING_STATUS_UPDATED',
          targetEntity: 'Listing',
          targetId: 'listing-1',
          actorId: 'owner-123',
        }),
      );
    });
  });

  describe('recordContactAction - Phone Reveal & Rate Limiting', () => {
    it('should reveal seller phone number and increment contact count', async () => {
      mockPrisma.listing.findUnique.mockResolvedValue({
        id: 'listing-10',
        publicationStatus: 'published',
        accountId: 'acc-1',
        account: {
          owner: { phone: '+201012345678', fullName: 'أحمد محمود' },
        },
      });
      mockPrisma.listing.update.mockResolvedValue({});
      mockPrisma.account.findFirst.mockResolvedValue({ id: 'acc-buyer' });
      mockPrisma.dailyQuota.findUnique.mockResolvedValue(null);
      mockPrisma.dailyQuota.upsert.mockResolvedValue({ usedCount: 1 });

      const result = await service.recordContactAction(
        'listing-10',
        '192.168.1.100',
        'Mozilla/5.0',
        'user-buyer-1',
      );

      expect(result.phone).toBe('+201012345678');
      expect(result.sellerName).toBe('أحمد محمود');
      expect(result.whatsapp).toBe('https://wa.me/201012345678');
      expect(mockSecurityAudit.logEvent).toHaveBeenCalledWith(
        expect.objectContaining({
          action: 'CONTACT_REVEALED',
          targetId: 'listing-10',
        }),
      );
    });

    it('should reject contact reveal with 429 when IP rate limit is exceeded', async () => {
      mockRedis.checkRateLimit.mockResolvedValueOnce({
        allowed: false,
        remaining: 0,
      });

      await expect(
        service.recordContactAction('listing-10', '192.168.1.99'),
      ).rejects.toThrow(HttpException);
    });
  });

  describe('Phase 3A: getListingById View Tracking & DTO Validation', () => {
    it('throws NotFoundException (404) and never creates ListingViewEvent when listing does not exist', async () => {
      mockPrisma.listing.findUnique.mockResolvedValueOnce(null);

      await expect(
        service.getListingById('00000000-0000-4000-8000-000000000000', {
          ip: '127.0.0.1',
          userAgent: 'jest',
        }),
      ).rejects.toThrow(NotFoundException);

      await new Promise((r) => setImmediate(r));
      expect(mockPrisma.listingViewEvent.createMany).not.toHaveBeenCalled();
      expect(mockPrisma.listing.update).not.toHaveBeenCalled();
    });

    it('returns listing details and records deduplicated ListingViewEvent for existing published listing', async () => {
      const validListing = {
        id: '11111111-1111-4111-8111-111111111111',
        title: 'Test Apartment',
        price: 1500000,
        currency: 'EGP',
        publicationStatus: 'published',
        deletedAt: null,
        attributes: { condition: 'NEW' },
        promotedUntil: null,
        media: [],
        category: { id: 'cat-1', nameAr: 'عقارات', nameEn: 'Real Estate', slug: 'real-estate' },
        area: null,
        account: null,
        _count: { favorites: 2 },
      };
      mockPrisma.listing.findUnique.mockResolvedValueOnce(validListing);
      mockPrisma.listingViewEvent.createMany.mockResolvedValueOnce({ count: 1 });
      mockPrisma.listing.update.mockResolvedValueOnce({ id: validListing.id });

      const result = await service.getListingById(validListing.id, {
        ip: '127.0.0.1',
        userAgent: 'jest',
      });

      expect(result.id).toBe(validListing.id);
      expect(result.favoritesCount).toBe(2);
      await new Promise((r) => setImmediate(r));
      expect(mockPrisma.listingViewEvent.createMany).toHaveBeenCalledTimes(1);
    });

    it('FilterListingsDto accepts cursor pagination and rejects unknown query params under forbidNonWhitelisted', async () => {
      const pipe = new ValidationPipe({
        whitelist: true,
        forbidNonWhitelisted: true,
        transform: true,
        transformOptions: { enableImplicitConversion: true },
      });

      const valid = await pipe.transform(
        { limit: '10', cursor: '2026-12-27T12:00:00.000Z' },
        { type: 'query', metatype: FilterListingsDto },
      );
      expect(valid.limit).toBe(10);

      await expect(
        pipe.transform(
          { page: '1', limit: '10' },
          { type: 'query', metatype: FilterListingsDto },
        ),
      ).rejects.toThrow(BadRequestException);
    });

    it('MapListingsQueryDto accepts valid geo bounding-box params and rejects unknown params', async () => {
      const pipe = new ValidationPipe({
        whitelist: true,
        forbidNonWhitelisted: true,
        transform: true,
        transformOptions: { enableImplicitConversion: true },
      });

      const valid = await pipe.transform(
        { minLat: '29.9', maxLat: '30.2', minLng: '31.1', maxLng: '31.4', zoom: '12' },
        { type: 'query', metatype: MapListingsQueryDto },
      );
      expect(valid.minLat).toBe(29.9);
      expect(valid.zoom).toBe(12);

      await expect(
        pipe.transform(
          { lat: '30.0444', lng: '31.2357', radiusKm: '10' },
          { type: 'query', metatype: MapListingsQueryDto },
        ),
      ).rejects.toThrow(BadRequestException);
    });
  });

  describe('Phase 3A.1: getMapListings Raw SQL & PostGIS', () => {
    it('rejects invalid bounding box coordinates (minLat > maxLat)', async () => {
      await expect(
        service.getMapListings({
          minLat: 31.0,
          maxLat: 29.0,
          minLng: 31.0,
          maxLng: 32.0,
          zoom: 12,
        }),
      ).rejects.toThrow(BadRequestException);
    });

    it('uses full_address (not address_text) and parameterized q against SQL injection', async () => {
      mockPrisma.$queryRaw.mockResolvedValueOnce([]);
      const injection = "'; DROP TABLE listings; --";

      const res = await service.getMapListings({
        minLat: 29.9,
        maxLat: 30.2,
        minLng: 31.1,
        maxLng: 31.4,
        zoom: 12,
        q: injection,
        minPrice: 100000,
        maxPrice: 5000000,
        listingKind: 'sale',
        page: 1,
        limit: 50,
      });

      expect(res.data).toEqual([]);
      expect(res.meta.clustered).toBe(true);
      expect(mockPrisma.$queryRaw).toHaveBeenCalledTimes(1);
      const allArgs = mockPrisma.$queryRaw.mock.calls[0];
      const serialized = JSON.stringify(allArgs);
      expect(serialized).toContain('full_address');
      expect(serialized).not.toContain('address_text');
      const templateStrings = Array.isArray(allArgs[0])
        ? allArgs[0].join(' ')
        : String(allArgs[0]?.sql ?? '');
      expect(templateStrings).not.toContain('DROP TABLE');
    });

    it('returns unclustered markers when zoom >= 14 using full_address', async () => {
      mockPrisma.$queryRaw.mockResolvedValueOnce([
        {
          id: '11111111-1111-4111-8111-111111111111',
          title: 'Maadi Apartment',
          price: 2500000,
          currency: 'EGP',
          listingKind: 'sale',
          latitude: 29.96,
          longitude: 31.25,
          address: 'Maadi, Cairo',
          thumbnailKey: 'listings/img1.jpg',
        },
      ]);

      const res = await service.getMapListings({
        minLat: 29.9,
        maxLat: 30.2,
        minLng: 31.1,
        maxLng: 31.4,
        zoom: 15,
      });

      expect(res.meta.clustered).toBe(false);
      expect(res.data).toHaveLength(1);
      expect(res.data[0].address).toBe('Maadi, Cairo');
      expect(res.data[0].thumbnailUrl).toBe('listings/img1.jpg');
    });
  });
});
