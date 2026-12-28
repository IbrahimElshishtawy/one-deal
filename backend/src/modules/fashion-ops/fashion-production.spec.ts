import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
} from '@nestjs/common';
import {
  FashionCouponDiscountType,
  FashionReturnType,
} from '@prisma/client';
import { FashionBuyerService } from './fashion-buyer.service';
import { FashionSellerService } from './fashion-seller.service';
import {
  FASHION_ACTIVITY_SLUGS,
  FashionWorkspaceService,
} from './fashion-workspace.service';

describe('Fashion Production Security & Integrity Suite', () => {
  const mockPrisma: any = {
    orderItem: { findUnique: jest.fn() },
    fashionReturnRequest: {
      aggregate: jest.fn(),
      create: jest.fn(),
      count: jest.fn(),
      findUnique: jest.fn(),
      update: jest.fn(),
    },
    fashionProductVariant: {
      create: jest.fn(),
      updateMany: jest.fn(),
      findUnique: jest.fn(),
    },
    fashionCoupon: { create: jest.fn() },
    fashionWishlist: { count: jest.fn(), findUnique: jest.fn() },
    fashionStoreFollow: { count: jest.fn() },
    sectionMembership: { findMany: jest.fn() },
    $transaction: jest.fn((cb: any) => cb(mockPrisma)),
  };

  let workspaceService: FashionWorkspaceService;
  let buyerService: FashionBuyerService;
  let sellerService: FashionSellerService;

  beforeEach(() => {
    jest.clearAllMocks();
    workspaceService = new FashionWorkspaceService(mockPrisma);
    buyerService = new FashionBuyerService(mockPrisma);
    sellerService = new FashionSellerService(mockPrisma, workspaceService);
  });

  it('prevents returning a quantity greater than purchased quantity', async () => {
    mockPrisma.orderItem.findUnique.mockResolvedValue({
      id: 'item-1',
      orderId: 'ord-1',
      quantity: 2,
      order: { buyerUserId: 'buyer-1', sellerAccountId: 'store-1' },
    });
    mockPrisma.fashionReturnRequest.aggregate.mockResolvedValue({
      _sum: { quantity: 1 },
    });

    await expect(
      buyerService.createReturnRequest('buyer-1', {
        orderId: 'ord-1',
        orderItemId: 'item-1',
        returnType: FashionReturnType.RETURN_REFUND,
        quantity: 2,
        reason: 'Size mismatch',
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('prevents IDOR when requesting return on another buyer order', async () => {
    mockPrisma.orderItem.findUnique.mockResolvedValue({
      id: 'item-1',
      orderId: 'ord-1',
      quantity: 1,
      order: { buyerUserId: 'buyer-A', sellerAccountId: 'store-1' },
    });

    await expect(
      buyerService.createReturnRequest('attacker-B', {
        orderId: 'ord-1',
        orderItemId: 'item-1',
        returnType: FashionReturnType.EXCHANGE_SIZE,
        quantity: 1,
        reason: 'Test',
      }),
    ).rejects.toThrow(ForbiddenException);
  });

  it('enforces atomic variant inventory reservation (rejects overselling)', async () => {
    mockPrisma.fashionProductVariant.updateMany.mockResolvedValue({ count: 0 });

    await expect(
      sellerService.reserveVariantInventory('var-1', 3),
    ).rejects.toThrow(ConflictException);
  });

  it('enforces platform discount cap (<= 90%) on seller coupons', async () => {
    mockPrisma.sectionMembership.findMany.mockResolvedValue([
      {
        id: 'm1',
        accountId: 'store-1',
        verificationLevel: 'BUSINESS_VERIFIED',
        activityType: {
          slug: FASHION_ACTIVITY_SLUGS.CLOTHING_BRAND,
          nameAr: 'علامة ملابس',
          nameEn: 'Clothing Brand',
          activityPermissions: [],
        },
        account: { id: 'store-1', displayName: 'BrandX', accountType: 'BUSINESS' },
      },
    ]);

    await expect(
      sellerService.createCoupon('seller-1', {
        storeAccountId: 'store-1',
        code: 'MEGA99',
        titleAr: 'خصم 99%',
        discountType: FashionCouponDiscountType.PERCENTAGE,
        discountValue: 99,
        startsAt: new Date().toISOString(),
        endsAt: new Date(Date.now() + 86400000).toISOString(),
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('dynamically hides Shop the Look for non-clothing activities (e.g. jewelry_store)', async () => {
    mockPrisma.fashionWishlist.count.mockResolvedValue(1);
    mockPrisma.fashionStoreFollow.count.mockResolvedValue(2);
    mockPrisma.fashionReturnRequest.count.mockResolvedValue(0);
    mockPrisma.sectionMembership.findMany.mockResolvedValue([
      {
        id: 'm1',
        accountId: 'store-j',
        verificationLevel: 'BUSINESS_VERIFIED',
        activityType: {
          slug: FASHION_ACTIVITY_SLUGS.JEWELRY_STORE,
          nameAr: 'متجر مجوهرات',
          nameEn: 'Jewelry Store',
          activityPermissions: [],
        },
        account: { id: 'store-j', displayName: 'GoldHouse', accountType: 'BUSINESS' },
      },
    ]);

    const config = await workspaceService.getWorkspaceDrawerConfig('seller-j');
    const marketingGroup = config.sellerDrawer.find((g) => g.id === 'fashion_s_marketing');
    expect(marketingGroup).toBeDefined();
    expect(marketingGroup!.items.some((i) => i.id === 'fash_s_looks')).toBe(false);
  });
});
