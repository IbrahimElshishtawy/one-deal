import {
  BadRequestException,
  ForbiddenException,
  HttpException,
  ServiceUnavailableException,
  UnauthorizedException,
} from '@nestjs/common';
import * as argon2 from 'argon2';
import { AuthPasswordService } from './auth-password.service';

describe('AuthPasswordService', () => {
  const mockPrisma = {
    user: {
      findUnique: jest.fn(),
      update: jest.fn(),
    },
    accountMember: {
      findFirst: jest.fn(),
    },
  };

  const mockPhoneNormalization = {
    normalize: jest.fn((phone: string) =>
      phone.startsWith('010') ? `+2${phone}` : phone,
    ),
  };

  const mockOtpService = {
    requestOtp: jest.fn(),
    verifyOtp: jest.fn(),
  };

  const mockSessionService = {
    createSession: jest.fn(),
    revokeOtherUserSessions: jest.fn(),
    revokeAllUserSessions: jest.fn(),
  };

  const mockSecurityAudit = {
    logEvent: jest.fn().mockResolvedValue(undefined),
  };

  const mockRedis = {
    checkRateLimit: jest.fn(),
    del: jest.fn().mockResolvedValue(undefined),
  };

  const mockConfig = {
    get: jest.fn((_key: string, defaultValue?: unknown) => defaultValue),
  };

  const mockEmailService = {
    sendSecurityNotificationEmail: jest.fn().mockResolvedValue(undefined),
  };

  const createService = (authPolicy?: unknown) =>
    new AuthPasswordService(
      mockPrisma as any,
      mockPhoneNormalization as any,
      mockOtpService as any,
      mockSessionService as any,
      mockSecurityAudit as any,
      mockRedis as any,
      mockConfig as any,
      mockEmailService as any,
      authPolicy as any,
    );

  const buildAuthPolicyMock = (overrides: Record<string, unknown> = {}) => {
    const policy = {
      authMaintenanceMode: false,
      passwordLoginEnabled: true,
      maxFailedLoginAttempts: 5,
      lockoutDurationMinutes: 15,
      passwordMinLength: 8,
      passwordRequireUppercase: true,
      passwordRequireLowercase: true,
      passwordRequireNumber: true,
      passwordRequireSymbol: false,
      ...overrides,
    };
    return {
      policy,
      getPolicy: jest.fn().mockResolvedValue(policy),
      assertNotInMaintenance: jest.fn((p: any) => {
        if (p.authMaintenanceMode) {
          throw new ServiceUnavailableException({
            error: 'AUTH_MAINTENANCE',
            message: 'Maintenance active',
          });
        }
      }),
      assertPasswordPolicy: jest.fn(),
      assertAccountCanAuthenticate: jest.fn(),
    };
  };

  beforeEach(() => {
    jest.clearAllMocks();
    mockRedis.checkRateLimit.mockResolvedValue({ allowed: true, remaining: 4 });
    mockSessionService.createSession.mockResolvedValue({
      accessToken: 'access.jwt.token',
      refreshToken: 'raw.refresh.token',
      expiresIn: 900,
      tokenType: 'Bearer',
      sessionId: 'session-1',
    });
  });

  describe('loginWithPassword', () => {
    it('should return activeAccount=null and skip accountMember query for a BUYER', async () => {
      const service = createService();
      const passwordHash = await argon2.hash('ValidPass123!');
      mockPrisma.user.findUnique.mockResolvedValue({
        id: 'buyer-1',
        phone: '+201012345678',
        fullName: 'Buyer User',
        passwordHash,
        isActive: true,
        deletedAt: null,
        sellerStatus: 'NOT_REQUESTED',
        avatarUrl: null,
        isPhoneVerified: true,
      });

      const result = await service.loginWithPassword({
        phone: '01012345678',
        password: 'ValidPass123!',
      });

      expect(result.user.roles).toEqual(['BUYER']);
      expect(result.user.canSell).toBe(false);
      expect(result.activeAccount).toBeNull();
      expect(mockPrisma.accountMember.findFirst).not.toHaveBeenCalled();
      expect(mockRedis.del).toHaveBeenCalledWith(
        'auth:ratelimit:login:account:+201012345678',
      );
    });

    it('should query active/approved owned account and return activeAccount for an APPROVED seller', async () => {
      const service = createService();
      const passwordHash = await argon2.hash('ValidPass123!');
      mockPrisma.user.findUnique.mockResolvedValue({
        id: 'seller-1',
        phone: '+201012345678',
        fullName: 'Seller User',
        passwordHash,
        isActive: true,
        deletedAt: null,
        sellerStatus: 'APPROVED',
        avatarUrl: null,
        isPhoneVerified: true,
      });
      mockPrisma.accountMember.findFirst.mockResolvedValue({
        accountId: 'acc-1',
        role: 'owner',
        account: {
          id: 'acc-1',
          accountType: 'company',
          displayName: 'Deal One Agency',
          verificationStatus: 'approved',
          isActive: true,
          deletedAt: null,
        },
      });

      const result = await service.loginWithPassword({
        phone: '01012345678',
        password: 'ValidPass123!',
      });

      expect(mockPrisma.accountMember.findFirst).toHaveBeenCalledWith({
        where: {
          userId: 'seller-1',
          role: 'owner',
          account: {
            isActive: true,
            deletedAt: null,
            verificationStatus: 'approved',
          },
        },
        include: { account: true },
      });
      expect(result.user.roles).toEqual(['BUYER', 'SELLER']);
      expect(result.user.canSell).toBe(true);
      expect(result.activeAccount).toEqual({
        id: 'acc-1',
        accountType: 'company',
        displayName: 'Deal One Agency',
        verificationStatus: 'approved',
        role: 'owner',
      });
    });

    it('should return activeAccount=null when APPROVED seller has no active approved account', async () => {
      const service = createService();
      const passwordHash = await argon2.hash('ValidPass123!');
      mockPrisma.user.findUnique.mockResolvedValue({
        id: 'seller-2',
        phone: '+201012345678',
        fullName: 'Seller No Active Account',
        passwordHash,
        isActive: true,
        deletedAt: null,
        sellerStatus: 'APPROVED',
        avatarUrl: null,
        isPhoneVerified: true,
      });
      mockPrisma.accountMember.findFirst.mockResolvedValue(null);

      const result = await service.loginWithPassword({
        phone: '01012345678',
        password: 'ValidPass123!',
      });

      expect(result.activeAccount).toBeNull();
    });

    it('should reject unknown user or user without passwordHash with INVALID_CREDENTIALS', async () => {
      const service = createService();
      mockPrisma.user.findUnique.mockResolvedValue(null);

      await expect(
        service.loginWithPassword({
          phone: '01012345678',
          password: 'AnyPassword123!',
        }),
      ).rejects.toThrow(UnauthorizedException);
    });

    it('should return INVALID_CREDENTIALS when password is wrong even if account is banned', async () => {
      const policyMock = buildAuthPolicyMock();
      policyMock.assertAccountCanAuthenticate.mockImplementation(() => {
        throw new ForbiddenException({ error: 'ACCOUNT_BANNED' });
      });
      const service = createService(policyMock);
      const passwordHash = await argon2.hash('CorrectPass123!');
      mockPrisma.user.findUnique.mockResolvedValue({
        id: 'banned-user',
        phone: '+201012345678',
        passwordHash,
        isActive: false,
        moderationStatus: 'banned',
      });

      await expect(
        service.loginWithPassword({
          phone: '01012345678',
          password: 'WrongPassword123!',
        }),
      ).rejects.toThrow(UnauthorizedException);
      expect(policyMock.assertAccountCanAuthenticate).not.toHaveBeenCalled();
    });

    it('should reject banned account with ForbiddenException after valid password verification', async () => {
      const policyMock = buildAuthPolicyMock();
      policyMock.assertAccountCanAuthenticate.mockImplementation(() => {
        throw new ForbiddenException({
          error: 'ACCOUNT_BANNED',
          message: 'This account has been permanently banned.',
        });
      });
      const service = createService(policyMock);
      const passwordHash = await argon2.hash('CorrectPass123!');
      mockPrisma.user.findUnique.mockResolvedValue({
        id: 'banned-user',
        phone: '+201012345678',
        passwordHash,
        isActive: false,
        moderationStatus: 'banned',
      });

      await expect(
        service.loginWithPassword({
          phone: '01012345678',
          password: 'CorrectPass123!',
        }),
      ).rejects.toThrow(ForbiddenException);
      expect(mockSessionService.createSession).not.toHaveBeenCalled();
    });

    it('should reject suspended account with ForbiddenException after valid password verification', async () => {
      const policyMock = buildAuthPolicyMock();
      policyMock.assertAccountCanAuthenticate.mockImplementation(() => {
        throw new ForbiddenException({
          error: 'ACCOUNT_SUSPENDED',
          message: 'This account is currently suspended.',
        });
      });
      const service = createService(policyMock);
      const passwordHash = await argon2.hash('CorrectPass123!');
      mockPrisma.user.findUnique.mockResolvedValue({
        id: 'suspended-user',
        phone: '+201012345678',
        passwordHash,
        isActive: true,
        moderationStatus: 'suspended',
      });

      await expect(
        service.loginWithPassword({
          phone: '01012345678',
          password: 'CorrectPass123!',
        }),
      ).rejects.toThrow(ForbiddenException);
    });

    it('should reject inactive account with UnauthorizedException when AuthPolicyService is absent', async () => {
      const service = createService();
      const passwordHash = await argon2.hash('CorrectPass123!');
      mockPrisma.user.findUnique.mockResolvedValue({
        id: 'inactive-user',
        phone: '+201012345678',
        passwordHash,
        isActive: false,
        deletedAt: null,
      });

      await expect(
        service.loginWithPassword({
          phone: '01012345678',
          password: 'CorrectPass123!',
        }),
      ).rejects.toThrow(UnauthorizedException);
    });

    it('should enforce per-account rate limiting and throw 429 ACCOUNT_LOCKED', async () => {
      const service = createService();
      mockRedis.checkRateLimit.mockResolvedValue({
        allowed: false,
        remaining: 0,
        resetSeconds: 300,
      });

      await expect(
        service.loginWithPassword({
          phone: '01012345678',
          password: 'AnyPassword123!',
        }),
      ).rejects.toThrow(HttpException);
      expect(mockPrisma.user.findUnique).not.toHaveBeenCalled();
    });

    it('should reject login when authMaintenanceMode is enabled or passwordLoginEnabled is false', async () => {
      const maintenancePolicy = buildAuthPolicyMock({
        authMaintenanceMode: true,
      });
      const maintenanceService = createService(maintenancePolicy);
      await expect(
        maintenanceService.loginWithPassword({
          phone: '01012345678',
          password: 'ValidPass123!',
        }),
      ).rejects.toThrow(ServiceUnavailableException);

      const disabledPolicy = buildAuthPolicyMock({
        passwordLoginEnabled: false,
      });
      const disabledService = createService(disabledPolicy);
      await expect(
        disabledService.loginWithPassword({
          phone: '01012345678',
          password: 'ValidPass123!',
        }),
      ).rejects.toThrow(ForbiddenException);
    });
  });

  describe('setPassword', () => {
    it('should hash and store initial password for OTP-registered user', async () => {
      const policyMock = buildAuthPolicyMock();
      const service = createService(policyMock);
      mockPrisma.user.findUnique.mockResolvedValue({
        id: 'user-1',
        passwordHash: null,
        isActive: true,
        deletedAt: null,
      });
      mockPrisma.user.update.mockResolvedValue({ id: 'user-1' });

      const result = await service.setPassword('user-1', {
        password: 'NewStrongPass1!',
      });

      expect(result.success).toBe(true);
      expect(policyMock.assertPasswordPolicy).toHaveBeenCalledWith(
        'NewStrongPass1!',
        policyMock.policy,
      );
      expect(mockPrisma.user.update).toHaveBeenCalledWith({
        where: { id: 'user-1' },
        data: { passwordHash: expect.stringMatching(/^\$argon2/) },
      });
    });

    it('should throw BadRequestException if password is already set', async () => {
      const service = createService();
      mockPrisma.user.findUnique.mockResolvedValue({
        id: 'user-1',
        passwordHash: 'existing-hash',
        isActive: true,
        deletedAt: null,
      });

      await expect(
        service.setPassword('user-1', { password: 'NewStrongPass1!' }),
      ).rejects.toThrow(BadRequestException);
    });

    it('should throw UnauthorizedException for missing or inactive user', async () => {
      const service = createService();
      mockPrisma.user.findUnique.mockResolvedValue(null);

      await expect(
        service.setPassword('missing-user', { password: 'NewStrongPass1!' }),
      ).rejects.toThrow(UnauthorizedException);
    });

    it('should propagate password policy violations', async () => {
      const policyMock = buildAuthPolicyMock();
      policyMock.assertPasswordPolicy.mockImplementation(() => {
        throw new BadRequestException({ error: 'PASSWORD_POLICY_VIOLATION' });
      });
      const service = createService(policyMock);
      mockPrisma.user.findUnique.mockResolvedValue({
        id: 'user-1',
        passwordHash: null,
        isActive: true,
        deletedAt: null,
      });

      await expect(
        service.setPassword('user-1', { password: 'weak' }),
      ).rejects.toThrow(BadRequestException);
    });
  });

  describe('changePassword', () => {
    it('should verify current password, update hash, revoke other sessions, and dispatch security email', async () => {
      const service = createService();
      const currentHash = await argon2.hash('OldPass123!');
      mockPrisma.user.findUnique
        .mockResolvedValueOnce({
          id: 'user-1',
          passwordHash: currentHash,
          isActive: true,
          deletedAt: null,
        })
        .mockResolvedValueOnce({
          email: 'user@example.com',
          fullName: 'Test User',
          preferredLanguage: 'en',
        });
      mockPrisma.user.update.mockResolvedValue({ id: 'user-1' });
      mockSessionService.revokeOtherUserSessions.mockResolvedValue({
        success: true,
        revokedCount: 2,
      });

      const result = await service.changePassword(
        'user-1',
        { currentPassword: 'OldPass123!', newPassword: 'NewPass456!' },
        'current-sid',
      );

      expect(result.success).toBe(true);
      expect(result.revokedSessionsCount).toBe(2);
      expect(mockSessionService.revokeOtherUserSessions).toHaveBeenCalledWith(
        'user-1',
        'current-sid',
        undefined,
      );
    });

    it('should reject wrong current password with UnauthorizedException', async () => {
      const service = createService();
      const currentHash = await argon2.hash('OldPass123!');
      mockPrisma.user.findUnique.mockResolvedValue({
        id: 'user-1',
        passwordHash: currentHash,
        isActive: true,
        deletedAt: null,
      });

      await expect(
        service.changePassword('user-1', {
          currentPassword: 'WrongPass999!',
          newPassword: 'NewPass456!',
        }),
      ).rejects.toThrow(UnauthorizedException);
    });

    it('should reject when newPassword equals currentPassword or no password is set', async () => {
      const service = createService();
      const currentHash = await argon2.hash('OldPass123!');
      mockPrisma.user.findUnique.mockResolvedValueOnce({
        id: 'user-1',
        passwordHash: currentHash,
        isActive: true,
        deletedAt: null,
      });

      await expect(
        service.changePassword('user-1', {
          currentPassword: 'OldPass123!',
          newPassword: 'OldPass123!',
        }),
      ).rejects.toThrow(BadRequestException);

      mockPrisma.user.findUnique.mockResolvedValueOnce({
        id: 'user-1',
        passwordHash: null,
        isActive: true,
        deletedAt: null,
      });

      await expect(
        service.changePassword('user-1', {
          currentPassword: 'OldPass123!',
          newPassword: 'NewPass456!',
        }),
      ).rejects.toThrow(BadRequestException);
    });
  });

  describe('forgotPassword & resetPassword', () => {
    it('should dispatch PASSWORD_RESET OTP for active user and return generic 200 response', async () => {
      const service = createService();
      mockPrisma.user.findUnique.mockResolvedValue({
        id: 'user-1',
        isActive: true,
        deletedAt: null,
      });
      mockOtpService.requestOtp.mockResolvedValue({ success: true });

      const result = await service.forgotPassword({ phone: '01012345678' });

      expect(result.success).toBe(true);
      expect(mockOtpService.requestOtp).toHaveBeenCalledWith(
        '+201012345678',
        'PASSWORD_RESET',
        undefined,
        undefined,
        undefined,
      );
    });

    it('should return identical generic 200 response without dispatching OTP for unknown/inactive user', async () => {
      const service = createService();
      mockPrisma.user.findUnique.mockResolvedValue(null);

      const result = await service.forgotPassword({ phone: '01012345678' });

      expect(result.success).toBe(true);
      expect(mockOtpService.requestOtp).not.toHaveBeenCalled();
    });

    it('should suppress OTP errors during forgotPassword to prevent phone enumeration', async () => {
      const service = createService();
      mockPrisma.user.findUnique.mockResolvedValue({
        id: 'user-1',
        isActive: true,
        deletedAt: null,
      });
      mockOtpService.requestOtp.mockRejectedValue(new Error('Cooldown active'));

      const result = await service.forgotPassword({ phone: '01012345678' });
      expect(result.success).toBe(true);
    });

    it('should verify PASSWORD_RESET OTP, update password hash, and revoke all sessions', async () => {
      const policyMock = buildAuthPolicyMock();
      const service = createService(policyMock);
      mockOtpService.verifyOtp.mockResolvedValue({
        normalizedPhone: '+201012345678',
      });
      mockPrisma.user.findUnique
        .mockResolvedValueOnce({
          id: 'user-1',
          isActive: true,
          deletedAt: null,
        })
        .mockResolvedValueOnce({
          email: 'user@example.com',
          fullName: 'Test User',
          preferredLanguage: 'en',
        });
      mockPrisma.user.update.mockResolvedValue({ id: 'user-1' });
      mockSessionService.revokeAllUserSessions.mockResolvedValue({
        success: true,
        revokedCount: 3,
      });

      const result = await service.resetPassword({
        phone: '01012345678',
        code: '123456',
        newPassword: 'ResetStrongPass1!',
      });

      expect(result.success).toBe(true);
      expect(mockOtpService.verifyOtp).toHaveBeenCalledWith(
        '01012345678',
        '123456',
        'PASSWORD_RESET',
        undefined,
        undefined,
        undefined,
      );
      expect(mockSessionService.revokeAllUserSessions).toHaveBeenCalledWith(
        'user-1',
        undefined,
      );
    });

    it('should reject resetPassword with UnauthorizedException if user is inactive or missing', async () => {
      const service = createService();
      mockOtpService.verifyOtp.mockResolvedValue({
        normalizedPhone: '+201012345678',
      });
      mockPrisma.user.findUnique.mockResolvedValue({
        id: 'user-1',
        isActive: false,
        deletedAt: null,
      });

      await expect(
        service.resetPassword({
          phone: '01012345678',
          code: '123456',
          newPassword: 'ResetStrongPass1!',
        }),
      ).rejects.toThrow(UnauthorizedException);
    });
  });
});
