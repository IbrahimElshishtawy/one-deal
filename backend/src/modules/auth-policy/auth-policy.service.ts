import {
  Injectable,
  ForbiddenException,
  BadRequestException,
  ServiceUnavailableException,
  Optional,
  Logger,
} from '@nestjs/common';
import { AuthPolicyConfig, User } from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import { RedisService } from '../../core/redis/redis.service';
import { SecurityAuditService } from '../../core/security/security-audit.service';
import { UpdateAuthPolicyDto } from './dto/update-auth-policy.dto';

export const AUTH_POLICY_CACHE_KEY = 'auth:policy:active';
export const AUTH_POLICY_PUBLIC_CACHE_KEY = 'auth:policy:public';
const AUTH_POLICY_CACHE_TTL_SEC = 60;

export function isUserBanned(
  user: Pick<User, 'bannedAt' | 'moderationStatus'>,
): boolean {
  return (
    Boolean(user.bannedAt) ||
    (user.moderationStatus ?? '').toLowerCase() === 'banned'
  );
}

export function isUserSuspended(
  user: Pick<User, 'suspendedUntil' | 'moderationStatus'>,
  now: Date = new Date(),
): boolean {
  return (
    Boolean(user.suspendedUntil && user.suspendedUntil > now) ||
    (user.moderationStatus ?? '').toLowerCase() === 'suspended'
  );
}

export interface PublicAuthPolicy {
  registrationEnabled: boolean;
  phoneOtpLoginEnabled: boolean;
  passwordLoginEnabled: boolean;
  emailVerificationRequired: boolean;
  phoneVerificationRequired: boolean;
  socialLoginGoogleEnabled: boolean;
  socialLoginAppleEnabled: boolean;
  passwordPolicy: {
    minLength: number;
    requireUppercase: boolean;
    requireLowercase: boolean;
    requireNumber: boolean;
    requireSymbol: boolean;
  };
  authMaintenanceMode: boolean;
  authMaintenanceMessageAr: string;
  authMaintenanceMessageEn: string;
  supportContact: {
    email: string;
    phone: string;
    url: string;
  };
  updatedAt: string;
}

@Injectable()
export class AuthPolicyService {
  private readonly logger = new Logger(AuthPolicyService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly securityAudit: SecurityAuditService,
    @Optional() private readonly redis?: RedisService,
  ) {}

  async getPolicy(): Promise<AuthPolicyConfig> {
    if (this.redis) {
      const cached = await this.redis.get(AUTH_POLICY_CACHE_KEY);
      if (cached) {
        try {
          return JSON.parse(cached) as AuthPolicyConfig;
        } catch {
          // fall through to DB
        }
      }
    }

    let policy = await this.prisma.authPolicyConfig.findUnique({
      where: { id: 'default' },
    });

    if (!policy) {
      policy = await this.prisma.authPolicyConfig.upsert({
        where: { id: 'default' },
        update: {},
        create: { id: 'default' },
      });
    }

    if (this.redis) {
      await this.redis.set(
        AUTH_POLICY_CACHE_KEY,
        JSON.stringify(policy),
        AUTH_POLICY_CACHE_TTL_SEC,
      );
    }

    return policy;
  }

  async getPublicPolicy(): Promise<PublicAuthPolicy> {
    if (this.redis) {
      const cached = await this.redis.get(AUTH_POLICY_PUBLIC_CACHE_KEY);
      if (cached) {
        try {
          return JSON.parse(cached) as PublicAuthPolicy;
        } catch {
          // fall through
        }
      }
    }

    const policy = await this.getPolicy();
    const publicPolicy: PublicAuthPolicy = {
      registrationEnabled: policy.registrationEnabled,
      phoneOtpLoginEnabled: policy.phoneOtpLoginEnabled,
      passwordLoginEnabled: policy.passwordLoginEnabled,
      emailVerificationRequired: policy.emailVerificationRequired,
      phoneVerificationRequired: policy.phoneVerificationRequired,
      socialLoginGoogleEnabled: policy.socialLoginGoogleEnabled,
      socialLoginAppleEnabled: policy.socialLoginAppleEnabled,
      passwordPolicy: {
        minLength: policy.passwordMinLength,
        requireUppercase: policy.passwordRequireUppercase,
        requireLowercase: policy.passwordRequireLowercase,
        requireNumber: policy.passwordRequireNumber,
        requireSymbol: policy.passwordRequireSymbol,
      },
      authMaintenanceMode: policy.authMaintenanceMode,
      authMaintenanceMessageAr: policy.authMaintenanceMessageAr,
      authMaintenanceMessageEn: policy.authMaintenanceMessageEn,
      supportContact: {
        email: policy.supportContactEmail,
        phone: policy.supportContactPhone,
        url: policy.supportContactUrl,
      },
      updatedAt:
        policy.updatedAt instanceof Date
          ? policy.updatedAt.toISOString()
          : String(policy.updatedAt),
    };

    if (this.redis) {
      await this.redis.set(
        AUTH_POLICY_PUBLIC_CACHE_KEY,
        JSON.stringify(publicPolicy),
        AUTH_POLICY_CACHE_TTL_SEC,
      );
    }

    return publicPolicy;
  }

  async updatePolicy(
    dto: UpdateAuthPolicyDto,
    staffId: string,
    ipAddress?: string,
    userAgent?: string,
  ): Promise<AuthPolicyConfig> {
    const before = await this.getPolicy();

    const updated = await this.prisma.authPolicyConfig.upsert({
      where: { id: 'default' },
      update: {
        ...dto,
        updatedByStaffId: staffId,
      },
      create: {
        id: 'default',
        ...dto,
        updatedByStaffId: staffId,
      },
    });

    await this.invalidateCache();

    await this.securityAudit.logEvent({
      action: 'AUTH_POLICY_UPDATED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'AuthPolicyConfig',
      targetId: 'default',
      ipAddress,
      userAgent,
      metadata: {
        before,
        after: updated,
      },
    });

    this.logger.log(`Auth policy updated by staff ${staffId}`);
    return updated;
  }

  async invalidateCache(): Promise<void> {
    if (!this.redis) return;
    await Promise.all([
      this.redis.del(AUTH_POLICY_CACHE_KEY),
      this.redis.del(AUTH_POLICY_PUBLIC_CACHE_KEY),
    ]);
  }

  /**
   * Throws 503 AUTH_MAINTENANCE if authentication maintenance mode is active.
   */
  assertNotInMaintenance(policy: AuthPolicyConfig): void {
    if (policy.authMaintenanceMode) {
      throw new ServiceUnavailableException({
        error: 'AUTH_MAINTENANCE',
        message: policy.authMaintenanceMessageEn,
        details: {
          messageAr: policy.authMaintenanceMessageAr,
          messageEn: policy.authMaintenanceMessageEn,
          supportContact: {
            email: policy.supportContactEmail,
            phone: policy.supportContactPhone,
            url: policy.supportContactUrl,
          },
        },
      });
    }
  }

  /**
   * Validates password strength against dynamic Admin-configured password policy.
   */
  assertPasswordPolicy(password: string, policy: AuthPolicyConfig): void {
    const violations: string[] = [];
    if (password.length < policy.passwordMinLength) {
      violations.push(
        `Password must be at least ${policy.passwordMinLength} characters long.`,
      );
    }
    if (policy.passwordRequireUppercase && !/[A-Z]/.test(password)) {
      violations.push('Password must contain at least one uppercase letter.');
    }
    if (policy.passwordRequireLowercase && !/[a-z]/.test(password)) {
      violations.push('Password must contain at least one lowercase letter.');
    }
    if (policy.passwordRequireNumber && !/\d/.test(password)) {
      violations.push('Password must contain at least one number.');
    }
    if (
      policy.passwordRequireSymbol &&
      !/[!@#$%^&*()_+\-=[\]{};':"\\|,.<>/?`~]/.test(password)
    ) {
      violations.push('Password must contain at least one special symbol.');
    }

    if (violations.length > 0) {
      throw new BadRequestException({
        error: 'PASSWORD_POLICY_VIOLATION',
        message: violations[0],
        details: {
          violations,
          policy: {
            minLength: policy.passwordMinLength,
            requireUppercase: policy.passwordRequireUppercase,
            requireLowercase: policy.passwordRequireLowercase,
            requireNumber: policy.passwordRequireNumber,
            requireSymbol: policy.passwordRequireSymbol,
          },
        },
      });
    }
  }

  /**
   * Authoritative account status check. Distinguishes permanently banned,
   * temporarily suspended, and pending verification accounts cleanly.
   */
  assertAccountCanAuthenticate(
    user: Pick<
      User,
      | 'isActive'
      | 'deletedAt'
      | 'moderationStatus'
      | 'suspendedUntil'
      | 'suspensionReason'
      | 'bannedAt'
      | 'banReason'
      | 'isEmailVerified'
      | 'email'
    >,
    policy: AuthPolicyConfig,
  ): void {
    const supportContact = {
      email: policy.supportContactEmail,
      phone: policy.supportContactPhone,
      url: policy.supportContactUrl,
    };

    const now = new Date();

    if (isUserBanned(user)) {
      throw new ForbiddenException({
        error: 'ACCOUNT_BANNED',
        message: 'This account has been permanently banned.',
        details: {
          accountStatus: 'BANNED',
          reason: policy.discloseBlockReasonToUser
            ? user.banReason || policy.defaultSuspensionReasonEn
            : null,
          reasonAr: policy.discloseBlockReasonToUser
            ? user.banReason || policy.defaultSuspensionReasonAr
            : null,
          bannedAt: user.bannedAt ? user.bannedAt.toISOString() : null,
          supportContact,
        },
      });
    }

    const isSuspended =
      isUserSuspended(user, now) || !user.isActive || Boolean(user.deletedAt);

    if (isSuspended) {
      throw new ForbiddenException({
        error: 'ACCOUNT_SUSPENDED',
        message: 'This account is currently suspended.',
        details: {
          accountStatus: 'SUSPENDED',
          reason: policy.discloseBlockReasonToUser
            ? user.suspensionReason || policy.defaultSuspensionReasonEn
            : null,
          reasonAr: policy.discloseBlockReasonToUser
            ? user.suspensionReason || policy.defaultSuspensionReasonAr
            : null,
          suspendedUntil: user.suspendedUntil
            ? user.suspendedUntil.toISOString()
            : null,
          supportContact,
        },
      });
    }

    if (
      policy.emailVerificationRequired &&
      user.email &&
      !user.isEmailVerified
    ) {
      throw new ForbiddenException({
        error: 'ACCOUNT_PENDING_VERIFICATION',
        message: 'Email verification is required before signing in.',
        details: {
          accountStatus: 'PENDING_VERIFICATION',
          verificationType: 'email',
          supportContact,
        },
      });
    }
  }
}
