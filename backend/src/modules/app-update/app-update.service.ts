import { BadRequestException, Injectable, Logger } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import { RedisService } from '../../core/redis/redis.service';
import {
  APP_PLATFORMS,
  AppPlatform,
  UpsertAppUpdatePolicyDto,
} from './dto/app-update-policy.dto';
import { compareVersionAndBuild, parseSemver } from './utils/semver.util';

export type UpdateEvaluationStatus =
  | 'up_to_date'
  | 'optional_update'
  | 'mandatory_update'
  | 'maintenance'
  | 'unknown';

export interface AppUpdatePolicyRecord {
  platform: AppPlatform;
  latestVersion: string;
  minimumRequiredVersion: string;
  latestBuildNumber: number;
  minimumRequiredBuildNumber: number;
  forceUpdate: boolean;
  updateEnabled: boolean;
  updateTitle: string;
  updateMessage: string;
  androidStoreUrl: string;
  iosStoreUrl: string;
  releaseNotes: string;
  maintenanceMode: boolean;
  maintenanceMessage: string;
  updatedAt: string;
  updatedByStaffId?: string | null;
}

export interface PublicAppUpdatePolicyResponse extends AppUpdatePolicyRecord {
  updateStatus: UpdateEvaluationStatus;
  evaluatedAt: string;
}

const SETTING_KEY_PREFIX = 'app_update_policy_';
const CACHE_KEY_PREFIX = 'app_update:policy:';
const POLICY_CACHE_TTL_SECONDS = 60;

@Injectable()
export class AppUpdateService {
  private readonly logger = new Logger(AppUpdateService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly redis: RedisService,
  ) {}

  private getSettingKey(platform: AppPlatform): string {
    return `${SETTING_KEY_PREFIX}${platform}`;
  }

  private getCacheKey(platform: AppPlatform): string {
    return `${CACHE_KEY_PREFIX}${platform}`;
  }

  private buildDefaultPolicy(platform: AppPlatform): AppUpdatePolicyRecord {
    return {
      platform,
      latestVersion: '1.0.0',
      minimumRequiredVersion: '1.0.0',
      latestBuildNumber: 1,
      minimumRequiredBuildNumber: 1,
      forceUpdate: false,
      updateEnabled: true,
      updateTitle: 'Update Available',
      updateMessage:
        'A new version of Deal One is available with improvements and bug fixes.',
      androidStoreUrl:
        'https://play.google.com/store/apps/details?id=com.example.market_space',
      iosStoreUrl: '',
      releaseNotes: '',
      maintenanceMode: false,
      maintenanceMessage:
        'Deal One is currently undergoing scheduled maintenance. Please check back shortly.',
      updatedAt: new Date(0).toISOString(),
      updatedByStaffId: null,
    };
  }

  private normalizePolicy(
    platform: AppPlatform,
    raw: unknown,
    updatedAt?: Date,
    updatedByStaffId?: string | null,
  ): AppUpdatePolicyRecord {
    const defaults = this.buildDefaultPolicy(platform);
    if (!raw || typeof raw !== 'object') {
      return defaults;
    }
    const obj = raw as Record<string, unknown>;
    const latestVersion =
      typeof obj.latestVersion === 'string' && parseSemver(obj.latestVersion)
        ? obj.latestVersion.trim()
        : defaults.latestVersion;
    const minimumRequiredVersion =
      typeof obj.minimumRequiredVersion === 'string' &&
      parseSemver(obj.minimumRequiredVersion)
        ? obj.minimumRequiredVersion.trim()
        : defaults.minimumRequiredVersion;

    const latestBuildNumber =
      typeof obj.latestBuildNumber === 'number' &&
      Number.isInteger(obj.latestBuildNumber) &&
      obj.latestBuildNumber >= 1
        ? obj.latestBuildNumber
        : defaults.latestBuildNumber;
    const minimumRequiredBuildNumber =
      typeof obj.minimumRequiredBuildNumber === 'number' &&
      Number.isInteger(obj.minimumRequiredBuildNumber) &&
      obj.minimumRequiredBuildNumber >= 1
        ? obj.minimumRequiredBuildNumber
        : defaults.minimumRequiredBuildNumber;

    return {
      platform,
      latestVersion,
      minimumRequiredVersion,
      latestBuildNumber,
      minimumRequiredBuildNumber,
      forceUpdate:
        typeof obj.forceUpdate === 'boolean'
          ? obj.forceUpdate
          : defaults.forceUpdate,
      updateEnabled:
        typeof obj.updateEnabled === 'boolean'
          ? obj.updateEnabled
          : defaults.updateEnabled,
      updateTitle:
        typeof obj.updateTitle === 'string' && obj.updateTitle.trim().length > 0
          ? obj.updateTitle.trim()
          : defaults.updateTitle,
      updateMessage:
        typeof obj.updateMessage === 'string' &&
        obj.updateMessage.trim().length > 0
          ? obj.updateMessage.trim()
          : defaults.updateMessage,
      androidStoreUrl:
        typeof obj.androidStoreUrl === 'string'
          ? obj.androidStoreUrl.trim()
          : defaults.androidStoreUrl,
      iosStoreUrl:
        typeof obj.iosStoreUrl === 'string'
          ? obj.iosStoreUrl.trim()
          : defaults.iosStoreUrl,
      releaseNotes:
        typeof obj.releaseNotes === 'string'
          ? obj.releaseNotes.trim()
          : defaults.releaseNotes,
      maintenanceMode:
        typeof obj.maintenanceMode === 'boolean'
          ? obj.maintenanceMode
          : defaults.maintenanceMode,
      maintenanceMessage:
        typeof obj.maintenanceMessage === 'string' &&
        obj.maintenanceMessage.trim().length > 0
          ? obj.maintenanceMessage.trim()
          : defaults.maintenanceMessage,
      updatedAt: updatedAt
        ? updatedAt.toISOString()
        : typeof obj.updatedAt === 'string'
          ? obj.updatedAt
          : defaults.updatedAt,
      updatedByStaffId:
        updatedByStaffId !== undefined
          ? updatedByStaffId
          : (obj.updatedByStaffId as string | null | undefined) ?? null,
    };
  }

  private assertValidStoreUrl(url: string | undefined, fieldName: string): string {
    const trimmed = (url ?? '').trim();
    if (!trimmed) return '';
    let parsed: URL;
    try {
      parsed = new URL(trimmed);
    } catch {
      throw new BadRequestException(`${fieldName} must be a valid URL`);
    }
    if (parsed.protocol !== 'https:') {
      throw new BadRequestException(`${fieldName} must use https://`);
    }
    return trimmed;
  }

  private assertValidPlatform(platform: string): AppPlatform {
    if (!APP_PLATFORMS.includes(platform as AppPlatform)) {
      throw new BadRequestException(
        `Invalid platform '${platform}'. Must be one of: ${APP_PLATFORMS.join(', ')}`,
      );
    }
    return platform as AppPlatform;
  }

  private evaluateUpdateStatus(
    policy: AppUpdatePolicyRecord,
    clientVersion?: string,
    clientBuildNumber?: number,
  ): UpdateEvaluationStatus {
    if (policy.maintenanceMode) {
      return 'maintenance';
    }
    if (!policy.updateEnabled) {
      return 'up_to_date';
    }
    if (!clientVersion) {
      return 'unknown';
    }
    const build = clientBuildNumber ?? 1;
    const minCmp = compareVersionAndBuild(
      clientVersion,
      build,
      policy.minimumRequiredVersion,
      policy.minimumRequiredBuildNumber,
    );
    if (minCmp < 0) {
      return 'mandatory_update';
    }

    const latestCmp = compareVersionAndBuild(
      clientVersion,
      build,
      policy.latestVersion,
      policy.latestBuildNumber,
    );
    if (latestCmp < 0) {
      return policy.forceUpdate ? 'mandatory_update' : 'optional_update';
    }

    return 'up_to_date';
  }

  async getPolicyForPlatform(
    platform: AppPlatform,
    options?: { bypassCache?: boolean },
  ): Promise<AppUpdatePolicyRecord> {
    const cacheKey = this.getCacheKey(platform);
    if (!options?.bypassCache) {
      const cached = await this.redis.get<AppUpdatePolicyRecord>(cacheKey);
      if (cached && parseSemver(cached.latestVersion)) {
        return cached;
      }
    }

    const row = await this.prisma.platformSetting.findUnique({
      where: { key: this.getSettingKey(platform) },
    });

    const policy = row
      ? this.normalizePolicy(
          platform,
          row.value,
          row.updatedAt,
          row.updatedByStaffId,
        )
      : this.buildDefaultPolicy(platform);

    if (!options?.bypassCache) {
      await this.redis.set(cacheKey, policy, POLICY_CACHE_TTL_SECONDS);
    }
    return policy;
  }

  async getPublicPolicy(
    platformInput: string,
    clientVersion?: string,
    clientBuildNumber?: number,
  ): Promise<PublicAppUpdatePolicyResponse> {
    const platform = this.assertValidPlatform(platformInput);
    const policy = await this.getPolicyForPlatform(platform);
    const updateStatus = this.evaluateUpdateStatus(
      policy,
      clientVersion,
      clientBuildNumber,
    );

    return {
      ...policy,
      updateStatus,
      evaluatedAt: new Date().toISOString(),
    };
  }

  async getAdminPolicies(): Promise<Record<AppPlatform, AppUpdatePolicyRecord>> {
    const [android, ios] = await Promise.all([
      this.getPolicyForPlatform('android', { bypassCache: true }),
      this.getPolicyForPlatform('ios', { bypassCache: true }),
    ]);
    return { android, ios };
  }

  async upsertPolicy(
    platformInput: string,
    actorId: string,
    dto: UpsertAppUpdatePolicyDto,
    ipAddress?: string,
    userAgent?: string,
    staffId?: string | null,
  ): Promise<AppUpdatePolicyRecord> {
    const platform = this.assertValidPlatform(platformInput);

    const versionOrder = compareVersionAndBuild(
      dto.latestVersion,
      dto.latestBuildNumber,
      dto.minimumRequiredVersion,
      dto.minimumRequiredBuildNumber,
    );
    if (versionOrder < 0) {
      throw new BadRequestException(
        'latestVersion/latestBuildNumber cannot be lower than minimumRequiredVersion/minimumRequiredBuildNumber',
      );
    }

    const androidStoreUrl = this.assertValidStoreUrl(
      dto.androidStoreUrl,
      'androidStoreUrl',
    );
    const iosStoreUrl = this.assertValidStoreUrl(
      dto.iosStoreUrl,
      'iosStoreUrl',
    );

    const payload = {
      platform,
      latestVersion: dto.latestVersion.trim(),
      minimumRequiredVersion: dto.minimumRequiredVersion.trim(),
      latestBuildNumber: dto.latestBuildNumber,
      minimumRequiredBuildNumber: dto.minimumRequiredBuildNumber,
      forceUpdate: dto.forceUpdate,
      updateEnabled: dto.updateEnabled,
      updateTitle: dto.updateTitle.trim(),
      updateMessage: dto.updateMessage.trim(),
      androidStoreUrl,
      iosStoreUrl,
      releaseNotes: (dto.releaseNotes ?? '').trim(),
      maintenanceMode: dto.maintenanceMode,
      maintenanceMessage:
        (dto.maintenanceMessage ?? '').trim() ||
        'Deal One is currently undergoing scheduled maintenance. Please check back shortly.',
    };

    const settingKey = this.getSettingKey(platform);
    const resolvedStaffId = staffId === undefined ? actorId : staffId;

    const saved = await this.prisma.$transaction(async (tx) => {
      const existing = await tx.platformSetting.findUnique({
        where: { key: settingKey },
      });

      const setting = await tx.platformSetting.upsert({
        where: { key: settingKey },
        update: {
          value: payload as unknown as Prisma.InputJsonValue,
          ...(resolvedStaffId ? { updatedByStaffId: resolvedStaffId } : {}),
          updatedAt: new Date(),
        },
        create: {
          key: settingKey,
          value: payload as unknown as Prisma.InputJsonValue,
          description: `Mobile app update policy for ${platform}`,
          ...(resolvedStaffId ? { updatedByStaffId: resolvedStaffId } : {}),
        },
      });

      await tx.auditLog.create({
        data: {
          actorType: 'staff',
          actorId,
          action: existing
            ? 'APP_UPDATE_POLICY_UPDATED'
            : 'APP_UPDATE_POLICY_CREATED',
          targetEntity: 'app_update_policy',
          ipAddress: ipAddress?.slice(0, 50),
          userAgent: userAgent?.slice(0, 500),
          diffPayload: {
            platform,
            previousValue: existing?.value ?? null,
            newValue: payload as unknown as Prisma.InputJsonValue,
          },
        },
      });

      return setting;
    });

    await this.redis.del(this.getCacheKey(platform));
    this.logger.log(
      `Updated app update policy for ${platform}: latest=${payload.latestVersion}+${payload.latestBuildNumber}, min=${payload.minimumRequiredVersion}+${payload.minimumRequiredBuildNumber}, force=${payload.forceUpdate}, maintenance=${payload.maintenanceMode}`,
    );

    return this.normalizePolicy(
      platform,
      saved.value,
      saved.updatedAt,
      saved.updatedByStaffId,
    );
  }
}
