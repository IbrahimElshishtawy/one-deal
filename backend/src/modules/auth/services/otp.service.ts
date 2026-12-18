import {
  Injectable,
  Inject,
  Optional,
  BadRequestException,
  HttpException,
  HttpStatus,
  Logger,
  InternalServerErrorException,
  ServiceUnavailableException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import * as crypto from 'crypto';
import { PrismaService } from '../../../core/database/prisma.service';
import { RedisService } from '../../../core/redis/redis.service';
import { PhoneNormalizationService } from '../../../core/identity/phone-normalization.service';
import { SecurityAuditService } from '../../../core/security/security-audit.service';
import { StructuredFlowLogger } from '../../../core/observability/structured-flow.logger';
import {
  ISmsGatewayAdapter,
  SMS_GATEWAY_ADAPTER,
} from '../adapters/sms-gateway.interface';
import { WhatsAppOtpService } from '../../whatsapp/services/whatsapp-otp.service';

export interface OtpDispatchResult {
  success: boolean;
  message: string;
  deliveryStatus?: 'queued' | 'sent_to_provider' | 'failed';
  requestId?: string;
  cooldownSeconds: number;
  otpExpirySeconds?: number;
  deliveryChannel?: 'WHATSAPP' | 'SMS';
  whatsappAvailable?: boolean;
  devOtp?: string;
}

@Injectable()
export class OtpService {
  private readonly logger = new Logger(OtpService.name);
  private readonly otpPepper: string;
  private readonly otpExpirySeconds = 300; // 5 minutes window
  private readonly resendCooldownSeconds = 60; // 60 seconds cooldown
  private readonly maxAttempts = 5;

  constructor(
    private readonly prisma: PrismaService,
    private readonly redis: RedisService,
    private readonly configService: ConfigService,
    private readonly phoneNormalization: PhoneNormalizationService,
    private readonly securityAudit: SecurityAuditService,
    @Inject(SMS_GATEWAY_ADAPTER)
    private readonly smsAdapter: ISmsGatewayAdapter,
    @Optional()
    private readonly whatsappOtpService?: WhatsAppOtpService,
  ) {
    const configuredSecret =
      this.configService.get<string>('JWT_ACCESS_SECRET');
    const nodeEnv = this.configService.get<string>('NODE_ENV', 'development');
    if (!configuredSecret) {
      if (nodeEnv === 'production') {
        throw new Error(
          'JWT_ACCESS_SECRET must be configured in production for OTP hashing.',
        );
      }
      this.otpPepper = 'dev_only_otp_pepper_not_for_production';
    } else {
      this.otpPepper = configuredSecret;
    }
  }

  /**
   * Dispatches a fresh 6-digit OTP code to the normalized Egyptian mobile number.
   * Enforces IP rate limiting, phone rate limiting, and Redis resend cooldown.
   */
  async requestOtp(
    rawPhone: string,
    purpose: string = 'AUTH',
    ipAddress?: string,
    userAgent?: string,
    correlationId?: string,
  ): Promise<OtpDispatchResult> {
    const normalizedPhone = this.phoneNormalization.normalize(rawPhone);
    const waSettings = this.whatsappOtpService
      ? await this.whatsappOtpService.getOtpSettings().catch(() => null)
      : null;

    const effectiveExpirySeconds =
      waSettings?.otpExpirySeconds ?? this.otpExpirySeconds;
    const effectiveCooldownSeconds =
      waSettings?.otpResendCooldownSeconds ?? this.resendCooldownSeconds;
    const ipLimit = waSettings?.otpIpRateLimitPer15m ?? 10;
    const phoneLimit = waSettings?.otpPhoneRateLimitPer15m ?? 3;
    const accountLimit = waSettings?.otpAccountRateLimitPer15m ?? 5;

    // 1. IP Rate Limiting (Anti-OTP Bombing)
    if (ipAddress) {
      const ipKey = `otp:ratelimit:ip:${ipAddress}`;
      const { allowed } = await this.redis.checkRateLimit(ipKey, ipLimit, 900);
      if (!allowed) {
        await this.securityAudit.logEvent({
          action: 'OTP_RATE_LIMIT_EXCEEDED',
          targetEntity: 'IP',
          targetId: ipAddress,
          ipAddress,
          userAgent,
          correlationId,
          metadata: { dimension: 'ip', ipAddress },
        });
        throw new HttpException(
          'Too many OTP requests from your network. Please wait 15 minutes before retrying.',
          HttpStatus.TOO_MANY_REQUESTS,
        );
      }
    }

    // 2. Phone Rate Limiting
    const phoneRateLimitKey = `otp:ratelimit:phone:${normalizedPhone}`;
    const { allowed: phoneAllowed } = await this.redis.checkRateLimit(
      phoneRateLimitKey,
      phoneLimit,
      900,
    );
    if (!phoneAllowed) {
      await this.securityAudit.logEvent({
        action: 'OTP_RATE_LIMIT_EXCEEDED',
        targetEntity: 'Phone',
        targetId: normalizedPhone,
        ipAddress,
        userAgent,
        correlationId,
        metadata: { dimension: 'phone', phone: normalizedPhone },
      });
      throw new HttpException(
        'Too many OTP requests for this phone number. Please wait 15 minutes before requesting a new code.',
        HttpStatus.TOO_MANY_REQUESTS,
      );
    }

    // 2b. Account Rate Limiting (if an account already exists for this phone)
    let existingUserId: string | undefined;
    if (typeof this.prisma.user?.findUnique === 'function') {
      const existingUser = await this.prisma.user
        .findUnique({
          where: { phone: normalizedPhone },
          select: { id: true },
        })
        .catch(() => null);
      if (existingUser?.id) {
        existingUserId = existingUser.id;
        const accountRateKey = `otp:ratelimit:account:${existingUser.id}`;
        const { allowed: accountAllowed } = await this.redis.checkRateLimit(
          accountRateKey,
          accountLimit,
          900,
        );
        if (!accountAllowed) {
          await this.securityAudit.logEvent({
            action: 'OTP_RATE_LIMIT_EXCEEDED',
            targetEntity: 'User',
            targetId: existingUser.id,
            ipAddress,
            userAgent,
            correlationId,
            metadata: { dimension: 'account', userId: existingUser.id },
          });
          throw new HttpException(
            'Too many OTP requests for this account. Please wait 15 minutes before retrying.',
            HttpStatus.TOO_MANY_REQUESTS,
          );
        }
      }
    }

    // 3. Strict Resend Cooldown Check (purpose-scoped for non-AUTH flows)
    const cooldownKey =
      purpose === 'AUTH'
        ? `otp:cooldown:${normalizedPhone}`
        : `otp:cooldown:${purpose}:${normalizedPhone}`;

    const requestLockKey = `otp:request:lock:${normalizedPhone}`;
    let requestLockToken: string | null = null;
    if (typeof this.redis.acquireLock === 'function') {
      requestLockToken = await this.redis.acquireLock(requestLockKey, 5);
      if (!requestLockToken) {
        throw new HttpException(
          'An OTP request is already being processed for this phone number. Please wait a moment.',
          HttpStatus.TOO_MANY_REQUESTS,
        );
      }
    }

    try {
      const activeCooldown = await this.redis.get<string>(cooldownKey);
      if (activeCooldown) {
        throw new HttpException(
          'Please wait for the cooldown timer to elapse before requesting another OTP.',
          HttpStatus.TOO_MANY_REQUESTS,
        );
      }

      // 4. Invalidate all previous unconsumed OTPs for this phone & purpose
      await this.prisma.otp.updateMany({
        where: {
          phone: normalizedPhone,
          purpose,
          isConsumed: false,
        },
        data: { isConsumed: true },
      });

      // 5. Generate cryptographically secure random 6-digit OTP
      const code = crypto.randomInt(100000, 1000000).toString();
      const codeHash = this.hashOtp(code);
      const createdAt = new Date();
      const expiresAt = new Date(
        createdAt.getTime() + effectiveExpirySeconds * 1000,
      );

      // 6. Persist hashed OTP challenge to PostgreSQL ledger
      const createdOtp = await this.prisma.otp.create({
        data: {
          phone: normalizedPhone,
          purpose,
          codeHash,
          attempts: 0,
          isConsumed: false,
          expiresAt,
        },
      });

      // Development-only OTP visibility in terminal logs (strictly disabled in production)
      StructuredFlowLogger.logDevOtpGenerated({
        configuredEnv: this.configService.get<string>('NODE_ENV'),
        targetPhone: normalizedPhone,
        purpose,
        otp: code,
        createdAt,
        expiresAt,
        requestId: correlationId,
      });
      StructuredFlowLogger.stage(
        'AUTH',
        'OTP challenge generated and hashed in database',
        {
          purpose,
          phone: normalizedPhone,
          expiresInSeconds: effectiveExpirySeconds,
        },
        correlationId,
      );

      // 7. Enforce resend cooldown in Redis Cache
      await this.redis.set(cooldownKey, '1', effectiveCooldownSeconds);

      const rollbackUndeliveredOtp = async () => {
        await this.prisma.otp
          .updateMany({
            where: { id: createdOtp.id, isConsumed: false },
            data: { isConsumed: true },
          })
          .catch(() => undefined);
        await Promise.resolve(this.redis.del(cooldownKey)).catch(
          () => undefined,
        );
      };

      // 8. Deliver OTP via WhatsApp Management System (if enabled & connected) or configured SMS adapter
      let deliveryChannel: 'WHATSAPP' | 'SMS' = 'SMS';
      let providerName = this.smsAdapter.providerName;
      let deliveryStatus: 'queued' | 'sent_to_provider' | 'failed' = 'queued';
      let deliveryRequestId: string = createdOtp.id;
      const whatsappAvailable = Boolean(
        waSettings?.otpEnabled && waSettings?.isConnected,
      );

      if (this.whatsappOtpService && waSettings?.otpEnabled) {
        const waResult = await this.whatsappOtpService.dispatchOtpMessage({
          otpId: createdOtp.id,
          normalizedPhone,
          code,
          expirySeconds: effectiveExpirySeconds,
          userId: existingUserId,
        });

        if (waResult.dispatched) {
          deliveryChannel = 'WHATSAPP';
          providerName = `WHATSAPP_${waResult.providerType}`;
          deliveryStatus = 'queued';
          if (waResult.messageLogId) {
            deliveryRequestId = waResult.messageLogId;
          }
        } else if (!waSettings.fallbackToSms) {
          await this.securityAudit.logEvent({
            action: 'WHATSAPP_OTP_UNAVAILABLE',
            targetEntity: 'Phone',
            targetId: normalizedPhone,
            ipAddress,
            userAgent,
            correlationId,
            metadata: {
              provider: waResult.providerType,
              reason: waResult.reason,
            },
          });
          if (this.configService.get<string>('NODE_ENV') === 'production') {
            await rollbackUndeliveredOtp();
            throw new ServiceUnavailableException({
              code: 'WHATSAPP_DELIVERY_UNAVAILABLE',
              message:
                'WhatsApp OTP delivery is currently unavailable. Please try again shortly.',
            });
          }
        }
      }

      if (deliveryChannel !== 'WHATSAPP') {
        const delivery = await this.smsAdapter.sendOtp(normalizedPhone, code);
        providerName = delivery.provider;
        if (delivery.provider === 'WHATSAPP_CLOUD') {
          deliveryChannel = 'WHATSAPP';
        }
        if (!delivery.success) {
          deliveryStatus = 'failed';
          this.logger.error(
            `Failed to deliver OTP to ${normalizedPhone}: ${delivery.error}`,
          );
          await this.securityAudit.logEvent({
            action: 'SMS_DELIVERY_FAILED',
            targetEntity: 'Phone',
            targetId: normalizedPhone,
            ipAddress,
            userAgent,
            correlationId,
            metadata: {
              provider: delivery.provider,
              error: delivery.error,
            },
          });

          if (this.configService.get<string>('NODE_ENV') === 'production') {
            await rollbackUndeliveredOtp();
            throw new InternalServerErrorException(
              'Failed to deliver verification code. Please try again shortly.',
            );
          }
        } else {
          deliveryStatus = 'sent_to_provider';
        }
      }

      // 9. Structured Audit Trail (Zero OTP leakage)
      await this.securityAudit.logEvent({
        action: 'OTP_REQUESTED',
        targetEntity: 'Phone',
        targetId: normalizedPhone,
        ipAddress,
        userAgent,
        correlationId,
        metadata: {
          purpose,
          provider: providerName,
          deliveryChannel,
          expiresInSeconds: effectiveExpirySeconds,
        },
      });

      const channelLabel = deliveryChannel === 'WHATSAPP' ? 'WhatsApp' : 'SMS';

      const isDevEnv =
        this.configService.get<string>('NODE_ENV') === 'development';

      if (isDevEnv) {
        // Clear development-only terminal box so OTP is visible while external gateway is pending
        console.log(
          `\n╔══════════════════════════════════════════════════════════╗\n` +
            `║ [DEV OTP CODE] Purpose: ${purpose} | Phone: ${normalizedPhone}\n` +
            `║ CHANNEL: ${channelLabel} | CODE : ${code}  (valid ${effectiveExpirySeconds}s)\n` +
            `╚══════════════════════════════════════════════════════════╝\n`,
        );
      }

      return {
        success: true,
        message:
          deliveryStatus === 'queued'
            ? `OTP verification request queued for ${channelLabel} delivery.`
            : `OTP verification code submitted to ${channelLabel} provider.`,
        deliveryStatus,
        requestId: deliveryRequestId,
        cooldownSeconds: effectiveCooldownSeconds,
        otpExpirySeconds: effectiveExpirySeconds,
        deliveryChannel,
        whatsappAvailable: whatsappAvailable || deliveryChannel === 'WHATSAPP',
        ...(isDevEnv ? { devOtp: code } : {}),
      };
    } finally {
      if (requestLockToken && typeof this.redis.releaseLock === 'function') {
        await this.redis
          .releaseLock(requestLockKey, requestLockToken)
          .catch(() => undefined);
      }
    }
  }

  /**
   * Resend OTP challenge under identical rate-limiting and cooldown constraints.
   */
  async resendOtp(
    rawPhone: string,
    purpose: string = 'AUTH',
    ipAddress?: string,
    userAgent?: string,
    correlationId?: string,
  ): Promise<OtpDispatchResult> {
    return this.requestOtp(
      rawPhone,
      purpose,
      ipAddress,
      userAgent,
      correlationId,
    );
  }

  /**
   * Verifies submitted OTP code with brute-force protection, timing-attack resistance,
   * and concurrency-safe single-use consumption.
   */
  async verifyOtp(
    rawPhone: string,
    code: string,
    purpose: string = 'AUTH',
    ipAddress?: string,
    userAgent?: string,
    correlationId?: string,
  ): Promise<{ normalizedPhone: string }> {
    const normalizedPhone = this.phoneNormalization.normalize(rawPhone);
    const waSettings = this.whatsappOtpService
      ? await this.whatsappOtpService.getOtpSettings().catch(() => null)
      : null;
    const effectiveMaxAttempts = waSettings?.otpMaxAttempts ?? this.maxAttempts;

    const lockKey = `otp:verify:lock:${normalizedPhone}`;
    let lockToken: string | null = null;
    if (typeof this.redis.acquireLock === 'function') {
      lockToken = await this.redis.acquireLock(lockKey, 5);
      if (!lockToken) {
        throw new HttpException(
          'Another verification request is already in progress. Please wait a moment and try again.',
          HttpStatus.TOO_MANY_REQUESTS,
        );
      }
    }

    try {
      const activeOtp = await this.prisma.otp.findFirst({
        where: {
          phone: normalizedPhone,
          purpose,
          isConsumed: false,
          expiresAt: { gt: new Date() },
        },
        orderBy: { createdAt: 'desc' },
      });

      if (!activeOtp) {
        await this.securityAudit.logEvent({
          action: 'OTP_VERIFICATION_FAILED',
          targetEntity: 'Phone',
          targetId: normalizedPhone,
          ipAddress,
          userAgent,
          correlationId,
          metadata: { reason: 'EXPIRED_OR_NONEXISTENT_CHALLENGE', purpose },
        });
        throw new BadRequestException(
          'Invalid or expired OTP code. Please request a new code.',
        );
      }

      // Brute-force lockout enforcement
      if (activeOtp.attempts >= effectiveMaxAttempts) {
        await this.prisma.otp.update({
          where: { id: activeOtp.id },
          data: { isConsumed: true },
        });

        await this.securityAudit.logEvent({
          action: 'OTP_VERIFICATION_FAILED',
          targetEntity: 'Phone',
          targetId: normalizedPhone,
          ipAddress,
          userAgent,
          correlationId,
          metadata: {
            reason: 'MAX_ATTEMPTS_EXCEEDED',
            attempts: activeOtp.attempts,
          },
        });

        throw new BadRequestException(
          'Maximum verification attempts exceeded. Please request a new OTP code.',
        );
      }

      // Verify hash with timing-safe comparison
      const candidateHash = this.hashOtp(code);
      const candidateBuffer = Buffer.from(candidateHash, 'utf8');
      const expectedBuffer = Buffer.from(activeOtp.codeHash, 'utf8');

      const isMatch =
        candidateBuffer.length === expectedBuffer.length &&
        crypto.timingSafeEqual(candidateBuffer, expectedBuffer);

      if (!isMatch) {
        const nextAttempts = activeOtp.attempts + 1;
        const reachedMaxAttempts = nextAttempts >= effectiveMaxAttempts;

        await this.prisma.otp.update({
          where: { id: activeOtp.id },
          data: {
            attempts: { increment: 1 },
            ...(reachedMaxAttempts ? { isConsumed: true } : {}),
          },
        });

        await this.securityAudit.logEvent({
          action: 'OTP_VERIFICATION_FAILED',
          targetEntity: 'Phone',
          targetId: normalizedPhone,
          ipAddress,
          userAgent,
          correlationId,
          metadata: {
            reason: reachedMaxAttempts
              ? 'MAX_ATTEMPTS_EXCEEDED'
              : 'INCORRECT_CODE',
            currentAttempt: nextAttempts,
          },
        });

        if (reachedMaxAttempts) {
          throw new BadRequestException(
            'Maximum verification attempts exceeded. Please request a new OTP code.',
          );
        }

        throw new BadRequestException('Incorrect OTP code.');
      }

      // Atomic consumption to prevent concurrent verification, expiry boundary, & attempt-limit bypass
      const updateResult = await this.prisma.otp.updateMany({
        where: {
          id: activeOtp.id,
          isConsumed: false,
          attempts: { lt: effectiveMaxAttempts },
          expiresAt: { gt: new Date() },
        },
        data: { isConsumed: true },
      });

      if (updateResult.count === 0) {
        await this.securityAudit.logEvent({
          action: 'OTP_VERIFICATION_FAILED',
          targetEntity: 'Phone',
          targetId: normalizedPhone,
          ipAddress,
          userAgent,
          correlationId,
          metadata: { reason: 'CONCURRENT_CONSUMPTION_COLLISION' },
        });
        throw new BadRequestException('OTP code has already been consumed.');
      }

      // Clear cooldown on successful verification
      const verifiedCooldownKey =
        purpose === 'AUTH'
          ? `otp:cooldown:${normalizedPhone}`
          : `otp:cooldown:${purpose}:${normalizedPhone}`;
      await this.redis.del(verifiedCooldownKey);

      await this.securityAudit.logEvent({
        action: 'OTP_VERIFICATION_SUCCEEDED',
        targetEntity: 'Phone',
        targetId: normalizedPhone,
        ipAddress,
        userAgent,
        correlationId,
        metadata: { purpose },
      });

      return { normalizedPhone };
    } finally {
      if (lockToken && typeof this.redis.releaseLock === 'function') {
        await this.redis.releaseLock(lockKey, lockToken).catch(() => undefined);
      }
    }
  }

  /**
   * Returns sanitized OTP delivery status for the latest request on a phone number
   * without exposing OTP codes or sensitive provider internals.
   */
  async getDeliveryStatus(
    rawPhone: string,
    requestId?: string,
  ): Promise<{
    deliveryStatus:
      | 'queued'
      | 'sending'
      | 'sent_to_provider'
      | 'delivered'
      | 'failed'
      | 'expired'
      | 'verified';
    canRetry: boolean;
    errorCode: string | null;
    expiresInSeconds: number;
  }> {
    const normalizedPhone = this.phoneNormalization.normalize(rawPhone);

    const latestOtp = await this.prisma.otp.findFirst({
      where: { phone: normalizedPhone, purpose: 'AUTH' },
      orderBy: { createdAt: 'desc' },
    });

    if (!latestOtp) {
      return {
        deliveryStatus: 'expired',
        canRetry: true,
        errorCode: 'OTP_EXPIRED',
        expiresInSeconds: 0,
      };
    }

    const now = Date.now();
    const remainingSec = Math.max(
      0,
      Math.ceil((latestOtp.expiresAt.getTime() - now) / 1000),
    );

    if (latestOtp.isConsumed && latestOtp.attempts < 5 && remainingSec > 0) {
      return {
        deliveryStatus: 'verified',
        canRetry: false,
        errorCode: null,
        expiresInSeconds: remainingSec,
      };
    }

    if (remainingSec <= 0) {
      return {
        deliveryStatus: 'expired',
        canRetry: true,
        errorCode: 'OTP_EXPIRED',
        expiresInSeconds: 0,
      };
    }

    const logWhere =
      requestId && requestId.trim().length > 0 && requestId !== latestOtp.id
        ? { id: requestId.trim(), recipientPhone: normalizedPhone }
        : { idempotencyKey: `otp:${latestOtp.id}` };

    const msgLog =
      typeof (this.prisma as any).whatsAppMessageLog?.findFirst === 'function'
        ? await (this.prisma as any).whatsAppMessageLog.findFirst({
            where: logWhere,
            select: {
              status: true,
              errorMessage: true,
            },
          })
        : null;

    if (!msgLog) {
      return {
        deliveryStatus: 'sent_to_provider',
        canRetry: false,
        errorCode: null,
        expiresInSeconds: remainingSec,
      };
    }

    const rawStatus = String(msgLog.status || '').toUpperCase();
    switch (rawStatus) {
      case 'QUEUED':
        return {
          deliveryStatus: 'queued',
          canRetry: false,
          errorCode: null,
          expiresInSeconds: remainingSec,
        };
      case 'PROCESSING':
        return {
          deliveryStatus: 'sending',
          canRetry: false,
          errorCode: null,
          expiresInSeconds: remainingSec,
        };
      case 'SENT':
        return {
          deliveryStatus: 'sent_to_provider',
          canRetry: false,
          errorCode: null,
          expiresInSeconds: remainingSec,
        };
      case 'DELIVERED':
      case 'READ':
        return {
          deliveryStatus: 'delivered',
          canRetry: false,
          errorCode: null,
          expiresInSeconds: remainingSec,
        };
      case 'FAILED': {
        const errLower = String(msgLog.errorMessage || '').toLowerCase();
        const errorCode = errLower.includes('timeout')
          ? 'PROVIDER_TIMEOUT'
          : errLower.includes('disconnect') || errLower.includes('not connected')
            ? 'WHATSAPP_TEMPORARILY_DISCONNECTED'
            : 'WHATSAPP_DELIVERY_FAILED';
        return {
          deliveryStatus: 'failed',
          canRetry: true,
          errorCode,
          expiresInSeconds: remainingSec,
        };
      }
      default:
        return {
          deliveryStatus: 'queued',
          canRetry: false,
          errorCode: null,
          expiresInSeconds: remainingSec,
        };
    }
  }

  /**
   * Cryptographic hash using SHA-256 and pepper secret.
   */
  hashOtp(code: string): string {
    return crypto
      .createHash('sha256')
      .update(code + this.otpPepper)
      .digest('hex');
  }
}
