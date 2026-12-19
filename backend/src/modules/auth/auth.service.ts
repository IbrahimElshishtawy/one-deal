import { OAuth2Client } from 'google-auth-library';
import {
  Injectable,
  UnauthorizedException,
  ForbiddenException,
  NotFoundException,
  BadRequestException,
  ConflictException,
  Logger,
  Optional,
} from '@nestjs/common';
import * as crypto from 'crypto';
import { OAuth2Client } from 'google-auth-library';
import { Prisma } from '@prisma/client';
import { OAuth2Client } from 'google-auth-library';
import { ConfigService } from '@nestjs/config';
import { OAuth2Client } from 'google-auth-library';
import { PrismaService } from '../../core/database/prisma.service';
import { OAuth2Client } from 'google-auth-library';
import { PhoneNormalizationService } from '../../core/identity/phone-normalization.service';
import { OAuth2Client } from 'google-auth-library';
import { SecurityAuditService } from '../../core/security/security-audit.service';
import { OAuth2Client } from 'google-auth-library';
import { OtpService } from './services/otp.service';
import { OAuth2Client } from 'google-auth-library';
import { SessionService } from './services/session.service';
import { OAuth2Client } from 'google-auth-library';
import { AuthPasswordService } from './services/auth-password.service';
import { OAuth2Client } from 'google-auth-library';
import { SendOtpDto } from './dto/send-otp.dto';
import { OAuth2Client } from 'google-auth-library';
import { ResendOtpDto } from './dto/resend-otp.dto';
import { OAuth2Client } from 'google-auth-library';
import { VerifyOtpDto } from './dto/verify-otp.dto';
import { OAuth2Client } from 'google-auth-library';
import { LoginPasswordDto } from './dto/login-password.dto';
import { OAuth2Client } from 'google-auth-library';
import { RefreshTokenDto } from './dto/refresh-token.dto';
import { OAuth2Client } from 'google-auth-library';
import { SetPasswordDto } from './dto/set-password.dto';
import { OAuth2Client } from 'google-auth-library';
import { ChangePasswordDto } from './dto/change-password.dto';
import { OAuth2Client } from 'google-auth-library';
import { ForgotPasswordDto } from './dto/forgot-password.dto';
import { OAuth2Client } from 'google-auth-library';
import { ResetPasswordDto } from './dto/reset-password.dto';
import { OAuth2Client } from 'google-auth-library';
import { EmailService } from '../email/email.service';
import { OAuth2Client } from 'google-auth-library';
import { normalizeEmailLocale } from '../email/templates/email-layout.template';
import { OAuth2Client } from 'google-auth-library';
import { AuthPolicyService } from '../auth-policy/auth-policy.service';
import { OAuth2Client } from 'google-auth-library';
import {
  buildAuthUserPayload,
  resolveApprovedSellerAccount,
} from './helpers/auth-user-response.helper';
import { OAuth2Client } from 'google-auth-library';
import {
  validateAndNormalizeEmail,
  validateAndNormalizeFullName,
  validateLegalConsent,
} from './helpers/auth-validators.helper';
import { OAuth2Client } from 'google-auth-library';
import {
  SendEmailOtpDto,
  VerifyEmailOtpDto,
} from './dto/email-verification.dto';
import { OAuth2Client } from 'google-auth-library';
import { SocialAuthDto } from './dto/social-auth.dto';

@Injectable()
export class AuthService {
  private readonly logger = new Logger(AuthService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly phoneNormalization: PhoneNormalizationService,
    private readonly otpService: OtpService,
    private readonly sessionService: SessionService,
    private readonly securityAudit: SecurityAuditService,
    @Optional() private readonly passwordService?: AuthPasswordService,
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
    await this.assertPhoneOtpAllowed();
    return this.otpService.requestOtp(
      dto.phone,
      'AUTH',
      ipAddress,
      userAgent,
      correlationId,
    );
  }

  /**
   * Returns sanitized OTP delivery status for Flutter polling without exposing OTP codes.
   */
  async getOtpDeliveryStatus(phone: string, requestId?: string) {
    return this.otpService.getDeliveryStatus(phone, requestId);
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
    await this.assertPhoneOtpAllowed();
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
    const policy = await this.assertPhoneOtpAllowed();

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

      const isExplicitRegister = dto.intent === 'register';
      let resolvedFullName: string;
      if (isExplicitRegister || (dto.fullName && dto.fullName.trim().length > 0)) {
        resolvedFullName = validateAndNormalizeFullName(dto.fullName);
      } else {
        resolvedFullName = `مستخدم ${normalizedPhone.slice(-4)}`;
      }

      let normalizedEmail: string | null = null;
      if (dto.email && dto.email.trim().length > 0) {
        normalizedEmail = validateAndNormalizeEmail(dto.email);
        const existingEmailUser = await this.prisma.user.findUnique({
          where: { email: normalizedEmail },
          select: { id: true },
        });
        if (existingEmailUser) {
          throw new ConflictException({
            error: 'DUPLICATE_EMAIL',
            message: 'This email address is already in use.',
            messageAr: 'البريد الإلكتروني مستخدم بالفعل.',
          });
        }
      }

      let verifiedConsent: { termsVersion: string; privacyVersion: string } | null =
        null;
      if (
        isExplicitRegister ||
        dto.acceptedTerms !== undefined ||
        dto.acceptedPrivacy !== undefined
      ) {
        verifiedConsent = validateLegalConsent({
          acceptedTerms: dto.acceptedTerms,
          acceptedPrivacy: dto.acceptedPrivacy,
          termsVersion: dto.termsVersion,
          privacyVersion: dto.privacyVersion,
        });
      }

      // 3. New User Registration: EVERY new user starts strictly as a BUYER (sellerStatus = NOT_REQUESTED).
      // Transaction-safe creation + legal consent recording with P2002 race-condition protection.
      try {
        const createUserAndConsent = async (tx: Prisma.TransactionClient) => {
          const created = await tx.user.create({
            data: {
              phone: normalizedPhone,
              email: normalizedEmail,
              fullName: resolvedFullName,
              isPhoneVerified: true,
              isEmailVerified: false, // Never trust client-submitted email verification flags
              isActive: true,
              sellerStatus: 'NOT_REQUESTED',
            },
          });

          if (verifiedConsent && tx.userLegalConsent) {
            await tx.userLegalConsent.create({
              data: {
                userId: created.id,
                termsVersion: verifiedConsent.termsVersion,
                privacyVersion: verifiedConsent.privacyVersion,
                ipAddress: ipAddress ?? null,
                userAgent: userAgent ?? null,
              },
            });
          }

          return created;
        };

        const txResult =
          typeof this.prisma.$transaction === 'function'
            ? await this.prisma.$transaction((tx) => createUserAndConsent(tx))
            : null;
        user =
          txResult ??
          (await createUserAndConsent(
            this.prisma as unknown as Prisma.TransactionClient,
          ));
      } catch (err: any) {
        if (err?.code === 'P2002') {
          const target = Array.isArray(err?.meta?.target)
            ? err.meta.target.join(',')
            : String(err?.meta?.target ?? '');
          if (target.includes('email')) {
            throw new ConflictException({
              error: 'DUPLICATE_EMAIL',
              message: 'This email address is already in use.',
              messageAr: 'البريد الإلكتروني مستخدم بالفعل.',
            });
          }
          throw new ConflictException({
            error: 'DUPLICATE_PHONE',
            message: 'This phone number is already registered.',
            messageAr: 'رقم الهاتف مسجل بالفعل.',
          });
        }
        throw err;
      }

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
          termsVersion: verifiedConsent?.termsVersion ?? null,
          privacyVersion: verifiedConsent?.privacyVersion ?? null,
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
      if (dto.intent === 'register') {
        throw new ConflictException({
          error: 'DUPLICATE_PHONE',
          message: 'This phone number is already registered.',
          messageAr: 'رقم الهاتف مسجل بالفعل.',
        });
      }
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
      primaryAccount = await resolveApprovedSellerAccount(
        this.prisma,
        user.id,
        user.sellerStatus,
        false,
      );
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

    return {
      user: buildAuthUserPayload(user),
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
    return this.passwordService!.loginWithPassword(
      dto,
      userAgent,
      ipAddress,
      correlationId,
    );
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
      this.passwordService?.dispatchSecurityEmailForUser(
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
    return this.passwordService!.setPassword(
      userId,
      dto,
      ipAddress,
      userAgent,
      correlationId,
    );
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
    return this.passwordService!.changePassword(
      userId,
      dto,
      currentSessionId,
      ipAddress,
      userAgent,
      correlationId,
    );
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
    return this.passwordService!.forgotPassword(
      dto,
      ipAddress,
      userAgent,
      correlationId,
    );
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
    return this.passwordService!.resetPassword(
      dto,
      ipAddress,
      userAgent,
      correlationId,
    );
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

  /**
   * Sends a 6-digit email verification OTP to an authenticated user's email.
   * Never marks an email verified without real OTP confirmation.
   */
  async sendEmailVerificationOtp(
    userId: string,
    dto: SendEmailOtpDto,
    ipAddress?: string,
    userAgent?: string,
    correlationId?: string,
  ) {
    const normalizedEmail = validateAndNormalizeEmail(dto.email);

    const existingOther = await this.prisma.user.findUnique({
      where: { email: normalizedEmail },
      select: { id: true },
    });
    if (existingOther && existingOther.id !== userId) {
      throw new ConflictException({
        error: 'DUPLICATE_EMAIL',
        message: 'This email address is already in use.',
        messageAr: 'البريد الإلكتروني مستخدم بالفعل.',
      });
    }

    const code = String(crypto.randomInt(100000, 999999));
    const codeHash = crypto.createHash('sha256').update(code).digest('hex');
    const expiresAt = new Date(Date.now() + 10 * 60 * 1000);

    await this.prisma.emailVerificationOtp.create({
      data: {
        userId,
        email: normalizedEmail,
        codeHash,
        expiresAt,
      },
    });

    await this.securityAudit.logEvent({
      action: 'EMAIL_VERIFICATION_OTP_SENT',
      actorType: 'user',
      actorId: userId,
      targetEntity: 'User',
      targetId: userId,
      ipAddress,
      userAgent,
      correlationId,
      metadata: { email: normalizedEmail },
    });

    const isDev =
      this.configService?.get<string>('NODE_ENV') !== 'production' &&
      process.env.NODE_ENV !== 'production';

    return {
      sent: true,
      email: normalizedEmail,
      expiresInSeconds: 600,
      ...(isDev ? { devOtp: code } : {}),
    };
  }

  /**
   * Verifies a 6-digit email OTP with brute-force protection (max 5 attempts)
   * and atomically marks the user's email as verified.
   */
  async verifyEmailOtp(
    userId: string,
    dto: VerifyEmailOtpDto,
    ipAddress?: string,
    userAgent?: string,
    correlationId?: string,
  ) {
    const normalizedEmail = validateAndNormalizeEmail(dto.email);
    const record = await this.prisma.emailVerificationOtp.findFirst({
      where: {
        email: normalizedEmail,
        isConsumed: false,
      },
      orderBy: { createdAt: 'desc' },
    });

    if (!record) {
      throw new BadRequestException({
        error: 'INVALID_OTP',
        message: 'Invalid or expired verification code.',
        messageAr: 'رمز التحقق غير صحيح أو منتهي الصلاحية.',
      });
    }

    if (record.expiresAt.getTime() < Date.now()) {
      throw new BadRequestException({
        error: 'OTP_EXPIRED',
        message: 'Verification code has expired.',
        messageAr: 'انتهت صلاحية رمز التحقق.',
      });
    }

    if (record.attempts >= 5) {
      throw new BadRequestException({
        error: 'OTP_LOCKED',
        message: 'Too many failed attempts. Please request a new code.',
        messageAr: 'تم تجاوز الحد الأقصى للمحاولات. يرجى طلب رمز جديد.',
      });
    }

    const expectedHash = crypto
      .createHash('sha256')
      .update(dto.code)
      .digest('hex');

    if (
      expectedHash.length !== record.codeHash.length ||
      !crypto.timingSafeEqual(
        Buffer.from(expectedHash),
        Buffer.from(record.codeHash),
      )
    ) {
      await this.prisma.emailVerificationOtp.update({
        where: { id: record.id },
        data: { attempts: { increment: 1 } },
      });
      throw new BadRequestException({
        error: 'INVALID_OTP',
        message: 'Invalid verification code.',
        messageAr: 'رمز التحقق غير صحيح.',
      });
    }

    await this.prisma.emailVerificationOtp.update({
      where: { id: record.id },
      data: { isConsumed: true },
    });

    try {
      const updatedUser = await this.prisma.user.update({
        where: { id: userId },
        data: {
          email: normalizedEmail,
          isEmailVerified: true,
        },
      });

      await this.securityAudit.logEvent({
        action: 'EMAIL_VERIFIED',
        actorType: 'user',
        actorId: userId,
        targetEntity: 'User',
        targetId: userId,
        ipAddress,
        userAgent,
        correlationId,
        metadata: { email: normalizedEmail },
      });

      return {
        verified: true,
        email: updatedUser.email,
        isEmailVerified: updatedUser.isEmailVerified,
      };
    } catch (err: any) {
      if (err?.code === 'P2002') {
        throw new ConflictException({
          error: 'DUPLICATE_EMAIL',
          message: 'This email address is already in use.',
          messageAr: 'البريد الإلكتروني مستخدم بالفعل.',
        });
      }
      throw err;
    }
  }

  async verifyGoogleIdTokenAndAuthenticate(
    dto: { idToken: string } & SocialAuthDto,
    userAgent?: string,
    ipAddress?: string,
    correlationId?: string,
  ) {
    const allowedClientIds = [
      process.env.GOOGLE_CLIENT_ID,
      process.env.GOOGLE_ANDROID_CLIENT_ID,
      process.env.GOOGLE_IOS_CLIENT_ID,
    ].filter((v): v is string => Boolean(v && v.trim().length > 0));

    if (allowedClientIds.length === 0) {
      throw new UnauthorizedException({
        error: 'GOOGLE_AUTH_NOT_CONFIGURED',
        message: 'Google authentication is not configured on the server.',
        messageAr: 'تسجيل الدخول عبر جوجل غير مُعدّ على الخادم.',
      });
    }

    const client = new OAuth2Client(allowedClientIds[0]);
    let payload: any;
    try {
      const ticket = await client.verifyIdToken({
        idToken: dto.idToken,
        audience: allowedClientIds,
      });
      payload = ticket.getPayload();
    } catch {
      throw new UnauthorizedException({
        error: 'INVALID_GOOGLE_TOKEN',
        message: 'Invalid or expired Google ID token.',
        messageAr: 'رمز مصادقة جوجل غير صالح أو منتهي الصلاحية.',
      });
    }

    if (!payload || !payload.sub || payload.email_verified !== true) {
      throw new UnauthorizedException({
        error: 'GOOGLE_EMAIL_NOT_VERIFIED',
        message: 'Google account email must be verified.',
        messageAr: 'يجب أن يكون البريد الإلكتروني لحساب جوجل موثقًا.',
      });
    }

    return this.authenticateWithSocialClaims(
      'google',
      {
        subject: String(payload.sub),
        email: payload.email ?? null,
        emailVerified: payload.email_verified === true,
        name: payload.name ?? null,
      },
      dto,
      userAgent,
      ipAddress,
      correlationId,
    );
  }

  /**
   * Authenticates or registers a user via Google or Apple using backend-verified
   * provider claims. Prevents automatic account merging and enforces unique
   * (provider, providerSubject) identities and mandatory legal consent.
   */
  async authenticateWithSocialClaims(
    provider: 'google' | 'apple',
    claims: {
      subject: string;
      email?: string | null;
      emailVerified?: boolean;
      name?: string | null;
    },
    dto: SocialAuthDto,
    userAgent?: string,
    ipAddress?: string,
    correlationId?: string,
  ) {
    if (!claims.subject || claims.subject.trim().length === 0) {
      throw new UnauthorizedException({
        error: 'INVALID_PROVIDER_TOKEN',
        message: 'Invalid authentication provider token.',
        messageAr: 'رمز المصادقة غير صالح.',
      });
    }

    const normalizedEmail = claims.email
      ? validateAndNormalizeEmail(claims.email)
      : null;
    const isPrivateRelay = Boolean(
      provider === 'apple' &&
        normalizedEmail?.endsWith('@privaterelay.appleid.com'),
    );

    const existingIdentity = await this.prisma.userAuthIdentity.findUnique({
      where: {
        uq_auth_identity_provider_subject: {
          provider,
          providerSubject: claims.subject,
        },
      },
      include: { user: true },
    });

    let user = existingIdentity?.user ?? null;

    if (!user) {
      // Never auto-merge with an existing account that already owns this email.
      if (normalizedEmail) {
        const existingEmailOwner = await this.prisma.user.findUnique({
          where: { email: normalizedEmail },
          select: { id: true },
        });
        if (existingEmailOwner) {
          throw new ConflictException({
            error: 'ACCOUNT_LINKING_REQUIRED',
            message:
              'An account with this email already exists. Sign in to link this provider securely.',
            messageAr:
              'يوجد حساب مسجل بهذا البريد الإلكتروني بالفعل. يرجى تسجيل الدخول لربط الحساب بأمان.',
          });
        }
      }

      const verifiedConsent = validateLegalConsent({
        acceptedTerms: dto.acceptedTerms,
        acceptedPrivacy: dto.acceptedPrivacy,
        termsVersion: dto.termsVersion,
        privacyVersion: dto.privacyVersion,
      });

      const resolvedName = validateAndNormalizeFullName(
        dto.fullName || claims.name || 'Deal One User',
      );

      // Synthetic unique phone placeholder only if phone is not yet linked;
      // phone remains strictly unverified (`isPhoneVerified: false`).
      const placeholderPhone = `+00${crypto.randomInt(1000000000, 9999999999)}`;

      try {
        user = await this.prisma.$transaction(async (tx) => {
          const created = await tx.user.create({
            data: {
              phone: placeholderPhone,
              email: normalizedEmail,
              fullName: resolvedName,
              isPhoneVerified: false,
              isEmailVerified: Boolean(normalizedEmail && claims.emailVerified),
              isActive: true,
              sellerStatus: 'NOT_REQUESTED',
            },
          });

          await tx.userAuthIdentity.create({
            data: {
              userId: created.id,
              provider,
              providerSubject: claims.subject,
              providerEmail: normalizedEmail,
              isPrivateRelay,
            },
          });

          await tx.userLegalConsent.create({
            data: {
              userId: created.id,
              termsVersion: verifiedConsent.termsVersion,
              privacyVersion: verifiedConsent.privacyVersion,
              ipAddress: ipAddress ?? null,
              userAgent: userAgent ?? null,
            },
          });

          return created;
        });
      } catch (err: any) {
        if (err?.code === 'P2002') {
          throw new ConflictException({
            error: 'DUPLICATE_PROVIDER_IDENTITY',
            message: 'This social account is already registered.',
            messageAr: 'هذا الحساب مسجل بالفعل.',
          });
        }
        throw err;
      }
    }

    const tokens = await this.sessionService.createSession(
      user.id,
      user.phone,
      'USER',
      userAgent,
      ipAddress,
    );

    const primaryAccount = await resolveApprovedSellerAccount(
      this.prisma,
      user.id,
      user.sellerStatus,
      false,
    );

    return {
      user: buildAuthUserPayload(user),
      activeAccount: primaryAccount,
      tokens,
    };
  }

  private async assertPhoneOtpAllowed() {
    if (!this.authPolicy) {
      return null;
    }
    const policy = await this.authPolicy.getPolicy();
    this.authPolicy.assertNotInMaintenance(policy);
    if (!policy.phoneOtpLoginEnabled) {
      throw new ForbiddenException({
        error: 'AUTH_METHOD_DISABLED',
        message: 'Phone OTP authentication is currently disabled.',
      });
    }
    return policy;
  }
}
