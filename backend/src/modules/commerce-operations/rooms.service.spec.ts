import { NotFoundException } from '@nestjs/common';
import { RoomsService } from './rooms.service';

describe('RoomsService', () => {
  const mockPrisma: any = {
    roomCategory: {
      findMany: jest.fn(),
      findFirst: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
    },
    listing: {
      count: jest.fn(),
      findMany: jest.fn(),
    },
  };

  let service: RoomsService;

  beforeEach(() => {
    jest.clearAllMocks();
    service = new RoomsService(mockPrisma);
  });

  it('lists active rooms sorted with product counts', async () => {
    mockPrisma.roomCategory.findMany.mockResolvedValue([
      {
        id: 'room-1',
        slug: 'kitchen',
        nameAr: 'المطبخ',
        nameEn: 'Kitchen',
        descriptionAr: 'تجهيز المطبخ بالكامل',
        descriptionEn: 'Complete kitchen setup',
        coverImageUrl: 'https://cdn.example.com/kitchen.webp',
        sortOrder: 0,
        linkedCategorySlugs: ['large-appliances'],
        defaultFiltersJson: {},
        _count: { listings: 12 },
      },
    ]);

    const rooms = await service.listActiveRooms();
    expect(rooms).toHaveLength(1);
    expect(rooms[0].slug).toBe('kitchen');
    expect(rooms[0].productsCount).toBe(12);
  });

  it('throws NotFoundException when room slug does not exist', async () => {
    mockPrisma.roomCategory.findFirst.mockResolvedValue(null);
    await expect(service.getRoomProducts('nonexistent')).rejects.toThrow(
      NotFoundException,
    );
  });

  it('fetches paginated room products matching roomListings and linkedCategorySlugs', async () => {
    mockPrisma.roomCategory.findFirst.mockResolvedValue({
      id: 'room-1',
      slug: 'kitchen',
      nameAr: 'المطبخ',
      nameEn: 'Kitchen',
      linkedCategorySlugs: ['large-appliances'],
    });
    mockPrisma.listing.count.mockResolvedValue(1);
    mockPrisma.listing.findMany.mockResolvedValue([
      {
        id: 'l-1',
        title: 'ثلاجة سامسونج',
        price: 28000,
        currency: 'EGP',
        availabilityStatus: 'available',
        availableQuantity: 5,
        category: { id: 'c-1', slug: 'large-appliances', nameAr: 'أجهزة كبيرة', nameEn: 'Large Appliances' },
        account: { id: 'acc-1', displayName: 'معرض النور', verificationStatus: 'approved' },
        media: [{ publicUrl: 'https://cdn.example.com/fridge.webp', thumbnailUrl: null }],
      },
    ]);

    const res = await service.getRoomProducts('kitchen', {
      page: 1,
      limit: 10,
      minPrice: 10000,
      sortBy: 'price_asc',
    });

    expect(res.room.slug).toBe('kitchen');
    expect(res.items).toHaveLength(1);
    expect(res.items[0].price).toBe(28000);
    expect(res.pagination.total).toBe(1);
    expect(res.pagination.hasMore).toBe(false);
  });
});
