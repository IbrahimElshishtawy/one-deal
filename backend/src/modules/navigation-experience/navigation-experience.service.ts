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
import {
  DEFAULT_NAVIGATION_EXPERIENCE,
  isAllowedNavigationRoute,
} from './navigation-experience.defaults';
import {
  MARKETPLACE_SECTIONS,
  MaintenanceRulePayload,
  NavRole,
  NavigationDestinationItem,
  NavigationDiagnosticRecord,
  NavigationExperiencePayload,
} from './navigation-experience.types';

const NAV_CACHE_PREFIX = 'nav_experience:published:';
const NAV_CACHE_TTL_SECONDS = 60;
const NAV_DIAGNOSTICS_KEY = 'nav_experience:diagnostics';
const NAV_DIAGNOSTICS_MAX = 200;

@Injectable()
export class NavigationExperienceService {
  private readonly logger = new Logger(NavigationExperienceService.name);
  private readonly memoryDiagnostics: NavigationDiagnosticRecord[] = [];

  constructor(
    private readonly prisma: PrismaService,
    @Optional() private readonly redis?: RedisService,
  ) {}

  /**
   * Public/Client endpoint: returns either scoped (section + role) or full
   * Navigation & App Experience config with ETag, Redis cache, and safe fallback.
   */
  async getClientConfig(options: {
    environment?: string;
    section?: string;
    role?: string;
  }) {
    const env = (options.environment || 'production').trim().toLowerCase();
    const cacheKey = `${NAV_CACHE_PREFIX}${env}:${options.section || 'all'}:${options.role || 'all'}`;

    if (this.redis) {
      try {
        const cached = await this.redis.get(cacheKey);
        if (cached) {
          return JSON.parse(cached);
        }
      } catch (err) {
        this.logger.warn(`Redis read fallback for ${cacheKey}: ${err}`);
      }
    }

    const published = await this.prisma.appConfigSnapshot.findFirst({
      where: { environment: env, status: AppConfigStatus.PUBLISHED },
      orderBy: { version: 'desc' },
    });

    const payload = this.extractPayload(published);
    const featureFlags = await this.loadActiveFeatureFlags();

    const sectionFilter = options.section?.trim().toLowerCase();
    const roleFilter =
      options.role?.trim().toLowerCase() === 'seller'
        ? 'seller'
        : options.role?.trim().toLowerCase() === 'buyer'
          ? 'buyer'
          : undefined;

    const sectionDrawers = sectionFilter
      ? {
          [sectionFilter]: roleFilter
            ? {
                [roleFilter]:
                  payload.sectionDrawers[sectionFilter]?.[roleFilter] ?? [],
              }
            : (payload.sectionDrawers[sectionFilter] ?? {}),
        }
      : payload.sectionDrawers;

    const sectionBottomNavs = sectionFilter
      ? {
          [sectionFilter]: roleFilter
            ? {
                [roleFilter]:
                  payload.sectionBottomNavs[sectionFilter]?.[roleFilter] ?? [],
              }
            : (payload.sectionBottomNavs[sectionFilter] ?? {}),
        }
      : payload.sectionBottomNavs;

    const version = published?.version ?? 1;
    const body = {
      version,
      environment: env,
      globalDrawerItems: payload.globalDrawerItems,
      sectionDrawers,
      sectionBottomNavs,
      maintenanceRules: payload.maintenanceRules,
      featureFlags,
      updatedAt: (published?.publishedAt ?? published?.updatedAt ?? new Date()).toISOString(),
    };

    const etag = crypto
      .createHash('sha256')
      .update(JSON.stringify(body))
      .digest('hex')
      .slice(0, 24);

    const response = { ...body, etag };

    if (this.redis) {
      try {
        await this.redis.set(
          cacheKey,
          JSON.stringify(response),
          NAV_CACHE_TTL_SECONDS,
        );
      } catch (err) {
        this.logger.warn(`Redis write skipped for ${cacheKey}: ${err}`);
      }
    }

    return response;
  }

  async recordDiagnostic(
    input: {
      code: string;
      message: string;
      sectionSlug?: string;
      route?: string;
      appVersion?: string;
      metadata?: Record<string, unknown>;
    },
    ip?: string,
  ): Promise<NavigationDiagnosticRecord> {
    if (!input.code || !input.message) {
      throw new BadRequestException('Diagnostic code and message are required');
    }

    const record: NavigationDiagnosticRecord = {
      id: crypto.randomUUID(),
      code: String(input.code).slice(0, 80),
      message: String(input.message).slice(0, 500),
      sectionSlug: input.sectionSlug?.slice(0, 64) ?? null,
      route: input.route?.slice(0, 200) ?? null,
      appVersion: input.appVersion?.slice(0, 32) ?? null,
      timestamp: new Date().toISOString(),
      ip: ip ?? null,
      metadata: input.metadata ?? {},
    };

    this.memoryDiagnostics.unshift(record);
    if (this.memoryDiagnostics.length > NAV_DIAGNOSTICS_MAX) {
      this.memoryDiagnostics.length = NAV_DIAGNOSTICS_MAX;
    }

    if (this.redis) {
      try {
        const existingRaw = await this.redis.get(NAV_DIAGNOSTICS_KEY);
        const existing: NavigationDiagnosticRecord[] = existingRaw
          ? JSON.parse(existingRaw)
          : [];
        existing.unshift(record);
        if (existing.length > NAV_DIAGNOSTICS_MAX) {
          existing.length = NAV_DIAGNOSTICS_MAX;
        }
        await this.redis.set(
          NAV_DIAGNOSTICS_KEY,
          JSON.stringify(existing),
          86400 * 7,
        );
      } catch (err) {
        this.logger.warn(`Redis diagnostic store fallback: ${err}`);
      }
    }

    return record;
  }

  async getDiagnostics(filters: {
    code?: string;
    sectionSlug?: string;
    search?: string;
    limit?: number;
  }) {
    let records: NavigationDiagnosticRecord[] = [...this.memoryDiagnostics];
    if (this.redis) {
      try {
        const raw = await this.redis.get(NAV_DIAGNOSTICS_KEY);
        if (raw) {
          records = JSON.parse(raw);
        }
      } catch {
        // Fallback to in-memory diagnostics
      }
    }

    const filtered = records.filter((r) => {
      if (filters.code && r.code.toLowerCase() !== filters.code.toLowerCase()) {
        return false;
      }
      if (
        filters.sectionSlug &&
        (r.sectionSlug || '').toLowerCase() !== filters.sectionSlug.toLowerCase()
      ) {
        return false;
      }
      if (filters.search) {
        const q = filters.search.toLowerCase();
        const hay = `${r.code} ${r.message} ${r.route || ''} ${r.sectionSlug || ''}`.toLowerCase();
        if (!hay.includes(q)) return false;
      }
      return true;
    });

    const limit = Math.min(Math.max(filters.limit ?? 50, 1), 200);
    return {
      total: filtered.length,
      items: filtered.slice(0, limit),
    };
  }

  async getAdminOverview(environment = 'production') {
    const env = environment.trim().toLowerCase();
    const [published, draft, diagnostics, health] = await Promise.all([
      this.prisma.appConfigSnapshot.findFirst({
        where: { environment: env, status: AppConfigStatus.PUBLISHED },
        orderBy: { version: 'desc' },
      }),
      this.prisma.appConfigSnapshot.findFirst({
        where: { environment: env, status: AppConfigStatus.DRAFT },
        orderBy: { updatedAt: 'desc' },
      }),
      this.getDiagnostics({ limit: 10 }),
      this.getHealthStatus(env),
    ]);

    const activeSnapshot = draft ?? published;
    const payload = this.extractPayload(activeSnapshot);
    const activeMaintenance = payload.maintenanceRules.filter((r) => r.active);

    const sectionsStatus = MARKETPLACE_SECTIONS.map((slug) => {
      const underMaintenance = activeMaintenance.some(
        (r) => r.scope === 'global' || (r.scope === 'section' && r.targetKey === slug),
      );
      return {
        slug,
        buyerBottomNavCount: payload.sectionBottomNavs[slug]?.buyer?.length ?? 0,
        sellerBottomNavCount: payload.sectionBottomNavs[slug]?.seller?.length ?? 0,
        buyerDrawerCount: payload.sectionDrawers[slug]?.buyer?.length ?? 0,
        sellerDrawerCount: payload.sectionDrawers[slug]?.seller?.length ?? 0,
        status: underMaintenance ? 'maintenance' : 'active',
      };
    });

    return {
      environment: env,
      publishedVersion: published?.version ?? 0,
      hasDraft: Boolean(draft),
      draftId: draft?.id ?? null,
      lastPublishedAt: published?.publishedAt ?? null,
      lastUpdatedAt: activeSnapshot?.updatedAt ?? null,
      payload,
      sectionsStatus,
      activeMaintenanceCount: activeMaintenance.length,
      recentDiagnosticsCount: diagnostics.total,
      health,
    };
  }

  async updateGlobalNavigation(
    items: NavigationDestinationItem[],
    staffId: string,
    environment = 'production',
    changeNote?: string,
  ) {
    this.validateDestinationItems(items, 'globalDrawerItems');
    return this.mutateDraftPayload(
      environment,
      staffId,
      changeNote || 'Updated Global Drawer navigation',
      'navigation.global.update',
      (current) => ({
        ...current,
        globalDrawerItems: items.map((item, idx) => ({ ...item, order: idx })),
      }),
    );
  }

  async updateSectionNavigation(
    section: string,
    role: NavRole,
    input: {
      drawerItems?: NavigationDestinationItem[];
      bottomNavItems?: NavigationDestinationItem[];
      changeNote?: string;
    },
    staffId: string,
    environment = 'production',
  ) {
    if (!MARKETPLACE_SECTIONS.includes(section as any)) {
      throw new BadRequestException(`Unknown marketplace section: ${section}`);
    }
    if (role !== 'buyer' && role !== 'seller') {
      throw new BadRequestException(`Invalid role: ${role}`);
    }
    if (input.drawerItems) {
      this.validateDestinationItems(input.drawerItems, `${section}.${role}.drawer`);
    }
    if (input.bottomNavItems) {
      this.validateDestinationItems(input.bottomNavItems, `${section}.${role}.bottomNav`);
      if (input.bottomNavItems.length > 5) {
        throw new BadRequestException('Section Bottom Navigation supports at most 5 items');
      }
    }

    return this.mutateDraftPayload(
      environment,
      staffId,
      input.changeNote || `Updated ${section} (${role}) navigation`,
      'navigation.section.update',
      (current) => ({
        ...current,
        sectionDrawers: input.drawerItems
          ? {
              ...current.sectionDrawers,
              [section]: {
                ...(current.sectionDrawers[section] ?? { buyer: [], seller: [] }),
                [role]: input.drawerItems.map((item, idx) => ({ ...item, order: idx })),
              },
            }
          : current.sectionDrawers,
        sectionBottomNavs: input.bottomNavItems
          ? {
              ...current.sectionBottomNavs,
              [section]: {
                ...(current.sectionBottomNavs[section] ?? { buyer: [], seller: [] }),
                [role]: input.bottomNavItems.map((item, idx) => ({ ...item, order: idx })),
              },
            }
          : current.sectionBottomNavs,
      }),
    );
  }

  async updateMaintenanceRules(
    rules: MaintenanceRulePayload[],
    staffId: string,
    environment = 'production',
    changeNote?: string,
  ) {
    if (!Array.isArray(rules)) {
      throw new BadRequestException('maintenanceRules must be an array');
    }
    for (const rule of rules) {
      if (!rule.id || !rule.scope || !rule.messageAr || !rule.messageEn) {
        throw new BadRequestException(
          'Each maintenance rule requires id, scope, messageAr, and messageEn',
        );
      }
    }

    return this.mutateDraftPayload(
      environment,
      staffId,
      changeNote || 'Updated maintenance rules',
      'navigation.maintenance.update',
      (current) => ({
        ...current,
        maintenanceRules: rules,
      }),
    );
  }

  async publishDraft(
    staffId: string,
    environment = 'production',
    changeNote?: string,
  ) {
    const env = environment.trim().toLowerCase();
    const draft = await this.prisma.appConfigSnapshot.findFirst({
      where: { environment: env, status: AppConfigStatus.DRAFT },
      orderBy: { updatedAt: 'desc' },
    });

    if (!draft) {
      throw new NotFoundException('No draft navigation configuration to publish');
    }

    await this.prisma.appConfigSnapshot.updateMany({
      where: { environment: env, status: AppConfigStatus.PUBLISHED },
      data: { status: AppConfigStatus.ARCHIVED },
    });

    const published = await this.prisma.appConfigSnapshot.update({
      where: { id: draft.id },
      data: {
        status: AppConfigStatus.PUBLISHED,
        publishedByStaffId: staffId,
        publishedAt: new Date(),
        changeNote: changeNote || draft.changeNote,
      },
    });

    await this.invalidateCache(env);
    await this.writeAuditLog(staffId, 'navigation.publish', published.id, {
      version: published.version,
      environment: env,
    });

    return {
      publishedVersion: published.version,
      publishedAt: published.publishedAt,
      etag: published.etag,
    };
  }

  async getHistory(environment = 'production') {
    const env = environment.trim().toLowerCase();
    const snapshots = await this.prisma.appConfigSnapshot.findMany({
      where: { environment: env },
      orderBy: { version: 'desc' },
      take: 30,
      select: {
        id: true,
        version: true,
        status: true,
        etag: true,
        changeNote: true,
        createdByStaffId: true,
        publishedByStaffId: true,
        publishedAt: true,
        rolledBackFromId: true,
        createdAt: true,
        updatedAt: true,
      },
    });

    return { environment: env, items: snapshots };
  }

  async rollbackToVersion(
    version: number,
    staffId: string,
    environment = 'production',
    reason?: string,
  ) {
    const env = environment.trim().toLowerCase();
    const target = await this.prisma.appConfigSnapshot.findFirst({
      where: { environment: env, version },
    });
    if (!target) {
      throw new NotFoundException(`Configuration version ${version} not found`);
    }

    const latest = await this.prisma.appConfigSnapshot.findFirst({
      orderBy: { version: 'desc' },
      select: { version: true },
    });
    const nextVersion = (latest?.version ?? 0) + 1;

    await this.prisma.appConfigSnapshot.updateMany({
      where: { environment: env, status: AppConfigStatus.PUBLISHED },
      data: { status: AppConfigStatus.ARCHIVED },
    });

    const restored = await this.prisma.appConfigSnapshot.create({
      data: {
        version: nextVersion,
        status: AppConfigStatus.PUBLISHED,
        environment: env,
        minAppVersion: target.minAppVersion,
        maxAppVersion: target.maxAppVersion,
        etag: crypto.randomBytes(12).toString('hex'),
        changeNote: reason || `Rollback to v${version}`,
        navigationConfig: target.navigationConfig as Prisma.InputJsonValue,
        screenLayouts: target.screenLayouts as Prisma.InputJsonValue,
        pagesConfig: target.pagesConfig as Prisma.InputJsonValue,
        homeConfig: target.homeConfig as Prisma.InputJsonValue,
        themeTokens: target.themeTokens as Prisma.InputJsonValue,
        textsConfig: target.textsConfig as Prisma.InputJsonValue,
        mediaLimits: target.mediaLimits as Prisma.InputJsonValue,
        emergencySwitches: target.emergencySwitches as Prisma.InputJsonValue,
        createdByStaffId: staffId,
        publishedByStaffId: staffId,
        publishedAt: new Date(),
        rolledBackFromId: target.id,
      },
    });

    await this.invalidateCache(env);
    await this.writeAuditLog(staffId, 'navigation.rollback', restored.id, {
      fromVersion: version,
      newVersion: nextVersion,
      reason,
    });

    return {
      restoredFromVersion: version,
      newVersion: restored.version,
      publishedAt: restored.publishedAt,
    };
  }

  /**
   * Real Health Status — executes actual DB query, Redis ping, and snapshot verification.
   */
  async getHealthStatus(environment = 'production') {
    const env = environment.trim().toLowerCase();
    const checkedAt = new Date().toISOString();

    let dbHealthy = false;
    let dbLatencyMs = 0;
    let publishedSnapshot: { version: number; updatedAt: Date } | null = null;
    try {
      const start = Date.now();
      publishedSnapshot = await this.prisma.appConfigSnapshot.findFirst({
        where: { environment: env, status: AppConfigStatus.PUBLISHED },
        orderBy: { version: 'desc' },
        select: { version: true, updatedAt: true },
      });
      dbLatencyMs = Date.now() - start;
      dbHealthy = true;
    } catch {
      dbHealthy = false;
    }

    let redisHealthy = false;
    let redisLatencyMs = 0;
    if (this.redis) {
      try {
        const start = Date.now();
        await this.redis.set('nav_experience:health_ping', 'ok', 10);
        const val = await this.redis.get('nav_experience:health_ping');
        redisLatencyMs = Date.now() - start;
        redisHealthy = val === 'ok';
      } catch {
        redisHealthy = false;
      }
    }

    return {
      checkedAt,
      environment: env,
      backendConnectivity: { status: dbHealthy ? 'healthy' : 'degraded', latencyMs: dbLatencyMs },
      configurationApi: { status: 'healthy', publishedVersion: publishedSnapshot?.version ?? 0 },
      cache: {
        status: this.redis ? (redisHealthy ? 'healthy' : 'degraded') : 'disabled',
        latencyMs: redisLatencyMs,
      },
      navigationConfiguration: {
        status: publishedSnapshot ? 'published' : 'using_defaults',
        version: publishedSnapshot?.version ?? 0,
      },
      sectionAvailability: {
        totalSections: MARKETPLACE_SECTIONS.length,
        rolesSupported: 2,
        totalConfigurations: MARKETPLACE_SECTIONS.length * 2,
      },
    };
  }

  private validateDestinationItems(
    items: NavigationDestinationItem[],
    contextLabel: string,
  ) {
    if (!Array.isArray(items)) {
      throw new BadRequestException(`${contextLabel} must be an array`);
    }
    for (const item of items) {
      if (!item.id || !item.labelAr || !item.labelEn || !item.route) {
        throw new BadRequestException(
          `Invalid item in ${contextLabel}: id, labelAr, labelEn, and route are required`,
        );
      }
      if (!isAllowedNavigationRoute(item.route)) {
        throw new BadRequestException(
          `Disallowed route "${item.route}" in ${contextLabel}`,
        );
      }
    }
  }

  private extractPayload(
    snapshot: { navigationConfig?: unknown } | null,
  ): NavigationExperiencePayload {
    const rawNav = (snapshot?.navigationConfig ?? {}) as Record<string, any>;
    const exp = rawNav.experience as Partial<NavigationExperiencePayload> | undefined;
    return {
      globalDrawerItems:
        Array.isArray(exp?.globalDrawerItems) && exp!.globalDrawerItems.length > 0
          ? exp!.globalDrawerItems
          : DEFAULT_NAVIGATION_EXPERIENCE.globalDrawerItems,
      sectionDrawers:
        exp?.sectionDrawers && Object.keys(exp.sectionDrawers).length > 0
          ? exp.sectionDrawers
          : DEFAULT_NAVIGATION_EXPERIENCE.sectionDrawers,
      sectionBottomNavs:
        exp?.sectionBottomNavs && Object.keys(exp.sectionBottomNavs).length > 0
          ? exp.sectionBottomNavs
          : DEFAULT_NAVIGATION_EXPERIENCE.sectionBottomNavs,
      maintenanceRules: Array.isArray(exp?.maintenanceRules)
        ? exp!.maintenanceRules
        : [],
    };
  }

  private async mutateDraftPayload(
    environment: string,
    staffId: string,
    changeNote: string,
    auditAction: string,
    mutator: (current: NavigationExperiencePayload) => NavigationExperiencePayload,
  ) {
    const env = environment.trim().toLowerCase();
    const existingDraft = await this.prisma.appConfigSnapshot.findFirst({
      where: { environment: env, status: AppConfigStatus.DRAFT },
      orderBy: { updatedAt: 'desc' },
    });
    const latestPublished = await this.prisma.appConfigSnapshot.findFirst({
      where: { environment: env, status: AppConfigStatus.PUBLISHED },
      orderBy: { version: 'desc' },
    });

    const baseSnapshot = existingDraft ?? latestPublished;
    const beforePayload = this.extractPayload(baseSnapshot);
    const nextPayload = mutator(beforePayload);

    const existingNavJson = ((baseSnapshot?.navigationConfig ?? {}) as Record<string, any>);
    const nextNavJson = {
      ...existingNavJson,
      experience: nextPayload,
    };

    const etag = crypto
      .createHash('sha256')
      .update(JSON.stringify(nextNavJson))
      .digest('hex')
      .slice(0, 24);

    let saved;
    if (existingDraft) {
      saved = await this.prisma.appConfigSnapshot.update({
        where: { id: existingDraft.id },
        data: {
          navigationConfig: nextNavJson as unknown as Prisma.InputJsonValue,
          etag,
          changeNote,
        },
      });
    } else {
      const latestAny = await this.prisma.appConfigSnapshot.findFirst({
        orderBy: { version: 'desc' },
        select: { version: true },
      });
      saved = await this.prisma.appConfigSnapshot.create({
        data: {
          version: (latestAny?.version ?? 0) + 1,
          status: AppConfigStatus.DRAFT,
          environment: env,
          minAppVersion: latestPublished?.minAppVersion ?? '1.0.0',
          maxAppVersion: latestPublished?.maxAppVersion ?? null,
          etag,
          changeNote,
          navigationConfig: nextNavJson as unknown as Prisma.InputJsonValue,
          screenLayouts: (latestPublished?.screenLayouts ?? {}) as Prisma.InputJsonValue,
          pagesConfig: (latestPublished?.pagesConfig ?? []) as Prisma.InputJsonValue,
          homeConfig: (latestPublished?.homeConfig ?? {}) as Prisma.InputJsonValue,
          themeTokens: (latestPublished?.themeTokens ?? {}) as Prisma.InputJsonValue,
          textsConfig: (latestPublished?.textsConfig ?? {}) as Prisma.InputJsonValue,
          mediaLimits: (latestPublished?.mediaLimits ?? {}) as Prisma.InputJsonValue,
          emergencySwitches: (latestPublished?.emergencySwitches ?? {}) as Prisma.InputJsonValue,
          createdByStaffId: staffId,
        },
      });
    }

    await this.writeAuditLog(staffId, auditAction, saved.id, {
      version: saved.version,
      changeNote,
    });

    return {
      draftId: saved.id,
      version: saved.version,
      etag: saved.etag,
      payload: nextPayload,
    };
  }

  private async loadActiveFeatureFlags(): Promise<Record<string, boolean>> {
    try {
      const flags = await this.prisma.featureFlag.findMany({
        select: { key: true, isEnabled: true },
      });
      const result: Record<string, boolean> = {};
      for (const f of flags) {
        result[f.key] = f.isEnabled;
      }
      return result;
    } catch {
      return {};
    }
  }

  private async invalidateCache(env: string) {
    if (!this.redis) return;
    try {
      await this.redis.del(`${NAV_CACHE_PREFIX}${env}:all:all`);
      for (const sec of MARKETPLACE_SECTIONS) {
        await this.redis.del(`${NAV_CACHE_PREFIX}${env}:${sec}:all`);
        await this.redis.del(`${NAV_CACHE_PREFIX}${env}:${sec}:buyer`);
        await this.redis.del(`${NAV_CACHE_PREFIX}${env}:${sec}:seller`);
      }
    } catch (err) {
      this.logger.warn(`Redis cache invalidation warning: ${err}`);
    }
  }

  private async writeAuditLog(
    staffId: string,
    action: string,
    entityId: string,
    metadata: Record<string, unknown>,
  ) {
    try {
      await this.prisma.auditLog.create({
        data: {
          actorId: staffId,
          actorType: 'staff',
          action,
          targetEntity: 'NavigationExperience',
          targetId: entityId,
          diffPayload: metadata as Prisma.InputJsonValue,
        },
      });
    } catch (err) {
      this.logger.warn(`AuditLog write warning for ${action}: ${err}`);
    }
  }
}
