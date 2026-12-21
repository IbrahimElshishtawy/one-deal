import { BadRequestException, ForbiddenException } from '@nestjs/common';
import { ElectronicsDecorSellerService } from './electronics-decor-seller.service';
import { DEFAULT_ELECTRONICS_DECOR_CONFIG } from '../commerce-operations/electronics-decor-config.types';

describe('ElectronicsDecorSellerService', () => {
  const mockPrisma: any = {
    account: { findFirst: jest.fn() },
    listing: { findUnique: jest.fn(), update: jest.fn() },
    auditLog: { create: jest.fn() },
    $transaction: jest.fn((fn: any) => fn(mockPrisma)),
  };

  const mockConfigService: any = {
    getConfig: jest.fn().mockResolvedValue(DEFAULT_ELECTRONICS_DECOR_CONFIG),
  };

  let service: ElectronicsDecorSellerService;

  beforeEach(() => {
    jest.clearAllMocks();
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
});
