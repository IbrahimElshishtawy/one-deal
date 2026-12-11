import {
  Injectable,
  UnauthorizedException,
  ForbiddenException,
  BadRequestException,
  NotFoundException,
  HttpException,
  HttpStatus,
  Logger,
  Optional,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import * as argon2 from 'argon2';
import { PrismaService } from '../../core/database/prisma.service';
import { RedisService } from '../../core/redis/redis.service';
import { PhoneNormalizationService } from '../../core/identity/phone-normalization.service';
import { SecurityAuditService } from '../../core/security/security-audit.service';
import { OtpService } from './services/otp.service';
import { SessionService } from './services/session.service';
import { SendOtpDto } from './dto/send-otp.dto';
import { ResendOtpDto } from './dto/resend-otp.dto';
import { VerifyOtpDto } from './dto/verify-otp.dto';
import { LoginPasswordDto } from './dto/login-password.dto';
import { RefreshTokenDto } from './dto/refresh-token.dto';
import { SetPasswordDto } from './dto/set-password.dto';
import { ChangePasswordDto } from './dto/change-password.dto';
import { ForgotPasswordDto } from './dto/forgot-password.dto';
import { ResetPasswordDto } from './dto/reset-password.dto';
import { EmailService } from '../email/email.service';
import { normalizeEmailLocale } from '../email/templates/email-layout.template';
import { AuthPolicyService } from '../auth-policy/auth-policy.service';

@Injectable()
export class AuthService {
  private readonly logger = new Logger(AuthService.name);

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
   * Dispatches SMS OTP with phone normalization, rate limits, and cooldown.
   */
  async sendOtp(
    dto: SendOtpDto,
    ipAddress?: string,
    userAgent?: string,
    correlationId?: string,
  ) {
    if (this.authPolicy) {
      const policy = await this.authPolicy.getPolicy();
      this.authPolicy.assertNotInMaintenance(policy);
      if (!policy.phoneOtpLoginEnabled) {
        throw new ForbiddenException({
          error: 'AUTH_METHOD_DISABLED',
          message: 'Phone OTP authentication is currently disabled.',
        });
      }
    }
    return this.otpService.requestOtp(
      dto.phone,
      'AUTH',
      ipAddress,
      userAgent,
      correlationId,
    );
  }

  /**
   * Resends SMS OTP subject to strict cooldown and attempt constraints.
   */
  async resendOtp(
    dto: ResendOtpDto,
    ipAddress?: string,
    userAgent?: string,
    correlationId?: string,
  ) {
    return this.otpService.resendOtp(
      dto.phone,
      'AUTH',
      ipAddress,
      userAgent,
      correlationId,
    );
  }

  /**
   * Verifies OTP challenge, registers new User and default Individual Account (if new),
   * or updates verified status (if existing), issuing authoritative JWT token pair.
   */
  async verifyOtp(
    dto: VerifyOtpDto,
    userAgent?: string,
    ipAddress?: string,
    correlationId?: string,
  ) {
    const policy = this.authPolicy ? await this.authPolicy.getPolicy() : null;
    if (policy && this.authPolicy) {
      this.authPolicy.assertNotInMaintenance(policy);
      if (!policy.phoneOtpLoginEnabled) {
        throw new ForbiddenException({
          error: 'AUTH_METHOD_DISABLED',
          message: 'Phone OTP authentication is currently disabled.',
        });
      }
    }

    // 1. Verify OTP with brute-force lockout and atomic consumption
    const { normalizedPhone } = await this.otpService.verifyOtp(
      dto.phone,
      dto.code,
      'AUTH',
      ipAddress,
      userAgent,
      correlationId,
    );

    // 2. Query user identity
    let user = await this.prisma.user.findUnique({
      where: { phone: normalizedPhone },
    });

    let primaryAccount: {
      id: string;
      accountType: string;
      displayName: string;
      role: string;
    } | null = null;

    if (!user) {
      if (policy && !policy.registrationEnabled) {
        throw new ForbiddenException({
          error: 'REGISTRATION_DISABLED',
          message: 'New account registration is currently disabled.',
        });
      }
      // 3. New User Registration: EVERY new user starts strictly as a BUYER (sellerStatus = NOT_REQUESTED).
      // Seller accounts and privileges are granted ONLY after mandatory admin verification approval.
      user = await this.prisma.user.create({
        data: {
          phone: normalizedPhone,
          fullName: `مستخدم ${normalizedPhone.slice(-4)}`,
          isPhoneVerified: true,
          isActive: true,
          sellerStatus: 'NOT_REQUESTED',
        },
      });

      await this.securityAudit.logEvent({
        action: 'USER_REGISTERED_VIA_OTP',
        actorType: 'user',
        actorId: user.id,
        targetEntity: 'User',
        targetId: user.id,
        ipAddress,
        userAgent,
        correlationId,
        metadata: {
          phone: normalizedPhone,
          sellerStatus: 'NOT_REQUESTED',
          initialRole: 'BUYER',
        },
      });

      if (user.email && this.emailService) {
        const registeredUserId = user.id;
        this.emailService
          .sendWelcomeEmail({
            to: user.email,
            displayName: user.fullName,
            locale: normalizeEmailLocale(user.preferredLanguage),
            idempotencyKey: `welcome-${registeredUserId}`,
          })
          .catch((err) =>
            this.logger.warn(
              `Non-blocking welcome email failed for user ${registeredUserId}: ${err?.message}`,
            ),
          );
      }
    } else {
      // Existing User Verification — authoritative status check (banned / suspended / pending verification)
      if (policy && this.authPolicy) {
        try {
          this.authPolicy.assertAccountCanAuthenticate(user, policy);
        } catch (err) {
          await this.securityAudit.logEvent({
            action: 'LOGIN_REJECTED_BLOCKED_USER',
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
          action: 'LOGIN_REJECTED_INACTIVE_USER',
          actorType: 'user',
          actorId: user.id,
          targetEntity: 'User',
          targetId: user.id,
          ipAddress,
          userAgent,
          correlationId,
        });
        throw new UnauthorizedException(
          'Your account has been deactivated or suspended by administration.',
        );
      }

      if (!user.isPhoneVerified) {
        user = await this.prisma.user.update({
          where: { id: user.id },
          data: { isPhoneVerified: true },
        });
      }

      // Only expose active approved seller account when user is an APPROVED seller
      if (user.sellerStatus === 'APPROVED') {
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
          primaryAccount = {
            id: ownedMembership.accountId,
            accountType: ownedMembership.account.accountType,
            displayName: ownedMembership.account.displayName,
            role: ownedMembership.role,
          };
        }
      }
    }

    // 4. Issue authoritative session tokens
    const tokens = await this.sessionService.createSession(
      user.id,
      user.phone,
      'USER',
      userAgent,
      ipAddress,
    );

    await this.securityAudit.logEvent({
      action: 'USER_AUTHENTICATED_OTP',
      actorType: 'user',
      actorId: user.id,
      targetEntity: 'User',
      targetId: user.id,
      ipAddress,
      userAgent,
      correlationId,
      metadata: { sessionId: tokens.sessionId },
    });

    const sellerStatus = user.sellerStatus ?? 'NOT_REQUESTED';
    const isApprovedSeller = sellerStatus === 'APPROVED';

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
      activeAccount: primaryAccount,
      tokens,
    };
  }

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

    const ownedMembership = await this.prisma.accountMember.findFirst({
      where: { userId: user.id, role: 'owner' },
      include: { account: true },
    });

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

    const sellerStatus = user.sellerStatus ?? 'NOT_REQUESTED';
    const isApprovedSeller = sellerStatus === 'APPROVED';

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
      activeAccount: ownedMembership?.account
        ? {
            id: ownedMembership.accountId,
            accountType: ownedMembership.account.accountType,
            displayName: ownedMembership.account.displayName,
            verificationStatus: ownedMembership.account.verificationStatus,
            role: ownedMembership.role,
          }
        : null,
      tokens,
    };
  }

  /**
   * Returns authoritative current identity including live sellerStatus and roles from DB.
   */
  async getCurrentIdentity(userId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: {
        id: true,
        phone: true,
        fullName: true,
        isActive: true,
        moderationStatus: true,
        sellerStatus: true,
      },
    });
    if (!user) {
      throw new UnauthorizedException('User not found.');
    }
    const sellerStatus = user.sellerStatus ?? 'NOT_REQUESTED';
    const isApprovedSeller = sellerStatus === 'APPROVED';
    return {
      id: user.id,
      phone: user.phone,
      fullName: user.fullName,
      role: 'USER',
      roles: isApprovedSeller ? ['BUYER', 'SELLER'] : ['BUYER'],
      sellerStatus,
      canSell: isApprovedSeller,
      status: user.moderationStatus,
    };
  }

  /**
   * Rotates refresh token with reuse detection.
   */
  async refreshToken(
    dto: RefreshTokenDto,
    userAgent?: string,
    ipAddress?: string,
    correlationId?: string,
  ) {
    const token = dto.refreshToken || dto.refresh_token || '';
    return this.sessionService.rotateRefreshToken(
      token,
      userAgent,
      ipAddress,
      correlationId,
    );
  }

  /**
   * Revokes active session and denylists associated access token in Redis.
   */
  async logout(
    dto: RefreshTokenDto,
    authenticatedUserId?: string,
    correlationId?: string,
    rawAccessToken?: string,
  ) {
    const token = dto.refreshToken || dto.refresh_token || '';
    if (rawAccessToken) {
      return this.sessionService.revokeSessionByToken(
        token,
        authenticatedUserId,
        correlationId,
        rawAccessToken,
      );
    }
    return this.sessionService.revokeSessionByToken(
      token,
      authenticatedUserId,
      correlationId,
    );
  }

  /**
   * Revokes all active sessions for authenticated user.
   */
  async terminateAllSessions(userId: string, correlationId?: string) {
    const result = await this.sessionService.revokeAllUserSessions(
      userId,
      correlationId,
    );
    if (this.emailService) {
      this.dispatchSecurityEmailForUser(
        userId,
        'ALL_SESSIONS_TERMINATED',
        undefined,
        correlationId,
      );
    }
    return result;
  }

  /**
   * Revokes all active sessions except the current session for authenticated user.
   */
  async terminateOtherSessions(
    userId: string,
    currentSessionId?: string,
    correlationId?: string,
  ) {
    return this.sessionService.revokeOtherUserSessions(
      userId,
      currentSessionId,
      correlationId,
    );
  }

  /**
   * Lists active sessions for authenticated user with current-session indicator.
   */
  async getActiveSessions(userId: string, currentSessionId?: string) {
    if (currentSessionId) {
      return this.sessionService.getUserActiveSessions(
        userId,
        currentSessionId,
      );
    }
    return this.sessionService.getUserActiveSessions(userId);
  }

  async revokeSessionById(userId: string, sessionId: string) {
    const revoked = await this.sessionService.revokeUserSessionById(
      userId,
      sessionId,
    );
    if (!revoked) {
      throw new NotFoundException('Session not found or already revoked.');
    }
    return { success: true, sessionId };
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

  /**
   * Issues a real backend JWT session for a fixed, non-admin Development Guest user.
   * Strictly fail-closed in production and whenever ENABLE_DEV_AUTH_BYPASS !== true.
   */
  async authenticateDevGuest(
    userAgent?: string,
    ipAddress?: string,
    correlationId?: string,
  ) {
    const nodeEnv =
      this.configService?.get<string>(
        'NODE_ENV',
        process.env.NODE_ENV || 'production',
      ) || 'production';
    const bypassEnabled =
      this.configService?.get<boolean>('ENABLE_DEV_AUTH_BYPASS', false) ===
      true;

    if (nodeEnv === 'production' || !bypassEnabled) {
      throw new ForbiddenException(
        'Development guest authentication is disabled in this environment',
      );
    }

    const devGuestPhone = '+201000000001';
    const devGuestEmail = 'dev.guest@dealone.local';
    const devGuestName = 'مصطفى هيكل';
    const devGuestSlug = 'dev-guest-account';

    const user = await this.prisma.user.upsert({
      where: { phone: devGuestPhone },
      update: {
        isActive: true,
        isDemo: true,
      },
      create: {
        phone: devGuestPhone,
        email: devGuestEmail,
        fullName: devGuestName,
        isPhoneVerified: true,
        isEmailVerified: true,
        isActive: true,
        isDemo: true,
        preferredLanguage: 'ar',
      },
    });

    const account = await this.prisma.account.upsert({
      where: { slug: devGuestSlug },
      update: {
        ownerUserId: user.id,
        isActive: true,
        isDemo: true,
      },
      create: {
        slug: devGuestSlug,
        ownerUserId: user.id,
        accountType: 'individual',
        displayName: devGuestName,
        bio: 'حساب ضيف التطوير الافتراضي لتطبيق ديل ون',
        verificationStatus: 'approved',
        isActive: true,
        isDemo: true,
      },
    });

    await this.prisma.accountMember.upsert({
      where: {
        uq_account_user: {
          accountId: account.id,
          userId: user.id,
        },
      },
      update: { role: 'owner' },
      create: {
        accountId: account.id,
        userId: user.id,
        role: 'owner',
      },
    });

    const tokens = await this.sessionService.createSession(
      user.id,
      user.phone,
      'USER',
      userAgent,
      ipAddress,
    );

    await this.securityAudit.logEvent({
      action: 'DEV_GUEST_AUTHENTICATED',
      actorType: 'user',
      actorId: user.id,
      targetEntity: 'User',
      targetId: user.id,
      ipAddress,
      userAgent,
      correlationId,
      metadata: { sessionId: tokens.sessionId, env: nodeEnv },
    });

    return {
      user: {
        id: user.id,
        phone: user.phone,
        email: user.email,
        fullName: user.fullName,
        role: 'USER',
        avatarUrl: user.avatarUrl,
        isPhoneVerified: user.isPhoneVerified,
        isDemo: true,
      },
      activeAccount: {
        id: account.id,
        accountType: account.accountType,
        displayName: account.displayName,
        role: 'owner',
      },
      tokens,
      isDemoGuest: true,
    };
  }

  private async enforcePasswordPolicy(password: string): Promise<void> {
    if (!this.authPolicy) {
      return;
    }
    const policy = await this.authPolicy.getPolicy();
    this.authPolicy.assertPasswordPolicy(password, policy);
  }

  private dispatchSecurityEmailForUser(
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
