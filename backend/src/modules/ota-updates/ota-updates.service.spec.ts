import {
  BadRequestException,
  ConflictException,
  ServiceUnavailableException,
  UnauthorizedException,
} from '@nestjs/common';
import * as crypto from 'crypto';
import { OtaCicdWebhookGuard } from './guards/ota-cicd-webhook.guard';
import { OtaUpdatesService } from './ota-updates.service';

describe('OtaUpdatesService & Webhook Security', () => {
  let service: OtaUpdatesService;
  let prismaMock: any;
  let redisMock: any;
  let configMock: any;

  beforeEach(() => {
    prismaMock = {
      otaRelease: {
        findFirst: jest.fn(),
        findMany: jest.fn(),
        findUnique: jest.fn(),
        upsert: jest.fn(),
      },
      otaPatch: {
        findFirst: jest.fn(),
        findMany: jest.fn(),
        findUnique: jest.fn(),
        create: jest.fn(),
        update: jest.fn(),
        count: jest.fn(),
      },
      otaTelemetryEvent: {
        create: jest.fn(),
        count: jest.fn(),
        groupBy: jest.fn(),
      },
      auditLog: {
        create: jest.fn(),
      },
      $transaction: jest.fn(async (cb) => cb(prismaMock)),
    };

    redisMock = {
      get: jest.fn().mockResolvedValue(null),
      set: jest.fn().mockResolvedValue(undefined),
      del: jest.fn().mockResolvedValue(undefined),
    };

    configMock = {
      get: jest.fn((key: string) => {
        if (key === 'OTA_CICD_WEBHOOK_SECRET') {
          return 'super-secret-webhook-key-32-chars-long';
        }
        return undefined;
      }),
    };

    service = new OtaUpdatesService(prismaMock, redisMock, configMock);
  });

  describe('OtaCicdWebhookGuard', () => {
    it('accepts valid HMAC-SHA256 X-OTA-Signature', () => {
      const guard = new OtaCicdWebhookGuard(configMock);
      const body = JSON.stringify({ patchId: 'p1', status: 'PUBLISHED' });
      const sig = crypto
        .createHmac('sha256', 'super-secret-webhook-key-32-chars-long')
        .update(body)
        .digest('hex');

      const ctx: any = {
        switchToHttp: () => ({
          getRequest: () => ({
            headers: { 'x-ota-signature': `sha256=${sig}` },
            rawBody: Buffer.from(body),
          }),
        }),
      };

      expect(guard.canActivate(ctx)).toBe(true);
    });

    it('rejects invalid or missing signature', () => {
      const guard = new OtaCicdWebhookGuard(configMock);
      const ctx: any = {
        switchToHttp: () => ({
          getRequest: () => ({
            headers: { 'x-ota-signature': 'sha256=deadbeef' },
            rawBody: Buffer.from('{}'),
          }),
        }),
      };

      expect(() => guard.canActivate(ctx)).toThrow(UnauthorizedException);
    });
  });

  describe('deployPatch', () => {
    const baseDto = {
      releaseId: 'rel-1',
      platform: 'ANDROID' as const,
      track: 'STABLE' as const,
      environment: 'production' as const,
      description: 'Fix RTL padding',
      sourceBranch: 'main',
      gitCommitSha: 'abcdef1234567',
      idempotencyKey: 'idem-key-12345678',
    };

    it('returns existing patch when idempotencyKey already exists', async () => {
      const existing = { id: 'patch-existing', ...baseDto };
      prismaMock.otaPatch.findUnique.mockResolvedValue(existing);

      const res = await service.deployPatch('staff-1', baseDto);
      expect(res).toBe(existing);
      expect(prismaMock.otaPatch.create).not.toHaveBeenCalled();
    });

    it('rejects untrusted branches for production deployments', async () => {
      prismaMock.otaPatch.findUnique.mockResolvedValue(null);

      await expect(
        service.deployPatch('staff-1', {
          ...baseDto,
          sourceBranch: 'feature/untested',
        }),
      ).rejects.toThrow(BadRequestException);
    });

    it('rejects duplicate concurrent deployment when Redis lock is held', async () => {
      prismaMock.otaPatch.findUnique.mockResolvedValue(null);
      prismaMock.otaRelease.findUnique.mockResolvedValue({
        id: 'rel-1',
        platform: 'ANDROID',
        status: 'PUBLISHED',
        version: '1.0.0',
        buildNumber: 1,
      });
      redisMock.get.mockResolvedValue('other-job-key');

      await expect(service.deployPatch('staff-1', baseDto)).rejects.toThrow(
        ConflictException,
      );
    });

    it('marks patch FAILED and releases lock when CI/CD dispatch fails', async () => {
      prismaMock.otaPatch.findUnique.mockResolvedValue(null);
      prismaMock.otaRelease.findUnique.mockResolvedValue({
        id: 'rel-1',
        platform: 'ANDROID',
        status: 'PUBLISHED',
        version: '1.0.0',
        buildNumber: 1,
      });
      prismaMock.otaPatch.create.mockResolvedValue({
        id: 'patch-1',
        ...baseDto,
        deploymentStatus: 'QUEUED',
      });

      await expect(service.deployPatch('staff-1', baseDto)).rejects.toThrow(
        ServiceUnavailableException,
      );
      expect(redisMock.del).toHaveBeenCalledWith(
        'ota:deploy:lock:android:production',
      );
      expect(prismaMock.otaPatch.update).toHaveBeenCalledWith(
        expect.objectContaining({
          where: { id: 'patch-1' },
          data: expect.objectContaining({ deploymentStatus: 'FAILED' }),
        }),
      );
    });
  });

  describe('handleCicdCallback & rollback', () => {
    it('updates patch to PUBLISHED and releases lock on callback', async () => {
      prismaMock.otaPatch.findUnique.mockResolvedValue({
        id: 'patch-1',
        platform: 'ANDROID',
        environment: 'production',
        deploymentStatus: 'BUILDING',
      });
      prismaMock.otaPatch.update.mockResolvedValue({
        id: 'patch-1',
        deploymentStatus: 'PUBLISHED',
        patchNumber: 3,
      });

      const res = await service.handleCicdCallback({
        patchId: 'patch-1',
        status: 'PUBLISHED',
        patchNumber: 3,
        cicdRunId: 'run-999',
        logs: 'Shorebird patch 3 published',
      });

      expect(res.deploymentStatus).toBe('PUBLISHED');
      expect(redisMock.del).toHaveBeenCalledWith(
        'ota:deploy:lock:android:production',
      );
      expect(prismaMock.auditLog.create).toHaveBeenCalled();
    });

    it('synchronizes ROLLED_BACK status on rollback callback', async () => {
      prismaMock.otaPatch.findUnique.mockResolvedValue({
        id: 'patch-1',
        platform: 'IOS',
        environment: 'production',
        deploymentStatus: 'ROLLING_BACK',
      });
      prismaMock.otaPatch.update.mockResolvedValue({
        id: 'patch-1',
        deploymentStatus: 'ROLLED_BACK',
        rollbackStatus: 'ROLLED_BACK',
      });

      const res = await service.handleCicdCallback({
        patchId: 'patch-1',
        action: 'rollback',
        status: 'ROLLED_BACK',
        logs: 'Patch unpublished from Shorebird',
      });

      expect(res.deploymentStatus).toBe('ROLLED_BACK');
      expect(redisMock.del).toHaveBeenCalledWith(
        'ota:deploy:lock:ios:production',
      );
    });
  });
});
