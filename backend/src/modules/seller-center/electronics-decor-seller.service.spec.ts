import { BadRequestException, ForbiddenException } from '@nestjs/common';
import { ElectronicsDecorSellerService } from './electronics-decor-seller.service';
import { DEFAULT_ELECTRONICS_DECOR_CONFIG } from '../commerce-operations/electronics-decor-config.types';

describe('ElectronicsDecorSellerService', () => {
  const mockPrisma: any = {
    account: { findFirst: jest.fn() },
    sellerCategoryPermission: { findFirst: jest.fn() },
    listing: { findUnique: jest.fn(), update: jest.fn(), count: jest.fn(), findMany: jest.fn() },
    order: { aggregate: jest.fn(), count: jest.fn() },
    message: { count: jest.fn() },
    auditLog: { create: jest.fn() },
    $transaction: jest.fn((fn: any) => fn(mockPrisma)),
  };

  const mockConfigService: any = {
    getConfig: jest.fn().mockResolvedValue(DEFAULT_ELECTRONICS_DECOR_CONFIG),
  };

  let service: ElectronicsDecorSellerService;

  beforeEach(() => {
    jest.clearAllMocks();
    mockPrisma.sellerCategoryPermission.findFirst.mockResolvedValue({
      id: 'perm-1',
    });
    service = new ElectronicsDecorSellerService(mockPrisma, mockConfigService);
  });

  it('blocks IDOR when seller tries to update another store product', async () => {
    mockPrisma.account.findFirst.mockResolvedValueOnce({ id: 'store-A' });
    mockPrisma.listing.findUnique.mockResolvedValueOnce({
      id: 'listing-1',
      accountId: 'store-B',
      price: 1000,
      availableQuantity: 5,
      availabilityStatus: 'available',
      attributes: {},
      deletedAt: null,
    });

    await expect(
      service.updateProductPricingAndStock('user-A', 'listing-1', {
        price: 900,
      }),
    ).rejects.toThrow(ForbiddenException);
  });

  it('enforces admin maxDiscountPercent policy on server side', async () => {
    mockPrisma.account.findFirst.mockResolvedValueOnce({ id: 'store-A' });
    mockPrisma.listing.findUnique.mockResolvedValueOnce({
      id: 'listing-1',
      accountId: 'store-A',
      price: 1000,
      availableQuantity: 5,
      availabilityStatus: 'available',
      attributes: {},
      deletedAt: null,
    });

    // 80% discount exceeds default 70% policy
    await expect(
      service.updateProductPricingAndStock('user-A', 'listing-1', {
        price: 200,
        originalPrice: 1000,
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('auto-marks listing out_of_stock when quantity becomes 0 and writes audit log', async () => {
    mockPrisma.account.findFirst.mockResolvedValueOnce({ id: 'store-A' });
    mockPrisma.listing.findUnique.mockResolvedValueOnce({
      id: 'listing-1',
      accountId: 'store-A',
      price: 1000,
      availableQuantity: 5,
      availabilityStatus: 'available',
      attributes: {},
      deletedAt: null,
    });
    mockPrisma.listing.update.mockResolvedValueOnce({
      id: 'listing-1',
      title: 'Smart TV',
      price: 800,
      availableQuantity: 0,
      availabilityStatus: 'out_of_stock',
      attributes: { originalPrice: 1000, discountPercent: 20 },
      updatedAt: new Date(),
    });
    mockPrisma.auditLog.create.mockResolvedValueOnce({});

    const res = await service.updateProductPricingAndStock(
      'user-A',
      'listing-1',
      {
        price: 800,
        originalPrice: 1000,
        availableQuantity: 0,
      },
    );

    expect(res.availabilityStatus).toBe('out_of_stock');
    expect(mockPrisma.auditLog.create).toHaveBeenCalledTimes(1);
  });

  it('blocks seller without approved home-appliances department permission', async () => {
    mockPrisma.account.findFirst.mockResolvedValueOnce({ id: 'store-A' });
    mockPrisma.sellerCategoryPermission.findFirst.mockResolvedValueOnce(null);

    await expect(
      service.getCommerceDashboard('user-A', 'home-appliances'),
    ).rejects.toThrow(ForbiddenException);
  });

  it('blocks cross-department product modification (e.g. real-estate listing)', async () => {
    mockPrisma.account.findFirst.mockResolvedValueOnce({ id: 'store-A' });
    mockPrisma.listing.findUnique.mockResolvedValueOnce({
      id: 'listing-re',
      accountId: 'store-A',
      price: 500000,
      availableQuantity: 1,
      availabilityStatus: 'available',
      attributes: {},
      deletedAt: null,
      category: { slug: 'real-estate', parent: null },
    });

    await expect(
      service.updateProductPricingAndStock('user-A', 'listing-re', {
        price: 450000,
      }),
    ).rejects.toThrow(ForbiddenException);
  });

  it('returns department-isolated dashboard with badges and sales comparison', async () => {
    mockPrisma.account.findFirst.mockResolvedValueOnce({ id: 'store-A' });
    mockPrisma.order.aggregate
      .mockResolvedValueOnce({ _sum: { totalAmount: 3000 }, _count: { id: 2 } })
      .mockResolvedValueOnce({ _sum: { totalAmount: 2000 }, _count: { id: 1 } })
      .mockResolvedValueOnce({ _sum: { totalAmount: 15000 }, _count: { id: 10 } })
      .mockResolvedValueOnce({ _sum: { totalAmount: 12000 }, _count: { id: 8 } });
    mockPrisma.order.count
      .mockResolvedValueOnce(3) // pendingConfirmation
      .mockResolvedValueOnce(4) // newOrders
      .mockResolvedValueOnce(2) // inProgress
      .mockResolvedValueOnce(1); // returns
    mockPrisma.listing.count
      .mockResolvedValueOnce(12) // active
      .mockResolvedValueOnce(2) // draft
      .mockResolvedValueOnce(1) // pending
      .mockResolvedValueOnce(0) // rejected
      .mockResolvedValueOnce(0) // suspended
      .mockResolvedValueOnce(2) // lowStock
      .mockResolvedValueOnce(1); // outOfStock
    mockPrisma.message.count.mockResolvedValueOnce(5);
    mockPrisma.listing.findMany
      .mockResolvedValueOnce([{ id: 'listing-1' }]) // deptListings
      .mockResolvedValueOnce([]) // topProducts
      .mockResolvedValueOnce([]); // recentLowStockItems

    const res = await service.getCommerceDashboard('user-A', 'home-appliances');
    expect(res.categorySlug).toBe('home-appliances');
    expect(res.salesTodayEgp).toBe(3000);
    expect(res.salesYesterdayEgp).toBe(2000);
    expect(res.salesChangePercent).toBe(50);
    expect(res.badges).toEqual({
      newOrdersNeedingConfirmation: 3,
      unreadMessages: 5,
      hasOutOfStockProducts: true,
    });
  });
});
