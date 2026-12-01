import {
  BadRequestException,
  Injectable,
  Logger,
  NotFoundException,
  Optional,
  ServiceUnavailableException,
} from '@nestjs/common';
import * as crypto from 'crypto';
import { AppConfigStatus } from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import { RedisService } from '../../core/redis/redis.service';
import { SecurityAuditService } from '../../core/security/security-audit.service';
import { compareSemver } from '../app-update/utils/semver.util';
import {
  ConfigAudience,
  DEFAULT_MOBILE_APP_CONFIG,
  EmergencySwitchesPayload,
  LayoutElementConfig,
  MobileAppConfigPayload,
  NavTabConfig,
} from './default-mobile-config.constant';
import {
  PreviewConfigDto,
  PublishConfigDto,
  RollbackConfigDto,
  SaveDraftConfigDto,
} from './dto/mobile-config.dto';

export interface ClientConfigContext {
  appVersion?: string;
  platform?: string;
  environment?: string;
  userId?: string;
  accountType?: string; // guest | buyer | seller | individual | company ...
  sellerStatus?: string; // NOT_REQUESTED | PENDING | APPROVED | SUSPENDED ...
}

const CACHE_KEY_PREFIX = 'mobile_config:published:';
const CACHE_TTL_SECONDS = 60;

@Injectable()
export class MobileConfigService {
  private readonly logger = new Logger(MobileConfigService.name);

  constructor(
    private readonly prisma: PrismaService,
    @Optional() private readonly redis?: RedisService,
    @Optional() private readonly securityAudit?: SecurityAuditService,
  ) {}

  /**
   * Public & Authenticated Flutter client configuration endpoint.
   * Evaluates compatible published snapshot + active feature flags + audience filters.
   */
  async getClientConfig(context: ClientConfigContext) {
    const env = (context.environment || 'production').trim().toLowerCase();
    const appVersion = this.normalizeVersion(context.appVersion);
    const snapshot = await this.resolveCompatiblePublishedSnapshot(
      env,
      appVersion,
    );

    const basePayload = this.mergeWithDefaults(snapshot);
    const featureFlags = await this.evaluateFeatureFlags(env, context);

    const audience = this.resolveEffectiveAudience(context);
    const filteredNav = this.filterNavigationForAudience(
      basePayload.navigationConfig,
      audience,
    );
    const filteredLayouts = this.filterLayoutsForAudience(
      basePayload.screenLayouts,
      audience,
      context.sellerStatus === 'APPROVED',
    );
    const filteredPages = (basePayload.pagesConfig || []).filter((p) =>
      this.matchesAudience(p.audience, audience),
    );

    const version = snapshot?.version ?? 0;
    const rawHashSource = JSON.stringify({
      version,
      snapshotEtag: snapshot?.etag ?? 'default',
      audience,
      featureFlags,
    });
    const etag = crypto
      .createHash('sha256')
      .update(rawHashSource)
      .digest('hex')
      .slice(0, 24);

    return {
      version,
      etag,
      environment: env,
      compatible: true,
      minAppVersion: snapshot?.minAppVersion ?? '1.0.0',
      maxAppVersion: snapshot?.maxAppVersion ?? null,
      publishedAt: snapshot?.publishedAt ?? null,
      audience,
      navigation: filteredNav,
      screenLayouts: filteredLayouts,
      pages: filteredPages,
      home: basePayload.homeConfig,
      themeTokens: basePayload.themeTokens,
      texts: basePayload.textsConfig,
      mediaLimits: basePayload.mediaLimits,
      emergencySwitches: basePayload.emergencySwitches,
      featureFlags,
    };
  }

  /**
   * Backend enforcement guard/helper.
   * Ensures disabling a feature or toggling an emergency switch in Admin Dashboard
   * actually blocks the backend operation (not just hiding UI in Flutter).
   */
  async assertFeatureAllowed(options: {
    emergencySwitch?: keyof Pick<
      EmergencySwitchesPayload,
      'maintenanceMode' | 'disableListingCreation' | 'disableChat' | 'disableVideoUpload'
    >;
    sectionSlug?: string;
    featureFlagKey?: string;
    environment?: string;
    userId?: string;
  }): Promise<void> {
    const env = options.environment || 'production';
    const snapshot = await this.resolveCompatiblePublishedSnapshot(env);
    const merged = this.mergeWithDefaults(snapshot);
    const switches = merged.emergencySwitches;

    if (switches.maintenanceMode) {
      throw new ServiceUnavailableException({
        code: 'MAINTENANCE_MODE_ACTIVE',
        message: switches.maintenanceMessageEn || 'Platform is under maintenance.',
        messageAr: switches.maintenanceMessageAr || 'المنصة تحت الصيانة حالياً.',
      });
    }

    if (options.emergencySwitch && switches[options.emergencySwitch]) {
      throw new ServiceUnavailableException({
        code: `FEATURE_DISABLED_${options.emergencySwitch.toUpperCase()}`,
        message: 'This feature is temporarily disabled by platform administration.',
        messageAr: 'تم إيقاف هذه الميزة مؤقتاً من قِبل إدارة المنصة.',
      });
    }

    if (
      options.sectionSlug &&
      Array.isArray(switches.disabledSections) &&
      switches.disabledSections.includes(options.sectionSlug)
    ) {
      throw new ServiceUnavailableException({
        code: 'SECTION_TEMPORARILY_DISABLED',
        message: `Section '${options.sectionSlug}' is temporarily disabled.`,
        messageAr: 'هذا القسم موقوف مؤقتاً من قِبل الإدارة.',
      });
    }

    if (options.featureFlagKey) {
      const flag = await this.prisma.featureFlag.findUnique({
        where: { key: options.featureFlagKey },
      });
      if (flag && !this.evaluateSingleFlag(flag, { userId: options.userId })) {
        throw new ServiceUnavailableException({
          code: 'FEATURE_FLAG_DISABLED',
          message: `Feature '${options.featureFlagKey}' is currently disabled.`,
          messageAr: 'هذه الميزة غير مفعلة حالياً.',
        });
      }
    }
  }

  async getAdminOverview(environment = 'production') {
    const [published, draft, history] = await Promise.all([
      this.prisma.appConfigSnapshot.findFirst({
        where: { environment, status: AppConfigStatus.PUBLISHED },
        orderBy: { version: 'desc' },
      }),
      this.prisma.appConfigSnapshot.findFirst({
        where: { environment, status: AppConfigStatus.DRAFT },
        orderBy: { updatedAt: 'desc' },
      }),
      this.prisma.appConfigSnapshot.findMany({
        where: { environment },
        orderBy: { version: 'desc' },
        take: 25,
        select: {
          id: true,
          version: true,
          status: true,
          environment: true,
          minAppVersion: true,
          maxAppVersion: true,
          etag: true,
          changeNote: true,
          createdByStaffId: true,
          publishedByStaffId: true,
          publishedAt: true,
          rolledBackFromId: true,
          createdAt: true,
          updatedAt: true,
        },
      }),
    ]);

    return {
      environment,
      published: published
        ? { ...published, resolvedPayload: this.mergeWithDefaults(published) }
        : null,
      draft: draft
        ? { ...draft, resolvedPayload: this.mergeWithDefaults(draft) }
        : null,
      defaults: DEFAULT_MOBILE_APP_CONFIG,
      history,
    };
  }

  async saveDraft(
    dto: SaveDraftConfigDto,
    staffId: string,
    ipAddress?: string,
  ) {
    const environment = (dto.environment || 'production').trim().toLowerCase();
    const existingDraft = await this.prisma.appConfigSnapshot.findFirst({
      where: { environment, status: AppConfigStatus.DRAFT },
      orderBy: { updatedAt: 'desc' },
    });

    const latestPublished = await this.prisma.appConfigSnapshot.findFirst({
      where: { environment, status: AppConfigStatus.PUBLISHED },
      orderBy: { version: 'desc' },
    });

    const base = this.mergeWithDefaults(existingDraft ?? latestPublished);
    const nextPayload: MobileAppConfigPayload = {
      navigationConfig: (dto.navigationConfig ??
        base.navigationConfig) as MobileAppConfigPayload['navigationConfig'],
      screenLayouts: (dto.screenLayouts ??
        base.screenLayouts) as MobileAppConfigPayload['screenLayouts'],
      pagesConfig: (dto.pagesConfig ??
        base.pagesConfig) as MobileAppConfigPayload['pagesConfig'],
      homeConfig: (dto.homeConfig ??
        base.homeConfig) as MobileAppConfigPayload['homeConfig'],
      themeTokens: (dto.themeTokens ??
        base.themeTokens) as MobileAppConfigPayload['themeTokens'],
      textsConfig: (dto.textsConfig ??
        base.textsConfig) as MobileAppConfigPayload['textsConfig'],
      mediaLimits: (dto.mediaLimits ??
        base.mediaLimits) as MobileAppConfigPayload['mediaLimits'],
      emergencySwitches: (dto.emergencySwitches ??
        base.emergencySwitches) as MobileAppConfigPayload['emergencySwitches'],
    };

    const etag = this.computeEtag(nextPayload);

    if (existingDraft) {
      const updated = await this.prisma.appConfigSnapshot.update({
        where: { id: existingDraft.id },
        data: {
          minAppVersion: dto.minAppVersion ?? existingDraft.minAppVersion,
          maxAppVersion:
            dto.maxAppVersion !== undefined
              ? dto.maxAppVersion
              : existingDraft.maxAppVersion,
          changeNote: dto.changeNote ?? existingDraft.changeNote,
          etag,
          navigationConfig: nextPayload.navigationConfig as any,
          screenLayouts: nextPayload.screenLayouts as any,
          pagesConfig: nextPayload.pagesConfig as any,
          homeConfig: nextPayload.homeConfig as any,
          themeTokens: nextPayload.themeTokens as any,
          textsConfig: nextPayload.textsConfig as any,
          mediaLimits: nextPayload.mediaLimits as any,
          emergencySwitches: nextPayload.emergencySwitches as any,
        },
      });

      await this.securityAudit?.logEvent({
        action: 'MOBILE_CONFIG_DRAFT_UPDATED',
        actorType: 'staff',
        actorId: staffId,
        targetEntity: 'app_config_snapshot',
        targetId: updated.id,
        ipAddress,
        reason: dto.changeNote,
        oldValue: { version: existingDraft.version, etag: existingDraft.etag },
        newValue: { version: updated.version, etag: updated.etag },
      });

      return updated;
    }

    const maxVer = await this.prisma.appConfigSnapshot.aggregate({
      _max: { version: true },
    });
    const nextVersion = (maxVer._max.version ?? 0) + 1;

    const created = await this.prisma.appConfigSnapshot.create({
      data: {
        version: nextVersion,
        status: AppConfigStatus.DRAFT,
        environment,
        minAppVersion: dto.minAppVersion ?? latestPublished?.minAppVersion ?? '1.0.0',
        maxAppVersion: dto.maxAppVersion ?? latestPublished?.maxAppVersion ?? null,
        changeNote: dto.changeNote ?? 'Draft configuration',
        etag,
        navigationConfig: nextPayload.navigationConfig as any,
        screenLayouts: nextPayload.screenLayouts as any,
        pagesConfig: nextPayload.pagesConfig as any,
        homeConfig: nextPayload.homeConfig as any,
        themeTokens: nextPayload.themeTokens as any,
        textsConfig: nextPayload.textsConfig as any,
        mediaLimits: nextPayload.mediaLimits as any,
        emergencySwitches: nextPayload.emergencySwitches as any,
        createdByStaffId: staffId,
      },
    });

    await this.securityAudit?.logEvent({
      action: 'MOBILE_CONFIG_DRAFT_CREATED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'app_config_snapshot',
      targetId: created.id,
      ipAddress,
      reason: dto.changeNote,
      newValue: { version: created.version, etag: created.etag },
    });

    return created;
  }

  async publishSnapshot(
    snapshotId: string,
    dto: PublishConfigDto,
    staffId: string,
    ipAddress?: string,
  ) {
    const target = await this.prisma.appConfigSnapshot.findUnique({
      where: { id: snapshotId },
    });
    if (!target) {
      throw new NotFoundException('App configuration snapshot not found');
    }
    if (target.status === AppConfigStatus.PUBLISHED) {
      return target;
    }

    const previousPublished = await this.prisma.appConfigSnapshot.findFirst({
      where: {
        environment: target.environment,
        status: AppConfigStatus.PUBLISHED,
      },
      orderBy: { version: 'desc' },
    });

    const published = await this.prisma.$transaction(async (tx) => {
      if (previousPublished) {
        await tx.appConfigSnapshot.update({
          where: { id: previousPublished.id },
          data: { status: AppConfigStatus.ARCHIVED },
        });
      }

      return tx.appConfigSnapshot.update({
        where: { id: target.id },
        data: {
          status: AppConfigStatus.PUBLISHED,
          publishedByStaffId: staffId,
          publishedAt: new Date(),
          changeNote: dto.reason || target.changeNote,
        },
      });
    });

    await this.invalidateCache(target.environment);

    await this.securityAudit?.logEvent({
      action: 'MOBILE_CONFIG_PUBLISHED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'app_config_snapshot',
      targetId: published.id,
      ipAddress,
      reason: dto.reason || published.changeNote || undefined,
      oldValue: previousPublished
        ? { version: previousPublished.version, etag: previousPublished.etag }
        : null,
      newValue: { version: published.version, etag: published.etag },
    });

    return published;
  }

  async rollbackToVersion(
    targetVersion: number,
    dto: RollbackConfigDto,
    staffId: string,
    ipAddress?: string,
  ) {
    const source = await this.prisma.appConfigSnapshot.findUnique({
      where: { version: targetVersion },
    });
    if (!source) {
      throw new NotFoundException(`Config version ${targetVersion} not found`);
    }

    const currentPublished = await this.prisma.appConfigSnapshot.findFirst({
      where: {
        environment: source.environment,
        status: AppConfigStatus.PUBLISHED,
      },
      orderBy: { version: 'desc' },
    });

    if (currentPublished && currentPublished.version === source.version) {
      throw new BadRequestException('Target version is already live.');
    }

    const maxVer = await this.prisma.appConfigSnapshot.aggregate({
      _max: { version: true },
    });
    const nextVersion = (maxVer._max.version ?? 0) + 1;

    const rolledBack = await this.prisma.$transaction(async (tx) => {
      if (currentPublished) {
        await tx.appConfigSnapshot.update({
          where: { id: currentPublished.id },
          data: { status: AppConfigStatus.ROLLED_BACK },
        });
      }

      return tx.appConfigSnapshot.create({
        data: {
          version: nextVersion,
          status: AppConfigStatus.PUBLISHED,
          environment: source.environment,
          minAppVersion: source.minAppVersion,
          maxAppVersion: source.maxAppVersion,
          etag: this.computeEtag({
            navigationConfig: source.navigationConfig,
            screenLayouts: source.screenLayouts,
            pagesConfig: source.pagesConfig,
            homeConfig: source.homeConfig,
            themeTokens: source.themeTokens,
            textsConfig: source.textsConfig,
            mediaLimits: source.mediaLimits,
            emergencySwitches: source.emergencySwitches,
            version: nextVersion,
          }),
          changeNote: `Rollback to v${source.version}: ${dto.reason}`,
          navigationConfig: source.navigationConfig as any,
          screenLayouts: source.screenLayouts as any,
          pagesConfig: source.pagesConfig as any,
          homeConfig: source.homeConfig as any,
          themeTokens: source.themeTokens as any,
          textsConfig: source.textsConfig as any,
          mediaLimits: source.mediaLimits as any,
          emergencySwitches: source.emergencySwitches as any,
          createdByStaffId: staffId,
          publishedByStaffId: staffId,
          publishedAt: new Date(),
          rolledBackFromId: currentPublished?.id ?? null,
        },
      });
    });

    await this.invalidateCache(source.environment);

    await this.securityAudit?.logEvent({
      action: 'MOBILE_CONFIG_ROLLED_BACK',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'app_config_snapshot',
      targetId: rolledBack.id,
      ipAddress,
      reason: dto.reason,
      oldValue: currentPublished
        ? { version: currentPublished.version }
        : null,
      newValue: { version: rolledBack.version, restoredFromVersion: source.version },
    });

    return rolledBack;
  }

  async previewSnapshot(dto: PreviewConfigDto) {
    const snapshot = dto.snapshotId
      ? await this.prisma.appConfigSnapshot.findUnique({
          where: { id: dto.snapshotId },
        })
      : await this.prisma.appConfigSnapshot.findFirst({
          where: { status: AppConfigStatus.DRAFT },
          orderBy: { updatedAt: 'desc' },
        });

    const merged = this.mergeWithDefaults(snapshot);
    const audience = this.resolveEffectiveAudience({
      accountType: dto.accountType,
      sellerStatus: dto.sellerStatus,
      userId: dto.userId,
    });

    return {
      snapshotId: snapshot?.id ?? null,
      version: snapshot?.version ?? 0,
      audience,
      navigation: this.filterNavigationForAudience(
        merged.navigationConfig,
        audience,
      ),
      screenLayouts: this.filterLayoutsForAudience(
        merged.screenLayouts,
        audience,
        dto.sellerStatus === 'APPROVED',
      ),
      pages: merged.pagesConfig.filter((p) =>
        this.matchesAudience(p.audience, audience),
      ),
      home: merged.homeConfig,
      themeTokens: merged.themeTokens,
      texts: merged.textsConfig,
      mediaLimits: merged.mediaLimits,
      emergencySwitches: merged.emergencySwitches,
    };
  }

  async invalidateCache(environment = 'production') {
    if (!this.redis) return;
    try {
      await this.redis.del(`${CACHE_KEY_PREFIX}${environment}`);
    } catch (err: any) {
      this.logger.warn(`Failed to invalidate mobile config cache: ${err.message}`);
    }
  }

  private async resolveCompatiblePublishedSnapshot(
    environment: string,
    appVersion?: string,
  ) {
    let candidates: any[] | null = null;
    const cacheKey = `${CACHE_KEY_PREFIX}${environment}`;

    if (this.redis) {
      try {
        const cached = await this.redis.get(cacheKey);
        if (cached) {
          candidates = JSON.parse(cached);
        }
      } catch {
        // fail open to DB
      }
    }

    if (!candidates) {
      candidates = await this.prisma.appConfigSnapshot.findMany({
        where: {
          environment,
          status: { in: [AppConfigStatus.PUBLISHED, AppConfigStatus.ARCHIVED] },
        },
        orderBy: { version: 'desc' },
        take: 10,
      });

      if (this.redis) {
        await this.redis
          .set(cacheKey, JSON.stringify(candidates), CACHE_TTL_SECONDS)
          .catch(() => undefined);
      }
    }

    if (!candidates || candidates.length === 0) return null;

    const live = candidates.find((c) => c.status === AppConfigStatus.PUBLISHED);
    if (!appVersion) return live ?? candidates[0];

    // Check if the live snapshot is compatible with the client's appVersion
    if (live && this.isVersionCompatible(appVersion, live.minAppVersion, live.maxAppVersion)) {
      return live;
    }

    // Fallback to the newest historical snapshot compatible with this older app version
    const compatibleOlder = candidates.find((c) =>
      this.isVersionCompatible(appVersion, c.minAppVersion, c.maxAppVersion),
    );
    return compatibleOlder ?? null;
  }

  private isVersionCompatible(
    appVersion: string,
    minAppVersion?: string | null,
    maxAppVersion?: string | null,
  ): boolean {
    try {
      if (minAppVersion && compareSemver(appVersion, minAppVersion) < 0) {
        return false;
      }
      if (maxAppVersion && compareSemver(appVersion, maxAppVersion) > 0) {
        return false;
      }
      return true;
    } catch {
      return true;
    }
  }

  private normalizeVersion(version?: string): string | undefined {
    if (!version) return undefined;
    const clean = version.trim().split('+')[0];
    return /^\d+\.\d+\.\d+$/.test(clean) ? clean : undefined;
  }

  private mergeWithDefaults(snapshot: any | null): MobileAppConfigPayload {
    if (!snapshot) return DEFAULT_MOBILE_APP_CONFIG;
    return {
      navigationConfig:
        snapshot.navigationConfig &&
        Object.keys(snapshot.navigationConfig).length > 0
          ? {
              ...DEFAULT_MOBILE_APP_CONFIG.navigationConfig,
              ...snapshot.navigationConfig,
            }
          : DEFAULT_MOBILE_APP_CONFIG.navigationConfig,
      screenLayouts:
        snapshot.screenLayouts && Object.keys(snapshot.screenLayouts).length > 0
          ? {
              ...DEFAULT_MOBILE_APP_CONFIG.screenLayouts,
              ...snapshot.screenLayouts,
            }
          : DEFAULT_MOBILE_APP_CONFIG.screenLayouts,
      pagesConfig:
        Array.isArray(snapshot.pagesConfig) && snapshot.pagesConfig.length > 0
          ? snapshot.pagesConfig
          : DEFAULT_MOBILE_APP_CONFIG.pagesConfig,
      homeConfig:
        snapshot.homeConfig && Object.keys(snapshot.homeConfig).length > 0
          ? { ...DEFAULT_MOBILE_APP_CONFIG.homeConfig, ...snapshot.homeConfig }
          : DEFAULT_MOBILE_APP_CONFIG.homeConfig,
      themeTokens:
        snapshot.themeTokens && Object.keys(snapshot.themeTokens).length > 0
          ? {
              ...DEFAULT_MOBILE_APP_CONFIG.themeTokens,
              ...snapshot.themeTokens,
            }
          : DEFAULT_MOBILE_APP_CONFIG.themeTokens,
      textsConfig:
        snapshot.textsConfig && Object.keys(snapshot.textsConfig).length > 0
          ? {
              ...DEFAULT_MOBILE_APP_CONFIG.textsConfig,
              ...snapshot.textsConfig,
            }
          : DEFAULT_MOBILE_APP_CONFIG.textsConfig,
      mediaLimits:
        snapshot.mediaLimits && Object.keys(snapshot.mediaLimits).length > 0
          ? {
              ...DEFAULT_MOBILE_APP_CONFIG.mediaLimits,
              ...snapshot.mediaLimits,
            }
          : DEFAULT_MOBILE_APP_CONFIG.mediaLimits,
      emergencySwitches:
        snapshot.emergencySwitches &&
        Object.keys(snapshot.emergencySwitches).length > 0
          ? {
              ...DEFAULT_MOBILE_APP_CONFIG.emergencySwitches,
              ...snapshot.emergencySwitches,
            }
          : DEFAULT_MOBILE_APP_CONFIG.emergencySwitches,
    };
  }

  private resolveEffectiveAudience(
    context: ClientConfigContext,
  ): ConfigAudience {
    if (!context.userId && (!context.accountType || context.accountType === 'guest')) {
      return 'guest';
    }
    if (context.sellerStatus === 'APPROVED') {
      return 'verified_seller';
    }
    if (context.accountType === 'seller') {
      return 'seller';
    }
    return 'buyer';
  }

  private matchesAudience(
    targetAudience: ConfigAudience | undefined,
    actual: ConfigAudience,
  ): boolean {
    if (!targetAudience || targetAudience === 'all') return true;
    if (targetAudience === actual) return true;
    if (targetAudience === 'seller' && actual === 'verified_seller') return true;
    return false;
  }

  private filterNavigationForAudience(
    nav: MobileAppConfigPayload['navigationConfig'],
    audience: ConfigAudience,
  ) {
    const sortAndFilter = (tabs: NavTabConfig[] = []) =>
      [...tabs]
        .filter((t) => t.visible && this.matchesAudience(t.audience, audience))
        .sort((a, b) => a.order - b.order);

    const sectionNavs: Record<string, NavTabConfig[]> = {};
    for (const [slug, tabs] of Object.entries(nav.sectionNavs || {})) {
      sectionNavs[slug] = sortAndFilter(tabs);
    }

    return {
      activeBar: audience === 'verified_seller' ? 'sellerTabs' : 'buyerTabs',
      buyerTabs: sortAndFilter(nav.buyerTabs),
      sellerTabs: sortAndFilter(nav.sellerTabs),
      sectionNavs,
    };
  }

  private filterLayoutsForAudience(
    layouts: MobileAppConfigPayload['screenLayouts'],
    audience: ConfigAudience,
    isVerifiedSeller: boolean,
  ) {
    const filterGroup = (items: LayoutElementConfig[] = []) =>
      [...items]
        .filter((item) => {
          if (!item.visible) return false;
          if (item.requiresVerifiedSeller && !isVerifiedSeller) return false;
          return this.matchesAudience(item.audience, audience);
        })
        .sort((a, b) => a.order - b.order);

    return {
      headerIcons: filterGroup(layouts.headerIcons),
      searchAndFilters: filterGroup(layouts.searchAndFilters),
      listingActions: filterGroup(layouts.listingActions),
      sellerCenterActions: filterGroup(layouts.sellerCenterActions),
      serviceActions: filterGroup(layouts.serviceActions),
      contactActions: filterGroup(layouts.contactActions),
    };
  }

  private async evaluateFeatureFlags(
    environment: string,
    context: ClientConfigContext,
  ): Promise<Record<string, boolean>> {
    const flags = await this.prisma.featureFlag.findMany({
      where: { environment: { in: [environment, 'all'] } },
    });

    const result: Record<string, boolean> = {};
    for (const flag of flags) {
      result[flag.key] = this.evaluateSingleFlag(flag, context);
    }
    return result;
  }

  private evaluateSingleFlag(
    flag: {
      key: string;
      isEnabled: boolean;
      rolloutPercentage: number;
      rules: any;
    },
    context: ClientConfigContext,
  ): boolean {
    if (!flag.isEnabled) return false;
    const rules = (flag.rules || {}) as Record<string, any>;

    if (
      Array.isArray(rules.allowedAccountTypes) &&
      rules.allowedAccountTypes.length > 0 &&
      context.accountType &&
      !rules.allowedAccountTypes.includes(context.accountType)
    ) {
      return false;
    }

    if (
      rules.minAppVersion &&
      context.appVersion &&
      !this.isVersionCompatible(context.appVersion, rules.minAppVersion, null)
    ) {
      return false;
    }

    if (flag.rolloutPercentage >= 100) return true;
    if (flag.rolloutPercentage <= 0) return false;

    const bucketSeed = `${flag.key}:${context.userId || 'anonymous'}`;
    const hash = crypto.createHash('md5').update(bucketSeed).digest();
    const bucket = hash[0] % 100;
    return bucket < flag.rolloutPercentage;
  }

  private computeEtag(payload: unknown): string {
    return crypto
      .createHash('sha256')
      .update(JSON.stringify(payload))
      .digest('hex')
      .slice(0, 24);
  }
}
