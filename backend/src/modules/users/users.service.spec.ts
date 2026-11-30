import {
  BadRequestException,
  ConflictException,
  UnauthorizedException,
} from '@nestjs/common';
import * as argon2 from 'argon2';
import { UsersService } from './users.service';

describe('UsersService (Settings & Secure Account Deletion)', () => {
  let service: UsersService;
  let prisma: any;

  beforeEach(() => {
    prisma = {
      user: {
        findUnique: jest.fn(),
        update: jest.fn(),
      },
      userNotificationPreference: {
        findUnique: jest.fn(),
        create: jest.fn(),
        upsert: jest.fn(),
      },
      listing: {
        count: jest.fn().mockResolvedValue(0),
        updateMany: jest.fn().mockResolvedValue({ count: 0 }),
      },
      booking: {
        count: jest.fn().mockResolvedValue(0),
        updateMany: jest.fn().mockResolvedValue({ count: 0 }),
      },
      rfqRequest: {
        count: jest.fn().mockResolvedValue(0),
      },
      accountClosureRequest: {
        findFirst: jest.fn().mockResolvedValue(null),
        updateMany: jest.fn().mockResolvedValue({ count: 0 }),
      },
      userSession: {
        updateMany: jest.fn().mockResolvedValue({ count: 2 }),
      },
      auditLog: {
        create: jest.fn().mockResolvedValue({ id: 'audit-1' }),
      },
      $transaction: jest.fn((fn: any) => fn(prisma)),
    };

    service = new UsersService(prisma);
  });

  describe('getUserSettings & updateUserSettings', () => {
    it('returns language, theme, and notification preferences with securityAlerts enforced ON', async () => {
      prisma.user.findUnique.mockResolvedValue({
        id: 'u-1',
        phone: '+201001234567',
        email: 'user@dealone.eg',
        passwordHash: 'hashed',
        isPhoneVerified: true,
        isEmailVerified: false,
        preferredLanguage: 'en',
        preferredTheme: 'dark',
        updatedAt: new Date(),
      });
      prisma.userNotificationPreference.findUnique.mockResolvedValue({
        userId: 'u-1',
        inAppEnabled: true,
        pushEnabled: true,
        emailEnabled: false,
        newMessage: true,
        adActivity: true,
        verificationUpdates: true,
        appointmentUpdates: true,
        promotionalNotifications: false,
        securityAlerts: false, // Even if DB says false, service enforces true
      });

      const result = await service.getUserSettings('u-1');
      expect(result.preferredLanguage).toBe('en');
      expect(result.preferredTheme).toBe('dark');
      expect(result.hasPassword).toBe(true);
      expect(result.notificationPreferences.securityAlerts).toBe(true);
    });

    it('updates language and theme preferences for the authenticated user', async () => {
      prisma.user.update.mockResolvedValue({ id: 'u-1' });
      prisma.user.findUnique.mockResolvedValue({
        id: 'u-1',
        phone: '+201001234567',
        email: null,
        passwordHash: null,
        isPhoneVerified: true,
        isEmailVerified: false,
        preferredLanguage: 'en',
        preferredTheme: 'light',
        updatedAt: new Date(),
      });
      prisma.userNotificationPreference.findUnique.mockResolvedValue({
        userId: 'u-1',
        securityAlerts: true,
      });

      const updated = await service.updateUserSettings('u-1', {
        preferredLanguage: 'en',
        preferredTheme: 'light',
      });

      expect(prisma.user.update).toHaveBeenCalledWith({
        where: { id: 'u-1' },
        data: { preferredLanguage: 'en', preferredTheme: 'light' },
      });
      expect(updated.preferredLanguage).toBe('en');
      expect(updated.preferredTheme).toBe('light');
    });
  });

  describe('updateNotificationPreferences', () => {
    it('always enforces securityAlerts = true while updating allowed categories', async () => {
      prisma.userNotificationPreference.upsert.mockResolvedValue({
        userId: 'u-1',
        appointmentUpdates: false,
        promotionalNotifications: false,
        securityAlerts: true,
      });

      const result = await service.updateNotificationPreferences('u-1', {
        appointmentUpdates: false,
        promotionalNotifications: false,
      });

      expect(prisma.userNotificationPreference.upsert).toHaveBeenCalledWith(
        expect.objectContaining({
          where: { userId: 'u-1' },
          update: expect.objectContaining({
            appointmentUpdates: false,
            promotionalNotifications: false,
            securityAlerts: true,
          }),
        }),
      );
      expect(result.securityAlerts).toBe(true);
    });
  });

  describe('deleteAccountSecurely', () => {
    it('rejects deletion without explicit confirmUnderstood', async () => {
      await expect(
        service.deleteAccountSecurely('u-1', { confirmUnderstood: false }),
      ).rejects.toThrow(BadRequestException);
    });

    it('requires valid current password when user has a passwordHash', async () => {
      const hash = await argon2.hash('CorrectPass123!');
      prisma.user.findUnique.mockResolvedValue({
        id: 'u-1',
        passwordHash: hash,
        isActive: true,
        deletedAt: null,
        ownedAccounts: [],
      });

      await expect(
        service.deleteAccountSecurely('u-1', {
          confirmUnderstood: true,
          password: 'WrongPassword!',
        }),
      ).rejects.toThrow(UnauthorizedException);
    });

    it('blocks deletion when active confirmed bookings exist', async () => {
      prisma.user.findUnique.mockResolvedValue({
        id: 'u-1',
        passwordHash: null,
        isActive: true,
        deletedAt: null,
        ownedAccounts: [{ id: 'acc-1' }],
      });
      prisma.booking.count
        .mockResolvedValueOnce(1) // CONFIRMED
        .mockResolvedValueOnce(0); // PENDING

      await expect(
        service.deleteAccountSecurely('u-1', {
          confirmUnderstood: true,
          confirmationPhrase: 'DELETE',
        }),
      ).rejects.toThrow(ConflictException);
    });

    it('archives active listings, revokes sessions, anonymizes PII, and logs audit on valid deletion', async () => {
      const hash = await argon2.hash('MySecretPass1!');
      prisma.user.findUnique.mockResolvedValue({
        id: 'u-1',
        passwordHash: hash,
        isActive: true,
        deletedAt: null,
        ownedAccounts: [{ id: 'acc-1' }],
      });
      prisma.listing.count.mockResolvedValue(2);
      prisma.booking.count.mockResolvedValue(0);
      prisma.user.update.mockResolvedValue({
        id: 'u-1',
        isActive: false,
        deletedAt: new Date(),
      });

      const res = await service.deleteAccountSecurely('u-1', {
        confirmUnderstood: true,
        password: 'MySecretPass1!',
        acknowledgeActiveListings: true,
        reason: 'Moving abroad',
      });

      expect(res.isActive).toBe(false);
      expect(res.sessionsRevoked).toBe(true);
      expect(res.archivedListingsCount).toBe(2);
      expect(prisma.listing.updateMany).toHaveBeenCalled();
      expect(prisma.userSession.updateMany).toHaveBeenCalledWith({
        where: { userId: 'u-1', isRevoked: false },
        data: { isRevoked: true },
      });
      expect(prisma.auditLog.create).toHaveBeenCalled();
    });
  });
});
