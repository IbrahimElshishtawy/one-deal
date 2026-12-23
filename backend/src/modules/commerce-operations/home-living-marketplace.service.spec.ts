import { BadRequestException, NotFoundException } from '@nestjs/common';
import { HomeLivingMarketplaceService } from './home-living-marketplace.service';

describe('HomeLivingMarketplaceService', () => {
  let service: HomeLivingMarketplaceService;
  let prisma: any;

  beforeEach(() => {
    prisma = {
      category: { findMany: jest.fn().mockResolvedValue([{ id: 'cat-1' }]) },
      sellerBusinessProfile: {
        findMany: jest.fn(),
        count: jest.fn(),
        findFirst: jest.fn(),
        findUnique: jest.fn(),
      },
      bundleDefinition: { count: jest.fn().mockResolvedValue(2) },
      listing: {
        findMany: jest.fn(),
        count: jest.fn(),
        findFirst: jest.fn(),
        update: jest.fn(),
      },
      account: { update: jest.fn() },
      listingModerationHistory: { create: jest.fn() },
      auditLog: { create: jest.fn() },
      $transaction: jest.fn((fn) => fn(prisma)),
    };
    service = new HomeLivingMarketplaceService(prisma);
  });

  it('lists public businesses with businessId and without leaking private fields', async () => {
    prisma.sellerBusinessProfile.findMany.mockResolvedValue([
      {
        id: 'biz-1',
        accountId: 'acc-1',
        businessName: 'Cairo Home Gallery',
        businessType: 'company',
        description: 'Premium furniture',
        logoUrl: 'https://cdn.example/logo.png',
        coverImageUrl: null,
        city: 'Cairo',
        district: 'Nasr City',
        workingHours: {},
        account: {
          slug: 'cairo-home',
          verificationStatus: 'approved',
          _count: { branches: 2, listings: 14 },
        },
      },
    ]);
    prisma.sellerBusinessProfile.count.mockResolvedValue(1);

    const result = await service.listPublicBusinesses({ page: 1, limit: 10 });
    expect(result.items).toHaveLength(1);
    expect(result.items[0].businessId).toBe('biz-1');
    expect(result.items[0].isVerified).toBe(true);
    expect(result.items[0].activeProductsCount).toBe(14);
    expect((result.items[0] as any).contactEmail).toBeUndefined();
  });

  it('throws NotFoundException when moderating a listing outside Home & Living', async () => {
    prisma.listing.findFirst.mockResolvedValue(null);

    await expect(
      service.adminModerateProduct('staff-1', 'listing-real-estate', {
        action: 'approve',
      }),
    ).rejects.toThrow(NotFoundException);
  });

  it('requires a reason when rejecting or suspending a product', async () => {
    await expect(
      service.adminModerateProduct('staff-1', 'listing-1', {
        action: 'reject',
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('moderates a Home & Living product and writes ListingModerationHistory + AuditLog', async () => {
    prisma.listing.findFirst.mockResolvedValue({
      id: 'listing-1',
      moderationStatus: 'pending',
      publicationStatus: 'unpublished',
      isAdminSuspended: false,
      accountId: 'acc-1',
      categoryId: 'cat-1',
    });
    prisma.listing.update.mockResolvedValue({
      id: 'listing-1',
      moderationStatus: 'approved',
      publicationStatus: 'published',
      isAdminSuspended: false,
      rejectionReason: null,
    });

    const result = await service.adminModerateProduct(
      'staff-1',
      'listing-1',
      { action: 'approve' },
      'req-123',
    );

    expect(result.moderationStatus).toBe('approved');
    expect(result.publicationStatus).toBe('published');
    expect(prisma.listingModerationHistory.create).toHaveBeenCalledTimes(1);
    expect(prisma.auditLog.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          action: 'HOME_LIVING_PRODUCT_MODERATED',
          targetEntity: 'listing',
          targetId: 'listing-1',
          requestId: 'req-123',
        }),
      }),
    );
  });

  it('updates business status and records immutable AuditLog', async () => {
    prisma.sellerBusinessProfile.findUnique.mockResolvedValue({
      id: 'biz-1',
      accountId: 'acc-1',
      account: { id: 'acc-1', verificationStatus: 'pending', isActive: true },
    });
    prisma.account.update.mockResolvedValue({
      id: 'acc-1',
      verificationStatus: 'approved',
      isActive: true,
    });

    const result = await service.adminUpdateBusinessStatus(
      'staff-1',
      'biz-1',
      { action: 'verify', reason: 'Commercial registry verified' },
      'req-456',
    );

    expect(result.isVerified).toBe(true);
    expect(prisma.auditLog.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          action: 'HOME_LIVING_BUSINESS_STATUS_UPDATED',
          targetEntity: 'seller_business_profile',
          targetId: 'biz-1',
        }),
      }),
    );
  });
});
