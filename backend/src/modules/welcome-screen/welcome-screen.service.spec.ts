import {
  BadRequestException,
  ConflictException,
  NotFoundException,
} from '@nestjs/common';
import { AppConfigStatus, WelcomeComponentType } from '@prisma/client';
import { WelcomeScreenService } from './welcome-screen.service';
import { WelcomeComponentsService } from './welcome-components.service';

describe('WelcomeScreenService & WelcomeComponentsService', () => {
  let prisma: any;
  let redis: any;
  let securityAudit: any;
  let screenService: WelcomeScreenService;
  let componentsService: WelcomeComponentsService;

  const baseScreen = {
    id: '11111111-1111-4111-8111-111111111111',
    slug: 'default',
    tenantId: null,
    nameAr: 'الشاشة الترحيبية',
    nameEn: 'Welcome Screen',
    activeVersionId: '22222222-2222-4222-8222-222222222222',
  };

  const makeComponent = (overrides: Record<string, any> = {}) => ({
    id: '33333333-3333-4333-8333-333333333333',
    versionId: '22222222-2222-4222-8222-222222222222',
    stableKey: 'hero-main',
    type: WelcomeComponentType.HERO_BANNER,
    sortOrder: 0,
    isEnabled: true,
    isVisible: true,
    titleAr: 'مرحباً',
    titleEn: 'Welcome',
    subtitleAr: null,
    subtitleEn: null,
    bodyAr: null,
    bodyEn: null,
    ctaLabelAr: 'ابدأ',
    ctaLabelEn: 'Start',
    navigationTarget: '/sign-up',
    navigationType: 'route',
    styleConfig: {},
    contentConfig: {},
    startsAt: null,
    endsAt: null,
    revision: 1,
    media: [],
    updatedAt: new Date('2026-12-14T10:00:00Z'),
    ...overrides,
  });

  beforeEach(() => {
    prisma = {
      welcomeScreen: {
        findFirst: jest.fn().mockResolvedValue(baseScreen),
        create: jest.fn(),
        update: jest.fn(),
      },
      welcomeScreenVersion: {
        findFirst: jest.fn(),
        findUnique: jest.fn(),
        findMany: jest.fn(),
        create: jest.fn(),
        update: jest.fn(),
        updateMany: jest.fn(),
      },
      welcomeComponent: {
        findUnique: jest.fn(),
        findMany: jest.fn().mockResolvedValue([]),
        create: jest.fn(),
        update: jest.fn(),
        delete: jest.fn(),
      },
      welcomeComponentMedia: {
        deleteMany: jest.fn(),
        create: jest.fn(),
        findFirst: jest.fn(),
        delete: jest.fn(),
      },
      $transaction: jest.fn(async (arg: any) => {
        if (typeof arg === 'function') {
          return arg(prisma);
        }
        return Promise.all(arg);
      }),
    };

    redis = {
      get: jest.fn().mockResolvedValue(null),
      set: jest.fn().mockResolvedValue('OK'),
      del: jest.fn().mockResolvedValue(1),
    };

    securityAudit = {
      logEvent: jest.fn().mockResolvedValue(undefined),
    };

    screenService = new WelcomeScreenService(prisma, securityAudit, redis);
    componentsService = new WelcomeComponentsService(
      prisma,
      screenService,
      securityAudit,
    );
  });

  describe('Public published retrieval', () => {
    it('returns only enabled, visible, in-schedule published components and caches in Redis', async () => {
      const activeComp = makeComponent({ id: 'c-active', stableKey: 'hero' });
      const disabledComp = makeComponent({
        id: 'c-disabled',
        stableKey: 'off',
        isEnabled: false,
      });
      const hiddenComp = makeComponent({
        id: 'c-hidden',
        stableKey: 'hidden',
        isVisible: false,
      });
      const futureComp = makeComponent({
        id: 'c-future',
        stableKey: 'future',
        startsAt: new Date(Date.now() + 3_600_000),
      });
      const expiredComp = makeComponent({
        id: 'c-expired',
        stableKey: 'expired',
        endsAt: new Date(Date.now() - 3_600_000),
      });

      prisma.welcomeScreenVersion.findFirst.mockResolvedValue({
        id: baseScreen.activeVersionId,
        screenId: baseScreen.id,
        version: 2,
        status: AppConfigStatus.PUBLISHED,
        etag: 'etag-v2',
        publishedAt: new Date('2026-12-14T10:00:00Z'),
        components: [
          activeComp,
          disabledComp,
          hiddenComp,
          futureComp,
          expiredComp,
        ],
      });

      const res = await screenService.getPublishedScreen({});
      expect(res.version).toBe(2);
      expect(res.etag).toBe('etag-v2');
      expect(res.components).toHaveLength(1);
      expect(res.components[0].id).toBe('c-active');
      expect(redis.set).toHaveBeenCalledTimes(1);
    });

    it('throws NotFoundException when requesting a disabled component publicly', async () => {
      prisma.welcomeScreenVersion.findFirst.mockResolvedValue({
        id: baseScreen.activeVersionId,
        screenId: baseScreen.id,
        version: 2,
        status: AppConfigStatus.PUBLISHED,
        etag: 'etag-v2',
        publishedAt: new Date(),
        components: [makeComponent({ id: 'c-1', isEnabled: false })],
      });

      await expect(
        screenService.getPublishedComponent('c-1'),
      ).rejects.toThrow(NotFoundException);
    });
  });

  describe('Atomic publishing', () => {
    it('rejects publishing when draft has zero active components', async () => {
      prisma.welcomeScreenVersion.findFirst.mockResolvedValue({
        id: 'draft-id',
        screenId: baseScreen.id,
        version: 3,
        status: AppConfigStatus.DRAFT,
        etag: 'draft-etag',
        components: [makeComponent({ isEnabled: false })],
      });

      await expect(
        screenService.publishDraft({}, 'staff-1'),
      ).rejects.toThrow(BadRequestException);
    });

    it('atomically archives previous published version, publishes draft, invalidates cache, and logs audit', async () => {
      const comp = makeComponent();
      const draft = {
        id: 'draft-id',
        screenId: baseScreen.id,
        version: 3,
        status: AppConfigStatus.DRAFT,
        etag: 'draft-etag',
        changeNote: 'v3',
        components: [comp],
      };
      prisma.welcomeScreenVersion.findFirst.mockResolvedValue(draft);
      prisma.welcomeScreenVersion.update.mockResolvedValue({
        ...draft,
        status: AppConfigStatus.PUBLISHED,
        publishedAt: new Date(),
      });
      prisma.welcomeScreen.update.mockResolvedValue(baseScreen);

      const res = await screenService.publishDraft(
        { changeNote: 'Launch v3' },
        'staff-1',
      );

      expect(prisma.$transaction).toHaveBeenCalledTimes(1);
      expect(prisma.welcomeScreenVersion.updateMany).toHaveBeenCalledWith({
        where: { screenId: baseScreen.id, status: AppConfigStatus.PUBLISHED },
        data: { status: AppConfigStatus.ARCHIVED },
      });
      expect(redis.del).toHaveBeenCalledWith(
        'cms:welcome:published:global:default',
      );
      expect(securityAudit.logEvent).toHaveBeenCalledWith(
        expect.objectContaining({ action: 'WELCOME_SCREEN_PUBLISHED' }),
      );
      expect(res.status).toBe(AppConfigStatus.PUBLISHED);
      expect(res.version).toBe(3);
    });
  });

  describe('Component CRUD, validation, concurrency & tenant isolation', () => {
    it('rejects unsafe javascript: navigation URLs', async () => {
      prisma.welcomeScreenVersion.findFirst.mockResolvedValue({
        id: 'draft-id',
        screenId: baseScreen.id,
        version: 2,
        status: AppConfigStatus.DRAFT,
        components: [],
      });

      await expect(
        componentsService.createComponent(
          {
            type: WelcomeComponentType.HERO_BANNER,
            navigationType: 'url',
            navigationTarget: 'javascript:alert(1)',
          },
          'staff-1',
        ),
      ).rejects.toThrow(BadRequestException);
    });

    it('rejects invalid hex color in styleConfig', async () => {
      prisma.welcomeScreenVersion.findFirst.mockResolvedValue({
        id: 'draft-id',
        screenId: baseScreen.id,
        version: 2,
        status: AppConfigStatus.DRAFT,
        components: [],
      });

      await expect(
        componentsService.createComponent(
          {
            type: WelcomeComponentType.HEADER,
            styleConfig: { backgroundColor: 'red; drop table' },
          },
          'staff-1',
        ),
      ).rejects.toThrow(BadRequestException);
    });

    it('rejects schedule where endsAt <= startsAt', async () => {
      prisma.welcomeScreenVersion.findFirst.mockResolvedValue({
        id: 'draft-id',
        screenId: baseScreen.id,
        version: 2,
        status: AppConfigStatus.DRAFT,
        components: [],
      });

      await expect(
        componentsService.createComponent(
          {
            type: WelcomeComponentType.ANNOUNCEMENT,
            startsAt: '2026-12-20T00:00:00Z',
            endsAt: '2026-12-19T00:00:00Z',
          },
          'staff-1',
        ),
      ).rejects.toThrow(BadRequestException);
    });

    it('enforces optimistic concurrency revision check on update', async () => {
      prisma.welcomeComponent.findUnique.mockResolvedValue({
        ...makeComponent({ revision: 4 }),
        screenVersion: {
          id: 'draft-id',
          status: AppConfigStatus.DRAFT,
          screen: baseScreen,
        },
      });

      await expect(
        componentsService.updateComponent(
          '33333333-3333-4333-8333-333333333333',
          { expectedRevision: 3, titleEn: 'Stale Edit' },
          'staff-1',
        ),
      ).rejects.toThrow(ConflictException);
    });

    it('enforces tenant isolation when reading or updating a component', async () => {
      prisma.welcomeComponent.findUnique.mockResolvedValue({
        ...makeComponent(),
        screenVersion: {
          id: 'draft-id',
          status: AppConfigStatus.DRAFT,
          screen: { ...baseScreen, tenantId: 'tenant-A' },
        },
      });

      await expect(
        componentsService.getComponentById(
          '33333333-3333-4333-8333-333333333333',
          'tenant-B',
        ),
      ).rejects.toThrow(NotFoundException);

      await expect(
        componentsService.updateComponent(
          '33333333-3333-4333-8333-333333333333',
          { titleEn: 'Hijack' },
          'staff-1',
          'tenant-B',
        ),
      ).rejects.toThrow(NotFoundException);
    });

    it('rejects reordering components that do not belong to the current draft', async () => {
      prisma.welcomeScreenVersion.findFirst.mockResolvedValue({
        id: 'draft-id',
        screenId: baseScreen.id,
        version: 2,
        status: AppConfigStatus.DRAFT,
        components: [makeComponent({ id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa' })],
      });

      await expect(
        componentsService.reorderComponents(
          { componentIds: ['bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'] },
          'staff-1',
        ),
      ).rejects.toThrow(BadRequestException);
    });

    it('rejects unsafe media URL on attachMedia', async () => {
      await expect(
        componentsService.attachMedia(
          '33333333-3333-4333-8333-333333333333',
          { url: 'javascript:alert(1)' },
          'staff-1',
        ),
      ).rejects.toThrow(BadRequestException);
    });
  });
});
