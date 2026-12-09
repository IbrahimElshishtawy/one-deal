import {
  BadRequestException,
  ForbiddenException,
  ServiceUnavailableException,
} from '@nestjs/common';
import { AuthPolicyService } from './auth-policy.service';

describe('AuthPolicyService', () => {
  const defaultPolicy: any = {
    id: 'default',
    registrationEnabled: true,
    phoneOtpLoginEnabled: true,
    passwordLoginEnabled: true,
    emailVerificationRequired: false,
    phoneVerificationRequired: true,
    socialLoginGoogleEnabled: false,
    socialLoginAppleEnabled: false,
    passwordMinLength: 8,
    passwordRequireUppercase: true,
    passwordRequireLowercase: true,
    passwordRequireNumber: true,
    passwordRequireSymbol: false,
    accessTokenTtlMinutes: 15,
    refreshTokenTtlDays: 30,
    maxActiveSessionsPerUser: 5,
    maxFailedLoginAttempts: 5,
    lockoutDurationMinutes: 15,
    authMaintenanceMode: false,
    authMaintenanceMessageAr: 'صيانة',
    authMaintenanceMessageEn: 'Maintenance active',
    securityNotificationsEnabled: true,
    discloseBlockReasonToUser: true,
    defaultSuspensionReasonAr: 'تم التعليق',
    defaultSuspensionReasonEn: 'Suspended for policy review',
    supportContactEmail: 'support@dealone.eg',
    supportContactPhone: '+201000000000',
    supportContactUrl: 'https://dealone.eg/support',
    updatedAt: new Date(),
  };

  const makeService = () => {
    const prisma: any = {
      authPolicyConfig: {
        findUnique: jest.fn().mockResolvedValue(defaultPolicy),
        upsert: jest.fn().mockImplementation(async ({ update }) => ({
          ...defaultPolicy,
          ...update,
        })),
      },
    };
    const redis: any = {
      get: jest.fn().mockResolvedValue(null),
      set: jest.fn().mockResolvedValue('OK'),
      del: jest.fn().mockResolvedValue(1),
    };
    const audit: any = {
      logEvent: jest.fn().mockResolvedValue(undefined),
    };
    return {
      service: new AuthPolicyService(prisma, audit, redis),
      prisma,
      redis,
      audit,
    };
  };

  it('enforces auth maintenance mode with 503 AUTH_MAINTENANCE', () => {
    const { service } = makeService();
    expect(() =>
      service.assertNotInMaintenance({
        ...defaultPolicy,
        authMaintenanceMode: true,
      }),
    ).toThrow(ServiceUnavailableException);
  });

  it('validates dynamic password policy rules', () => {
    const { service } = makeService();
    expect(() =>
      service.assertPasswordPolicy('StrongPass1', defaultPolicy),
    ).not.toThrow();
    expect(() => service.assertPasswordPolicy('weak', defaultPolicy)).toThrow(
      BadRequestException,
    );
    expect(() =>
      service.assertPasswordPolicy('StrongPass1', {
        ...defaultPolicy,
        passwordRequireSymbol: true,
      }),
    ).toThrow(BadRequestException);
  });

  it('distinguishes permanently BANNED vs SUSPENDED vs PENDING_VERIFICATION', () => {
    const { service } = makeService();

    try {
      service.assertAccountCanAuthenticate(
        {
          isActive: false,
          deletedAt: null,
          moderationStatus: 'banned',
          suspendedUntil: null,
          suspensionReason: null,
          bannedAt: new Date(),
          banReason: 'Fraudulent listings',
          isEmailVerified: true,
          email: 'a@b.com',
        },
        defaultPolicy,
      );
      fail('Expected ForbiddenException');
    } catch (e: any) {
      expect(e).toBeInstanceOf(ForbiddenException);
      const res = e.getResponse();
      expect(res.error).toBe('ACCOUNT_BANNED');
      expect(res.details.accountStatus).toBe('BANNED');
      expect(res.details.reason).toBe('Fraudulent listings');
      expect(res.details.supportContact.email).toBe('support@dealone.eg');
    }

    try {
      service.assertAccountCanAuthenticate(
        {
          isActive: false,
          deletedAt: null,
          moderationStatus: 'suspended',
          suspendedUntil: new Date(Date.now() + 86400000),
          suspensionReason: 'Pending KYC check',
          bannedAt: null,
          banReason: null,
          isEmailVerified: true,
          email: 'a@b.com',
        },
        defaultPolicy,
      );
      fail('Expected ForbiddenException');
    } catch (e: any) {
      expect(e).toBeInstanceOf(ForbiddenException);
      const res = e.getResponse();
      expect(res.error).toBe('ACCOUNT_SUSPENDED');
      expect(res.details.accountStatus).toBe('SUSPENDED');
      expect(res.details.reason).toBe('Pending KYC check');
    }

    try {
      service.assertAccountCanAuthenticate(
        {
          isActive: true,
          deletedAt: null,
          moderationStatus: 'active',
          suspendedUntil: null,
          suspensionReason: null,
          bannedAt: null,
          banReason: null,
          isEmailVerified: false,
          email: 'a@b.com',
        },
        { ...defaultPolicy, emailVerificationRequired: true },
      );
      fail('Expected ForbiddenException');
    } catch (e: any) {
      expect(e).toBeInstanceOf(ForbiddenException);
      expect(e.getResponse().error).toBe('ACCOUNT_PENDING_VERIFICATION');
    }
  });

  it('redacts block reason when discloseBlockReasonToUser is false', () => {
    const { service } = makeService();
    try {
      service.assertAccountCanAuthenticate(
        {
          isActive: false,
          deletedAt: null,
          moderationStatus: 'banned',
          suspendedUntil: null,
          suspensionReason: null,
          bannedAt: new Date(),
          banReason: 'Internal fraud signal #42',
          isEmailVerified: true,
          email: null,
        },
        { ...defaultPolicy, discloseBlockReasonToUser: false },
      );
      fail('Expected ForbiddenException');
    } catch (e: any) {
      expect(e.getResponse().details.reason).toBeNull();
    }
  });

  it('invalidates Redis cache and logs audit event on updatePolicy', async () => {
    const { service, redis, audit } = makeService();
    const updated = await service.updatePolicy(
      { registrationEnabled: false, maxFailedLoginAttempts: 3 },
      'staff-1',
    );
    expect(updated.registrationEnabled).toBe(false);
    expect(redis.del).toHaveBeenCalledTimes(2);
    expect(audit.logEvent).toHaveBeenCalledWith(
      expect.objectContaining({ action: 'AUTH_POLICY_UPDATED' }),
    );
  });
});
