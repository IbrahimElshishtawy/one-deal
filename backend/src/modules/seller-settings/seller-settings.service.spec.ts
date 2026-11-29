import {
  BadRequestException,
  ForbiddenException,
  NotFoundException,
} from '@nestjs/common';
import { SellerSettingsService } from './seller-settings.service';
import { VerificationStatus } from '../../core/enums/domain.enums';

describe('SellerSettingsService — Full-Stack Security & Business Rules', () => {
  let service: SellerSettingsService;
  let prisma: any;

  beforeEach(() => {
    prisma = {
      account: {
        findFirst: jest.fn().mockResolvedValue({
          id: 'acc-1',
          ownerUserId: 'user-1',
          displayName: 'DealOne Realty',
          accountType: 'company',
          bio: 'Trusted agency',
          logoUrl: null,
          verificationStatus: VerificationStatus.APPROVED,
          categoryPermissions: [{ categorySlug: 'real-estate' }],
        }),
        update: jest.fn(),
      },
      sellerBusinessProfile: {
        findUnique: jest.fn(),
        create: jest.fn(),
        upsert: jest.fn(),
        update: jest.fn(),
      },
      userNotificationPreference: {
        findUnique: jest.fn(),
        create: jest.fn(),
        upsert: jest.fn(),
      },
      sellerCommunicationSettings: {
        findUnique: jest.fn(),
        create: jest.fn(),
        upsert: jest.fn(),
      },
      accountClosureRequest: {
        findFirst: jest.fn(),
        create: jest.fn(),
        update: jest.fn(),
      },
      auditLog: {
        create: jest.fn(),
      },
      $transaction: jest.fn(async (cb: any) => cb(prisma)),
    };

    service = new SellerSettingsService(prisma);
  });

  it('rejects unverified/non-seller users from accessing business profile', async () => {
    prisma.account.findFirst.mockResolvedValue(null);
    await expect(service.getBusinessProfile('normal-user')).rejects.toThrow(
      ForbiddenException,
    );
  });

  it('flags requiresReverificationReview and logs audit when verified businessName changes', async () => {
    prisma.sellerBusinessProfile.findUnique.mockResolvedValue({
      id: 'prof-1',
      accountId: 'acc-1',
      businessName: 'DealOne Realty',
      businessType: 'company',
    });
    prisma.sellerBusinessProfile.upsert.mockResolvedValue({
      id: 'prof-1',
      accountId: 'acc-1',
      businessName: 'New Name Realty',
      businessType: 'company',
    });

    const result = await service.updateBusinessProfile('user-1', {
      businessName: 'New Name Realty',
    });

    expect(result.requiresReverificationReview).toBe(true);
    expect(prisma.auditLog.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          action: 'SELLER_VERIFIED_BUSINESS_DATA_CHANGED',
        }),
      }),
    );
  });

  it('blocks category-specific settings for unapproved categories', async () => {
    await expect(
      service.updateCategorySettings('user-1', {
        categorySlug: 'cars',
        settings: { activityType: 'showroom' },
      }),
    ).rejects.toThrow(ForbiddenException);
  });

  it('blocks forbidden admin/permission fields in category-specific settings', async () => {
    await expect(
      service.updateCategorySettings('user-1', {
        categorySlug: 'real-estate',
        settings: { isVerified: true, agencyName: 'Test' },
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('enforces securityAlerts = true even when user disables push/email notifications', async () => {
    prisma.userNotificationPreference.upsert.mockImplementation(
      async ({ update }: any) => ({
        userId: 'user-1',
        ...update,
      }),
    );

    const prefs = await service.updateNotificationPreferences('user-1', {
      pushEnabled: false,
      emailEnabled: false,
      newFavorite: false,
    });

    expect(prefs.pushEnabled).toBe(false);
    expect(prefs.securityAlerts).toBe(true);
  });

  it('saves communication & privacy settings and audits changes', async () => {
    prisma.sellerCommunicationSettings.upsert.mockResolvedValue({
      id: 'comm-1',
      accountId: 'acc-1',
      allowMessages: true,
      showPhone: false,
      showContactOnListings: false,
      showEmail: false,
      contactVisibility: 'hidden',
      quickReplies: ['أهلاً بك!'],
    });

    const res = await service.updateCommunicationSettings('user-1', {
      showPhone: false,
      showContactOnListings: false,
      contactVisibility: 'hidden',
      quickReplies: ['  أهلاً بك!  ', ''],
    });

    expect(res.showPhone).toBe(false);
    expect(prisma.auditLog.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          action: 'SELLER_COMMUNICATION_SETTINGS_UPDATED',
        }),
      }),
    );
  });

  it('requires explicit confirmation before creating a 14-day account closure request', async () => {
    await expect(
      service.requestAccountClosure('user-1', {
        confirmUnderstood: false,
        reason: 'Leaving',
      }),
    ).rejects.toThrow(BadRequestException);

    prisma.accountClosureRequest.findFirst.mockResolvedValue(null);
    prisma.accountClosureRequest.create.mockImplementation(
      async ({ data }: any) => ({
        id: 'close-1',
        ...data,
        requestedAt: new Date(),
      }),
    );

    const created = await service.requestAccountClosure('user-1', {
      confirmUnderstood: true,
      reason: 'Closing business',
    });

    expect(created.hasPendingRequest).toBe(true);
    expect(created.coolingOffDays).toBe(14);
    expect(created.request?.status).toBe('PENDING');
  });

  it('throws NotFoundException when cancelling a non-existent closure request', async () => {
    prisma.accountClosureRequest.findFirst.mockResolvedValue(null);
    await expect(service.cancelAccountClosure('user-1')).rejects.toThrow(
      NotFoundException,
    );
  });
});
