import {
  BadRequestException,
  Injectable,
  Logger,
  NotFoundException,
  Optional,
} from '@nestjs/common';
import * as crypto from 'crypto';
import { AppConfigStatus } from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import { RedisService } from '../../core/redis/redis.service';
import { SecurityAuditService } from '../../core/security/security-audit.service';
import {
  CreateOnboardingSlideDto,
  PublishOnboardingDto,
  ReorderOnboardingSlidesDto,
  UpdateOnboardingSlideDto,
} from './dto/onboarding-cms.dto';

export const ONBOARDING_PUBLISHED_CACHE_KEY = 'cms:onboarding:published';
const ONBOARDING_CACHE_TTL_SEC = 300;

const DEFAULT_ONBOARDING_SLIDES = [
  {
    sortOrder: 0,
    isEnabled: true,
    titleAr: 'عقارات وسيارات موثّقة في مكان واحد',
    titleEn: 'Verified Real Estate & Cars in One Place',
    descriptionAr:
      'تصفح آلاف الشقق، الفلل، والأراضي والسيارات المضمونة مع معاينات مباشرة وتواصل فوري مع البائعين.',
    descriptionEn:
      'Explore thousands of verified apartments, villas, land, and cars with live viewings and direct seller chat.',
    ctaLabelAr: 'التالي',
    ctaLabelEn: 'Next',
    ctaAction: 'next',
    ctaRoute: null,
    showSkip: true,
    imageUrl:
      'https://images.unsplash.com/photo-1600585154340-be6161a56a0c?auto=format&fit=crop&w=1200&q=80',
    imageFit: 'cover',
    imageAlignment: 'center',
    overlayColor: '#0B1B34',
    overlayOpacity: 0.56,
  },
  {
    sortOrder: 1,
    isEnabled: true,
    titleAr: 'خدمات هندسية ومواد بناء باحترافية',
    titleEn: 'Engineering Services & Building Materials',
    descriptionAr:
      'احصل على عروض أسعار فورية لمواد البناء والتشطيبات وتواصل مع أفضل الفنيين والمهندسين المعتمدين.',
    descriptionEn:
      'Request instant quotes for construction supplies and connect with certified engineers and home service experts.',
    ctaLabelAr: 'التالي',
    ctaLabelEn: 'Next',
    ctaAction: 'next',
    ctaRoute: null,
    showSkip: true,
    imageUrl:
      'https://images.unsplash.com/photo-1504307651254-35680f356dfd?auto=format&fit=crop&w=1200&q=80',
    imageFit: 'cover',
    imageAlignment: 'center',
    overlayColor: '#0F2A56',
    overlayOpacity: 0.58,
  },
  {
    sortOrder: 2,
    isEnabled: true,
    titleAr: 'أجهزة منزلية، أثاث، وأزياء عصرية',
    titleEn: 'Appliances, Furniture & Modern Fashion',
    descriptionAr:
      'كل ما تحتاجه لمنزلك وأناقتك بأفضل الأسعار في مصر — ابدأ الآن واكتشف صفقات ديل ون الحصرية.',
    descriptionEn:
      'Everything for your home and lifestyle at the best prices in Egypt — get started with Deal One today.',
    ctaLabelAr: 'ابدأ الآن',
    ctaLabelEn: 'Get Started',
    ctaAction: 'get_started',
    ctaRoute: '/sign-up',
    showSkip: false,
    imageUrl:
      'https://images.unsplash.com/photo-1616486338812-3dadae4b4ace?auto=format&fit=crop&w=1200&q=80',
    imageFit: 'cover',
    imageAlignment: 'center',
    overlayColor: '#0B1B34',
    overlayOpacity: 0.54,
  },
];

@Injectable()
export class OnboardingCmsService {
  private readonly logger = new Logger(OnboardingCmsService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly securityAudit: SecurityAuditService,
    @Optional() private readonly redis?: RedisService,
  ) {}

  private computeEtag(payload: unknown): string {
    return crypto
      .createHash('sha256')
      .update(JSON.stringify(payload))
      .digest('hex')
      .slice(0, 32);
  }

  private async ensureSeededPublishedVersion() {
    const existing = await this.prisma.onboardingVersion.findFirst({
      where: { status: AppConfigStatus.PUBLISHED },
      include: { slides: { orderBy: { sortOrder: 'asc' } } },
    });
    if (existing) return existing;

    const anyVersion = await this.prisma.onboardingVersion.findFirst({
      orderBy: { version: 'desc' },
    });
    if (anyVersion) {
      // Versions exist, none currently published (admin intentionally unpublished)
      return null;
    }

    const etag = this.computeEtag(DEFAULT_ONBOARDING_SLIDES);
    return this.prisma.onboardingVersion.create({
      data: {
        version: 1,
        status: AppConfigStatus.PUBLISHED,
        etag,
        changeNote: 'Initial Deal One onboarding release',
        publishedAt: new Date(),
        slides: {
          create: DEFAULT_ONBOARDING_SLIDES,
        },
      },
      include: { slides: { orderBy: { sortOrder: 'asc' } } },
    });
  }

  async getPublishedOnboarding() {
    if (this.redis) {
      const cached = await this.redis.get(ONBOARDING_PUBLISHED_CACHE_KEY);
      if (cached) {
        try {
          return JSON.parse(cached);
        } catch {
          // fall through
        }
      }
    }

    const version = await this.ensureSeededPublishedVersion();
    const now = new Date();

    const activeSlides = (version?.slides ?? []).filter((slide) => {
      if (!slide.isEnabled) return false;
      if (slide.startsAt && slide.startsAt > now) return false;
      if (slide.endsAt && slide.endsAt < now) return false;
      return true;
    });

    const response = {
      version: version?.version ?? 0,
      etag: version?.etag ?? 'empty',
      publishedAt: version?.publishedAt?.toISOString() ?? null,
      slides: activeSlides,
    };

    if (this.redis) {
      await this.redis.set(
        ONBOARDING_PUBLISHED_CACHE_KEY,
        JSON.stringify(response),
        ONBOARDING_CACHE_TTL_SEC,
      );
    }

    return response;
  }

  async listVersions() {
    await this.ensureSeededPublishedVersion();
    return this.prisma.onboardingVersion.findMany({
      orderBy: { version: 'desc' },
      include: {
        _count: { select: { slides: true } },
      },
    });
  }

  async getVersionById(versionId: string) {
    const version = await this.prisma.onboardingVersion.findUnique({
      where: { id: versionId },
      include: { slides: { orderBy: { sortOrder: 'asc' } } },
    });
    if (!version) {
      throw new NotFoundException('Onboarding version not found.');
    }
    return version;
  }

  async getOrCreateDraft(staffId: string) {
    await this.ensureSeededPublishedVersion();
    const existingDraft = await this.prisma.onboardingVersion.findFirst({
      where: { status: AppConfigStatus.DRAFT },
      orderBy: { version: 'desc' },
      include: { slides: { orderBy: { sortOrder: 'asc' } } },
    });
    if (existingDraft) return existingDraft;

    const latest = await this.prisma.onboardingVersion.findFirst({
      orderBy: { version: 'desc' },
      include: { slides: { orderBy: { sortOrder: 'asc' } } },
    });
    const nextVersion = (latest?.version ?? 0) + 1;
    const sourceSlides = latest?.slides ?? [];

    return this.prisma.onboardingVersion.create({
      data: {
        version: nextVersion,
        status: AppConfigStatus.DRAFT,
        etag: this.computeEtag({ nextVersion, count: sourceSlides.length }),
        createdByStaffId: staffId,
        slides: {
          create: sourceSlides.map((s, idx) => ({
            sortOrder: idx,
            isEnabled: s.isEnabled,
            titleAr: s.titleAr,
            titleEn: s.titleEn,
            descriptionAr: s.descriptionAr,
            descriptionEn: s.descriptionEn,
            ctaLabelAr: s.ctaLabelAr,
            ctaLabelEn: s.ctaLabelEn,
            ctaAction: s.ctaAction,
            ctaRoute: s.ctaRoute,
            showSkip: s.showSkip,
            imageUrl: s.imageUrl,
            imageStorageKey: s.imageStorageKey,
            imageFit: s.imageFit,
            imageAlignment: s.imageAlignment,
            overlayColor: s.overlayColor,
            overlayOpacity: s.overlayOpacity,
            startsAt: s.startsAt,
            endsAt: s.endsAt,
          })),
        },
      },
      include: { slides: { orderBy: { sortOrder: 'asc' } } },
    });
  }

  async createSlide(dto: CreateOnboardingSlideDto, staffId: string) {
    const draft = await this.getOrCreateDraft(staffId);
    const nextOrder =
      dto.sortOrder !== undefined ? dto.sortOrder : draft.slides.length;

    const slide = await this.prisma.onboardingSlide.create({
      data: {
        versionId: draft.id,
        sortOrder: nextOrder,
        isEnabled: dto.isEnabled ?? true,
        titleAr: dto.titleAr,
        titleEn: dto.titleEn,
        descriptionAr: dto.descriptionAr,
        descriptionEn: dto.descriptionEn,
        ctaLabelAr: dto.ctaLabelAr ?? 'التالي',
        ctaLabelEn: dto.ctaLabelEn ?? 'Next',
        ctaAction: dto.ctaAction ?? 'next',
        ctaRoute: dto.ctaRoute ?? null,
        showSkip: dto.showSkip ?? true,
        imageUrl: dto.imageUrl,
        imageStorageKey: dto.imageStorageKey ?? null,
        imageFit: dto.imageFit ?? 'cover',
        imageAlignment: dto.imageAlignment ?? 'center',
        overlayColor: dto.overlayColor ?? '#0B1B34',
        overlayOpacity: dto.overlayOpacity ?? 0.55,
        startsAt: dto.startsAt ? new Date(dto.startsAt) : null,
        endsAt: dto.endsAt ? new Date(dto.endsAt) : null,
      },
    });

    await this.securityAudit.logEvent({
      action: 'ONBOARDING_SLIDE_CREATED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'OnboardingSlide',
      targetId: slide.id,
      metadata: { versionId: draft.id, titleEn: slide.titleEn },
    });

    return slide;
  }

  async updateSlide(
    slideId: string,
    dto: UpdateOnboardingSlideDto,
    staffId: string,
  ) {
    const existing = await this.prisma.onboardingSlide.findUnique({
      where: { id: slideId },
      include: { version: true },
    });
    if (!existing) {
      throw new NotFoundException('Onboarding slide not found.');
    }
    if (existing.version.status !== AppConfigStatus.DRAFT) {
      throw new BadRequestException(
        'Only slides in a DRAFT onboarding version can be edited.',
      );
    }

    const updated = await this.prisma.onboardingSlide.update({
      where: { id: slideId },
      data: {
        ...(dto.titleAr !== undefined ? { titleAr: dto.titleAr } : {}),
        ...(dto.titleEn !== undefined ? { titleEn: dto.titleEn } : {}),
        ...(dto.descriptionAr !== undefined
          ? { descriptionAr: dto.descriptionAr }
          : {}),
        ...(dto.descriptionEn !== undefined
          ? { descriptionEn: dto.descriptionEn }
          : {}),
        ...(dto.ctaLabelAr !== undefined ? { ctaLabelAr: dto.ctaLabelAr } : {}),
        ...(dto.ctaLabelEn !== undefined ? { ctaLabelEn: dto.ctaLabelEn } : {}),
        ...(dto.ctaAction !== undefined ? { ctaAction: dto.ctaAction } : {}),
        ...(dto.ctaRoute !== undefined ? { ctaRoute: dto.ctaRoute } : {}),
        ...(dto.showSkip !== undefined ? { showSkip: dto.showSkip } : {}),
        ...(dto.imageUrl !== undefined ? { imageUrl: dto.imageUrl } : {}),
        ...(dto.imageStorageKey !== undefined
          ? { imageStorageKey: dto.imageStorageKey }
          : {}),
        ...(dto.imageFit !== undefined ? { imageFit: dto.imageFit } : {}),
        ...(dto.imageAlignment !== undefined
          ? { imageAlignment: dto.imageAlignment }
          : {}),
        ...(dto.overlayColor !== undefined
          ? { overlayColor: dto.overlayColor }
          : {}),
        ...(dto.overlayOpacity !== undefined
          ? { overlayOpacity: dto.overlayOpacity }
          : {}),
        ...(dto.isEnabled !== undefined ? { isEnabled: dto.isEnabled } : {}),
        ...(dto.sortOrder !== undefined ? { sortOrder: dto.sortOrder } : {}),
        ...(dto.startsAt !== undefined
          ? { startsAt: dto.startsAt ? new Date(dto.startsAt) : null }
          : {}),
        ...(dto.endsAt !== undefined
          ? { endsAt: dto.endsAt ? new Date(dto.endsAt) : null }
          : {}),
      },
    });

    await this.securityAudit.logEvent({
      action: 'ONBOARDING_SLIDE_UPDATED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'OnboardingSlide',
      targetId: slideId,
      metadata: { versionId: existing.versionId },
    });

    return updated;
  }

  async deleteSlide(slideId: string, staffId: string) {
    const existing = await this.prisma.onboardingSlide.findUnique({
      where: { id: slideId },
      include: { version: true },
    });
    if (!existing) {
      throw new NotFoundException('Onboarding slide not found.');
    }
    if (existing.version.status !== AppConfigStatus.DRAFT) {
      throw new BadRequestException(
        'Only slides in a DRAFT onboarding version can be deleted.',
      );
    }

    await this.prisma.onboardingSlide.delete({ where: { id: slideId } });

    await this.securityAudit.logEvent({
      action: 'ONBOARDING_SLIDE_DELETED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'OnboardingSlide',
      targetId: slideId,
      metadata: { versionId: existing.versionId, titleEn: existing.titleEn },
    });

    return { deleted: true, id: slideId };
  }

  async reorderDraftSlides(dto: ReorderOnboardingSlidesDto, staffId: string) {
    const draft = await this.getOrCreateDraft(staffId);
    const validIds = new Set(draft.slides.map((s) => s.id));
    for (const id of dto.slideIds) {
      if (!validIds.has(id)) {
        throw new BadRequestException(
          `Slide ${id} does not belong to the active onboarding draft.`,
        );
      }
    }

    await this.prisma.$transaction(
      dto.slideIds.map((id, index) =>
        this.prisma.onboardingSlide.update({
          where: { id },
          data: { sortOrder: index },
        }),
      ),
    );

    await this.securityAudit.logEvent({
      action: 'ONBOARDING_SLIDES_REORDERED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'OnboardingVersion',
      targetId: draft.id,
      metadata: { slideIds: dto.slideIds },
    });

    return this.getVersionById(draft.id);
  }

  async publishDraft(dto: PublishOnboardingDto, staffId: string) {
    const draft = await this.prisma.onboardingVersion.findFirst({
      where: { status: AppConfigStatus.DRAFT },
      orderBy: { version: 'desc' },
      include: { slides: { orderBy: { sortOrder: 'asc' } } },
    });
    if (!draft) {
      throw new NotFoundException('No active onboarding draft to publish.');
    }
    if (draft.slides.length === 0) {
      throw new BadRequestException(
        'Cannot publish an onboarding version with zero slides.',
      );
    }

    const etag = this.computeEtag({
      version: draft.version,
      slides: draft.slides,
    });

    const published = await this.prisma.$transaction(async (tx) => {
      await tx.onboardingVersion.updateMany({
        where: { status: AppConfigStatus.PUBLISHED },
        data: { status: AppConfigStatus.ARCHIVED },
      });

      return tx.onboardingVersion.update({
        where: { id: draft.id },
        data: {
          status: AppConfigStatus.PUBLISHED,
          etag,
          changeNote: dto.changeNote ?? draft.changeNote,
          publishedByStaffId: staffId,
          publishedAt: new Date(),
        },
        include: { slides: { orderBy: { sortOrder: 'asc' } } },
      });
    });

    await this.invalidateCache();

    await this.securityAudit.logEvent({
      action: 'ONBOARDING_VERSION_PUBLISHED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'OnboardingVersion',
      targetId: published.id,
      metadata: {
        version: published.version,
        slideCount: published.slides.length,
        changeNote: published.changeNote,
      },
    });

    this.logger.log(
      `Published onboarding v${published.version} (${published.slides.length} slides)`,
    );
    return published;
  }

  async unpublishVersion(versionId: string, staffId: string) {
    const version = await this.prisma.onboardingVersion.findUnique({
      where: { id: versionId },
    });
    if (!version) {
      throw new NotFoundException('Onboarding version not found.');
    }

    const updated = await this.prisma.onboardingVersion.update({
      where: { id: versionId },
      data: { status: AppConfigStatus.ARCHIVED },
    });

    await this.invalidateCache();

    await this.securityAudit.logEvent({
      action: 'ONBOARDING_VERSION_UNPUBLISHED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'OnboardingVersion',
      targetId: versionId,
      metadata: { version: version.version },
    });

    return updated;
  }

  async rollbackToVersion(versionId: string, staffId: string) {
    const target = await this.getVersionById(versionId);
    const latest = await this.prisma.onboardingVersion.findFirst({
      orderBy: { version: 'desc' },
    });
    const nextVersion = (latest?.version ?? 0) + 1;
    const etag = this.computeEtag({
      version: nextVersion,
      rolledBackFrom: target.version,
      slides: target.slides,
    });

    const published = await this.prisma.$transaction(async (tx) => {
      await tx.onboardingVersion.updateMany({
        where: { status: AppConfigStatus.PUBLISHED },
        data: { status: AppConfigStatus.ROLLED_BACK },
      });

      return tx.onboardingVersion.create({
        data: {
          version: nextVersion,
          status: AppConfigStatus.PUBLISHED,
          etag,
          changeNote: `Rolled back to v${target.version}`,
          createdByStaffId: staffId,
          publishedByStaffId: staffId,
          publishedAt: new Date(),
          rolledBackFromId: target.id,
          slides: {
            create: target.slides.map((s, idx) => ({
              sortOrder: idx,
              isEnabled: s.isEnabled,
              titleAr: s.titleAr,
              titleEn: s.titleEn,
              descriptionAr: s.descriptionAr,
              descriptionEn: s.descriptionEn,
              ctaLabelAr: s.ctaLabelAr,
              ctaLabelEn: s.ctaLabelEn,
              ctaAction: s.ctaAction,
              ctaRoute: s.ctaRoute,
              showSkip: s.showSkip,
              imageUrl: s.imageUrl,
              imageStorageKey: s.imageStorageKey,
              imageFit: s.imageFit,
              imageAlignment: s.imageAlignment,
              overlayColor: s.overlayColor,
              overlayOpacity: s.overlayOpacity,
              startsAt: s.startsAt,
              endsAt: s.endsAt,
            })),
          },
        },
        include: { slides: { orderBy: { sortOrder: 'asc' } } },
      });
    });

    await this.invalidateCache();

    await this.securityAudit.logEvent({
      action: 'ONBOARDING_VERSION_ROLLED_BACK',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'OnboardingVersion',
      targetId: published.id,
      metadata: {
        newVersion: published.version,
        rolledBackToVersion: target.version,
      },
    });

    return published;
  }

  async invalidateCache(): Promise<void> {
    if (!this.redis) return;
    await this.redis.del(ONBOARDING_PUBLISHED_CACHE_KEY);
  }
}
