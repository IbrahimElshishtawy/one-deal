import { BadRequestException } from '@nestjs/common';
import { ElectronicsDecorConfigService } from './electronics-decor-config.service';
import { DEFAULT_ELECTRONICS_DECOR_CONFIG } from './electronics-decor-config.types';

describe('ElectronicsDecorConfigService', () => {
  const mockPrisma: any = {
    platformSetting: {
      findUnique: jest.fn(),
      upsert: jest.fn(),
    },
    auditLog: {
      findMany: jest.fn(),
      create: jest.fn(),
    },
    $transaction: jest.fn((fn: any) => fn(mockPrisma)),
  };

  let service: ElectronicsDecorConfigService;

  beforeEach(() => {
    jest.clearAllMocks();
    service = new ElectronicsDecorConfigService(mockPrisma);
  });

  it('returns default config when no PlatformSetting row exists', async () => {
    mockPrisma.platformSetting.findUnique.mockResolvedValueOnce(null);
    const cfg = await service.getConfig();
    expect(cfg.sectionSlug).toBe('home-appliances');
    expect(cfg.quickCategories.length).toBe(
      DEFAULT_ELECTRONICS_DECOR_CONFIG.quickCategories.length,
    );
    expect(cfg.commercialSettings.maxDiscountPercent).toBe(70);
  });

  it('rejects invalid maxDiscountPercent > 90', async () => {
    mockPrisma.platformSetting.findUnique.mockResolvedValueOnce(null);
    await expect(
      service.updateConfig('staff-1', {
        commercialSettings: {
          ...DEFAULT_ELECTRONICS_DECOR_CONFIG.commercialSettings,
          maxDiscountPercent: 95,
        },
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('persists config, writes audit log, and invalidates cache', async () => {
    mockPrisma.platformSetting.findUnique
      .mockResolvedValueOnce(null)
      .mockResolvedValueOnce({
        value: {
          ...DEFAULT_ELECTRONICS_DECOR_CONFIG,
          version: 2,
          commercialSettings: {
            ...DEFAULT_ELECTRONICS_DECOR_CONFIG.commercialSettings,
            maxDiscountPercent: 50,
          },
        },
        updatedAt: new Date(),
      });
    mockPrisma.platformSetting.upsert.mockResolvedValueOnce({});
    mockPrisma.auditLog.create.mockResolvedValueOnce({});

    const updated = await service.updateConfig('staff-1', {
      commercialSettings: {
        ...DEFAULT_ELECTRONICS_DECOR_CONFIG.commercialSettings,
        maxDiscountPercent: 50,
      },
    });

    expect(mockPrisma.platformSetting.upsert).toHaveBeenCalledTimes(1);
    expect(mockPrisma.auditLog.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          action: 'ELECTRONICS_DECOR_CONFIG_UPDATED',
          targetEntity: 'electronics_decor_config',
        }),
      }),
    );
    expect(updated.commercialSettings.maxDiscountPercent).toBe(50);
  });
});
