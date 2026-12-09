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
  DEFAULT_HOME_PROMO_BANNERS,
  DEFAULT_HOME_SHORTCUTS,
  DEFAULT_HOME_WIDGET_DEFINITIONS,
  DEFAULT_HOME_WIDGET_LAYOUT,
} from './home-widget-catalog.constant';
import {
  CreateHomeBannerDto,
  CreateHomeShortcutDto,
  CreateHomeWidgetDto,
  PublishHomeConfigDto,
  ReorderIdsDto,
  UpdateBannerSectionSettingsDto,
  UpdateHomeBannerDto,
  UpdateHomeShortcutDto,
  UpdateHomeWidgetDto,
} from './dto/home-cms.dto';

export const HOME_CONFIG_CACHE_KEY = 'cms:home:published';
export const HOME_SHORTCUTS_CACHE_KEY = 'cms:home:shortcuts';
export const HOME_BANNERS_CACHE_KEY = 'cms:home:banners';
const HOME_CMS_CACHE_TTL_SEC = 180;

@Injectable()
export class HomeCmsService {
  private readonly logger = new Logger(HomeCmsService.name);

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

  async ensureSeeded(): Promise<void> {
    // 1. Ensure widget definitions catalog exists
    const defCount = await this.prisma.homeWidgetDefinition.count();
    if (defCount < DEFAULT_HOME_WIDGET_DEFINITIONS.length) {
      for (const def of DEFAULT_HOME_WIDGET_DEFINITIONS) {
        await this.prisma.homeWidgetDefinition.upsert({
          where: { key: def.key },
          update: {},
          create: {
            key: def.key,
            nameAr: def.nameAr,
            nameEn: def.nameEn,
            descriptionAr: def.descriptionAr,
            descriptionEn: def.descriptionEn,
            category: def.category,
            supportedLayouts: def.supportedLayouts as Prisma.InputJsonValue,
            defaultSettings: def.defaultSettings as Prisma.InputJsonValue,
            isSystem: def.isSystem ?? false,
            allowMultiple: def.allowMultiple ?? false,
          },
        });
      }
    }

    // 2. Ensure at least one published HomePageConfig exists
    const configCount = await this.prisma.homePageConfig.count();
    if (configCount === 0) {
      await this.prisma.homePageConfig.create({
        data: {
          version: 1,
          status: AppConfigStatus.PUBLISHED,
          etag: this.computeEtag(DEFAULT_HOME_WIDGET_LAYOUT),
          changeNote: 'Initial Deal One modular Home layout',
          publishedAt: new Date(),
          widgets: {
            create: DEFAULT_HOME_WIDGET_LAYOUT.map((w) => ({
              widgetKey: w.widgetKey,
              titleAr: w.titleAr,
              titleEn: w.titleEn,
              sortOrder: w.sortOrder,
              isEnabled: w.isEnabled,
              layout: w.layout,
              itemLimit: w.itemLimit,
              audience: w.audience,
              settings: w.settings as Prisma.InputJsonValue,
            })),
          },
        },
      });
    }

    // 3. Ensure default shortcuts exist
    const shortcutCount = await this.prisma.homeShortcut.count();
    if (shortcutCount === 0) {
      await this.prisma.homeShortcut.createMany({
        data: DEFAULT_HOME_SHORTCUTS,
      });
    }

    // 4. Ensure default promo banners exist
    const bannerCount = await this.prisma.homePromoBanner.count();
    if (bannerCount === 0) {
      await this.prisma.homePromoBanner.createMany({
        data: DEFAULT_HOME_PROMO_BANNERS,
      });
    }
  }

  private isScheduleActive(
    item: { startsAt?: Date | string | null; endsAt?: Date | string | null },
    now: Date,
  ): boolean {
    if (item.startsAt && new Date(item.startsAt) > now) return false;
    if (item.endsAt && new Date(item.endsAt) < now) return false;
    return true;
  }

  // ==================== PUBLIC ENDPOINTS ====================

  async getPublishedHomeConfig() {
    if (this.redis) {
      const cached = await this.redis.get(HOME_CONFIG_CACHE_KEY);
      if (cached) {
        try {
          return JSON.parse(cached);
        } catch {
          // fall through
        }
      }
    }

    await this.ensureSeeded();
    const published = await this.prisma.homePageConfig.findFirst({
      where: { status: AppConfigStatus.PUBLISHED },
      orderBy: { version: 'desc' },
      include: {
        widgets: {
          orderBy: { sortOrder: 'asc' },
          include: { definition: true },
        },
      },
    });

    const now = new Date();
    const activeWidgets = (published?.widgets ?? []).filter(
      (w) => w.isEnabled && this.isScheduleActive(w, now),
    );
    const [shortcuts, banners] = await Promise.all([
      this.getPublicShortcuts(),
      this.getPublicBanners(),
    ]);

    const payload = {
      version: published?.version ?? 0,
      etag: published?.etag ?? 'empty',
      publishedAt: published?.publishedAt?.toISOString() ?? null,
      widgets: activeWidgets.map((w) => ({
        id: w.id,
        widgetKey: w.widgetKey,
        titleAr: w.titleAr,
        titleEn: w.titleEn,
        subtitleAr: w.subtitleAr,
        subtitleEn: w.subtitleEn,
        sortOrder: w.sortOrder,
        layout: w.layout,
        itemLimit: w.itemLimit,
        audience: w.audience,
        visibilityRules: w.visibilityRules,
        settings: w.settings,
        startsAt: w.startsAt,
        endsAt: w.endsAt,
      })),
      shortcuts,
      banners,
    };

    if (this.redis) {
      await this.redis.set(
        HOME_CONFIG_CACHE_KEY,
        JSON.stringify(payload),
        HOME_CMS_CACHE_TTL_SEC,
      );
    }

    return payload;
  }

  async getPublicShortcuts() {
    if (this.redis) {
      const cached = await this.redis.get(HOME_SHORTCUTS_CACHE_KEY);
      if (cached) {
        try {
          return JSON.parse(cached);
        } catch {
          // fall through
        }
      }
    }

    await this.ensureSeeded();
    const all = await this.prisma.homeShortcut.findMany({
      where: { isEnabled: true },
      orderBy: { sortOrder: 'asc' },
    });
    const now = new Date();
    const active = all.filter((s) => this.isScheduleActive(s, now));

    if (this.redis) {
      await this.redis.set(
        HOME_SHORTCUTS_CACHE_KEY,
        JSON.stringify(active),
        HOME_CMS_CACHE_TTL_SEC,
      );
    }

    return active;
  }

  async getPublicBanners() {
    if (this.redis) {
      const cached = await this.redis.get(HOME_BANNERS_CACHE_KEY);
      if (cached) {
        try {
          return JSON.parse(cached);
        } catch {
          // fall through
        }
      }
    }

    await this.ensureSeeded();
    const all = await this.prisma.homePromoBanner.findMany({
      where: { isEnabled: true },
      orderBy: { sortOrder: 'asc' },
    });
    const now = new Date();
    const active = all.filter((b) => this.isScheduleActive(b, now));

    if (this.redis) {
      await this.redis.set(
        HOME_BANNERS_CACHE_KEY,
        JSON.stringify(active),
        HOME_CMS_CACHE_TTL_SEC,
      );
    }

    return active;
  }

  /**
   * Independent widget data endpoint allowing any Home widget to fetch
   * its own real backend data respecting its published limit and filters.
   */
  async getPublicWidgetData(
    widgetKey: string,
    query: { governorateId?: string; cityId?: string; limit?: number },
  ) {
    const config = await this.getPublishedHomeConfig();
    const widget = (config.widgets as Array<any>).find(
      (w) => w.widgetKey === widgetKey,
    );

    if (!widget) {
      return {
        widgetKey,
        enabled: false,
        items: [],
      };
    }

    const effectiveLimit = Math.min(
      50,
      Math.max(1, query.limit ?? widget.itemLimit ?? 10),
    );

    if (widgetKey === 'quick_shortcuts') {
      const shortcuts = await this.getPublicShortcuts();
      return {
        widgetKey,
        enabled: true,
        config: widget,
        items: shortcuts.slice(0, effectiveLimit),
      };
    }

    if (widgetKey === 'promo_banners') {
      const banners = await this.getPublicBanners();
      return {
        widgetKey,
        enabled: true,
        config: widget,
        items: banners.slice(0, effectiveLimit),
      };
    }

    if (widgetKey === 'categories') {
      const categories = await this.prisma.category.findMany({
        where: { isActive: true, parentId: null },
        orderBy: { sortOrder: 'asc' },
        take: effectiveLimit,
      });
      return {
        widgetKey,
        enabled: true,
        config: widget,
        items: categories,
      };
    }

    // Listing-backed widgets: featured, recommended, popular, latest
    if (
      [
        'featured_listings',
        'recommended_listings',
        'popular_listings',
        'latest_listings',
      ].includes(widgetKey)
    ) {
      const settings = (widget.settings ?? {}) as Record<string, unknown>;
      const categorySlugs = Array.isArray(settings.categorySlugs)
        ? (settings.categorySlugs as string[]).filter(Boolean)
        : [];

      const where: Prisma.ListingWhereInput = {
        deletedAt: null,
        isAdminSuspended: false,
        moderationStatus: 'APPROVED',
        publicationStatus: 'PUBLISHED',
        availabilityStatus: 'AVAILABLE',
        ...(query.governorateId ? { governorateId: query.governorateId } : {}),
        ...(query.cityId ? { cityId: query.cityId } : {}),
        ...(categorySlugs.length > 0
          ? { category: { slug: { in: categorySlugs } } }
          : {}),
      };

      let orderBy: Prisma.ListingOrderByWithRelationInput[] = [
        { createdAt: 'desc' },
      ];
      if (widgetKey === 'featured_listings') {
        orderBy = [
          { isPinned: 'desc' },
          { priorityScore: 'desc' },
          { createdAt: 'desc' },
        ];
      } else if (widgetKey === 'popular_listings') {
        orderBy = [{ viewsCount: 'desc' }, { createdAt: 'desc' }];
      } else if (widgetKey === 'recommended_listings') {
        orderBy = [
          { priorityScore: 'desc' },
          { viewsCount: 'desc' },
          { createdAt: 'desc' },
        ];
      }

      const listings = await this.prisma.listing.findMany({
        where,
        orderBy,
        take: effectiveLimit,
        include: {
          category: { select: { id: true, slug: true, nameAr: true, nameEn: true } },
          media: {
            where: { processingStatus: 'ready' },
            orderBy: [{ isPrimary: 'desc' }, { sortOrder: 'asc' }],
            take: 1,
          },
        },
      });

      return {
        widgetKey,
        enabled: true,
        config: widget,
        items: listings,
      };
    }

    return {
      widgetKey,
      enabled: true,
      config: widget,
      items: [],
    };
  }

  // ==================== ADMIN HOME BUILDER ====================

  async listWidgetDefinitions() {
    await this.ensureSeeded();
    return this.prisma.homeWidgetDefinition.findMany({
      orderBy: [{ category: 'asc' }, { key: 'asc' }],
    });
  }

  async listVersions() {
    await this.ensureSeeded();
    return this.prisma.homePageConfig.findMany({
      orderBy: { version: 'desc' },
      include: { _count: { select: { widgets: true } } },
    });
  }

  async getVersionById(versionId: string) {
    const version = await this.prisma.homePageConfig.findUnique({
      where: { id: versionId },
      include: {
        widgets: {
          orderBy: { sortOrder: 'asc' },
          include: { definition: true },
        },
      },
    });
    if (!version) {
      throw new NotFoundException('Home configuration version not found.');
    }
    return version;
  }

  async getOrCreateDraft(staffId: string) {
    await this.ensureSeeded();
    const existingDraft = await this.prisma.homePageConfig.findFirst({
      where: { status: AppConfigStatus.DRAFT },
      orderBy: { version: 'desc' },
      include: {
        widgets: {
          orderBy: { sortOrder: 'asc' },
          include: { definition: true },
        },
      },
    });
    if (existingDraft) return existingDraft;

    const latest = await this.prisma.homePageConfig.findFirst({
      orderBy: { version: 'desc' },
      include: { widgets: { orderBy: { sortOrder: 'asc' } } },
    });
    const nextVersion = (latest?.version ?? 0) + 1;
    const sourceWidgets = latest?.widgets ?? [];

    return this.prisma.homePageConfig.create({
      data: {
        version: nextVersion,
        status: AppConfigStatus.DRAFT,
        etag: this.computeEtag({ nextVersion, count: sourceWidgets.length }),
        createdByStaffId: staffId,
        widgets: {
          create: sourceWidgets.map((w, idx) => ({
            widgetKey: w.widgetKey,
            titleAr: w.titleAr,
            titleEn: w.titleEn,
            subtitleAr: w.subtitleAr,
            subtitleEn: w.subtitleEn,
            sortOrder: idx,
            isEnabled: w.isEnabled,
            layout: w.layout,
            itemLimit: w.itemLimit,
            audience: w.audience,
            visibilityRules: (w.visibilityRules ?? {}) as Prisma.InputJsonValue,
            settings: (w.settings ?? {}) as Prisma.InputJsonValue,
            startsAt: w.startsAt,
            endsAt: w.endsAt,
          })),
        },
      },
      include: {
        widgets: {
          orderBy: { sortOrder: 'asc' },
          include: { definition: true },
        },
      },
    });
  }

  async addWidgetToDraft(dto: CreateHomeWidgetDto, staffId: string) {
    const draft = await this.getOrCreateDraft(staffId);
    const def = await this.prisma.homeWidgetDefinition.findUnique({
      where: { key: dto.widgetKey },
    });
    if (!def) {
      throw new BadRequestException(`Unknown widget key: ${dto.widgetKey}`);
    }

    if (!def.allowMultiple) {
      const duplicate = draft.widgets.find((w) => w.widgetKey === dto.widgetKey);
      if (duplicate) {
        throw new BadRequestException(
          `Widget "${dto.widgetKey}" already exists in the draft layout.`,
        );
      }
    }

    const created = await this.prisma.homeWidgetConfig.create({
      data: {
        pageConfigId: draft.id,
        widgetKey: dto.widgetKey,
        titleAr: dto.titleAr,
        titleEn: dto.titleEn,
        subtitleAr: dto.subtitleAr ?? null,
        subtitleEn: dto.subtitleEn ?? null,
        sortOrder: dto.sortOrder ?? draft.widgets.length,
        isEnabled: dto.isEnabled ?? true,
        layout: dto.layout ?? 'default',
        itemLimit: dto.itemLimit ?? 10,
        audience: dto.audience ?? 'all',
        visibilityRules: (dto.visibilityRules ?? {}) as Prisma.InputJsonValue,
        settings: (dto.settings ?? def.defaultSettings ?? {}) as Prisma.InputJsonValue,
        startsAt: dto.startsAt ? new Date(dto.startsAt) : null,
        endsAt: dto.endsAt ? new Date(dto.endsAt) : null,
      },
      include: { definition: true },
    });

    await this.securityAudit.logEvent({
      action: 'HOME_WIDGET_ADDED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'HomeWidgetConfig',
      targetId: created.id,
      metadata: { widgetKey: created.widgetKey, pageConfigId: draft.id },
    });

    return created;
  }

  async updateWidgetInDraft(
    widgetId: string,
    dto: UpdateHomeWidgetDto,
    staffId: string,
  ) {
    const existing = await this.prisma.homeWidgetConfig.findUnique({
      where: { id: widgetId },
      include: { pageConfig: true },
    });
    if (!existing) {
      throw new NotFoundException('Home widget configuration not found.');
    }
    if (existing.pageConfig.status !== AppConfigStatus.DRAFT) {
      throw new BadRequestException(
        'Only widgets in a DRAFT Home configuration can be edited.',
      );
    }

    const updated = await this.prisma.homeWidgetConfig.update({
      where: { id: widgetId },
      data: {
        ...(dto.titleAr !== undefined ? { titleAr: dto.titleAr } : {}),
        ...(dto.titleEn !== undefined ? { titleEn: dto.titleEn } : {}),
        ...(dto.subtitleAr !== undefined ? { subtitleAr: dto.subtitleAr } : {}),
        ...(dto.subtitleEn !== undefined ? { subtitleEn: dto.subtitleEn } : {}),
        ...(dto.sortOrder !== undefined ? { sortOrder: dto.sortOrder } : {}),
        ...(dto.isEnabled !== undefined ? { isEnabled: dto.isEnabled } : {}),
        ...(dto.layout !== undefined ? { layout: dto.layout } : {}),
        ...(dto.itemLimit !== undefined ? { itemLimit: dto.itemLimit } : {}),
        ...(dto.audience !== undefined ? { audience: dto.audience } : {}),
        ...(dto.visibilityRules !== undefined
          ? { visibilityRules: dto.visibilityRules as Prisma.InputJsonValue }
          : {}),
        ...(dto.settings !== undefined
          ? { settings: dto.settings as Prisma.InputJsonValue }
          : {}),
        ...(dto.startsAt !== undefined
          ? { startsAt: dto.startsAt ? new Date(dto.startsAt) : null }
          : {}),
        ...(dto.endsAt !== undefined
          ? { endsAt: dto.endsAt ? new Date(dto.endsAt) : null }
          : {}),
      },
      include: { definition: true },
    });

    await this.securityAudit.logEvent({
      action: 'HOME_WIDGET_UPDATED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'HomeWidgetConfig',
      targetId: widgetId,
      metadata: { widgetKey: existing.widgetKey },
    });

    return updated;
  }

  async removeWidgetFromDraft(widgetId: string, staffId: string) {
    const existing = await this.prisma.homeWidgetConfig.findUnique({
      where: { id: widgetId },
      include: { pageConfig: true },
    });
    if (!existing) {
      throw new NotFoundException('Home widget configuration not found.');
    }
    if (existing.pageConfig.status !== AppConfigStatus.DRAFT) {
      throw new BadRequestException(
        'Only widgets in a DRAFT Home configuration can be removed.',
      );
    }

    await this.prisma.homeWidgetConfig.delete({ where: { id: widgetId } });

    await this.securityAudit.logEvent({
      action: 'HOME_WIDGET_REMOVED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'HomeWidgetConfig',
      targetId: widgetId,
      metadata: { widgetKey: existing.widgetKey },
    });

    return { deleted: true, id: widgetId };
  }

  async reorderDraftWidgets(dto: ReorderIdsDto, staffId: string) {
    const draft = await this.getOrCreateDraft(staffId);
    const validIds = new Set(draft.widgets.map((w) => w.id));
    for (const id of dto.ids) {
      if (!validIds.has(id)) {
        throw new BadRequestException(
          `Widget ${id} does not belong to the active Home draft.`,
        );
      }
    }

    await this.prisma.$transaction(
      dto.ids.map((id, index) =>
        this.prisma.homeWidgetConfig.update({
          where: { id },
          data: { sortOrder: index },
        }),
      ),
    );

    await this.securityAudit.logEvent({
      action: 'HOME_WIDGETS_REORDERED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'HomePageConfig',
      targetId: draft.id,
      metadata: { widgetIds: dto.ids },
    });

    return this.getVersionById(draft.id);
  }

  async publishDraft(dto: PublishHomeConfigDto, staffId: string) {
    const draft = await this.prisma.homePageConfig.findFirst({
      where: { status: AppConfigStatus.DRAFT },
      orderBy: { version: 'desc' },
      include: { widgets: { orderBy: { sortOrder: 'asc' } } },
    });
    if (!draft) {
      throw new NotFoundException('No active Home configuration draft to publish.');
    }

    const etag = this.computeEtag({
      version: draft.version,
      widgets: draft.widgets,
    });

    const published = await this.prisma.$transaction(async (tx) => {
      await tx.homePageConfig.updateMany({
        where: { status: AppConfigStatus.PUBLISHED },
        data: { status: AppConfigStatus.ARCHIVED },
      });

      return tx.homePageConfig.update({
        where: { id: draft.id },
        data: {
          status: AppConfigStatus.PUBLISHED,
          etag,
          changeNote: dto.changeNote ?? draft.changeNote,
          publishedByStaffId: staffId,
          publishedAt: new Date(),
        },
        include: {
          widgets: {
            orderBy: { sortOrder: 'asc' },
            include: { definition: true },
          },
        },
      });
    });

    await this.invalidateCache();

    await this.securityAudit.logEvent({
      action: 'HOME_CONFIG_PUBLISHED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'HomePageConfig',
      targetId: published.id,
      metadata: {
        version: published.version,
        widgetCount: published.widgets.length,
        changeNote: published.changeNote,
      },
    });

    this.logger.log(
      `Published Home config v${published.version} (${published.widgets.length} widgets)`,
    );
    return published;
  }

  async rollbackToVersion(versionId: string, staffId: string) {
    const target = await this.getVersionById(versionId);
    const latest = await this.prisma.homePageConfig.findFirst({
      orderBy: { version: 'desc' },
    });
    const nextVersion = (latest?.version ?? 0) + 1;
    const etag = this.computeEtag({
      version: nextVersion,
      rolledBackFrom: target.version,
      widgets: target.widgets,
    });

    const published = await this.prisma.$transaction(async (tx) => {
      await tx.homePageConfig.updateMany({
        where: { status: AppConfigStatus.PUBLISHED },
        data: { status: AppConfigStatus.ROLLED_BACK },
      });

      return tx.homePageConfig.create({
        data: {
          version: nextVersion,
          status: AppConfigStatus.PUBLISHED,
          etag,
          changeNote: `Rolled back to v${target.version}`,
          createdByStaffId: staffId,
          publishedByStaffId: staffId,
          publishedAt: new Date(),
          rolledBackFromId: target.id,
          widgets: {
            create: target.widgets.map((w, idx) => ({
              widgetKey: w.widgetKey,
              titleAr: w.titleAr,
              titleEn: w.titleEn,
              subtitleAr: w.subtitleAr,
              subtitleEn: w.subtitleEn,
              sortOrder: idx,
              isEnabled: w.isEnabled,
              layout: w.layout,
              itemLimit: w.itemLimit,
              audience: w.audience,
              visibilityRules: (w.visibilityRules ?? {}) as Prisma.InputJsonValue,
              settings: (w.settings ?? {}) as Prisma.InputJsonValue,
              startsAt: w.startsAt,
              endsAt: w.endsAt,
            })),
          },
        },
        include: {
          widgets: {
            orderBy: { sortOrder: 'asc' },
            include: { definition: true },
          },
        },
      });
    });

    await this.invalidateCache();

    await this.securityAudit.logEvent({
      action: 'HOME_CONFIG_ROLLED_BACK',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'HomePageConfig',
      targetId: published.id,
      metadata: {
        newVersion: published.version,
        rolledBackToVersion: target.version,
      },
    });

    return published;
  }

  // ==================== ADMIN SHORTCUTS ====================

  async listAdminShortcuts() {
    await this.ensureSeeded();
    return this.prisma.homeShortcut.findMany({
      orderBy: { sortOrder: 'asc' },
    });
  }

  async createShortcut(dto: CreateHomeShortcutDto, staffId: string) {
    const count = await this.prisma.homeShortcut.count();
    const created = await this.prisma.homeShortcut.create({
      data: {
        titleAr: dto.titleAr,
        titleEn: dto.titleEn,
        subtitleAr: dto.subtitleAr ?? null,
        subtitleEn: dto.subtitleEn ?? null,
        iconName: dto.iconName ?? 'category',
        imageUrl: dto.imageUrl ?? null,
        imageStorageKey: dto.imageStorageKey ?? null,
        backgroundColor: dto.backgroundColor ?? '#EEF4FF',
        textColor: dto.textColor ?? '#0F2A56',
        destinationType: dto.destinationType ?? 'route',
        destinationRoute: dto.destinationRoute,
        destinationSlug: dto.destinationSlug ?? null,
        size: dto.size ?? 'medium',
        sortOrder: dto.sortOrder ?? count,
        isEnabled: dto.isEnabled ?? true,
        audience: dto.audience ?? 'all',
        startsAt: dto.startsAt ? new Date(dto.startsAt) : null,
        endsAt: dto.endsAt ? new Date(dto.endsAt) : null,
      },
    });
    await this.invalidateCache();
    await this.securityAudit.logEvent({
      action: 'HOME_SHORTCUT_CREATED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'HomeShortcut',
      targetId: created.id,
      metadata: { titleEn: created.titleEn, route: created.destinationRoute },
    });
    return created;
  }

  async updateShortcut(
    id: string,
    dto: UpdateHomeShortcutDto,
    staffId: string,
  ) {
    const existing = await this.prisma.homeShortcut.findUnique({
      where: { id },
    });
    if (!existing) throw new NotFoundException('Shortcut not found.');
    const updated = await this.prisma.homeShortcut.update({
      where: { id },
      data: {
        ...dto,
        ...(dto.startsAt !== undefined
          ? { startsAt: dto.startsAt ? new Date(dto.startsAt) : null }
          : {}),
        ...(dto.endsAt !== undefined
          ? { endsAt: dto.endsAt ? new Date(dto.endsAt) : null }
          : {}),
      },
    });
    await this.invalidateCache();
    await this.securityAudit.logEvent({
      action: 'HOME_SHORTCUT_UPDATED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'HomeShortcut',
      targetId: id,
    });
    return updated;
  }

  async deleteShortcut(id: string, staffId: string) {
    const existing = await this.prisma.homeShortcut.findUnique({
      where: { id },
    });
    if (!existing) throw new NotFoundException('Shortcut not found.');
    await this.prisma.homeShortcut.delete({ where: { id } });
    await this.invalidateCache();
    await this.securityAudit.logEvent({
      action: 'HOME_SHORTCUT_DELETED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'HomeShortcut',
      targetId: id,
      metadata: { titleEn: existing.titleEn },
    });
    return { deleted: true, id };
  }

  async reorderShortcuts(dto: ReorderIdsDto, staffId: string) {
    await this.prisma.$transaction(
      dto.ids.map((id, index) =>
        this.prisma.homeShortcut.update({
          where: { id },
          data: { sortOrder: index },
        }),
      ),
    );
    await this.invalidateCache();
    await this.securityAudit.logEvent({
      action: 'HOME_SHORTCUTS_REORDERED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'HomeShortcut',
      targetId: 'batch',
      metadata: { ids: dto.ids },
    });
    return this.listAdminShortcuts();
  }

  // ==================== ADMIN BANNERS ====================

  async listAdminBanners() {
    await this.ensureSeeded();
    return this.prisma.homePromoBanner.findMany({
      orderBy: { sortOrder: 'asc' },
    });
  }

  async createBanner(dto: CreateHomeBannerDto, staffId: string) {
    const count = await this.prisma.homePromoBanner.count();
    const created = await this.prisma.homePromoBanner.create({
      data: {
        titleAr: dto.titleAr,
        titleEn: dto.titleEn,
        descriptionAr: dto.descriptionAr ?? null,
        descriptionEn: dto.descriptionEn ?? null,
        imageUrl: dto.imageUrl,
        imageStorageKey: dto.imageStorageKey ?? null,
        ctaLabelAr: dto.ctaLabelAr ?? null,
        ctaLabelEn: dto.ctaLabelEn ?? null,
        ctaRoute: dto.ctaRoute ?? '/search',
        ctaCategorySlug: dto.ctaCategorySlug ?? null,
        backgroundColor: dto.backgroundColor ?? '#0F2A56',
        styleConfig: (dto.styleConfig ?? {}) as Prisma.InputJsonValue,
        sortOrder: dto.sortOrder ?? count,
        isEnabled: dto.isEnabled ?? true,
        startsAt: dto.startsAt ? new Date(dto.startsAt) : null,
        endsAt: dto.endsAt ? new Date(dto.endsAt) : null,
      },
    });
    await this.invalidateCache();
    await this.securityAudit.logEvent({
      action: 'HOME_BANNER_CREATED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'HomePromoBanner',
      targetId: created.id,
      metadata: { titleEn: created.titleEn },
    });
    return created;
  }

  async updateBanner(id: string, dto: UpdateHomeBannerDto, staffId: string) {
    const existing = await this.prisma.homePromoBanner.findUnique({
      where: { id },
    });
    if (!existing) throw new NotFoundException('Banner not found.');
    const { styleConfig, startsAt, endsAt, ...rest } = dto;
    const updated = await this.prisma.homePromoBanner.update({
      where: { id },
      data: {
        ...rest,
        ...(styleConfig !== undefined
          ? { styleConfig: styleConfig as Prisma.InputJsonValue }
          : {}),
        ...(startsAt !== undefined
          ? { startsAt: startsAt ? new Date(startsAt) : null }
          : {}),
        ...(endsAt !== undefined
          ? { endsAt: endsAt ? new Date(endsAt) : null }
          : {}),
      },
    });
    await this.invalidateCache();
    await this.securityAudit.logEvent({
      action: 'HOME_BANNER_UPDATED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'HomePromoBanner',
      targetId: id,
    });
    return updated;
  }

  async deleteBanner(id: string, staffId: string) {
    const existing = await this.prisma.homePromoBanner.findUnique({
      where: { id },
    });
    if (!existing) throw new NotFoundException('Banner not found.');
    await this.prisma.homePromoBanner.delete({ where: { id } });
    await this.invalidateCache();
    await this.securityAudit.logEvent({
      action: 'HOME_BANNER_DELETED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'HomePromoBanner',
      targetId: id,
      metadata: { titleEn: existing.titleEn },
    });
    return { deleted: true, id };
  }

  async reorderBanners(dto: ReorderIdsDto, staffId: string) {
    await this.prisma.$transaction(
      dto.ids.map((id, index) =>
        this.prisma.homePromoBanner.update({
          where: { id },
          data: { sortOrder: index },
        }),
      ),
    );
    await this.invalidateCache();
    await this.securityAudit.logEvent({
      action: 'HOME_BANNERS_REORDERED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'HomePromoBanner',
      targetId: 'batch',
      metadata: { ids: dto.ids },
    });
    return this.listAdminBanners();
  }

  async getBannerSectionSettings() {
    await this.ensureSeeded();
    const published = await this.prisma.homePageConfig.findFirst({
      where: { status: AppConfigStatus.PUBLISHED },
      orderBy: { version: 'desc' },
      include: {
        widgets: {
          where: { widgetKey: 'promo_banners' },
          take: 1,
        },
      },
    });
    const widget = published?.widgets?.[0];
    return {
      layout: widget?.layout ?? 'carousel',
      isEnabled: widget?.isEnabled ?? true,
      itemLimit: widget?.itemLimit ?? 5,
      settings: (widget?.settings as Record<string, unknown>) ?? {
        autoPlaySeconds: 5,
        showIndicators: true,
        indicatorStyle: 'pill',
        heightPreset: 'standard',
        viewportFraction: 0.92,
      },
    };
  }

  async updateBannerSectionSettings(
    dto: UpdateBannerSectionSettingsDto,
    staffId: string,
  ) {
    await this.ensureSeeded();

    const configs = await this.prisma.homePageConfig.findMany({
      where: {
        status: { in: [AppConfigStatus.PUBLISHED, AppConfigStatus.DRAFT] },
      },
      orderBy: { version: 'desc' },
      include: {
        widgets: {
          where: { widgetKey: 'promo_banners' },
          take: 1,
        },
      },
    });

    const latestByStatus = new Map<AppConfigStatus, (typeof configs)[number]>();
    for (const cfg of configs) {
      if (!latestByStatus.has(cfg.status)) {
        latestByStatus.set(cfg.status, cfg);
      }
    }

    for (const cfg of latestByStatus.values()) {
      const widget = cfg.widgets[0];
      if (!widget) continue;
      const mergedSettings = {
        ...((widget.settings as Record<string, unknown>) ?? {}),
        ...(dto.settings ?? {}),
      };
      await this.prisma.homeWidgetConfig.update({
        where: { id: widget.id },
        data: {
          ...(dto.layout !== undefined ? { layout: dto.layout } : {}),
          ...(dto.isEnabled !== undefined ? { isEnabled: dto.isEnabled } : {}),
          ...(dto.itemLimit !== undefined ? { itemLimit: dto.itemLimit } : {}),
          ...(dto.settings !== undefined
            ? { settings: mergedSettings as Prisma.InputJsonValue }
            : {}),
        },
      });
      if (cfg.status === AppConfigStatus.PUBLISHED) {
        await this.prisma.homePageConfig.update({
          where: { id: cfg.id },
          data: {
            etag: this.computeEtag({
              id: cfg.id,
              updatedAt: Date.now(),
              layout: dto.layout,
              settings: mergedSettings,
            }),
          },
        });
      }
    }

    await this.invalidateCache();
    await this.securityAudit.logEvent({
      action: 'HOME_BANNER_SECTION_SETTINGS_UPDATED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'HomeWidgetConfig',
      targetId: 'promo_banners',
      metadata: {
        layout: dto.layout,
        isEnabled: dto.isEnabled,
        itemLimit: dto.itemLimit,
      },
    });

    return this.getBannerSectionSettings();
  }

  // ==================== UNIFIED CONFIG HISTORY ====================

  async getUnifiedConfigHistory() {
    await this.ensureSeeded();
    const [homeVersions, onboardingVersions] = await Promise.all([
      this.prisma.homePageConfig.findMany({
        orderBy: { version: 'desc' },
        take: 30,
        include: { _count: { select: { widgets: true } } },
      }),
      this.prisma.onboardingVersion.findMany({
        orderBy: { version: 'desc' },
        take: 30,
        include: { _count: { select: { slides: true } } },
      }),
    ]);

    return {
      home: homeVersions.map((v) => ({
        id: v.id,
        domain: 'home',
        version: v.version,
        status: v.status,
        etag: v.etag,
        changeNote: v.changeNote,
        itemCount: v._count.widgets,
        publishedAt: v.publishedAt,
        createdAt: v.createdAt,
        updatedAt: v.updatedAt,
      })),
      onboarding: onboardingVersions.map((v) => ({
        id: v.id,
        domain: 'onboarding',
        version: v.version,
        status: v.status,
        etag: v.etag,
        changeNote: v.changeNote,
        itemCount: v._count.slides,
        publishedAt: v.publishedAt,
        createdAt: v.createdAt,
        updatedAt: v.updatedAt,
      })),
    };
  }

  async invalidateCache(): Promise<void> {
    if (!this.redis) return;
    await Promise.all([
      this.redis.del(HOME_CONFIG_CACHE_KEY),
      this.redis.del(HOME_SHORTCUTS_CACHE_KEY),
      this.redis.del(HOME_BANNERS_CACHE_KEY),
    ]);
  }
}
