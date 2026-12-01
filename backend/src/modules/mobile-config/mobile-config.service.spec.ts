import { ServiceUnavailableException } from '@nestjs/common';
import { AppConfigStatus } from '@prisma/client';
import { MobileConfigService } from './mobile-config.service';

describe('MobileConfigService', () => {
  let service: MobileConfigService;
  let prisma: any;
  let redis: any;
  let audit: any;

  beforeEach(() => {
    prisma = {
      appConfigSnapshot: {
        findMany: jest.fn().mockResolvedValue([]),
        findFirst: jest.fn().mockResolvedValue(null),
        findUnique: jest.fn().mockResolvedValue(null),
        aggregate: jest.fn().mockResolvedValue({ _max: { version: 0 } }),
        create: jest.fn(),
        update: jest.fn(),
      },
      featureFlag: {
        findMany: jest.fn().mockResolvedValue([]),
        findUnique: jest.fn().mockResolvedValue(null),
      },
      $transaction: jest.fn((cb: any) => cb(prisma)),
    };
    redis = {
      get: jest.fn().mockResolvedValue(null),
      set: jest.fn().mockResolvedValue('OK'),
      del: jest.fn().mockResolvedValue(1),
    };
    audit = {
      logEvent: jest.fn().mockResolvedValue(undefined),
    };
    service = new MobileConfigService(prisma, redis, audit);
  });

  it('returns default mobile config with ETag when no published snapshot exists', async () => {
    const config = await service.getClientConfig({
      appVersion: '1.0.0',
      accountType: 'buyer',
    });

    expect(config.version).toBe(0);
    expect(config.etag).toHaveLength(24);
    expect(config.navigation.activeBar).toBe('buyerTabs');
    expect(config.navigation.buyerTabs.length).toBeGreaterThan(0);
    expect(config.mediaLimits.maxImagesPerListing).toBe(10);
  });

  it('falls back to compatible older snapshot for older app versions (Acceptance #12)', async () => {
    prisma.appConfigSnapshot.findMany.mockResolvedValue([
      {
        id: 'snap-2',
        version: 2,
        status: AppConfigStatus.PUBLISHED,
        minAppVersion: '2.0.0',
        maxAppVersion: null,
        etag: 'etag-v2',
        textsConfig: { homeGreetingEn: 'V2 Greeting' },
      },
      {
        id: 'snap-1',
        version: 1,
        status: AppConfigStatus.ARCHIVED,
        minAppVersion: '1.0.0',
        maxAppVersion: '1.9.9',
        etag: 'etag-v1',
        textsConfig: { homeGreetingEn: 'V1 Safe Greeting' },
      },
    ]);

    const oldClient = await service.getClientConfig({ appVersion: '1.2.0' });
    expect(oldClient.version).toBe(1);
    expect(oldClient.texts.homeGreetingEn).toBe('V1 Safe Greeting');

    const newClient = await service.getClientConfig({ appVersion: '2.1.0' });
    expect(newClient.version).toBe(2);
    expect(newClient.texts.homeGreetingEn).toBe('V2 Greeting');
  });

  it('blocks backend operation when emergency switch disables listing creation (Acceptance #3)', async () => {
    prisma.appConfigSnapshot.findMany.mockResolvedValue([
      {
        id: 'snap-live',
        version: 3,
        status: AppConfigStatus.PUBLISHED,
        minAppVersion: '1.0.0',
        emergencySwitches: {
          maintenanceMode: false,
          disableListingCreation: true,
          disableChat: false,
          disableVideoUpload: false,
          disabledSections: [],
        },
      },
    ]);

    await expect(
      service.assertFeatureAllowed({
        emergencySwitch: 'disableListingCreation',
      }),
    ).rejects.toThrow(ServiceUnavailableException);
  });

  it('blocks backend operation when feature flag is disabled (Acceptance #7)', async () => {
    prisma.featureFlag.findUnique.mockResolvedValue({
      key: 'video_upload_enabled',
      isEnabled: false,
      rolloutPercentage: 100,
      rules: {},
    });

    await expect(
      service.assertFeatureAllowed({
        featureFlagKey: 'video_upload_enabled',
        userId: 'user-1',
      }),
    ).rejects.toThrow(ServiceUnavailableException);
  });

  it('publishes draft snapshot, archives previous live version, invalidates cache, and logs audit', async () => {
    prisma.appConfigSnapshot.findUnique.mockResolvedValue({
      id: 'draft-1',
      version: 2,
      status: AppConfigStatus.DRAFT,
      environment: 'production',
      etag: 'etag-2',
      changeNote: 'Reorder nav bar',
    });
    prisma.appConfigSnapshot.findFirst.mockResolvedValue({
      id: 'live-1',
      version: 1,
      status: AppConfigStatus.PUBLISHED,
      environment: 'production',
      etag: 'etag-1',
    });
    prisma.appConfigSnapshot.update
      .mockResolvedValueOnce({ id: 'live-1', status: AppConfigStatus.ARCHIVED })
      .mockResolvedValueOnce({
        id: 'draft-1',
        version: 2,
        status: AppConfigStatus.PUBLISHED,
        etag: 'etag-2',
      });

    const result = await service.publishSnapshot(
      'draft-1',
      { reason: 'Release new nav order' },
      'staff-1',
      '127.0.0.1',
    );

    expect(result.status).toBe(AppConfigStatus.PUBLISHED);
    expect(redis.del).toHaveBeenCalledWith('mobile_config:published:production');
    expect(audit.logEvent).toHaveBeenCalledWith(
      expect.objectContaining({
        action: 'MOBILE_CONFIG_PUBLISHED',
        actorId: 'staff-1',
        reason: 'Release new nav order',
      }),
    );
  });
});
