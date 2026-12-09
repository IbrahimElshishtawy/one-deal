import { AppConfigStatus } from '@prisma/client';
import {
  HOME_BANNERS_CACHE_KEY,
  HOME_CONFIG_CACHE_KEY,
  HOME_SHORTCUTS_CACHE_KEY,
  HomeCmsService,
} from './home-cms.service';

describe('HomeCmsService', () => {
  const makeService = () => {
    const published = {
      id: 'home-v1',
      version: 1,
      status: AppConfigStatus.PUBLISHED,
      etag: 'etag-home-1',
      publishedAt: new Date(),
      widgets: [
        {
          id: 'w1',
          widgetKey: 'quick_shortcuts',
          titleAr: 'اختصارات',
          titleEn: 'Quick Shortcuts',
          subtitleAr: null,
          subtitleEn: null,
          sortOrder: 0,
          isEnabled: true,
          layout: 'horizontal',
          itemLimit: 8,
          audience: 'all',
          visibilityRules: {},
          settings: {},
          startsAt: null,
          endsAt: null,
        },
        {
          id: 'w2',
          widgetKey: 'featured_listings',
          titleAr: 'المميزة',
          titleEn: 'Featured',
          subtitleAr: null,
          subtitleEn: null,
          sortOrder: 1,
          isEnabled: false,
          layout: 'horizontal',
          itemLimit: 6,
          audience: 'all',
          visibilityRules: {},
          settings: {},
          startsAt: null,
          endsAt: null,
        },
      ],
    };

    const prisma: any = {
      homeWidgetDefinition: {
        count: jest.fn().mockResolvedValue(20),
        upsert: jest.fn(),
        findMany: jest.fn().mockResolvedValue([]),
        findUnique: jest
          .fn()
          .mockResolvedValue({ key: 'featured_listings', allowMultiple: false }),
      },
      homePageConfig: {
        count: jest.fn().mockResolvedValue(1),
        findFirst: jest.fn().mockResolvedValue(published),
        findUnique: jest.fn().mockResolvedValue(published),
        findMany: jest.fn().mockResolvedValue([published]),
        updateMany: jest.fn().mockResolvedValue({ count: 1 }),
        update: jest.fn().mockResolvedValue(published),
        create: jest.fn().mockResolvedValue({ ...published, version: 2 }),
      },
      homeShortcut: {
        count: jest.fn().mockResolvedValue(1),
        findMany: jest.fn().mockResolvedValue([
          {
            id: 'sc1',
            titleEn: 'Real Estate',
            isEnabled: true,
            startsAt: null,
            endsAt: null,
          },
        ]),
        create: jest.fn().mockResolvedValue({ id: 'sc2', titleEn: 'Cars' }),
      },
      homePromoBanner: {
        count: jest.fn().mockResolvedValue(1),
        findMany: jest.fn().mockResolvedValue([]),
      },
      $transaction: jest.fn().mockImplementation(async (arg) => {
        if (typeof arg === 'function') return arg(prisma);
        return Promise.all(arg);
      }),
    };
    const redis: any = {
      get: jest.fn().mockResolvedValue(null),
      set: jest.fn().mockResolvedValue('OK'),
      del: jest.fn().mockResolvedValue(1),
    };
    const audit: any = {
      logEvent: jest.fn().mockResolvedValue(undefined),
    };
    return {
      service: new HomeCmsService(prisma, audit, redis),
      prisma,
      redis,
      audit,
    };
  };

  it('returns only enabled widgets in getPublishedHomeConfig', async () => {
    const { service } = makeService();
    const res = await service.getPublishedHomeConfig();
    expect(res.widgets).toHaveLength(1);
    expect(res.widgets[0].widgetKey).toBe('quick_shortcuts');
    expect(res.shortcuts).toHaveLength(1);
  });

  it('returns enabled=false when requesting disabled widget data independently', async () => {
    const { service } = makeService();
    const res = await service.getPublicWidgetData('featured_listings', {});
    expect(res.enabled).toBe(false);
    expect(res.items).toEqual([]);
  });

  it('invalidates all Home CMS Redis keys on publishDraft', async () => {
    const { service, prisma, redis, audit } = makeService();
    prisma.homePageConfig.findFirst.mockResolvedValueOnce({
      id: 'draft-2',
      version: 2,
      status: AppConfigStatus.DRAFT,
      widgets: [{ id: 'w1', widgetKey: 'quick_shortcuts' }],
    });

    await service.publishDraft({ changeNote: 'Layout v2' }, 'staff-1');

    expect(redis.del).toHaveBeenCalledWith(HOME_CONFIG_CACHE_KEY);
    expect(redis.del).toHaveBeenCalledWith(HOME_SHORTCUTS_CACHE_KEY);
    expect(redis.del).toHaveBeenCalledWith(HOME_BANNERS_CACHE_KEY);
    expect(audit.logEvent).toHaveBeenCalledWith(
      expect.objectContaining({ action: 'HOME_CONFIG_PUBLISHED' }),
    );
  });

  it('rolls back Home config version and invalidates cache', async () => {
    const { service, redis, audit } = makeService();
    const res = await service.rollbackToVersion('home-v1', 'staff-1');
    expect(res.version).toBe(2);
    expect(redis.del).toHaveBeenCalledWith(HOME_CONFIG_CACHE_KEY);
    expect(audit.logEvent).toHaveBeenCalledWith(
      expect.objectContaining({ action: 'HOME_CONFIG_ROLLED_BACK' }),
    );
  });
});
