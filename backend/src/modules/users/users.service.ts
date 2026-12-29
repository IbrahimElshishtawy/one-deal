import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
  UnauthorizedException,
} from '@nestjs/common';
import { Prisma } from '@prisma/client';
import * as argon2 from 'argon2';
import { PrismaService } from '../../core/database/prisma.service';
import { VerificationTier } from '../../core/enums/domain.enums';
import {
  buildVerificationBadge,
  resolveAccountSellerType,
  resolveEffectiveVerificationTier,
} from '../accounts/verification-tier.helper';
import { UpdateProfileDto } from './dto/update-profile.dto';
import {
  DeleteAccountDto,
  UpdateBuildingMaterialsWorkspaceDto,
  UpdateUserNotificationPreferencesDto,
  UpdateUserSettingsDto,
} from './dto/user-settings.dto';

const ALLOWED_NOTIFICATION_FIELDS: Array<
  keyof UpdateUserNotificationPreferencesDto
> = [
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

@Injectable()
export class UsersService {
  constructor(private readonly prisma: PrismaService) {}

  async getProfile(userId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: {
        id: true,
        phone: true,
        fullName: true,
        email: true,
        passwordHash: true,
        avatarUrl: true,
        isPhoneVerified: true,
        isEmailVerified: true,
        isActive: true,
        preferredLanguage: true,
        preferredTheme: true,
        sellerStatus: true,
        sellerApprovedAt: true,
        sellerSuspendedAt: true,
        sellerSuspensionReason: true,
        createdAt: true,
        updatedAt: true,
        ownedAccounts: {
          where: { deletedAt: null },
          orderBy: { createdAt: 'asc' },
          take: 1,
          select: {
            id: true,
            accountType: true,
            sellerType: true,
            verificationStatus: true,
            verificationTier: true,
            isActive: true,
          },
        },
      },
    });

    if (!user) {
      throw new NotFoundException('User profile not found');
    }

    const sellerStatus = user.sellerStatus ?? 'NOT_REQUESTED';
    const isApprovedSeller = sellerStatus === 'APPROVED';
    const primaryAccount = user.ownedAccounts?.[0] ?? null;
    const verificationTier = primaryAccount
      ? resolveEffectiveVerificationTier(
          primaryAccount.verificationStatus,
          primaryAccount.verificationTier,
          primaryAccount.isActive,
        )
      : VerificationTier.NONE;
    const verificationBadge = primaryAccount
      ? buildVerificationBadge(
          primaryAccount.verificationStatus,
          verificationTier,
          primaryAccount.isActive,
        )
      : null;

    const {
      ownedAccounts: _ignored,
      passwordHash,
      ...safeUser
    } = user;

    return {
      ...safeUser,
      hasPassword: Boolean(passwordHash),
      role: 'USER',
      roles: isApprovedSeller ? ['BUYER', 'SELLER'] : ['BUYER'],
      sellerStatus,
      sellerType: primaryAccount
        ? resolveAccountSellerType(
            primaryAccount.sellerType,
            primaryAccount.accountType,
          )
        : null,
      verificationTier,
      verificationBadge,
      canSell: isApprovedSeller,
      status: user.isActive ? 'ACTIVE' : 'SUSPENDED',
    };
  }

  async updateProfile(userId: string, dto: UpdateProfileDto) {
    return this.prisma.user.update({
      where: { id: userId },
      data: {
        ...(dto.fullName !== undefined ? { fullName: dto.fullName } : {}),
        ...(dto.avatarUrl !== undefined ? { avatarUrl: dto.avatarUrl } : {}),
        ...(dto.preferredLanguage !== undefined
          ? { preferredLanguage: dto.preferredLanguage }
          : {}),
        ...(dto.preferredTheme !== undefined
          ? { preferredTheme: dto.preferredTheme }
          : {}),
      },
      select: {
        id: true,
        phone: true,
        fullName: true,
        avatarUrl: true,
        preferredLanguage: true,
        preferredTheme: true,
        updatedAt: true,
      },
    });
  }

  // ---------------------------------------------------------------------------
  // USER SETTINGS (LANGUAGE, THEME, NOTIFICATION PREFERENCES)
  // ---------------------------------------------------------------------------

  async getUserSettings(userId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: {
        id: true,
        phone: true,
        email: true,
        passwordHash: true,
        isPhoneVerified: true,
        isEmailVerified: true,
        preferredLanguage: true,
        preferredTheme: true,
        updatedAt: true,
      },
    });

    if (!user) {
      throw new NotFoundException('User not found');
    }

    const notificationPreferences =
      await this.getNotificationPreferences(userId);

    return {
      userId: user.id,
      preferredLanguage: user.preferredLanguage || 'ar',
      preferredTheme: user.preferredTheme || 'system',
      hasPassword: Boolean(user.passwordHash),
      phone: user.phone,
      isPhoneVerified: user.isPhoneVerified,
      email: user.email,
      isEmailVerified: user.isEmailVerified,
      notificationPreferences,
      updatedAt: user.updatedAt,
    };
  }

  async updateUserSettings(userId: string, dto: UpdateUserSettingsDto) {
    const data: Record<string, string> = {};
    if (dto.preferredLanguage !== undefined) {
      data.preferredLanguage = dto.preferredLanguage;
    }
    if (dto.preferredTheme !== undefined) {
      data.preferredTheme = dto.preferredTheme;
    }

    if (Object.keys(data).length > 0) {
      await this.prisma.user.update({
        where: { id: userId },
        data,
      });
    }

    return this.getUserSettings(userId);
  }

  async getBuildingMaterialsWorkspace(userId: string) {
    const key = `bm_buyer_workspace:${userId}`;
    const row = await this.prisma.platformSetting.findUnique({
      where: { key },
    });
    if (
      row?.value &&
      typeof row.value === 'object' &&
      !Array.isArray(row.value)
    ) {
      return row.value as Record<string, unknown>;
    }
    return {
      bmProjectLocations: [],
      bmSavedSupplierIds: [],
      bmBoqItems: [],
      bmBudgetTargets: [],
      bmSectionSettings: {},
    };
  }

  async updateBuildingMaterialsWorkspace(
    userId: string,
    dto: UpdateBuildingMaterialsWorkspaceDto,
  ) {
    const key = `bm_buyer_workspace:${userId}`;
    const existing = await this.getBuildingMaterialsWorkspace(userId);
    const next: Record<string, unknown> = {
      ...existing,
      ...(dto.bmProjectLocations !== undefined
        ? { bmProjectLocations: dto.bmProjectLocations }
        : {}),
      ...(dto.bmSavedSupplierIds !== undefined
        ? { bmSavedSupplierIds: dto.bmSavedSupplierIds }
        : {}),
      ...(dto.bmBoqItems !== undefined ? { bmBoqItems: dto.bmBoqItems } : {}),
      ...(dto.bmBudgetTargets !== undefined
        ? { bmBudgetTargets: dto.bmBudgetTargets }
        : {}),
      ...(dto.bmSectionSettings !== undefined
        ? { bmSectionSettings: dto.bmSectionSettings }
        : {}),
    };

    await this.prisma.platformSetting.upsert({
      where: { key },
      create: {
        key,
        value: next as Prisma.InputJsonValue,
        description: `Building Materials buyer workspace for user ${userId}`,
      },
      update: {
        value: next as Prisma.InputJsonValue,
      },
    });

    return next;
  }

  async getNotificationPreferences(userId: string) {
    let prefs = await this.prisma.userNotificationPreference.findUnique({
      where: { userId },
    });

    if (!prefs) {
      prefs = await this.prisma.userNotificationPreference.create({
        data: { userId },
      });
    }

    return {
      ...prefs,
      securityAlerts: true, // Always enforced ON for critical security events
    };
  }

  async updateNotificationPreferences(
    userId: string,
    dto: UpdateUserNotificationPreferencesDto,
  ) {
    const data: Record<string, boolean> = {
      securityAlerts: true, // Security alerts cannot be disabled
    };

    for (const key of ALLOWED_NOTIFICATION_FIELDS) {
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
  // SECURE ACCOUNT DELETION & ELIGIBILITY CHECK
  // ---------------------------------------------------------------------------

  async getDeletionEligibility(userId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: {
        id: true,
        passwordHash: true,
        sellerStatus: true,
        ownedAccounts: {
          where: { deletedAt: null },
          select: { id: true },
        },
      },
    });

    if (!user) {
      throw new NotFoundException('User not found');
    }

    const accountIds = user.ownedAccounts.map((a) => a.id);

    const [
      activeListingsCount,
      activeConfirmedBookingsCount,
      pendingBookingsCount,
      openRfqsCount,
      pendingClosureRequest,
    ] = await Promise.all([
      accountIds.length > 0
        ? this.prisma.listing.count({
            where: {
              accountId: { in: accountIds },
              deletedAt: null,
              publicationStatus: 'published',
            },
          })
        : Promise.resolve(0),
      this.prisma.booking.count({
        where: {
          OR: [
            { userId },
            ...(accountIds.length > 0
              ? [{ providerAccountId: { in: accountIds } }]
              : []),
          ],
          status: 'CONFIRMED',
        },
      }),
      this.prisma.booking.count({
        where: {
          OR: [
            { userId },
            ...(accountIds.length > 0
              ? [{ providerAccountId: { in: accountIds } }]
              : []),
          ],
          status: 'PENDING',
        },
      }),
      this.prisma.rfqRequest.count({
        where: {
          userId,
          status: { in: ['DRAFT', 'SUBMITTED', 'QUOTED'] },
        },
      }),
      this.prisma.accountClosureRequest.findFirst({
        where: { userId, status: 'PENDING' },
        orderBy: { requestedAt: 'desc' },
      }),
    ]);

    return {
      canDeleteImmediately: activeConfirmedBookingsCount === 0,
      hasPassword: Boolean(user.passwordHash),
      requiresPasswordVerification: Boolean(user.passwordHash),
      requiresConfirmationPhrase: !user.passwordHash,
      activeListingsCount,
      activeConfirmedBookingsCount,
      pendingBookingsCount,
      openRfqsCount,
      hasPendingClosureRequest: Boolean(pendingClosureRequest),
      pendingClosureRequest,
      blockingReason:
        activeConfirmedBookingsCount > 0
          ? 'ACTIVE_CONFIRMED_BOOKINGS'
          : null,
      retentionNoticeAr:
        'سيتم إخفاء بياناتك الشخصية وإنهاء جميع الجلسات وأرشفة الإعلانات النشطة. يتم الاحتفاظ بسجلات المعاملات المالية والقانونية وسجلات التدقيق وفقاً للمتطلبات القانونية.',
      retentionNoticeEn:
        'Your personal data will be anonymized, all active sessions will be revoked, and active listings will be archived. Financial, legal, and audit records are retained as required by law.',
    };
  }

  async deleteAccountSecurely(userId: string, dto: DeleteAccountDto) {
    if (!dto.confirmUnderstood) {
      throw new BadRequestException(
        'You must confirm that you understand the consequences of account deletion.',
      );
    }

    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: {
        id: true,
        passwordHash: true,
        isActive: true,
        deletedAt: true,
        ownedAccounts: {
          where: { deletedAt: null },
          select: { id: true },
        },
      },
    });

    if (!user || user.deletedAt) {
      throw new NotFoundException('User account not found');
    }

    // Re-authentication / security verification
    if (user.passwordHash) {
      if (!dto.password || dto.password.trim().length === 0) {
        throw new UnauthorizedException(
          'Current password is required to delete this account.',
        );
      }
      const isValid = await argon2.verify(user.passwordHash, dto.password);
      if (!isValid) {
        throw new UnauthorizedException('Current password is incorrect.');
      }
    } else {
      const phrase = (dto.confirmationPhrase ?? '').trim().toUpperCase();
      if (phrase !== 'DELETE' && phrase !== 'حذف') {
        throw new BadRequestException(
          'Please type DELETE (or حذف) to confirm account deletion.',
        );
      }
    }

    const eligibility = await this.getDeletionEligibility(userId);
    if (eligibility.activeConfirmedBookingsCount > 0) {
      throw new ConflictException({
        code: 'ACTIVE_CONFIRMED_BOOKINGS',
        message:
          'Cannot delete account while confirmed inspection appointments or bookings are active. Please complete or cancel them first.',
        activeConfirmedBookingsCount: eligibility.activeConfirmedBookingsCount,
      });
    }

    if (eligibility.activeListingsCount > 0 && !dto.acknowledgeActiveListings) {
      throw new ConflictException({
        code: 'ACTIVE_LISTINGS_REQUIRE_ACKNOWLEDGEMENT',
        message:
          'You have active published listings that will be archived upon deletion. Please acknowledge to continue.',
        activeListingsCount: eligibility.activeListingsCount,
      });
    }

    const accountIds = user.ownedAccounts.map((a) => a.id);
    const now = new Date();

    return this.prisma.$transaction(async (tx) => {
      // 1. Archive active listings (retain marketplace records without hard-deleting)
      if (accountIds.length > 0) {
        await tx.listing.updateMany({
          where: {
            accountId: { in: accountIds },
            deletedAt: null,
            publicationStatus: 'published',
          },
          data: {
            publicationStatus: 'archived',
            availabilityStatus: 'unavailable',
          },
        });
      }

      // 2. Cancel pending bookings initiated by this user
      await tx.booking.updateMany({
        where: {
          userId,
          status: 'PENDING',
        },
        data: {
          status: 'CANCELLED',
          cancelledByUserId: userId,
          cancellationReason: 'Account deleted by user',
          cancelledAt: now,
        },
      });

      // 3. Revoke all active sessions
      await tx.userSession.updateMany({
        where: { userId, isRevoked: false },
        data: { isRevoked: true },
      });

      // 4. Mark any pending closure requests as completed
      await tx.accountClosureRequest.updateMany({
        where: { userId, status: 'PENDING' },
        data: { status: 'COMPLETED' },
      });

      // 5. Soft-delete and anonymize PII on User (retaining financial/legal/audit records)
      const deletedUser = await tx.user.update({
        where: { id: userId },
        data: {
          isActive: false,
          deletedAt: now,
          fullName: 'Deleted Account',
          avatarUrl: null,
          email: null,
          passwordHash: null,
        },
        select: {
          id: true,
          isActive: true,
          deletedAt: true,
        },
      });

      // 6. Audit log (retained for compliance)
      if ((tx as any).auditLog?.create) {
        await (tx as any).auditLog.create({
          data: {
            actorType: 'user',
            actorId: userId,
            action: 'USER_ACCOUNT_DELETED',
            targetEntity: 'user',
            targetId: userId,
            diffPayload: {
              reason: dto.reason?.trim() || null,
              archivedListingsCount: eligibility.activeListingsCount,
              sessionsRevoked: true,
              deletedAt: now.toISOString(),
            },
          },
        });
      }

      return {
        ...deletedUser,
        sessionsRevoked: true,
        archivedListingsCount: eligibility.activeListingsCount,
      };
    });
  }

  async softDeleteAccount(userId: string) {
    return this.prisma.$transaction(async (tx) => {
      await tx.userSession.updateMany({
        where: { userId, isRevoked: false },
        data: { isRevoked: true },
      });

      return tx.user.update({
        where: { id: userId },
        data: {
          isActive: false,
          deletedAt: new Date(),
          fullName: 'Deleted Account',
          avatarUrl: null,
        },
        select: {
          id: true,
          isActive: true,
          deletedAt: true,
        },
      });
    });
  }
}
