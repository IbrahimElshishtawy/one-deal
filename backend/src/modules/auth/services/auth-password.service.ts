import {
  Injectable,
  UnauthorizedException,
  ForbiddenException,
  BadRequestException,
  HttpException,
  HttpStatus,
  Logger,
  Optional,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import * as argon2 from 'argon2';
import { PrismaService } from '../../../core/database/prisma.service';
import { RedisService } from '../../../core/redis/redis.service';
import { PhoneNormalizationService } from '../../../core/identity/phone-normalization.service';
import { SecurityAuditService } from '../../../core/security/security-audit.service';
import { OtpService } from './otp.service';
import { SessionService } from './session.service';
import { LoginPasswordDto } from '../dto/login-password.dto';
import { SetPasswordDto } from '../dto/set-password.dto';
import { ChangePasswordDto } from '../dto/change-password.dto';
import { ForgotPasswordDto } from '../dto/forgot-password.dto';
import { ResetPasswordDto } from '../dto/reset-password.dto';
import { EmailService } from '../../email/email.service';
import { normalizeEmailLocale } from '../../email/templates/email-layout.template';
import { AuthPolicyService } from '../../auth-policy/auth-policy.service';

@Injectable()
export class AuthPasswordService {
  private readonly logger = new Logger(AuthPasswordService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly phoneNormalization: PhoneNormalizationService,
    private readonly otpService: OtpService,
    private readonly sessionService: SessionService,
    private readonly securityAudit: SecurityAuditService,
    @Optional() private readonly redis?: RedisService,
    @Optional() private readonly configService?: ConfigService,
    @Optional() private readonly emailService?: EmailService,
    @Optional() private readonly authPolicy?: AuthPolicyService,
  ) {}

  /**
   * Password login fallback for administrative and legacy accounts.
   * Enforces per-account distributed rate limiting and consistent error messages
   * to prevent brute-force and account enumeration.
   */
  async loginWithPassword(
    dto: LoginPasswordDto,
    userAgent?: string,
    ipAddress?: string,
    correlationId?: string,
  ) {
    const policy = this.authPolicy ? await this.authPolicy.getPolicy() : null;
    if (policy && this.authPolicy) {
      this.authPolicy.assertNotInMaintenance(policy);
      if (!policy.passwordLoginEnabled) {
        throw new ForbiddenException({
          error: 'AUTH_METHOD_DISABLED',
          message: 'Password login is currently disabled.',
        });
      }
    }

    const normalizedPhone = this.phoneNormalization.normalize(dto.phone);

    // Per-account distributed rate limit (dynamically driven by AuthPolicyConfig when available)
    const loginMax =
      policy?.maxFailedLoginAttempts ??
      this.configService?.get<number>('RATE_LIMIT_LOGIN_MAX', 5) ??
      5;
    const loginWindowSec =
      (policy ? policy.lockoutDurationMinutes * 60 : undefined) ??
      this.configService?.get<number>('RATE_LIMIT_LOGIN_WINDOW_SEC', 900) ??
      900;
    const accountThrottleKey = `auth:ratelimit:login:account:${normalizedPhone}`;

    if (this.redis) {
      const throttle = await this.redis.checkRateLimit(
        accountThrottleKey,
        loginMax,
        loginWindowSec,
      );
      if (!throttle.allowed) {
        const retryAfter = throttle.resetSeconds ?? loginWindowSec;
        await this.securityAudit.logEvent({
          action: 'PASSWORD_LOGIN_RATE_LIMITED',
          targetEntity: 'Phone',
          targetId: normalizedPhone,
          ipAddress,
          userAgent,
          correlationId,
          metadata: { retryAfterSeconds: retryAfter },
        });
        throw new HttpException(
          {
            statusCode: HttpStatus.TOO_MANY_REQUESTS,
            error: 'ACCOUNT_LOCKED',
            message: `Too many login attempts. Please try again after ${retryAfter} seconds.`,
            details: {
              retryAfterSeconds: retryAfter,
              lockoutDurationMinutes: Math.ceil(loginWindowSec / 60),
            },
          },
          HttpStatus.TOO_MANY_REQUESTS,
        );
      }
    }

    const user = await this.prisma.user.findUnique({
      where: { phone: normalizedPhone },
    });

    if (!user || !user.passwordHash) {
      // Equalize timing with Argon2 work to prevent timing-based account enumeration
      await argon2.hash(dto.password);
      await this.securityAudit.logEvent({
        action: 'PASSWORD_LOGIN_FAILED',
        targetEntity: 'Phone',
        targetId: normalizedPhone,
        ipAddress,
        userAgent,
        correlationId,
        metadata: { reason: 'USER_NOT_FOUND_OR_NO_PASSWORD' },
      });
      throw new UnauthorizedException({
        error: 'INVALID_CREDENTIALS',
        message: 'Invalid phone number or password.',
      });
    }

    const isMatch = await argon2.verify(user.passwordHash, dto.password);
    if (!isMatch) {
      await this.securityAudit.logEvent({
        action: 'PASSWORD_LOGIN_FAILED',
        actorType: 'user',
        actorId: user.id,
        targetEntity: 'User',
        targetId: user.id,
        ipAddress,
        userAgent,
        correlationId,
        metadata: { reason: 'PASSWORD_MISMATCH' },
      });
      throw new UnauthorizedException({
        error: 'INVALID_CREDENTIALS',
        message: 'Invalid phone number or password.',
      });
    }

    // Password is verified — now enforce authoritative account status (banned / suspended / pending)
    if (policy && this.authPolicy) {
      try {
        this.authPolicy.assertAccountCanAuthenticate(user, policy);
      } catch (err) {
        await this.securityAudit.logEvent({
          action: 'PASSWORD_LOGIN_REJECTED_BLOCKED_USER',
          actorType: 'user',
          actorId: user.id,
          targetEntity: 'User',
          targetId: user.id,
          ipAddress,
          userAgent,
          correlationId,
          metadata: {
            moderationStatus: user.moderationStatus,
            bannedAt: user.bannedAt,
            suspendedUntil: user.suspendedUntil,
          },
        });
        throw err;
      }
    } else if (!user.isActive || user.deletedAt) {
      await this.securityAudit.logEvent({
        action: 'PASSWORD_LOGIN_FAILED',
        actorType: 'user',
        actorId: user.id,
        targetEntity: 'User',
        targetId: user.id,
        ipAddress,
        userAgent,
        correlationId,
        metadata: { reason: 'ACCOUNT_INACTIVE' },
      });
      throw new UnauthorizedException('Invalid phone number or password.');
    }

    // Clear per-account throttle counter after a valid login
    if (this.redis) {
      await this.redis.del(accountThrottleKey);
    }

    const sellerStatus = user.sellerStatus ?? 'NOT_REQUESTED';
    const isApprovedSeller = sellerStatus === 'APPROVED';

    let activeAccount: {
      id: string;
      accountType: string;
      displayName: string;
      verificationStatus: string;
      role: string;
    } | null = null;

    if (isApprovedSeller) {
      const ownedMembership = await this.prisma.accountMember.findFirst({
        where: {
          userId: user.id,
          role: 'owner',
          account: {
            isActive: true,
            deletedAt: null,
            verificationStatus: 'approved',
          },
        },
        include: { account: true },
      });

      if (ownedMembership && ownedMembership.account) {
        activeAccount = {
          id: ownedMembership.accountId,
          accountType: ownedMembership.account.accountType,
          displayName: ownedMembership.account.displayName,
          verificationStatus: ownedMembership.account.verificationStatus,
          role: ownedMembership.role,
        };
      }
    }

    const tokens = await this.sessionService.createSession(
      user.id,
      user.phone,
      'USER',
      userAgent,
      ipAddress,
    );

    await this.securityAudit.logEvent({
      action: 'USER_AUTHENTICATED_PASSWORD',
      actorType: 'user',
      actorId: user.id,
      targetEntity: 'User',
      targetId: user.id,
      ipAddress,
      userAgent,
      correlationId,
      metadata: { sessionId: tokens.sessionId },
    });

    return {
      user: {
        id: user.id,
        phone: user.phone,
        fullName: user.fullName,
        role: 'USER',
        roles: isApprovedSeller ? ['BUYER', 'SELLER'] : ['BUYER'],
        sellerStatus,
        canSell: isApprovedSeller,
        avatarUrl: user.avatarUrl,
        isPhoneVerified: user.isPhoneVerified,
      },
      activeAccount,
      tokens,
    };
  }

  /**
   * Sets an initial password for an OTP-registered user who does not have one yet.
   */
  async setPassword(
    userId: string,
    dto: SetPasswordDto,
    ipAddress?: string,
    userAgent?: string,
    correlationId?: string,
  ) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { id: true, passwordHash: true, isActive: true, deletedAt: true },
    });

    if (!user || !user.isActive || user.deletedAt) {
      throw new UnauthorizedException('User account is inactive or not found.');
    }

    if (user.passwordHash) {
      throw new BadRequestException(
        'Password is already set. Use change password instead.',
      );
    }

    await this.enforcePasswordPolicy(dto.password);

    const passwordHash = await argon2.hash(dto.password);
    await this.prisma.user.update({
      where: { id: user.id },
      data: { passwordHash },
    });

    await this.securityAudit.logEvent({
      action: 'PASSWORD_SET',
      actorType: 'user',
      actorId: user.id,
      targetEntity: 'User',
      targetId: user.id,
      ipAddress,
      userAgent,
      correlationId,
    });

    return {
      success: true,
      message: 'Password set successfully.',
    };
  }

  /**
   * Changes the authenticated user's password and revokes all other active sessions.
   */
  async changePassword(
    userId: string,
    dto: ChangePasswordDto,
    currentSessionId?: string,
    ipAddress?: string,
    userAgent?: string,
    correlationId?: string,
  ) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { id: true, passwordHash: true, isActive: true, deletedAt: true },
    });

    if (!user || !user.isActive || user.deletedAt) {
      throw new UnauthorizedException('User account is inactive or not found.');
    }

    if (!user.passwordHash) {
      throw new BadRequestException(
        'No password is set for this account. Please set a password first.',
      );
    }

    const isMatch = await argon2.verify(user.passwordHash, dto.currentPassword);
    if (!isMatch) {
      await this.securityAudit.logEvent({
        action: 'PASSWORD_CHANGE_FAILED',
        actorType: 'user',
        actorId: user.id,
        targetEntity: 'User',
        targetId: user.id,
        ipAddress,
        userAgent,
        correlationId,
        metadata: { reason: 'CURRENT_PASSWORD_MISMATCH' },
      });
      throw new UnauthorizedException('Current password is incorrect.');
    }

    if (dto.currentPassword === dto.newPassword) {
      throw new BadRequestException(
        'New password must be different from current password.',
      );
    }

    await this.enforcePasswordPolicy(dto.newPassword);

    const passwordHash = await argon2.hash(dto.newPassword);
    await this.prisma.user.update({
      where: { id: user.id },
      data: { passwordHash },
    });

    const revocation = await this.sessionService.revokeOtherUserSessions(
      user.id,
      currentSessionId,
      correlationId,
    );

    await this.securityAudit.logEvent({
      action: 'PASSWORD_CHANGED',
      actorType: 'user',
      actorId: user.id,
      targetEntity: 'User',
      targetId: user.id,
      ipAddress,
      userAgent,
      correlationId,
      metadata: { revokedOtherSessions: revocation.revokedCount },
    });

    if (this.emailService) {
      this.dispatchSecurityEmailForUser(
        user.id,
        'PASSWORD_CHANGED',
        ipAddress,
        correlationId,
      );
    }

    return {
      success: true,
      message: 'Password changed successfully.',
      revokedSessionsCount: revocation.revokedCount,
    };
  }

  /**
   * Dispatches a PASSWORD_RESET OTP if the normalized phone belongs to an active user.
   * Always returns 200 with a generic message to prevent phone number enumeration.
   */
  async forgotPassword(
    dto: ForgotPasswordDto,
    ipAddress?: string,
    userAgent?: string,
    correlationId?: string,
  ) {
    const genericResponse = {
      success: true,
      message:
        'If an active account is registered with this phone number, a password reset code has been sent.',
    };

    const normalizedPhone = this.phoneNormalization.normalize(dto.phone);
    const user = await this.prisma.user.findUnique({
      where: { phone: normalizedPhone },
      select: { id: true, isActive: true, deletedAt: true },
    });

    if (!user || !user.isActive || user.deletedAt) {
      // Perform dummy Argon2 work to equalize response timing with OTP dispatch path
      await argon2.hash(normalizedPhone);
      await this.securityAudit.logEvent({
        action: 'PASSWORD_FORGOT_IGNORED',
        targetEntity: 'Phone',
        targetId: normalizedPhone,
        ipAddress,
        userAgent,
        correlationId,
        metadata: { reason: 'NONEXISTENT_OR_INACTIVE_USER' },
      });
      return genericResponse;
    }

    try {
      await this.otpService.requestOtp(
        normalizedPhone,
        'PASSWORD_RESET',
        ipAddress,
        userAgent,
        correlationId,
      );
    } catch (err: any) {
      // Suppress OTP-layer cooldown/delivery differences so callers cannot enumerate accounts
      this.logger.warn(
        `Suppressed forgot-password OTP dispatch exception for ${normalizedPhone}: ${err?.message}`,
      );
    }

    return genericResponse;
  }

  /**
   * Verifies PASSWORD_RESET OTP, updates password hash using Argon2, and revokes all sessions.
   */
  async resetPassword(
    dto: ResetPasswordDto,
    ipAddress?: string,
    userAgent?: string,
    correlationId?: string,
  ) {
    const { normalizedPhone } = await this.otpService.verifyOtp(
      dto.phone,
      dto.code,
      'PASSWORD_RESET',
      ipAddress,
      userAgent,
      correlationId,
    );

    const user = await this.prisma.user.findUnique({
      where: { phone: normalizedPhone },
      select: { id: true, isActive: true, deletedAt: true },
    });

    if (!user || !user.isActive || user.deletedAt) {
      throw new UnauthorizedException('User account is inactive or not found.');
    }

    await this.enforcePasswordPolicy(dto.newPassword);

    const passwordHash = await argon2.hash(dto.newPassword);
    await this.prisma.user.update({
      where: { id: user.id },
      data: { passwordHash },
    });

    const revocation = await this.sessionService.revokeAllUserSessions(
      user.id,
      correlationId,
    );

    await this.securityAudit.logEvent({
      action: 'PASSWORD_RESET',
      actorType: 'user',
      actorId: user.id,
      targetEntity: 'User',
      targetId: user.id,
      ipAddress,
      userAgent,
      correlationId,
      metadata: { revokedSessions: revocation.revokedCount },
    });

    if (this.emailService) {
      this.dispatchSecurityEmailForUser(
        user.id,
        'PASSWORD_RESET',
        ipAddress,
        correlationId,
      );
    }

    return {
      success: true,
      message:
        'Password reset successfully. All active sessions have been signed out.',
    };
  }

  private async enforcePasswordPolicy(password: string): Promise<void> {
    if (!this.authPolicy) {
      return;
    }
    const policy = await this.authPolicy.getPolicy();
    this.authPolicy.assertPasswordPolicy(password, policy);
  }

  dispatchSecurityEmailForUser(
    userId: string,
    eventKind:
      'PASSWORD_CHANGED' | 'PASSWORD_RESET' | 'ALL_SESSIONS_TERMINATED',
    ipAddress?: string,
    correlationId?: string,
  ): void {
    if (!this.emailService || !(this.prisma as any).user?.findUnique) {
      return;
    }
    this.prisma.user
      .findUnique({
        where: { id: userId },
        select: { email: true, fullName: true, preferredLanguage: true },
      })
      .then((profile) => {
        if (!profile?.email) return;
        return this.emailService!.sendSecurityNotificationEmail({
          to: profile.email,
          displayName: profile.fullName,
          eventKind,
          ipAddress,
          locale: normalizeEmailLocale(profile.preferredLanguage),
          idempotencyKey: correlationId
            ? `sec-${eventKind.toLowerCase()}-${userId}-${correlationId}`
            : undefined,
        });
      })
      .catch((err) =>
        this.logger.warn(
          `Non-blocking security email (${eventKind}) failed for user ${userId}: ${err?.message}`,
        ),
      );
  }
}
