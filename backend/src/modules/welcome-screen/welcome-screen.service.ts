import {
  BadRequestException,
  Injectable,
  Logger,
  NotFoundException,
  Optional,
} from '@nestjs/common';
import * as crypto from 'crypto';
import { AppConfigStatus, Prisma } from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import { RedisService } from '../../core/redis/redis.service';
import { SecurityAuditService } from '../../core/security/security-audit.service';
import {
  PublishWelcomeScreenDto,
  WelcomeScreenQueryDto,
} from './dto/welcome-screen.dto';
import { DEFAULT_WELCOME_COMPONENTS } from './welcome-screen.defaults';

const WELCOME_CACHE_TTL_SEC = 300;
const COMPONENT_INCLUDE = {
  media: { orderBy: { sortOrder: 'asc' as const } },
} satisfies Prisma.WelcomeComponentInclude;

const VERSION_INCLUDE = {
  components: {
    orderBy: { sortOrder: 'asc' as const },
    include: COMPONENT_INCLUDE,
  },
} satisfies Prisma.WelcomeScreenVersionInclude;

export type WelcomeComponentWithMedia = Prisma.WelcomeComponentGetPayload<{
  include: typeof COMPONENT_INCLUDE;
}>;

export type WelcomeVersionWithComponents =
  Prisma.WelcomeScreenVersionGetPayload<{
    include: typeof VERSION_INCLUDE;
  }>;

@Injectable()
export class WelcomeScreenService {
  private readonly logger = new Logger(WelcomeScreenService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly securityAudit: SecurityAuditService,
    @Optional() private readonly redis?: RedisService,
  ) {}

  cacheKey(slug: string, tenantId?: string | null): string {
    return `cms:welcome:published:${tenantId ?? 'global'}:${slug}`;
  }

  computeEtag(payload: unknown): string {
    return crypto
      .createHash('sha256')
      .update(JSON.stringify(payload))
      .digest('hex')
      .slice(0, 32);
  }

  async invalidatePublishedCache(slug: string, tenantId?: string | null) {
    if (!this.redis) return;
    try {
      await this.redis.del(this.cacheKey(slug, tenantId));
    } catch (error) {
      this.logger.warn(
        `Failed to invalidate welcome screen Redis cache: ${String(error)}`,
      );
    }
  }

  projectPublicComponent(component: WelcomeComponentWithMedia) {
    return {
      id: component.id,
      stableKey: component.stableKey,
      type: component.type,
      sortOrder: component.sortOrder,
      isEnabled: component.isEnabled,
      isVisible: component.isVisible,
      titleAr: component.titleAr,
      titleEn: component.titleEn,
      subtitleAr: component.subtitleAr,
      subtitleEn: component.subtitleEn,
      bodyAr: component.bodyAr,
      bodyEn: component.bodyEn,
      ctaLabelAr: component.ctaLabelAr,
      ctaLabelEn: component.ctaLabelEn,
      navigationTarget: component.navigationTarget,
      navigationType: component.navigationType,
      styleConfig: component.styleConfig ?? {},
      contentConfig: component.contentConfig ?? {},
      startsAt: component.startsAt,
      endsAt: component.endsAt,
      revision: component.revision,
      media: component.media.map((m) => ({
        id: m.id,
        slot: m.slot,
        url: m.url,
        storageKey: m.storageKey,
        altAr: m.altAr,
        altEn: m.altEn,
        contentType: m.contentType,
        sizeBytes: m.sizeBytes,
        sortOrder: m.sortOrder,
      })),
      updatedAt: component.updatedAt,
    };
  }

  private isComponentActiveAt(
    component: WelcomeComponentWithMedia,
    now: Date,
  ): boolean {
    if (!component.isEnabled || !component.isVisible) return false;
    if (component.startsAt && component.startsAt > now) return false;
    if (component.endsAt && component.endsAt < now) return false;
    return true;
  }

  async findOrCreateScreen(
    slug = 'default',
    tenantId?: string | null,
    staffId?: string,
  ) {
    const normalizedTenantId = tenantId ?? null;
    const existing = await this.prisma.welcomeScreen.findFirst({
      where: {
        slug,
        tenantId: normalizedTenantId,
      },
    });
    if (existing) return existing;

    return this.prisma.$transaction(async (tx) => {
      const recheck = await tx.welcomeScreen.findFirst({
        where: { slug, tenantId: normalizedTenantId },
      });
      if (recheck) return recheck;

      const screen = await tx.welcomeScreen.create({
        data: {
          slug,
          tenantId: normalizedTenantId,
          createdById: staffId ?? null,
          updatedById: staffId ?? null,
        },
      });

      // Seed initial published v1 for the default global screen
      if (slug === 'default' && normalizedTenantId === null) {
        const etag = this.computeEtag(DEFAULT_WELCOME_COMPONENTS);
        const publishedVersion = await tx.welcomeScreenVersion.create({
          data: {
            screenId: screen.id,
            version: 1,
            status: AppConfigStatus.PUBLISHED,
            etag,
            changeNote: 'Initial Deal One Welcome Screen release',
            publishedAt: new Date(),
            publishedById: staffId ?? null,
            createdById: staffId ?? null,
            components: {
              create: DEFAULT_WELCOME_COMPONENTS.map((comp) => ({
                stableKey: comp.stableKey,
                type: comp.type,
                sortOrder: comp.sortOrder,
                isEnabled: comp.isEnabled,
                isVisible: comp.isVisible,
                titleAr: comp.titleAr,
                titleEn: comp.titleEn,
                subtitleAr: comp.subtitleAr,
                subtitleEn: comp.subtitleEn,
                bodyAr: comp.bodyAr,
                bodyEn: comp.bodyEn,
                ctaLabelAr: comp.ctaLabelAr,
                ctaLabelEn: comp.ctaLabelEn,
                navigationTarget: comp.navigationTarget,
                navigationType: comp.navigationType,
                styleConfig: comp.styleConfig as Prisma.InputJsonValue,
                contentConfig: comp.contentConfig as Prisma.InputJsonValue,
                media: {
                  create: comp.media,
                },
              })),
            },
          },
        });

        return tx.welcomeScreen.update({
          where: { id: screen.id },
          data: { activeVersionId: publishedVersion.id },
        });
      }

      return screen;
    });
  }

  async getOrCreateDraftVersion(
    slug = 'default',
    tenantId?: string | null,
    staffId?: string,
  ): Promise<{
    screen: Awaited<ReturnType<WelcomeScreenService['findOrCreateScreen']>>;
    draft: WelcomeVersionWithComponents;
  }> {
    const screen = await this.findOrCreateScreen(slug, tenantId, staffId);

    const existingDraft = await this.prisma.welcomeScreenVersion.findFirst({
      where: { screenId: screen.id, status: AppConfigStatus.DRAFT },
      include: VERSION_INCLUDE,
      orderBy: { version: 'desc' },
    });
    if (existingDraft) {
      return { screen, draft: existingDraft };
    }

    const latestPublished = await this.prisma.welcomeScreenVersion.findFirst({
      where: { screenId: screen.id, status: AppConfigStatus.PUBLISHED },
      include: VERSION_INCLUDE,
      orderBy: { version: 'desc' },
    });

    const latestVersion = await this.prisma.welcomeScreenVersion.findFirst({
      where: { screenId: screen.id },
      orderBy: { version: 'desc' },
      select: { version: true },
    });

    const nextVersionNumber = (latestVersion?.version ?? 0) + 1;

    const draft = await this.prisma.welcomeScreenVersion.create({
      data: {
        screenId: screen.id,
        version: nextVersionNumber,
        status: AppConfigStatus.DRAFT,
        etag: this.computeEtag({
          screenId: screen.id,
          version: nextVersionNumber,
        }),
        changeNote: latestPublished
          ? `Draft cloned from v${latestPublished.version}`
          : 'Initial draft',
        createdById: staffId ?? null,
        components: {
          create: (latestPublished?.components ?? []).map((comp) => ({
            stableKey: comp.stableKey,
            type: comp.type,
            sortOrder: comp.sortOrder,
            isEnabled: comp.isEnabled,
            isVisible: comp.isVisible,
            titleAr: comp.titleAr,
            titleEn: comp.titleEn,
            subtitleAr: comp.subtitleAr,
            subtitleEn: comp.subtitleEn,
            bodyAr: comp.bodyAr,
            bodyEn: comp.bodyEn,
            ctaLabelAr: comp.ctaLabelAr,
            ctaLabelEn: comp.ctaLabelEn,
            navigationTarget: comp.navigationTarget,
            navigationType: comp.navigationType,
            styleConfig: (comp.styleConfig ?? {}) as Prisma.InputJsonValue,
            contentConfig: (comp.contentConfig ?? {}) as Prisma.InputJsonValue,
            startsAt: comp.startsAt,
            endsAt: comp.endsAt,
            media: {
              create: comp.media.map((m) => ({
                slot: m.slot,
                url: m.url,
                storageKey: m.storageKey,
                altAr: m.altAr,
                altEn: m.altEn,
                contentType: m.contentType,
                sizeBytes: m.sizeBytes,
                sortOrder: m.sortOrder,
              })),
            },
          })),
        },
      },
      include: VERSION_INCLUDE,
    });

    return { screen, draft };
  }

  /**
   * Public: retrieve the active published Welcome Screen (zero draft/admin leakage).
   */
  async getPublishedScreen(query: WelcomeScreenQueryDto = {}) {
    const slug = query.slug ?? 'default';
    const tenantId = query.tenantId ?? null;
    const key = this.cacheKey(slug, tenantId);

    if (this.redis) {
      const cached = await this.redis.get(key);
      if (cached) {
        try {
          return JSON.parse(cached);
        } catch {
          // ignore corrupted cache entry
        }
      }
    }

    const screen = await this.findOrCreateScreen(slug, tenantId);
    const published = await this.prisma.welcomeScreenVersion.findFirst({
      where: { screenId: screen.id, status: AppConfigStatus.PUBLISHED },
      include: VERSION_INCLUDE,
      orderBy: { version: 'desc' },
    });

    const now = new Date();
    const activeComponents = (published?.components ?? [])
      .filter((c) => this.isComponentActiveAt(c, now))
      .map((c) => this.projectPublicComponent(c));

    const response = {
      screenId: screen.id,
      slug: screen.slug,
      tenantId: screen.tenantId,
      version: published?.version ?? 0,
      etag:
        published?.etag ||
        this.computeEtag({
          screenId: screen.id,
          version: published?.version ?? 0,
          components: activeComponents,
        }),
      publishedAt: published?.publishedAt ?? null,
      components: activeComponents,
    };

    if (this.redis) {
      await this.redis.set(
        key,
        JSON.stringify(response),
        WELCOME_CACHE_TTL_SEC,
      );
    }

    return response;
  }

  /**
   * Public: retrieve a single published, enabled, visible component by UUID or stableKey.
   */
  async getPublishedComponent(
    componentIdOrKey: string,
    query: WelcomeScreenQueryDto = {},
  ) {
    const published = await this.getPublishedScreen(query);
    const match = (published.components as Array<Record<string, unknown>>).find(
      (c) => c.id === componentIdOrKey || c.stableKey === componentIdOrKey,
    );
    if (!match) {
      throw new NotFoundException(
        `Published welcome component "${componentIdOrKey}" not found.`,
      );
    }
    return match;
  }

  /**
   * Admin: retrieve current draft + published metadata + optional pagination.
   */
  async getAdminScreen(query: WelcomeScreenQueryDto, staffId: string) {
    const slug = query.slug ?? 'default';
    const tenantId = query.tenantId ?? null;
    const { screen, draft } = await this.getOrCreateDraftVersion(
      slug,
      tenantId,
      staffId,
    );

    const published = await this.prisma.welcomeScreenVersion.findFirst({
      where: { screenId: screen.id, status: AppConfigStatus.PUBLISHED },
      select: {
        id: true,
        version: true,
        etag: true,
        publishedAt: true,
        changeNote: true,
        _count: { select: { components: true } },
      },
      orderBy: { version: 'desc' },
    });

    const allComponents = draft.components.map((c) =>
      this.projectPublicComponent(c),
    );
    const total = allComponents.length;

    let components = allComponents;
    let pagination:
      | { page: number; limit: number; total: number; totalPages: number }
      | undefined;

    if (query.page && query.limit) {
      const start = (query.page - 1) * query.limit;
      components = allComponents.slice(start, start + query.limit);
      pagination = {
        page: query.page,
        limit: query.limit,
        total,
        totalPages: Math.max(1, Math.ceil(total / query.limit)),
      };
    }

    return {
      screen: {
        id: screen.id,
        slug: screen.slug,
        tenantId: screen.tenantId,
        nameAr: screen.nameAr,
        nameEn: screen.nameEn,
        activeVersionId: screen.activeVersionId,
      },
      draft: {
        id: draft.id,
        version: draft.version,
        status: draft.status,
        etag: draft.etag,
        changeNote: draft.changeNote,
        updatedAt: draft.updatedAt,
      },
      published: published
        ? {
            id: published.id,
            version: published.version,
            etag: published.etag,
            publishedAt: published.publishedAt,
            changeNote: published.changeNote,
            componentCount: published._count.components,
          }
        : null,
      hasUnpublishedChanges: !published || draft.etag !== published.etag,
      components,
      ...(pagination ? { pagination } : {}),
    };
  }

  /**
   * Admin: preview unpublished draft in the exact public response contract.
   */
  async getAdminPreview(query: WelcomeScreenQueryDto, staffId: string) {
    const slug = query.slug ?? 'default';
    const tenantId = query.tenantId ?? null;
    const { screen, draft } = await this.getOrCreateDraftVersion(
      slug,
      tenantId,
      staffId,
    );

    const visibleComponents = draft.components
      .filter((c) => c.isEnabled && c.isVisible)
      .map((c) => this.projectPublicComponent(c));

    return {
      screenId: screen.id,
      slug: screen.slug,
      tenantId: screen.tenantId,
      version: draft.version,
      etag: draft.etag,
      isPreview: true,
      publishedAt: null,
      components: visibleComponents,
    };
  }

  /**
   * Admin: list version history for a screen.
   */
  async listVersions(query: WelcomeScreenQueryDto) {
    const slug = query.slug ?? 'default';
    const tenantId = query.tenantId ?? null;
    const screen = await this.findOrCreateScreen(slug, tenantId);

    const versions = await this.prisma.welcomeScreenVersion.findMany({
      where: { screenId: screen.id },
      orderBy: { version: 'desc' },
      select: {
        id: true,
        version: true,
        status: true,
        etag: true,
        changeNote: true,
        publishedById: true,
        publishedAt: true,
        rolledBackFromId: true,
        createdAt: true,
        updatedAt: true,
        _count: { select: { components: true } },
      },
    });

    return versions.map((v) => ({
      id: v.id,
      version: v.version,
      status: v.status,
      etag: v.etag,
      changeNote: v.changeNote,
      publishedById: v.publishedById,
      publishedAt: v.publishedAt,
      rolledBackFromId: v.rolledBackFromId,
      componentCount: v._count.components,
      createdAt: v.createdAt,
      updatedAt: v.updatedAt,
    }));
  }

  /**
   * Admin: atomically publish the current draft version.
   */
  async publishDraft(dto: PublishWelcomeScreenDto, staffId: string) {
    const slug = dto.slug ?? 'default';
    const tenantId = dto.tenantId ?? null;
    const { screen, draft } = await this.getOrCreateDraftVersion(
      slug,
      tenantId,
      staffId,
    );

    const activeCount = draft.components.filter(
      (c) => c.isEnabled && c.isVisible,
    ).length;
    if (activeCount === 0) {
      throw new BadRequestException(
        'Cannot publish an empty welcome screen. Enable at least one visible component.',
      );
    }

    const projected = draft.components.map((c) =>
      this.projectPublicComponent(c),
    );
    const etag = this.computeEtag({
      version: draft.version,
      components: projected,
    });

    const published = await this.prisma.$transaction(async (tx) => {
      await tx.welcomeScreenVersion.updateMany({
        where: {
          screenId: screen.id,
          status: AppConfigStatus.PUBLISHED,
        },
        data: { status: AppConfigStatus.ARCHIVED },
      });

      const updated = await tx.welcomeScreenVersion.update({
        where: { id: draft.id },
        data: {
          status: AppConfigStatus.PUBLISHED,
          etag,
          changeNote: dto.changeNote ?? draft.changeNote,
          publishedById: staffId,
          publishedAt: new Date(),
        },
        include: VERSION_INCLUDE,
      });

      await tx.welcomeScreen.update({
        where: { id: screen.id },
        data: {
          activeVersionId: updated.id,
          updatedById: staffId,
        },
      });

      return updated;
    });

    await this.invalidatePublishedCache(slug, tenantId);

    await this.securityAudit.logEvent({
      action: 'WELCOME_SCREEN_PUBLISHED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'WelcomeScreenVersion',
      targetId: published.id,
      metadata: {
        screenId: screen.id,
        slug,
        tenantId,
        version: published.version,
        componentCount: published.components.length,
        etag,
      },
    });

    return {
      screenId: screen.id,
      versionId: published.id,
      version: published.version,
      status: published.status,
      etag: published.etag,
      publishedAt: published.publishedAt,
      componentCount: published.components.length,
    };
  }

  /**
   * Admin: atomically rollback to a previous version.
   */
  async rollbackToVersion(versionId: string, staffId: string) {
    const target = await this.prisma.welcomeScreenVersion.findUnique({
      where: { id: versionId },
      include: {
        screen: true,
        ...VERSION_INCLUDE,
      },
    });

    if (!target) {
      throw new NotFoundException(
        `Welcome screen version "${versionId}" not found.`,
      );
    }

    const latest = await this.prisma.welcomeScreenVersion.findFirst({
      where: { screenId: target.screenId },
      orderBy: { version: 'desc' },
      select: { version: true },
    });
    const nextVersion = (latest?.version ?? 0) + 1;

    const projected = target.components.map((c) =>
      this.projectPublicComponent(c),
    );
    const etag = this.computeEtag({
      version: nextVersion,
      components: projected,
    });

    const rolledBack = await this.prisma.$transaction(async (tx) => {
      await tx.welcomeScreenVersion.updateMany({
        where: {
          screenId: target.screenId,
          status: AppConfigStatus.PUBLISHED,
        },
        data: { status: AppConfigStatus.ROLLED_BACK },
      });

      const created = await tx.welcomeScreenVersion.create({
        data: {
          screenId: target.screenId,
          version: nextVersion,
          status: AppConfigStatus.PUBLISHED,
          etag,
          changeNote: `Rolled back to v${target.version}`,
          publishedById: staffId,
          publishedAt: new Date(),
          rolledBackFromId: target.id,
          createdById: staffId,
          components: {
            create: target.components.map((comp) => ({
              stableKey: comp.stableKey,
              type: comp.type,
              sortOrder: comp.sortOrder,
              isEnabled: comp.isEnabled,
              isVisible: comp.isVisible,
              titleAr: comp.titleAr,
              titleEn: comp.titleEn,
              subtitleAr: comp.subtitleAr,
              subtitleEn: comp.subtitleEn,
              bodyAr: comp.bodyAr,
              bodyEn: comp.bodyEn,
              ctaLabelAr: comp.ctaLabelAr,
              ctaLabelEn: comp.ctaLabelEn,
              navigationTarget: comp.navigationTarget,
              navigationType: comp.navigationType,
              styleConfig: (comp.styleConfig ?? {}) as Prisma.InputJsonValue,
              contentConfig: (comp.contentConfig ??
                {}) as Prisma.InputJsonValue,
              startsAt: comp.startsAt,
              endsAt: comp.endsAt,
              media: {
                create: comp.media.map((m) => ({
                  slot: m.slot,
                  url: m.url,
                  storageKey: m.storageKey,
                  altAr: m.altAr,
                  altEn: m.altEn,
                  contentType: m.contentType,
                  sizeBytes: m.sizeBytes,
                  sortOrder: m.sortOrder,
                })),
              },
            })),
          },
        },
        include: VERSION_INCLUDE,
      });

      await tx.welcomeScreen.update({
        where: { id: target.screenId },
        data: { activeVersionId: created.id, updatedById: staffId },
      });

      return created;
    });

    await this.invalidatePublishedCache(
      target.screen.slug,
      target.screen.tenantId,
    );

    await this.securityAudit.logEvent({
      action: 'WELCOME_SCREEN_ROLLED_BACK',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'WelcomeScreenVersion',
      targetId: rolledBack.id,
      metadata: {
        screenId: target.screenId,
        rolledBackToVersion: target.version,
        newVersion: rolledBack.version,
      },
    });

    return {
      screenId: target.screenId,
      versionId: rolledBack.id,
      version: rolledBack.version,
      status: rolledBack.status,
      etag: rolledBack.etag,
      publishedAt: rolledBack.publishedAt,
    };
  }
}
