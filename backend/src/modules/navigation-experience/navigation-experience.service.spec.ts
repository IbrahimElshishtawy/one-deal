import { BadRequestException } from '@nestjs/common';
import { NavigationExperienceService } from './navigation-experience.service';

describe('NavigationExperienceService', () => {
  const mockPrisma: any = {
    appConfigSnapshot: {
      findFirst: jest.fn(),
      findMany: jest.fn(),
      update: jest.fn(),
      updateMany: jest.fn(),
      create: jest.fn(),
    },
    featureFlag: {
      findMany: jest.fn().mockResolvedValue([{ key: 'reels_enabled', isEnabled: true }]),
    },
    auditLog: {
      create: jest.fn().mockResolvedValue({}),
    },
  };

  const mockRedis: any = {
    get: jest.fn().mockResolvedValue(null),
    set: jest.fn().mockResolvedValue('OK'),
    del: jest.fn().mockResolvedValue(1),
  };

  let service: NavigationExperienceService;

  beforeEach(() => {
    jest.clearAllMocks();
    service = new NavigationExperienceService(mockPrisma, mockRedis);
  });

  it('returns scoped section and role config with ETag and defaults when no snapshot exists', async () => {
    mockPrisma.appConfigSnapshot.findFirst.mockResolvedValueOnce(null);

    const res = await service.getClientConfig({
      section: 'real-estate',
      role: 'buyer',
    });

    expect(res.etag).toBeDefined();
    expect(Object.keys(res.sectionBottomNavs)).toEqual(['real-estate']);
    expect(res.sectionBottomNavs['real-estate'].buyer).toHaveLength(5);
    expect(res.sectionBottomNavs['real-estate'].seller).toBeUndefined();
    expect(res.featureFlags).toEqual({ reels_enabled: true });
    expect(mockRedis.set).toHaveBeenCalled();
  });

  it('rejects disallowed routes when updating global navigation', async () => {
    await expect(
      service.updateGlobalNavigation(
        [
          {
            id: 'bad',
            labelAr: 'خطأ',
            labelEn: 'Bad',
            iconKey: 'home',
            route: '/admin/secret-hack',
            order: 0,
            visible: true,
            enabled: true,
          },
        ],
        'staff-1',
      ),
    ).rejects.toThrow(BadRequestException);
  });

  it('rejects more than 5 bottom navigation items for a section', async () => {
    const sixItems = Array.from({ length: 6 }, (_, i) => ({
      id: `item_${i}`,
      labelAr: `عنصر ${i}`,
      labelEn: `Item ${i}`,
      iconKey: 'home',
      route: '/cars',
      order: i,
      visible: true,
      enabled: true,
    }));

    await expect(
      service.updateSectionNavigation(
        'cars',
        'buyer',
        { bottomNavItems: sixItems },
        'staff-1',
      ),
    ).rejects.toThrow(BadRequestException);
  });

  it('records and filters diagnostic events', async () => {
    await service.recordDiagnostic(
      {
        code: 'INVALID_ROUTE_BLOCKED',
        message: 'Blocked bad route',
        sectionSlug: 'cars',
        route: '/invalid',
      },
      '127.0.0.1',
    );

    const list = await service.getDiagnostics({ code: 'INVALID_ROUTE_BLOCKED' });
    expect(list.total).toBe(1);
    expect(list.items[0].sectionSlug).toBe('cars');
  });

  it('reports real health status for DB and Redis', async () => {
    mockPrisma.appConfigSnapshot.findFirst.mockResolvedValueOnce({
      version: 4,
      updatedAt: new Date(),
    });
    mockRedis.get.mockResolvedValueOnce('ok');

    const health = await service.getHealthStatus('production');
    expect(health.backendConnectivity.status).toBe('healthy');
    expect(health.cache.status).toBe('healthy');
    expect(health.navigationConfiguration.version).toBe(4);
    expect(health.sectionAvailability.totalConfigurations).toBe(12);
  });
});
