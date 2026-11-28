import { BadRequestException, ForbiddenException } from '@nestjs/common';
import {
  ListingKind,
  MarketplaceSection,
  SellerCategoryPermissionStatus,
} from '../../../core/enums/domain.enums';
import { SellerCategoryPermissionsService } from './seller-category-permissions.service';

describe('SellerCategoryPermissionsService', () => {
  let service: SellerCategoryPermissionsService;
  let prisma: any;

  beforeEach(() => {
    prisma = {
      sellerCategoryPermission: {
        findUnique: jest.fn(),
        findMany: jest.fn(),
        upsert: jest.fn(),
      },
      sellerCategoryPermissionHistory: {
        create: jest.fn(),
        findMany: jest.fn(),
      },
      account: {
        findFirst: jest.fn(),
        findUnique: jest.fn(),
      },
      category: {
        findUnique: jest.fn(),
      },
      auditLog: {
        create: jest.fn(),
      },
      $transaction: jest.fn((cb: any) => cb(prisma)),
    };
    service = new SellerCategoryPermissionsService(prisma);
  });

  it('allows ad creation ONLY in APPROVED categories and rejects NOT_REQUESTED / PENDING / REJECTED / SUSPENDED', async () => {
    prisma.sellerCategoryPermission.findUnique.mockResolvedValueOnce({
      status: SellerCategoryPermissionStatus.APPROVED,
    });
    await expect(
      service.assertSellerCategoryAuthorized(
        'acc-1',
        MarketplaceSection.REAL_ESTATE,
      ),
    ).resolves.toBeUndefined();

    for (const blockedStatus of [
      null,
      { status: SellerCategoryPermissionStatus.PENDING },
      { status: SellerCategoryPermissionStatus.REJECTED },
      { status: SellerCategoryPermissionStatus.SUSPENDED },
    ]) {
      prisma.sellerCategoryPermission.findUnique.mockResolvedValueOnce(
        blockedStatus,
      );
      await expect(
        service.assertSellerCategoryAuthorized('acc-1', MarketplaceSection.CARS),
      ).rejects.toThrow(ForbiddenException);
    }
  });

  it('enforces advertisement type <-> category compatibility', () => {
    expect(() =>
      service.assertListingKindCompatible(
        ListingKind.SALE,
        MarketplaceSection.REAL_ESTATE,
      ),
    ).not.toThrow();

    expect(() =>
      service.assertListingKindCompatible(
        ListingKind.SERVICE,
        MarketplaceSection.REAL_ESTATE,
      ),
    ).toThrow(BadRequestException);

    expect(() =>
      service.assertListingKindCompatible(
        ListingKind.SALE,
        MarketplaceSection.SERVICES,
      ),
    ).toThrow(BadRequestException);
  });

  it('returns all 6 sections with independent permission states for a seller', async () => {
    prisma.account.findFirst.mockResolvedValue({
      id: 'acc-1',
      verificationStatus: 'approved',
    });
    prisma.sellerCategoryPermission.findMany.mockResolvedValue([
      {
        categorySlug: MarketplaceSection.REAL_ESTATE,
        status: SellerCategoryPermissionStatus.APPROVED,
        requestedAt: new Date(),
        reviewedAt: new Date(),
        reason: null,
        notes: null,
      },
    ]);

    const result = await service.getMyCategoryPermissions('user-1');
    expect(result.sellerAccountApproved).toBe(true);
    expect(result.hasApprovedCategories).toBe(true);
    expect(result.approvedCategories).toEqual([MarketplaceSection.REAL_ESTATE]);
    expect(result.permissions).toHaveLength(6);
    expect(
      result.permissions.find((p) => p.categorySlug === MarketplaceSection.CARS)
        ?.status,
    ).toBe(SellerCategoryPermissionStatus.NOT_REQUESTED);
  });
});
