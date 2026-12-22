import { BadRequestException, ForbiddenException } from '@nestjs/common';
import { BundleStatus } from '@prisma/client';
import { SmartBundlesService } from './smart-bundles.service';

describe('SmartBundlesService', () => {
  const mockPrisma: any = {
    bundleDefinition: {
      findMany: jest.fn(),
      findFirst: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
    },
    listing: {
      findMany: jest.fn(),
    },
  };

  let service: SmartBundlesService;

  beforeEach(() => {
    jest.clearAllMocks();
    service = new SmartBundlesService(mockPrisma);
  });

  it('computes shared inventory stock as MIN(floor(availableQuantity / requiredQty))', () => {
    const result = service.computeLiveBundleAvailability([
      {
        quantity: 2,
        listing: {
          deletedAt: null,
          publicationStatus: 'published',
          availabilityStatus: 'available',
          availableQuantity: 7, // floor(7/2) = 3
        },
      },
      {
        quantity: 1,
        listing: {
          deletedAt: null,
          publicationStatus: 'published',
          availabilityStatus: 'available',
          availableQuantity: 2, // floor(2/1) = 2
        },
      },
    ]);

    expect(result).toEqual({ isAvailable: true, availableBundleStock: 2 });
  });

  it('marks bundle unavailable when any single item is out of stock', () => {
    const result = service.computeLiveBundleAvailability([
      {
        quantity: 1,
        listing: {
          deletedAt: null,
          publicationStatus: 'published',
          availabilityStatus: 'available',
          availableQuantity: 10,
        },
      },
      {
        quantity: 1,
        listing: {
          deletedAt: null,
          publicationStatus: 'published',
          availabilityStatus: 'out_of_stock',
          availableQuantity: 0,
        },
      },
    ]);

    expect(result).toEqual({ isAvailable: false, availableBundleStock: 0 });
  });

  it('rejects bundles with fewer than 2 products', async () => {
    await expect(
      service.createSellerBundle('acc-1', {
        titleAr: 'باقة',
        titleEn: 'Bundle',
        bundlePrice: 5000,
        items: [{ listingId: 'l-1', quantity: 1 }],
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('blocks seller from bundling products owned by another seller (IDOR)', async () => {
    mockPrisma.listing.findMany.mockResolvedValue([{ id: 'l-1', price: 3000 }]);

    await expect(
      service.createSellerBundle('acc-1', {
        titleAr: 'باقة مطبخ',
        titleEn: 'Kitchen Bundle',
        bundlePrice: 5000,
        items: [
          { listingId: 'l-1', quantity: 1 },
          { listingId: 'l-other', quantity: 1 },
        ],
      }),
    ).rejects.toThrow(ForbiddenException);
  });

  it('calculates real discountPercent and forces PENDING_REVIEW on seller submit', async () => {
    mockPrisma.listing.findMany.mockResolvedValue([
      { id: 'l-1', price: 6000 },
      { id: 'l-2', price: 4000 },
    ]);
    mockPrisma.bundleDefinition.create.mockImplementation(async ({ data }: any) => ({
      id: 'b-1',
      ...data,
    }));

    const created = await service.createSellerBundle('acc-1', {
      titleAr: 'باقة تجهيز المطبخ',
      titleEn: 'Kitchen Setup Bundle',
      bundlePrice: 8000,
      submitForReview: true,
      items: [
        { listingId: 'l-1', quantity: 1 },
        { listingId: 'l-2', quantity: 1 },
      ],
    });

    expect(created.originalTotalPrice).toBe(10000);
    expect(created.discountPercent).toBe(20);
    expect(created.status).toBe(BundleStatus.PENDING_REVIEW);
  });
});
