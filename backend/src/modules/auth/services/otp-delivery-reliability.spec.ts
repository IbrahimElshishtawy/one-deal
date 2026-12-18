import { ConfigService } from '@nestjs/config';
import { OtpService } from './otp.service';
import { PhoneNormalizationService } from '../../../core/identity/phone-normalization.service';
import { WhatsAppQueueProcessor } from '../../whatsapp/processors/whatsapp-queue.processor';

describe('OTP Delivery Reliability & Status API', () => {
  let otpService: OtpService;
  let mockPrisma: any;
  let mockRedis: any;
  let mockAudit: any;
  let mockSmsAdapter: any;
  let mockWhatsappOtp: any;

  beforeEach(() => {
    mockPrisma = {
      otp: {
        updateMany: jest.fn().mockResolvedValue({ count: 0 }),
        create: jest.fn().mockResolvedValue({
          id: 'otp-100',
          phone: '+201012345678',
          expiresAt: new Date(Date.now() + 300_000),
          attempts: 0,
          isConsumed: false,
        }),
        findFirst: jest.fn(),
      },
      user: {
        findUnique: jest.fn().mockResolvedValue(null),
      },
      whatsAppMessageLog: {
        findFirst: jest.fn(),
      },
    };

    mockRedis = {
      checkRateLimit: jest
        .fn()
        .mockResolvedValue({ allowed: true, remaining: 5, resetInSeconds: 900 }),
      acquireLock: jest.fn().mockResolvedValue('lock-token-1'),
      releaseLock: jest.fn().mockResolvedValue(undefined),
      get: jest.fn().mockResolvedValue(null),
      set: jest.fn().mockResolvedValue('OK'),
      del: jest.fn().mockResolvedValue(1),
    };

    mockAudit = {
      logEvent: jest.fn().mockResolvedValue(undefined),
    };

    mockSmsAdapter = {
      providerName: 'SMS_MISR',
      sendOtp: jest.fn().mockResolvedValue({ success: true, provider: 'SMS_MISR' }),
    };

    mockWhatsappOtp = {
      getOtpSettings: jest.fn().mockResolvedValue({
        otpEnabled: true,
        isConnected: true,
        fallbackToSms: true,
        otpExpirySeconds: 300,
        otpCooldownSeconds: 60,
        otpMaxAttempts: 5,
        rateLimitPhone: 3,
        rateLimitIp: 10,
        rateLimitAccount: 5,
      }),
      dispatchOtpMessage: jest.fn().mockResolvedValue({
        dispatched: true,
        providerType: 'BAILEYS_QR',
        messageLogId: 'wa-log-100',
      }),
    };

    const mockConfig = {
      get: jest.fn((key: string, def?: any) => {
        if (key === 'JWT_ACCESS_SECRET') return 'test-secret-key';
        if (key === 'NODE_ENV') return 'test';
        return def;
      }),
    } as unknown as ConfigService;

    otpService = new OtpService(
      mockPrisma,
      mockRedis,
      mockConfig,
      new PhoneNormalizationService(),
      mockAudit,
      mockSmsAdapter,
      mockWhatsappOtp,
    );
  });

  it('returns deliveryStatus=queued and requestId when queued via WhatsApp (never fake delivered)', async () => {
    const result = await otpService.requestOtp('01012345678', 'AUTH', '127.0.0.1');

    expect(result.success).toBe(true);
    expect(result.deliveryChannel).toBe('WHATSAPP');
    expect(result.deliveryStatus).toBe('queued');
    expect(result.requestId).toBe('wa-log-100');
    expect(result.devOtp).toBeUndefined();
  });

  it('maps WhatsAppMessageLog statuses cleanly in getDeliveryStatus without exposing OTPs', async () => {
    const futureExpiry = new Date(Date.now() + 240_000);
    mockPrisma.otp.findFirst.mockResolvedValue({
      id: 'otp-100',
      phone: '+201012345678',
      expiresAt: futureExpiry,
      attempts: 0,
      isConsumed: false,
    });

    const cases: Array<[string, string, boolean, string | null]> = [
      ['QUEUED', 'queued', false, null],
      ['PROCESSING', 'sending', false, null],
      ['SENT', 'sent_to_provider', false, null],
      ['DELIVERED', 'delivered', false, null],
      ['FAILED', 'failed', true, 'PROVIDER_TIMEOUT'],
    ];

    for (const [dbStatus, expectedStatus, canRetry, errorCode] of cases) {
      mockPrisma.whatsAppMessageLog.findFirst.mockResolvedValue({
        status: dbStatus,
        errorMessage: dbStatus === 'FAILED' ? 'sendMessage timeout after 15s' : null,
      });

      const status = await otpService.getDeliveryStatus('01012345678', 'wa-log-100');
      expect(status.deliveryStatus).toBe(expectedStatus);
      expect(status.canRetry).toBe(canRetry);
      expect(status.errorCode).toBe(errorCode);
      expect((status as any).code).toBeUndefined();
    }
  });

  it('returns expired status when OTP expiry window has elapsed', async () => {
    mockPrisma.otp.findFirst.mockResolvedValue({
      id: 'otp-expired',
      phone: '+201012345678',
      expiresAt: new Date(Date.now() - 10_000),
      attempts: 0,
      isConsumed: false,
    });

    const status = await otpService.getDeliveryStatus('01012345678');
    expect(status.deliveryStatus).toBe('expired');
    expect(status.canRetry).toBe(true);
    expect(status.errorCode).toBe('OTP_EXPIRED');
    expect(status.expiresInSeconds).toBe(0);
  });

  it('reports inline queue health safely when BullMQ queue is offline', async () => {
    const processor = new WhatsAppQueueProcessor(
      mockPrisma,
      { get: jest.fn() } as any,
      {} as any,
      {} as any,
    );

    const health = await processor.getQueueHealth();
    expect(health.mode).toBe('inline');
    expect(health.waiting).toBe(0);
    expect(health.failed).toBe(0);
    expect(health.workerActive).toBe(false);
  });
});
