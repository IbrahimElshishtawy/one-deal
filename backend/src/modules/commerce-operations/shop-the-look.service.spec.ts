import { BadRequestException, ForbiddenException } from '@nestjs/common';
import { LookDesignStatus } from '@prisma/client';
import { ShopTheLookService } from './shop-the-look.service';

describe('ShopTheLookService', () => {
  const mockPrisma: any = {
    lookDesign: {
      findMany: jest.fn(),
      findFirst: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
    },
    listing: {
      findMany: jest.fn(),
    },
  };

  let service: ShopTheLookService;

  beforeEach(() => {
    jest.clearAllMocks();
    service = new ShopTheLookService(mockPrisma);
  });

  it('rejects hotspot coordinates outside 0..100', async () => {
    await expect(
      service.createSellerLook('acc-1', {
        titleAr: 'غرفة معيشة',
        titleEn: 'Living Room',
        imageUrl: 'https://cdn.example.com/look.webp',
        hotspots: [{ listingId: 'l-1', xPercent: 120, yPercent: 50 }],
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('blocks seller from linking hotspots to products they do not own (IDOR protection)', async () => {
    mockPrisma.listing.findMany.mockResolvedValue([{ id: 'l-1' }]);

    await expect(
      service.createSellerLook('acc-1', {
        titleAr: 'غرفة معيشة',
        titleEn: 'Living Room',
        imageUrl: 'https://cdn.example.com/look.webp',
        hotspots: [
          { listingId: 'l-1', xPercent: 25, yPercent: 40 },
          { listingId: 'l-other-seller', xPercent: 70, yPercent: 60 },
        ],
      }),
    ).rejects.toThrow(ForbiddenException);
  });

  it('forces seller look submissions into PENDING_REVIEW (never self-published)', async () => {
    mockPrisma.listing.findMany.mockResolvedValue([{ id: 'l-1' }]);
    mockPrisma.lookDesign.create.mockImplementation(async ({ data }: any) => ({
      id: 'look-1',
      ...data,
    }));

    const result = await service.createSellerLook('acc-1', {
      titleAr: 'مطبخ حديث',
      titleEn: 'Modern Kitchen',
      imageUrl: 'https://cdn.example.com/kitchen.webp',
      submitForReview: true,
      hotspots: [{ listingId: 'l-1', xPercent: 30, yPercent: 45 }],
    });

    expect(result.status).toBe(LookDesignStatus.PENDING_REVIEW);
  });

  it('marks unavailable/deleted products gracefully in buyer look payload', async () => {
    mockPrisma.lookDesign.findMany.mockResolvedValue([
      {
        id: 'look-1',
        slug: 'modern-living',
        titleAr: 'غرفة معيشة مودرن',
        titleEn: 'Modern Living Room',
        imageUrl: 'https://cdn.example.com/look.webp',
        version: 1,
        sortOrder: 0,
        hotspots: [
          {
            id: 'hs-1',
            listingId: 'l-avail',
            xPercent: 25,
            yPercent: 40,
            sortOrder: 0,
            listing: {
              id: 'l-avail',
              title: 'Sofa',
              price: 15000,
              currency: 'EGP',
              publicationStatus: 'published',
              availabilityStatus: 'available',
              availableQuantity: 3,
              deletedAt: null,
              media: [{ publicUrl: 'https://cdn.example.com/sofa.webp' }],
            },
          },
          {
            id: 'hs-2',
            listingId: 'l-oos',
            xPercent: 75,
            yPercent: 60,
            sortOrder: 1,
            listing: {
              id: 'l-oos',
              title: 'Lamp',
              price: 1200,
              currency: 'EGP',
              publicationStatus: 'published',
              availabilityStatus: 'out_of_stock',
              availableQuantity: 0,
              deletedAt: null,
              media: [],
            },
          },
        ],
      },
    ]);

    const looks = await service.listPublishedLooks();
    expect(looks).toHaveLength(1);
    expect(looks[0].availableProductsCount).toBe(1);
    expect(looks[0].hotspots[0].product?.isAvailable).toBe(true);
    expect(looks[0].hotspots[1].product?.isAvailable).toBe(false);
  });
});
