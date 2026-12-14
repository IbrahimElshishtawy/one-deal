import { Test, TestingModule } from '@nestjs/testing';
import { ConfigService } from '@nestjs/config';
import { ForbiddenException, HttpException } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { PrismaService } from '../../core/database/prisma.service';
import { RedisService } from '../../core/redis/redis.service';
import { SecurityAuditService } from '../../core/security/security-audit.service';
import { PhoneNormalizationService } from '../../core/identity/phone-normalization.service';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import { WhatsAppSessionService } from './services/whatsapp-session.service';
import { WhatsAppConnectionService } from './services/whatsapp-connection.service';
import { WhatsAppTemplateService } from './services/whatsapp-template.service';
import { WhatsAppOtpService } from './services/whatsapp-otp.service';
import {
  WhatsAppQueueProcessor,
  sanitizeBullMqJobId,
} from './processors/whatsapp-queue.processor';
import { BaileysWhatsAppProvider } from './providers/baileys-whatsapp.provider';
import { MetaCloudWhatsAppProvider } from './providers/meta-cloud-whatsapp.provider';
import { WhatsAppAdminController } from './controllers/whatsapp-admin.controller';
import { WhatsAppWebhookController } from './controllers/whatsapp-webhook.controller';
import { validateEnv } from '../../core/config/env.config';
import { WHATSAPP_OTP_REDACTED_PREVIEW } from './whatsapp.constants';
import { OtpService } from '../auth/services/otp.service';
import { SMS_GATEWAY_ADAPTER } from '../auth/adapters/sms-gateway.interface';

describe('WhatsApp Management System (Security, Queue, Session & OTP)', () => {
  const mockPrisma = {
    whatsAppConnection: {
      findUnique: jest.fn(),
      upsert: jest.fn(),
      update: jest.fn(),
      updateMany: jest.fn(),
    },
    whatsAppSessionMetadata: {
      upsert: jest.fn(),
      findUnique: jest.fn(),
      count: jest.fn(),
      deleteMany: jest.fn(),
    },
    whatsAppTemplate: {
      count: jest.fn(),
      findFirst: jest.fn(),
      findUnique: jest.fn(),
      upsert: jest.fn(),
    },
    whatsAppMessageLog: {
      upsert: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
      updateMany: jest.fn(),
      findUnique: jest.fn(),
      findMany: jest.fn(),
    },
    whatsAppCampaign: {
      updateMany: jest.fn(),
    },
    whatsAppCampaignRecipient: {
      updateMany: jest.fn(),
      count: jest.fn(),
    },
    otp: {
      findUnique: jest.fn(),
      findFirst: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
      updateMany: jest.fn(),
    },
    user: {
      findUnique: jest.fn(),
    },
  };

  const mockRedis = {
    get: jest.fn(),
    set: jest.fn(),
    del: jest.fn(),
    checkRateLimit: jest.fn(),
    acquireLock: jest.fn(),
    releaseLock: jest.fn(),
    isQueueClientConnected: jest.fn().mockReturnValue(false),
  };

  const mockConfig = {
    get: jest.fn((key: string, defaultValue?: any) => {
      if (key === 'WHATSAPP_SESSION_ENCRYPTION_KEY') {
        return 'unit_test_whatsapp_aes256_secret_key_32chars!';
      }
      if (key === 'JWT_ACCESS_SECRET') {
        return 'unit_test_jwt_access_secret_key_32chars!';
      }
      if (key === 'WHATSAPP_QR_EXPIRY_SECONDS') return 60;
      if (key === 'NODE_ENV') return 'test';
      return defaultValue;
    }),
  };

  const mockAudit = {
    logEvent: jest.fn().mockResolvedValue(undefined),
  };

  beforeEach(() => {
    jest.clearAllMocks();
  });

  describe('WhatsAppSessionService (Encryption & QR Expiration)', () => {
    let sessionService: WhatsAppSessionService;

    beforeEach(async () => {
      const module: TestingModule = await Test.createTestingModule({
        providers: [
          WhatsAppSessionService,
          { provide: PrismaService, useValue: mockPrisma },
          { provide: RedisService, useValue: mockRedis },
          { provide: ConfigService, useValue: mockConfig },
        ],
      }).compile();

      sessionService = module.get(WhatsAppSessionService);
    });

    it('encrypts and decrypts session credentials with AES-256-GCM without storing plaintext', () => {
      const secretCreds = JSON.stringify({
        creds: { noiseKey: 'super-secret-key', me: { id: '201012345678@s.whatsapp.net' } },
      });

      const encrypted = sessionService.encryptPayload(secretCreds);
      expect(encrypted.encryptedCreds).not.toContain('super-secret-key');
      expect(encrypted.iv).toHaveLength(24);
      expect(encrypted.authTag).toHaveLength(32);

      const decrypted = sessionService.decryptPayload(
        encrypted.encryptedCreds,
        encrypted.iv,
        encrypted.authTag,
      );
      expect(decrypted).toBe(secretCreds);
    });

    it('returns null and clears expired QR codes from Redis', async () => {
      const expiredPayload = JSON.stringify({
        qrCodeDataUrl: 'data:image/png;base64,fake',
        expiresAt: new Date(Date.now() - 5000).toISOString(),
      });
      mockRedis.get.mockResolvedValueOnce(expiredPayload);

      const activeQr = await sessionService.getActiveQr('default');
      expect(activeQr).toBeNull();
      expect(mockRedis.del).toHaveBeenCalledWith('whatsapp:qr:default');
    });
  });

  describe('WhatsAppConnectionService (Sanitization, Disconnect & Reconnect)', () => {
    let connectionService: WhatsAppConnectionService;
    const mockBaileys = {
      providerType: 'BAILEYS_QR',
      getRuntimeStatus: jest.fn(),
      requestPairingQr: jest.fn(),
      reconnect: jest.fn(),
      disconnect: jest.fn(),
      sendTextMessage: jest.fn(),
      sendTemplateMessage: jest.fn(),
    };
    const mockMeta = {
      providerType: 'META_CLOUD',
      getRuntimeStatus: jest.fn(),
      requestPairingQr: jest.fn(),
      reconnect: jest.fn(),
      disconnect: jest.fn(),
      sendTextMessage: jest.fn(),
      sendTemplateMessage: jest.fn(),
    };

    beforeEach(async () => {
      const module: TestingModule = await Test.createTestingModule({
        providers: [
          WhatsAppConnectionService,
          WhatsAppSessionService,
          { provide: PrismaService, useValue: mockPrisma },
          { provide: RedisService, useValue: mockRedis },
          { provide: ConfigService, useValue: mockConfig },
          { provide: SecurityAuditService, useValue: mockAudit },
          { provide: BaileysWhatsAppProvider, useValue: mockBaileys },
          { provide: MetaCloudWhatsAppProvider, useValue: mockMeta },
        ],
      }).compile();

      connectionService = module.get(WhatsAppConnectionService);
    });

    it('never exposes session credentials in sanitized connection status', async () => {
      mockPrisma.whatsAppConnection.findUnique.mockResolvedValue({
        id: 'default',
        providerType: 'BAILEYS_QR',
        status: 'CONNECTED',
        connectedPhone: '+201012345678',
        displayName: 'Deal One Ops',
        deviceJid: '201012345678@s.whatsapp.net',
        lastConnectedAt: new Date(),
        lastDisconnectedAt: null,
        lastError: null,
        qrExpiresAt: null,
      });
      mockBaileys.getRuntimeStatus.mockResolvedValue({
        status: 'CONNECTED',
        connectedPhone: '+201012345678',
        displayName: 'Deal One Ops',
        deviceJid: '201012345678@s.whatsapp.net',
        lastError: null,
      });
      mockRedis.get.mockResolvedValue(null);
      mockPrisma.whatsAppSessionMetadata.count.mockResolvedValue(1);

      const snapshot = await connectionService.getSanitizedConnectionStatus();
      const serialized = JSON.stringify(snapshot);
      expect(snapshot.status).toBe('CONNECTED');
      expect(snapshot.hasStoredSession).toBe(true);
      expect(serialized).not.toContain('encryptedCreds');
      expect(serialized).not.toContain('authTag');
      expect(serialized).not.toContain('noiseKey');
    });

    it('audits disconnect and reconnect operations', async () => {
      mockPrisma.whatsAppConnection.findUnique.mockResolvedValue({
        id: 'default',
        providerType: 'BAILEYS_QR',
        status: 'DISCONNECTED',
        connectedPhone: null,
        displayName: null,
        deviceJid: null,
        lastConnectedAt: null,
        lastDisconnectedAt: new Date(),
        lastError: null,
        qrExpiresAt: null,
      });
      mockBaileys.getRuntimeStatus.mockResolvedValue({
        status: 'DISCONNECTED',
        connectedPhone: null,
        displayName: null,
        deviceJid: null,
        lastError: null,
      });
      mockPrisma.whatsAppSessionMetadata.count.mockResolvedValue(0);
      mockRedis.get.mockResolvedValue(null);

      await connectionService.disconnect('staff-1', true, '127.0.0.1');
      expect(mockBaileys.disconnect).toHaveBeenCalledWith('default', true);
      expect(mockAudit.logEvent).toHaveBeenCalledWith(
        expect.objectContaining({
          action: 'WHATSAPP_DISCONNECTED',
          actorId: 'staff-1',
        }),
      );

      await connectionService.reconnect('staff-1', '127.0.0.1');
      expect(mockBaileys.reconnect).toHaveBeenCalledWith('default');
      expect(mockAudit.logEvent).toHaveBeenCalledWith(
        expect.objectContaining({
          action: 'WHATSAPP_RECONNECT_REQUESTED',
          actorId: 'staff-1',
        }),
      );
    });
  });

  describe('WhatsAppQueueProcessor (Idempotency, Retries & Stale OTP Guard)', () => {
    let processor: WhatsAppQueueProcessor;
    const mockProvider = {
      providerType: 'BAILEYS_QR',
      sendTextMessage: jest.fn(),
      sendTemplateMessage: jest.fn(),
    };
    const mockConnService = {
      getActiveProvider: jest.fn().mockResolvedValue(mockProvider),
    };

    beforeEach(async () => {
      const module: TestingModule = await Test.createTestingModule({
        providers: [
          WhatsAppQueueProcessor,
          { provide: PrismaService, useValue: mockPrisma },
          { provide: WhatsAppConnectionService, useValue: mockConnService },
          { provide: RedisService, useValue: mockRedis },
          { provide: ConfigService, useValue: mockConfig },
        ],
      }).compile();

      processor = module.get(WhatsAppQueueProcessor);
    });

    it('skips duplicate sends when message log was already claimed or sent', async () => {
      mockPrisma.whatsAppMessageLog.updateMany.mockResolvedValue({ count: 0 });

      const result = await processor.processJob({
        messageLogId: 'log-1',
        idempotencyKey: 'otp:otp-1',
        recipientPhone: '+201012345678',
        body: 'Test',
        messageType: 'OTP',
        isOtp: true,
        otpId: 'otp-1',
      });

      expect(result).toEqual({ skipped: true });
      expect(mockProvider.sendTextMessage).not.toHaveBeenCalled();
    });

    it('refuses to deliver an OTP if the OTP challenge already expired before queue execution', async () => {
      mockPrisma.whatsAppMessageLog.updateMany
        .mockResolvedValueOnce({ count: 1 })
        .mockResolvedValueOnce({ count: 1 });
      mockPrisma.otp.findUnique.mockResolvedValue({
        id: 'otp-expired',
        isConsumed: false,
        expiresAt: new Date(Date.now() - 10_000),
      });

      const result = await processor.processJob({
        messageLogId: 'log-expired',
        idempotencyKey: 'otp:otp-expired',
        recipientPhone: '+201012345678',
        body: 'Your OTP',
        messageType: 'OTP',
        isOtp: true,
        otpId: 'otp-expired',
      });

      expect(result).toEqual({ failed: true });
      expect(mockProvider.sendTextMessage).not.toHaveBeenCalled();
    });

    it('marks log FAILED when provider delivery fails', async () => {
      mockPrisma.whatsAppMessageLog.updateMany
        .mockResolvedValueOnce({ count: 1 })
        .mockResolvedValueOnce({ count: 1 });
      mockProvider.sendTextMessage.mockResolvedValue({
        success: false,
        providerType: 'BAILEYS_QR',
        error: 'WhatsApp device is not connected.',
        retryable: true,
      });

      const result = await processor.processJob({
        messageLogId: 'log-fail',
        idempotencyKey: 'direct:1',
        recipientPhone: '+201012345678',
        body: 'Hello customer',
        messageType: 'DIRECT',
      });

      expect(result).toEqual({ failed: true });
      expect(mockPrisma.whatsAppMessageLog.updateMany).toHaveBeenLastCalledWith(
        expect.objectContaining({
          where: { id: 'log-fail' },
          data: expect.objectContaining({ status: 'FAILED' }),
        }),
      );
    });
  });

  describe('WhatsAppOtpService (Zero OTP Leakage)', () => {
    it('redacts OTP bodyPreview in database and never persists plaintext code', async () => {
      const mockQueue = { enqueueMessage: jest.fn().mockResolvedValue({ queued: true, mode: 'inline' }) };
      const mockConnService = {
        getOrCreateConnection: jest.fn().mockResolvedValue({
          id: 'default',
          providerType: 'BAILEYS_QR',
          otpEnabled: true,
          otpExpirySeconds: 300,
          otpResendCooldownSeconds: 60,
          otpMaxAttempts: 5,
          otpPhoneRateLimitPer15m: 3,
          otpIpRateLimitPer15m: 10,
          otpAccountRateLimitPer15m: 5,
          fallbackToSms: true,
          updatedAt: new Date(),
        }),
        isWhatsAppConnected: jest.fn().mockResolvedValue(true),
      };
      const mockTemplates = {
        getOtpTemplate: jest.fn().mockResolvedValue({
          id: 'tpl-1',
          body: 'Your Deal One code is {{code}} (valid {{expiry_minutes}}m)',
          language: 'ar',
          providerTemplateName: 'auth_otp',
        }),
        renderBody: (body: string, vars: Record<string, string>) =>
          body
            .replace('{{code}}', vars.code)
            .replace('{{expiry_minutes}}', vars.expiry_minutes),
      };

      const otpWaService = new WhatsAppOtpService(
        mockPrisma as any,
        mockAudit as any,
        mockConnService as any,
        mockTemplates as any,
        mockQueue as any,
      );

      mockPrisma.whatsAppMessageLog.upsert.mockResolvedValue({ id: 'wa-log-1' });

      const res = await otpWaService.dispatchOtpMessage({
        otpId: 'otp-uuid-1',
        normalizedPhone: '+201012345678',
        code: '654321',
        expirySeconds: 300,
      });

      expect(res.dispatched).toBe(true);
      const upsertCall = mockPrisma.whatsAppMessageLog.upsert.mock.calls[0][0];
      expect(upsertCall.create.bodyPreview).toBe(WHATSAPP_OTP_REDACTED_PREVIEW);
      expect(JSON.stringify(upsertCall)).not.toContain('654321');
    });
  });

  describe('OtpService (Account Rate Limit & Concurrent Verification Protection)', () => {
    it('blocks concurrent OTP verification when distributed lock is held', async () => {
      const otpService = new OtpService(
        mockPrisma as any,
        mockRedis as any,
        mockConfig as any,
        new PhoneNormalizationService(),
        mockAudit as any,
        { providerName: 'MOCK', sendOtp: jest.fn() },
      );

      mockRedis.acquireLock.mockResolvedValue(null);

      await expect(
        otpService.verifyOtp('01012345678', '123456'),
      ).rejects.toThrow(HttpException);
    });

    it('enforces account-level rate limit when user exists for phone', async () => {
      const otpService = new OtpService(
        mockPrisma as any,
        mockRedis as any,
        mockConfig as any,
        new PhoneNormalizationService(),
        mockAudit as any,
        { providerName: 'MOCK', sendOtp: jest.fn() },
      );

      mockRedis.checkRateLimit
        .mockResolvedValueOnce({ allowed: true, remaining: 9 }) // IP
        .mockResolvedValueOnce({ allowed: true, remaining: 2 }) // Phone
        .mockResolvedValueOnce({ allowed: false, remaining: 0 }); // Account
      mockPrisma.user.findUnique.mockResolvedValue({ id: 'user-acc-1' });

      await expect(
        otpService.requestOtp('01012345678', 'AUTH', '10.0.0.1'),
      ).rejects.toThrow(/Too many OTP requests for this account/);
    });
  });

  describe('RBAC Authorization (PermissionsGuard on WhatsAppAdminController)', () => {
    it('rejects unauthorized admin lacking whatsapp.connect permission', () => {
      const reflector = new Reflector();
      const guard = new PermissionsGuard(reflector);

      const mockContext: any = {
        getHandler: () => WhatsAppAdminController.prototype.requestPairingQr,
        getClass: () => WhatsAppAdminController,
        switchToHttp: () => ({
          getRequest: () => ({
            user: {
              id: 'staff-readonly',
              permissions: ['whatsapp.read'],
            },
          }),
        }),
      };

      expect(() => guard.canActivate(mockContext)).toThrow(ForbiddenException);
    });

    it('allows admin with whatsapp.connect permission', () => {
      const reflector = new Reflector();
      const guard = new PermissionsGuard(reflector);

      const mockContext: any = {
        getHandler: () => WhatsAppAdminController.prototype.requestPairingQr,
        getClass: () => WhatsAppAdminController,
        switchToHttp: () => ({
          getRequest: () => ({
            user: {
              id: 'staff-admin',
              permissions: ['whatsapp.read', 'whatsapp.connect'],
            },
          }),
        }),
      };

      expect(guard.canActivate(mockContext)).toBe(true);
    });
  });

  describe('Phase 2 Production-Readiness Regressions', () => {
    it('P1: fails closed in production when WhatsApp session encryption key is missing', () => {
      const prodConfigNoKey = {
        get: jest.fn((key: string, defaultValue?: any) => {
          if (key === 'NODE_ENV') return 'production';
          return defaultValue;
        }),
      };

      expect(
        () =>
          new WhatsAppSessionService(
            mockPrisma as any,
            mockRedis as any,
            prodConfigNoKey as any,
          ),
      ).toThrow(/WHATSAPP_SESSION_ENCRYPTION_KEY/);
    });

    it('P1: denies ownership lease when another replica already owns the session', async () => {
      const sessionService = new WhatsAppSessionService(
        mockPrisma as any,
        mockRedis as any,
        mockConfig as any,
      );
      mockRedis.get.mockResolvedValueOnce('wa-other-replica-999');

      const acquired = await sessionService.acquireOwnershipLease('default');
      expect(acquired).toBe(false);
    });

    it('P2: rolls back OTP and clears cooldown in production when WhatsApp is unavailable and SMS fallback is disabled', async () => {
      const prodConfig = {
        get: jest.fn((key: string, defaultValue?: any) => {
          if (key === 'NODE_ENV') return 'production';
          if (key === 'JWT_ACCESS_SECRET')
            return 'prod_strong_secret_key_for_otp_test_32chars!';
          return defaultValue;
        }),
      };
      const waOtpUnavailable = {
        getOtpSettings: jest.fn().mockResolvedValue({
          providerType: 'BAILEYS_QR',
          otpEnabled: true,
          otpExpirySeconds: 300,
          otpResendCooldownSeconds: 60,
          otpMaxAttempts: 5,
          otpPhoneRateLimitPer15m: 3,
          otpIpRateLimitPer15m: 10,
          otpAccountRateLimitPer15m: 5,
          fallbackToSms: false,
          isConnected: false,
          updatedAt: new Date().toISOString(),
        }),
        dispatchOtpMessage: jest.fn().mockResolvedValue({
          dispatched: false,
          providerType: 'BAILEYS_QR',
          reason: 'WHATSAPP_NOT_CONNECTED',
        }),
      };

      mockRedis.checkRateLimit.mockResolvedValue({ allowed: true, remaining: 5 });
      mockRedis.acquireLock.mockResolvedValue('lock-tok-1');
      mockRedis.releaseLock.mockResolvedValue(undefined);
      mockRedis.del.mockResolvedValue(undefined);
      mockRedis.get.mockResolvedValue(null);
      mockPrisma.user.findUnique.mockResolvedValue(null);
      mockPrisma.otp.updateMany.mockResolvedValue({ count: 1 });
      mockPrisma.otp.create.mockResolvedValue({ id: 'otp-undelivered-1' });

      const otpService = new OtpService(
        mockPrisma as any,
        mockRedis as any,
        prodConfig as any,
        new PhoneNormalizationService(),
        mockAudit as any,
        { providerName: 'MOCK', sendOtp: jest.fn() },
        waOtpUnavailable as any,
      );

      await expect(otpService.requestOtp('01012345678')).rejects.toThrow(
        /WhatsApp OTP delivery is currently unavailable/,
      );
      expect(mockPrisma.otp.updateMany).toHaveBeenLastCalledWith({
        where: { id: 'otp-undelivered-1', isConsumed: false },
        data: { isConsumed: true },
      });
      expect(mockRedis.del).toHaveBeenCalledWith('otp:cooldown:+201012345678');
    });

    it('P3: sanitizes BullMQ jobIds to remove colons and recovers stuck PROCESSING logs', async () => {
      expect(sanitizeBullMqJobId('otp:uuid-123')).toBe('otp_uuid-123');
      expect(sanitizeBullMqJobId('campaign:c1:+201012345678')).not.toContain(':');

      const processor = new WhatsAppQueueProcessor(
        mockPrisma as any,
        { getActiveProvider: jest.fn() } as any,
        mockRedis as any,
        mockConfig as any,
      );

      mockRedis.acquireLock.mockResolvedValue('sweep-lock-1');
      mockRedis.releaseLock.mockResolvedValue(undefined);
      mockPrisma.whatsAppMessageLog.findMany.mockResolvedValue([
        { id: 'stuck-1', campaignId: 'camp-1', campaignRecipientId: 'rec-1' },
      ]);
      mockPrisma.whatsAppMessageLog.updateMany.mockResolvedValue({ count: 1 });
      mockPrisma.whatsAppCampaignRecipient.updateMany.mockResolvedValue({
        count: 1,
      });
      mockPrisma.whatsAppCampaignRecipient.count
        .mockResolvedValueOnce(1) // total
        .mockResolvedValueOnce(0) // sent
        .mockResolvedValueOnce(0) // delivered
        .mockResolvedValueOnce(1); // failed

      const recovered = await processor.recoverStuckProcessingLogs();
      expect(recovered).toBe(1);
      expect(mockPrisma.whatsAppMessageLog.updateMany).toHaveBeenCalledWith(
        expect.objectContaining({
          where: { id: { in: ['stuck-1'] }, status: 'PROCESSING' },
          data: expect.objectContaining({
            status: 'FAILED',
            errorMessage: 'WORKER_CRASHED_OR_STALLED',
          }),
        }),
      );
    });

    it('P4: webhook fails closed when WHATSAPP_WEBHOOK_APP_SECRET is empty and handles token length mismatch safely', async () => {
      const noSecretConfig = {
        get: jest.fn((key: string) => {
          if (key === 'WHATSAPP_WEBHOOK_VERIFY_TOKEN') return 'expected_verify_token';
          return '';
        }),
      };
      const webhookCtrl = new WhatsAppWebhookController(
        noSecretConfig as any,
        mockPrisma as any,
        { refreshCampaignProgress: jest.fn() } as any,
      );

      // Different-length verify token must throw ForbiddenException (never RangeError)
      expect(() =>
        webhookCtrl.verifyWebhook('subscribe', 'short', '12345'),
      ).toThrow(ForbiddenException);

      // Empty app secret must fail closed
      await expect(
        webhookCtrl.handleWebhook({ entry: [] }, 'sha256=fake'),
      ).rejects.toThrow(ForbiddenException);
    });

    it('P4: redacts qrCodeDataUrl in GET /admin/whatsapp/connection for read-only staff lacking whatsapp.connect', async () => {
      const mockConnSvc = {
        getSanitizedConnectionStatus: jest.fn().mockResolvedValue({
          providerType: 'BAILEYS_QR',
          status: 'PAIRING',
          qrCodeDataUrl: 'data:image/png;base64,secret_qr',
          qrExpiresAt: new Date(Date.now() + 30_000).toISOString(),
          qrExpired: false,
          hasStoredSession: false,
        }),
      };
      const ctrl = new WhatsAppAdminController(
        mockConnSvc as any,
        {} as any,
        {} as any,
        {} as any,
      );

      const readOnlyRes = await ctrl.getConnectionStatus({
        id: 'staff-ro',
        permissions: ['whatsapp.read'],
      } as any);
      expect(readOnlyRes.qrCodeDataUrl).toBeNull();

      const connectRes = await ctrl.getConnectionStatus({
        id: 'staff-conn',
        permissions: ['whatsapp.read', 'whatsapp.connect'],
      } as any);
      expect(connectRes.qrCodeDataUrl).toBe('data:image/png;base64,secret_qr');
    });

    it('WA-P3: delegates QR/reconnect/disconnect to remote WhatsApp worker when ENABLE_WHATSAPP_WORKER=false', async () => {
      const apiOnlyConfig = {
        get: jest.fn((key: string, defaultValue?: any) => {
          if (key === 'ENABLE_WHATSAPP_WORKER') return false;
          if (key === 'WHATSAPP_PROVIDER') return 'BAILEYS_QR';
          return defaultValue;
        }),
      };
      const mockQueueProc = {
        dispatchControlCommand: jest.fn().mockResolvedValue({
          status: 'PAIRING',
          qrCodeDataUrl: 'data:image/png;base64,remote_qr',
          qrExpiresAt: new Date(Date.now() + 60_000).toISOString(),
          connectedPhone: null,
          displayName: null,
          lastError: null,
        }),
      };
      const localBaileys = {
        providerType: 'BAILEYS_QR',
        requestPairingQr: jest.fn(),
        reconnect: jest.fn(),
        disconnect: jest.fn(),
        getRuntimeStatus: jest.fn().mockResolvedValue({
          status: 'DISCONNECTED',
          connectedPhone: null,
          displayName: null,
          deviceJid: null,
          lastError: null,
        }),
      };
      mockPrisma.whatsAppConnection.findUnique.mockResolvedValue({
        id: 'default',
        providerType: 'BAILEYS_QR',
        status: 'PAIRING',
        connectedPhone: null,
        displayName: null,
        deviceJid: null,
        lastConnectedAt: null,
        lastDisconnectedAt: null,
        lastError: null,
        qrExpiresAt: null,
      });

      const connSvc = new WhatsAppConnectionService(
        mockPrisma as any,
        apiOnlyConfig as any,
        mockAudit as any,
        new WhatsAppSessionService(
          mockPrisma as any,
          mockRedis as any,
          mockConfig as any,
        ),
        localBaileys as any,
        {} as any,
        mockQueueProc as any,
      );

      const qrRes = await connSvc.requestPairingQr('staff-1', '127.0.0.1');
      expect(mockQueueProc.dispatchControlCommand).toHaveBeenCalledWith({
        action: 'qr',
        connectionId: 'default',
      });
      expect(localBaileys.requestPairingQr).not.toHaveBeenCalled();
      expect(qrRes.qrCodeDataUrl).toBe('data:image/png;base64,remote_qr');
    });

    it('WA-P3: validateEnv rejects weak placeholder WHATSAPP_SESSION_ENCRYPTION_KEY in production', () => {
      expect(() =>
        validateEnv({
          NODE_ENV: 'production',
          DATABASE_URL: 'postgresql://u:p@localhost:5432/db',
          JWT_ACCESS_SECRET: 'A1b2C3d4E5f6G7h8I9j0K1l2M3n4O5p6Q7r8!',
          JWT_REFRESH_SECRET: 'Z9y8X7w6V5u4T3s2R1q0P9o8N7m6L5k4J3i2@',
          CORS_ORIGIN: 'https://admin.dealone.eg',
          WHATSAPP_SESSION_ENCRYPTION_KEY: 'placeholder_weak_secret_key_123456',
        }),
      ).toThrow(/WHATSAPP_SESSION_ENCRYPTION_KEY/);
    });
  });
});
