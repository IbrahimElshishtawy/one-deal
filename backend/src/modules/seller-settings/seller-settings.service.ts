import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
  Optional,
} from '@nestjs/common';
import { PrismaService } from '../../core/database/prisma.service';
import { VerificationStatus } from '../../core/enums/domain.enums';
import {
  RequestAccountClosureDto,
  UpdateBusinessProfileDto,
  UpdateCategorySettingsDto,
  UpdateCommunicationSettingsDto,
  UpdateNotificationPreferencesDto,
} from './dto/seller-settings.dto';

const FORBIDDEN_CATEGORY_SETTING_KEYS = new Set([
  'status',
  'isverified',
  'verified',
  'approved',
  'role',
  'roles',
  'permissions',
  'capabilities',
  'sellerstatus',
  'verificationstatus',
  'adminnotes',
]);

const ALLOWED_CATEGORY_KEYS: Record<string, Set<string>> = {
  'real-estate': new Set([
    'propertyTypes',
    'coveredAreas',
    'agencyName',
    'licenseNumber',
  ]),
  'building-materials': new Set([
    'materialSpecialties',
    'supplyAreas',
    'storeName',
    'deliveryInfo',
  ]),
  'home-services': new Set([
    'serviceSpecialties',
    'serviceAreas',
    'availabilitySchedule',
    'professionalAccreditation',
  ]),
  'home-appliances': new Set([
    'productTypes',
    'storeName',
    'deliveryAreas',
    'warrantyPolicy',
  ]),
  cars: new Set([
    'activityType',
    'specialties',
    'serviceAreas',
    'showroomDetails',
  ]),
  fashion: new Set([
    'productTypes',
    'storeName',
    'deliveryPolicy',
    'returnPolicy',
  ]),
};

@Injectable()
export class SellerSettingsService {
  constructor(private readonly prisma: PrismaService) {}

  /**
   * Resolves the authenticated user's primary approved seller account.
   * Strictly enforces ownership so a seller can never access or mutate another seller's profile.
   */
  private async resolvePrimarySellerAccount(userId: string) {
    const account = await this.prisma.account.findFirst({
      where: {
        ownerUserId: userId,
        deletedAt: null,
        isActive: true,
        verificationStatus: VerificationStatus.APPROVED,
      },
      orderBy: { createdAt: 'asc' },
      include: {
        categoryPermissions: {
          where: { status: 'APPROVED' },
          select: { categorySlug: true },
        },
      },
    });

    if (!account) {
      throw new ForbiddenException(
        'An approved seller account is required to manage seller business settings.',
      );
    }

    return account;
  }

  // ---------------------------------------------------------------------------
  // 1. BUSINESS PROFILE & DYNAMIC CATEGORY SETTINGS
  // ---------------------------------------------------------------------------

  async getBusinessProfile(userId: string) {
    const account = await this.resolvePrimarySellerAccount(userId);
    const approvedCategories = account.categoryPermissions.map(
      (p) => p.categorySlug,
    );

    let profile = await this.prisma.sellerBusinessProfile.findUnique({
      where: { accountId: account.id },
    });

    if (!profile) {
      profile = await this.prisma.sellerBusinessProfile.create({
        data: {
          accountId: account.id,
          businessName: account.displayName,
          businessType:
            account.accountType === 'individual' ? 'individual' : 'company',
          description: account.bio ?? null,
          logoUrl: account.logoUrl ?? null,
          country: 'Egypt',
          workingHours: {},
          socialLinks: {},
          categorySettings: {},
        },
      });
    }

    return {
      ...profile,
      accountId: account.id,
      verificationStatus: account.verificationStatus,
      approvedCategories,
    };
  }

  async updateBusinessProfile(userId: string, dto: UpdateBusinessProfileDto) {
    const account = await this.resolvePrimarySellerAccount(userId);
    const existing = await this.prisma.sellerBusinessProfile.findUnique({
      where: { accountId: account.id },
    });

    const previousName = existing?.businessName ?? account.displayName;
    const previousType =
      existing?.businessType ??
      (account.accountType === 'individual' ? 'individual' : 'company');

    const verifiedIdentityChanged =
      (dto.businessName !== undefined &&
        dto.businessName.trim() !== previousName) ||
      (dto.businessType !== undefined && dto.businessType !== previousType);

    const updated = await this.prisma.$transaction(async (tx) => {
      const saved = await tx.sellerBusinessProfile.upsert({
        where: { accountId: account.id },
        create: {
          accountId: account.id,
          businessName: dto.businessName?.trim() || account.displayName,
          businessType: dto.businessType ?? previousType,
          description: dto.description?.trim() ?? account.bio ?? null,
          logoUrl: dto.logoUrl?.trim() ?? account.logoUrl ?? null,
          coverImageUrl: dto.coverImageUrl?.trim() ?? null,
          contactPhone: dto.contactPhone?.trim() ?? null,
          contactEmail: dto.contactEmail?.trim() ?? null,
          country: dto.country?.trim() || 'Egypt',
          city: dto.city?.trim() ?? null,
          district: dto.district?.trim() ?? null,
          address: dto.address?.trim() ?? null,
          latitude: dto.latitude ?? null,
          longitude: dto.longitude ?? null,
          workingHours: (dto.workingHours as any) ?? {},
          socialLinks: (dto.socialLinks as any) ?? {},
          websiteUrl: dto.websiteUrl?.trim() ?? null,
          categorySettings: {},
        },
        update: {
          ...(dto.businessName !== undefined
            ? { businessName: dto.businessName.trim() }
            : {}),
          ...(dto.businessType !== undefined
            ? { businessType: dto.businessType }
            : {}),
          ...(dto.description !== undefined
            ? { description: dto.description.trim() || null }
            : {}),
          ...(dto.logoUrl !== undefined
            ? { logoUrl: dto.logoUrl.trim() || null }
            : {}),
          ...(dto.coverImageUrl !== undefined
            ? { coverImageUrl: dto.coverImageUrl.trim() || null }
            : {}),
          ...(dto.contactPhone !== undefined
            ? { contactPhone: dto.contactPhone.trim() || null }
            : {}),
          ...(dto.contactEmail !== undefined
            ? { contactEmail: dto.contactEmail.trim() || null }
            : {}),
          ...(dto.country !== undefined
            ? { country: dto.country.trim() || 'Egypt' }
            : {}),
          ...(dto.city !== undefined ? { city: dto.city.trim() || null } : {}),
          ...(dto.district !== undefined
            ? { district: dto.district.trim() || null }
            : {}),
          ...(dto.address !== undefined
            ? { address: dto.address.trim() || null }
            : {}),
          ...(dto.latitude !== undefined ? { latitude: dto.latitude } : {}),
          ...(dto.longitude !== undefined ? { longitude: dto.longitude } : {}),
          ...(dto.workingHours !== undefined
            ? { workingHours: dto.workingHours as any }
            : {}),
          ...(dto.socialLinks !== undefined
            ? { socialLinks: dto.socialLinks as any }
            : {}),
          ...(dto.websiteUrl !== undefined
            ? { websiteUrl: dto.websiteUrl.trim() || null }
            : {}),
        },
      });

      // Keep public Account logo/bio in sync without touching User personal identity
      if (dto.logoUrl !== undefined || dto.description !== undefined) {
        await tx.account.update({
          where: { id: account.id },
          data: {
            ...(dto.logoUrl !== undefined
              ? { logoUrl: dto.logoUrl.trim() || null }
              : {}),
            ...(dto.description !== undefined
              ? { bio: dto.description.trim() || null }
              : {}),
          },
        });
      }

      if ((tx as any).auditLog?.create) {
        await (tx as any).auditLog.create({
          data: {
            actorType: 'user',
            actorId: userId,
            action: verifiedIdentityChanged
              ? 'SELLER_VERIFIED_BUSINESS_DATA_CHANGED'
              : 'SELLER_BUSINESS_PROFILE_UPDATED',
            targetEntity: 'account',
            targetId: account.id,
            diffPayload: {
              previousName,
              newName: saved.businessName,
              previousType,
              newType: saved.businessType,
              requiresReverificationReview: verifiedIdentityChanged,
            },
          },
        });
      }

      return saved;
    });

    return {
      ...updated,
      accountId: account.id,
      verificationStatus: account.verificationStatus,
      approvedCategories: account.categoryPermissions.map(
        (p) => p.categorySlug,
      ),
      requiresReverificationReview: verifiedIdentityChanged,
    };
  }

  async updateCategorySettings(
    userId: string,
    dto: UpdateCategorySettingsDto,
  ) {
    const account = await this.resolvePrimarySellerAccount(userId);
    const approvedSet = new Set(
      account.categoryPermissions.map((p) => p.categorySlug),
    );

    if (!approvedSet.has(dto.categorySlug)) {
      throw new ForbiddenException(
        `Category '${dto.categorySlug}' is not approved for this seller account.`,
      );
    }

    const allowedKeys = ALLOWED_CATEGORY_KEYS[dto.categorySlug];
    if (!allowedKeys) {
      throw new BadRequestException(
        `Unsupported category slug '${dto.categorySlug}'.`,
      );
    }

    const sanitized: Record<string, unknown> = {};
    for (const [k, v] of Object.entries(dto.settings || {})) {
      if (FORBIDDEN_CATEGORY_SETTING_KEYS.has(k.toLowerCase())) {
        throw new BadRequestException(
          `Field '${k}' cannot be modified by seller.`,
        );
      }
      if (allowedKeys.has(k)) {
        sanitized[k] = v;
      }
    }

    const currentProfile = await this.getBusinessProfile(userId);
    const existingAll =
      currentProfile.categorySettings &&
      typeof currentProfile.categorySettings === 'object'
        ? { ...(currentProfile.categorySettings as Record<string, unknown>) }
        : {};
    existingAll[dto.categorySlug] = sanitized;

    const updated = await this.prisma.sellerBusinessProfile.update({
      where: { accountId: account.id },
      data: { categorySettings: existingAll as any },
    });

    return {
      categorySlug: dto.categorySlug,
      settings: sanitized,
      categorySettings: updated.categorySettings,
    };
  }

  // ---------------------------------------------------------------------------
  // 2. NOTIFICATION PREFERENCES (PER-USER)
  // ---------------------------------------------------------------------------

  async getNotificationPreferences(userId: string) {
    let prefs = await this.prisma.userNotificationPreference.findUnique({
      where: { userId },
    });

    if (!prefs) {
      prefs = await this.prisma.userNotificationPreference.create({
        data: { userId, securityAlerts: true },
      });
    }

    return {
      ...prefs,
      securityAlerts: true, // Always enforced ON for critical security events
    };
  }

  async updateNotificationPreferences(
    userId: string,
    dto: UpdateNotificationPreferencesDto,
  ) {
    const data: Record<string, boolean> = {
      securityAlerts: true, // Security alerts cannot be disabled
    };

    const allowedFields: Array<keyof UpdateNotificationPreferencesDto> = [
      'inAppEnabled',
      'pushEnabled',
      'emailEnabled',
      'adApproved',
      'adRejected',
      'adChangesRequired',
      'adExpiring',
      'adExpired',
      'newMessage',
      'newConversation',
      'conversationUpdates',
      'newFavorite',
      'newInteraction',
      'adActivity',
      'verificationUpdates',
      'categoryPermissionUpdates',
      'appointmentUpdates',
      'promotionalNotifications',
      'systemAnnouncements',
    ];

    for (const key of allowedFields) {
      if (typeof dto[key] === 'boolean') {
        data[key] = dto[key] as boolean;
      }
    }

    const updated = await this.prisma.userNotificationPreference.upsert({
      where: { userId },
      create: { userId, ...data },
      update: data,
    });

    return {
      ...updated,
      securityAlerts: true,
    };
  }

  // ---------------------------------------------------------------------------
  // 3. COMMUNICATION & PRIVACY SETTINGS (PER-SELLER ACCOUNT)
  // ---------------------------------------------------------------------------

  async getCommunicationSettings(userId: string) {
    const account = await this.resolvePrimarySellerAccount(userId);
    let settings = await this.prisma.sellerCommunicationSettings.findUnique({
      where: { accountId: account.id },
    });

    if (!settings) {
      settings = await this.prisma.sellerCommunicationSettings.create({
        data: { accountId: account.id },
      });
    }

    return settings;
  }

  async updateCommunicationSettings(
    userId: string,
    dto: UpdateCommunicationSettingsDto,
  ) {
    const account = await this.resolvePrimarySellerAccount(userId);

    const cleanedQuickReplies = dto.quickReplies
      ?.map((s) => s.trim())
      .filter((s) => s.length > 0)
      .slice(0, 10);

    const updated = await this.prisma.$transaction(async (tx) => {
      const saved = await tx.sellerCommunicationSettings.upsert({
        where: { accountId: account.id },
        create: {
          accountId: account.id,
          allowMessages: dto.allowMessages ?? true,
          showPhone: dto.showPhone ?? true,
          showContactOnListings: dto.showContactOnListings ?? true,
          showEmail: dto.showEmail ?? false,
          autoWelcomeMessage: dto.autoWelcomeMessage?.trim() || null,
          quickReplies: (cleanedQuickReplies ?? []) as any,
          accountVisibility: dto.accountVisibility ?? 'public',
          businessProfileVisibility: dto.businessProfileVisibility ?? 'public',
          contactVisibility: dto.contactVisibility ?? 'all',
        },
        update: {
          ...(dto.allowMessages !== undefined
            ? { allowMessages: dto.allowMessages }
            : {}),
          ...(dto.showPhone !== undefined ? { showPhone: dto.showPhone } : {}),
          ...(dto.showContactOnListings !== undefined
            ? { showContactOnListings: dto.showContactOnListings }
            : {}),
          ...(dto.showEmail !== undefined ? { showEmail: dto.showEmail } : {}),
          ...(dto.autoWelcomeMessage !== undefined
            ? { autoWelcomeMessage: dto.autoWelcomeMessage.trim() || null }
            : {}),
          ...(cleanedQuickReplies !== undefined
            ? { quickReplies: cleanedQuickReplies as any }
            : {}),
          ...(dto.accountVisibility !== undefined
            ? { accountVisibility: dto.accountVisibility }
            : {}),
          ...(dto.businessProfileVisibility !== undefined
            ? { businessProfileVisibility: dto.businessProfileVisibility }
            : {}),
          ...(dto.contactVisibility !== undefined
            ? { contactVisibility: dto.contactVisibility }
            : {}),
        },
      });

      if ((tx as any).auditLog?.create) {
        await (tx as any).auditLog.create({
          data: {
            actorType: 'user',
            actorId: userId,
            action: 'SELLER_COMMUNICATION_SETTINGS_UPDATED',
            targetEntity: 'account',
            targetId: account.id,
            diffPayload: {
              allowMessages: saved.allowMessages,
              showPhone: saved.showPhone,
              showEmail: saved.showEmail,
              contactVisibility: saved.contactVisibility,
            },
          },
        });
      }

      return saved;
    });

    return updated;
  }

  // ---------------------------------------------------------------------------
  // 4. ACCOUNT CLOSURE WORKFLOW (14-DAY COOLING-OFF PERIOD)
  // ---------------------------------------------------------------------------

  async getAccountClosureStatus(userId: string) {
    const pending = await this.prisma.accountClosureRequest.findFirst({
      where: { userId, status: 'PENDING' },
      orderBy: { requestedAt: 'desc' },
    });

    return {
      hasPendingRequest: !!pending,
      request: pending,
      coolingOffDays: 14,
    };
  }

  async requestAccountClosure(userId: string, dto: RequestAccountClosureDto) {
    if (!dto.confirmUnderstood) {
      throw new BadRequestException(
        'You must confirm that you understand the impact of closing your account.',
      );
    }

    const existing = await this.prisma.accountClosureRequest.findFirst({
      where: { userId, status: 'PENDING' },
    });
    if (existing) {
      return {
        hasPendingRequest: true,
        request: existing,
        coolingOffDays: 14,
      };
    }

    const scheduledDeletionAt = new Date(
      Date.now() + 14 * 24 * 60 * 60 * 1000,
    );

    const created = await this.prisma.$transaction(async (tx) => {
      const req = await tx.accountClosureRequest.create({
        data: {
          userId,
          status: 'PENDING',
          reason: dto.reason?.trim() || null,
          scheduledDeletionAt,
        },
      });

      if ((tx as any).auditLog?.create) {
        await (tx as any).auditLog.create({
          data: {
            actorType: 'user',
            actorId: userId,
            action: 'ACCOUNT_CLOSURE_REQUESTED',
            targetEntity: 'user',
            targetId: userId,
            diffPayload: {
              requestId: req.id,
              scheduledDeletionAt: scheduledDeletionAt.toISOString(),
            },
          },
        });
      }

      return req;
    });

    return {
      hasPendingRequest: true,
      request: created,
      coolingOffDays: 14,
    };
  }

  async cancelAccountClosure(userId: string) {
    const pending = await this.prisma.accountClosureRequest.findFirst({
      where: { userId, status: 'PENDING' },
    });

    if (!pending) {
      throw new NotFoundException('No pending account closure request found.');
    }

    const cancelled = await this.prisma.accountClosureRequest.update({
      where: { id: pending.id },
      data: {
        status: 'CANCELLED',
        cancelledAt: new Date(),
      },
    });

    return {
      hasPendingRequest: false,
      request: cancelled,
    };
  }
}
