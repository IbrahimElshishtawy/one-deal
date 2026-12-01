import { BadRequestException } from '@nestjs/common';
import { AppUpdateService } from './app-update.service';
import { compareSemver, compareVersionAndBuild } from './utils/semver.util';

describe('AppUpdateService & Semver', () => {
  let service: AppUpdateService;
  let prismaMock: {
    platformSetting: {
      findUnique: jest.Mock;
      upsert: jest.Mock;
    };
    auditLog: {
      create: jest.Mock;
    };
    $transaction: jest.Mock;
  };
  let redisMock: {
    get: jest.Mock;
    set: jest.Mock;
    del: jest.Mock;
  };

  beforeEach(() => {
    prismaMock = {
      platformSetting: {
        findUnique: jest.fn().mockResolvedValue(null),
        upsert: jest.fn(),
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
    service = new AppUpdateService(prismaMock as any, redisMock as any);
  });

  describe('Semver comparison', () => {
    it('compares semantic versions accurately', () => {
      expect(compareSemver('1.0.0', '1.0.0')).toBe(0);
      expect(compareSemver('1.2.0', '1.10.0')).toBe(-1);
      expect(compareSemver('2.0.0', '1.99.99')).toBe(1);
      expect(compareSemver('1.0.1', '1.0.0')).toBe(1);
    });

    it('uses build numbers when semantic versions match', () => {
      expect(compareVersionAndBuild('1.0.0', 5, '1.0.0', 6)).toBe(-1);
      expect(compareVersionAndBuild('1.0.0', 6, '1.0.0', 6)).toBe(0);
      expect(compareVersionAndBuild('1.0.0', 7, '1.0.0', 6)).toBe(1);
    });

    it('rejects invalid version strings', () => {
      expect(() => compareSemver('1.0', '1.0.0')).toThrow(BadRequestException);
      expect(() => compareSemver('v1.0.0', '1.0.0')).toThrow(BadRequestException);
      expect(() => compareSemver('01.0.0', '1.0.0')).toThrow(BadRequestException);
    });
  });

  describe('getPublicPolicy', () => {
    it('returns up_to_date when installed version matches latest', async () => {
      prismaMock.platformSetting.findUnique.mockResolvedValue({
        key: 'app_update_policy_android',
        value: {
          latestVersion: '1.2.0',
          minimumRequiredVersion: '1.0.0',
          latestBuildNumber: 10,
          minimumRequiredBuildNumber: 1,
          forceUpdate: false,
          updateEnabled: true,
          updateTitle: 'Update',
          updateMessage: 'Please update',
          androidStoreUrl: 'https://play.google.com/store/apps/details?id=com.example.market_space',
          iosStoreUrl: '',
          releaseNotes: 'Fixes',
          maintenanceMode: false,
          maintenanceMessage: 'Maintenance',
        },
        updatedAt: new Date('2026-12-01T00:00:00Z'),
        updatedByStaffId: null,
      });

      const res = await service.getPublicPolicy('android', '1.2.0', 10);
      expect(res.updateStatus).toBe('up_to_date');
      expect(redisMock.set).toHaveBeenCalled();
    });

    it('returns optional_update when below latest but >= minimum', async () => {
      redisMock.get.mockResolvedValue({
        platform: 'android',
        latestVersion: '1.2.0',
        minimumRequiredVersion: '1.0.0',
        latestBuildNumber: 10,
        minimumRequiredBuildNumber: 1,
        forceUpdate: false,
        updateEnabled: true,
        updateTitle: 'Update',
        updateMessage: 'Please update',
        androidStoreUrl: 'https://play.google.com/store/apps/details?id=com.example.market_space',
        iosStoreUrl: '',
        releaseNotes: 'Fixes',
        maintenanceMode: false,
        maintenanceMessage: 'Maintenance',
        updatedAt: '2026-12-01T00:00:00.000Z',
      });

      const res = await service.getPublicPolicy('android', '1.1.0', 5);
      expect(res.updateStatus).toBe('optional_update');
    });

    it('returns mandatory_update when below minimumRequiredVersion', async () => {
      redisMock.get.mockResolvedValue({
        platform: 'ios',
        latestVersion: '2.0.0',
        minimumRequiredVersion: '1.5.0',
        latestBuildNumber: 20,
        minimumRequiredBuildNumber: 15,
        forceUpdate: false,
        updateEnabled: true,
        updateTitle: 'Required Update',
        updateMessage: 'Update required',
        androidStoreUrl: '',
        iosStoreUrl: 'https://apps.apple.com/app/id123456',
        releaseNotes: 'Security fix',
        maintenanceMode: false,
        maintenanceMessage: 'Maintenance',
        updatedAt: '2026-12-01T00:00:00.000Z',
      });

      const res = await service.getPublicPolicy('ios', '1.4.9', 99);
      expect(res.updateStatus).toBe('mandatory_update');
    });

    it('returns mandatory_update when buildNumber is below minimumRequiredBuildNumber on same version', async () => {
      redisMock.get.mockResolvedValue({
        platform: 'android',
        latestVersion: '1.5.0',
        minimumRequiredVersion: '1.5.0',
        latestBuildNumber: 20,
        minimumRequiredBuildNumber: 18,
        forceUpdate: false,
        updateEnabled: true,
        updateTitle: 'Required Update',
        updateMessage: 'Update required',
        androidStoreUrl: 'https://play.google.com/store/apps/details?id=com.example.market_space',
        iosStoreUrl: '',
        releaseNotes: '',
        maintenanceMode: false,
        maintenanceMessage: 'Maintenance',
        updatedAt: '2026-12-01T00:00:00.000Z',
      });

      const res = await service.getPublicPolicy('android', '1.5.0', 17);
      expect(res.updateStatus).toBe('mandatory_update');
    });

    it('returns maintenance when maintenanceMode is true', async () => {
      redisMock.get.mockResolvedValue({
        platform: 'android',
        latestVersion: '1.0.0',
        minimumRequiredVersion: '1.0.0',
        latestBuildNumber: 1,
        minimumRequiredBuildNumber: 1,
        forceUpdate: false,
        updateEnabled: true,
        updateTitle: 'Update',
        updateMessage: 'Msg',
        androidStoreUrl: '',
        iosStoreUrl: '',
        releaseNotes: '',
        maintenanceMode: true,
        maintenanceMessage: 'Down for maintenance',
        updatedAt: '2026-12-01T00:00:00.000Z',
      });

      const res = await service.getPublicPolicy('android', '1.0.0', 1);
      expect(res.updateStatus).toBe('maintenance');
    });
  });

  describe('upsertPolicy', () => {
    const validDto = {
      latestVersion: '1.3.0',
      minimumRequiredVersion: '1.1.0',
      latestBuildNumber: 15,
      minimumRequiredBuildNumber: 5,
      forceUpdate: false,
      updateEnabled: true,
      updateTitle: 'New Version',
      updateMessage: 'Please update now',
      androidStoreUrl: 'https://play.google.com/store/apps/details?id=com.example.market_space',
      iosStoreUrl: 'https://apps.apple.com/app/id123456',
      releaseNotes: '- Faster search',
      maintenanceMode: false,
      maintenanceMessage: 'Scheduled maintenance',
    };

    it('rejects when latestVersion < minimumRequiredVersion', async () => {
      await expect(
        service.upsertPolicy('android', 'staff-1', {
          ...validDto,
          latestVersion: '1.0.0',
          minimumRequiredVersion: '1.1.0',
        }),
      ).rejects.toThrow(BadRequestException);
    });

    it('rejects non-https store URLs', async () => {
      await expect(
        service.upsertPolicy('android', 'staff-1', {
          ...validDto,
          androidStoreUrl: 'http://insecure.example.com',
        }),
      ).rejects.toThrow(BadRequestException);
    });

    it('saves policy, logs audit entry, and invalidates Redis cache', async () => {
      prismaMock.platformSetting.upsert.mockResolvedValue({
        key: 'app_update_policy_android',
        value: { ...validDto, platform: 'android' },
        updatedAt: new Date('2026-12-01T12:00:00Z'),
        updatedByStaffId: 'staff-1',
      });

      const result = await service.upsertPolicy(
        'android',
        'staff-1',
        validDto,
        '127.0.0.1',
        'jest',
        'staff-1',
      );

      expect(result.latestVersion).toBe('1.3.0');
      expect(prismaMock.auditLog.create).toHaveBeenCalledTimes(1);
      expect(redisMock.del).toHaveBeenCalledWith('app_update:policy:android');
    });
  });
});
