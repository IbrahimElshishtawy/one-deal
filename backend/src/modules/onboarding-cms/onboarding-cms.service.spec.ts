import { BadRequestException } from '@nestjs/common';
import { AppConfigStatus } from '@prisma/client';
import {
  ONBOARDING_PUBLISHED_CACHE_KEY,
  OnboardingCmsService,
} from './onboarding-cms.service';

describe('OnboardingCmsService', () => {
  const makeService = () => {
    const publishedVersion = {
      id: 'ver-1',
      version: 1,
      status: AppConfigStatus.PUBLISHED,
      etag: 'abc123',
      publishedAt: new Date(),
      slides: [
        {
          id: 's1',
          sortOrder: 0,
          isEnabled: true,
          titleAr: 'مرحباً',
          titleEn: 'Welcome',
          descriptionAr: 'وصف',
          descriptionEn: 'Desc',
          ctaLabelAr: 'التالي',
          ctaLabelEn: 'Next',
          ctaAction: 'next',
          ctaRoute: null,
          showSkip: true,
          imageUrl: 'https://cdn.example/1.jpg',
          startsAt: null,
          endsAt: null,
        },
        {
          id: 's2',
          sortOrder: 1,
          isEnabled: false,
          titleAr: 'مخفي',
          titleEn: 'Disabled',
          descriptionAr: 'وصف',
          descriptionEn: 'Desc',
          ctaLabelAr: 'التالي',
          ctaLabelEn: 'Next',
          ctaAction: 'next',
          ctaRoute: null,
          showSkip: true,
          imageUrl: 'https://cdn.example/2.jpg',
          startsAt: null,
          endsAt: null,
        },
      ],
    };

    const prisma: any = {
      onboardingVersion: {
        findFirst: jest.fn().mockResolvedValue(publishedVersion),
        findUnique: jest.fn().mockResolvedValue(publishedVersion),
        findMany: jest.fn().mockResolvedValue([publishedVersion]),
        updateMany: jest.fn().mockResolvedValue({ count: 1 }),
        update: jest.fn().mockResolvedValue(publishedVersion),
        create: jest.fn().mockResolvedValue({
          ...publishedVersion,
          id: 'ver-2',
          version: 2,
        }),
      },
      onboardingSlide: {
        create: jest.fn(),
        update: jest.fn(),
        delete: jest.fn(),
        findUnique: jest.fn(),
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
      service: new OnboardingCmsService(prisma, audit, redis),
      prisma,
      redis,
      audit,
    };
  };

  it('filters out disabled slides in getPublishedOnboarding and caches result', async () => {
    const { service, redis } = makeService();
    const res = await service.getPublishedOnboarding();
    expect(res.slides).toHaveLength(1);
    expect(res.slides[0].id).toBe('s1');
    expect(redis.set).toHaveBeenCalledWith(
      ONBOARDING_PUBLISHED_CACHE_KEY,
      expect.any(String),
      expect.any(Number),
    );
  });

  it('publishes draft atomically and invalidates Redis cache', async () => {
    const { service, prisma, redis, audit } = makeService();
    prisma.onboardingVersion.findFirst.mockResolvedValueOnce({
      id: 'draft-2',
      version: 2,
      status: AppConfigStatus.DRAFT,
      slides: [{ id: 's1', titleEn: 'Slide 1' }],
    });

    await service.publishDraft({ changeNote: 'Spring campaign' }, 'staff-1');

    expect(prisma.$transaction).toHaveBeenCalled();
    expect(redis.del).toHaveBeenCalledWith(ONBOARDING_PUBLISHED_CACHE_KEY);
    expect(audit.logEvent).toHaveBeenCalledWith(
      expect.objectContaining({ action: 'ONBOARDING_VERSION_PUBLISHED' }),
    );
  });

  it('rejects publishing a draft with zero slides', async () => {
    const { service, prisma } = makeService();
    prisma.onboardingVersion.findFirst.mockResolvedValueOnce({
      id: 'draft-empty',
      version: 2,
      status: AppConfigStatus.DRAFT,
      slides: [],
    });

    await expect(service.publishDraft({}, 'staff-1')).rejects.toThrow(
      BadRequestException,
    );
  });

  it('rolls back to an older version and invalidates cache', async () => {
    const { service, redis, audit } = makeService();
    const rolled = await service.rollbackToVersion('ver-1', 'staff-1');
    expect(rolled.version).toBe(2);
    expect(redis.del).toHaveBeenCalledWith(ONBOARDING_PUBLISHED_CACHE_KEY);
    expect(audit.logEvent).toHaveBeenCalledWith(
      expect.objectContaining({ action: 'ONBOARDING_VERSION_ROLLED_BACK' }),
    );
  });
});
