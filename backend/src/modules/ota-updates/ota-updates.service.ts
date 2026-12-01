import {
  BadRequestException,
  ConflictException,
  Injectable,
  Logger,
  NotFoundException,
  ServiceUnavailableException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { OtaDeploymentStatus, OtaPlatform, OtaTrack } from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import { RedisService } from '../../core/redis/redis.service';
import {
  CreateOtaReleaseDto,
  DeployOtaPatchDto,
  OtaCicdCallbackDto,
  OtaTelemetryEventDto,
  RollbackOtaPatchDto,
} from './dto/ota-updates.dto';

const LOCK_TTL_SECONDS = 900; // 15 minutes max lock for a CI/CD build
const TRUSTED_PROD_BRANCHES = new Set(['main', 'master']);

@Injectable()
export class OtaUpdatesService {
  private readonly logger = new Logger(OtaUpdatesService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly redis: RedisService,
    private readonly configService: ConfigService,
  ) {}

  private getLockKey(platform: string, environment: string): string {
    return `ota:deploy:lock:${platform.toLowerCase()}:${environment.toLowerCase()}`;
  }

  private isTrustedProductionBranch(branch: string): boolean {
    const trimmed = branch.trim();
    return (
      TRUSTED_PROD_BRANCHES.has(trimmed) || trimmed.startsWith('release/')
    );
  }

  async getOverview() {
    const [
      androidRelease,
      iosRelease,
      totalPublished,
      failedCount,
      rolledBackCount,
      lastPublishedPatch,
      telemetryTotal,
      telemetryApplied,
      telemetryFailed,
    ] = await Promise.all([
      this.prisma.otaRelease.findFirst({
        where: { platform: 'ANDROID', channel: 'production' },
        orderBy: [{ deployedAt: 'desc' }, { createdAt: 'desc' }],
        include: {
          patches: {
            where: { deploymentStatus: 'PUBLISHED' },
            orderBy: { publishedAt: 'desc' },
            take: 1,
          },
        },
      }),
      this.prisma.otaRelease.findFirst({
        where: { platform: 'IOS', channel: 'production' },
        orderBy: [{ deployedAt: 'desc' }, { createdAt: 'desc' }],
        include: {
          patches: {
            where: { deploymentStatus: 'PUBLISHED' },
            orderBy: { publishedAt: 'desc' },
            take: 1,
          },
        },
      }),
      this.prisma.otaPatch.count({ where: { deploymentStatus: 'PUBLISHED' } }),
      this.prisma.otaPatch.count({ where: { deploymentStatus: 'FAILED' } }),
      this.prisma.otaPatch.count({
        where: {
          OR: [
            { deploymentStatus: 'ROLLED_BACK' },
            { rollbackStatus: 'ROLLED_BACK' },
          ],
        },
      }),
      this.prisma.otaPatch.findFirst({
        where: { deploymentStatus: 'PUBLISHED' },
        orderBy: { publishedAt: 'desc' },
      }),
      this.prisma.otaTelemetryEvent.count(),
      this.prisma.otaTelemetryEvent.count({
        where: { eventType: 'patch_applied' },
      }),
      this.prisma.otaTelemetryEvent.count({
        where: { eventType: 'download_failed' },
      }),
    ]);

    return {
      androidRelease,
      iosRelease,
      activePatchAndroid: androidRelease?.patches[0] ?? null,
      activePatchIos: iosRelease?.patches[0] ?? null,
      totalPublishedPatches: totalPublished,
      failedDeployments: failedCount,
      rolledBackPatches: rolledBackCount,
      lastDeploymentDate: lastPublishedPatch?.publishedAt ?? null,
      telemetry: {
        totalEvents: telemetryTotal,
        patchAppliedEvents: telemetryApplied,
        downloadFailedEvents: telemetryFailed,
        estimatedActiveDevices: null,
        note: 'Client-reported telemetry events only; Shorebird Console holds authoritative CDN installation counts.',
      },
    };
  }

  async listReleases(platform?: string, channel?: string) {
    return this.prisma.otaRelease.findMany({
      where: {
        ...(platform ? { platform: platform as OtaPlatform } : {}),
        ...(channel ? { channel } : {}),
      },
      include: {
        _count: { select: { patches: true } },
      },
      orderBy: [{ createdAt: 'desc' }],
      take: 50,
    });
  }

  async getReleaseById(id: string) {
    const release = await this.prisma.otaRelease.findUnique({
      where: { id },
      include: {
        patches: { orderBy: { createdAt: 'desc' } },
      },
    });
    if (!release) {
      throw new NotFoundException(`OTA release '${id}' not found`);
    }
    return release;
  }

  async registerRelease(
    staffId: string,
    dto: CreateOtaReleaseDto,
    ipAddress?: string,
    userAgent?: string,
  ) {
    const channel = dto.channel ?? 'production';

    return this.prisma.$transaction(async (tx) => {
      const release = await tx.otaRelease.upsert({
        where: {
          uq_ota_release_platform_ver_build_channel: {
            platform: dto.platform as OtaPlatform,
            version: dto.version.trim(),
            buildNumber: dto.buildNumber,
            channel,
          },
        },
        update: {
          shorebirdReleaseId: dto.shorebirdReleaseId.trim(),
          shorebirdAppId: dto.shorebirdAppId.trim(),
          gitCommitSha: dto.gitCommitSha.trim(),
          status: 'PUBLISHED',
          deployedAt: new Date(),
        },
        create: {
          platform: dto.platform as OtaPlatform,
          version: dto.version.trim(),
          buildNumber: dto.buildNumber,
          shorebirdReleaseId: dto.shorebirdReleaseId.trim(),
          shorebirdAppId: dto.shorebirdAppId.trim(),
          channel,
          gitCommitSha: dto.gitCommitSha.trim(),
          status: 'PUBLISHED',
          createdByStaffId: staffId,
          deployedAt: new Date(),
        },
      });

      await tx.auditLog.create({
        data: {
          actorType: 'staff',
          actorId: staffId,
          action: 'OTA_RELEASE_REGISTERED',
          targetEntity: 'ota_release',
          ipAddress: ipAddress?.slice(0, 50),
          userAgent: userAgent?.slice(0, 500),
          diffPayload: {
            releaseId: release.id,
            platform: release.platform,
            version: release.version,
            buildNumber: release.buildNumber,
            channel: release.channel,
          },
        },
      });

      return release;
    });
  }

  async listPatches(platform?: string, releaseId?: string, status?: string) {
    return this.prisma.otaPatch.findMany({
      where: {
        ...(platform ? { platform: platform as OtaPlatform } : {}),
        ...(releaseId ? { releaseId } : {}),
        ...(status ? { deploymentStatus: status as OtaDeploymentStatus } : {}),
      },
      include: {
        release: {
          select: {
            id: true,
            version: true,
            buildNumber: true,
            platform: true,
            channel: true,
          },
        },
      },
      orderBy: [{ createdAt: 'desc' }],
      take: 100,
    });
  }

  async deployPatch(
    staffId: string,
    dto: DeployOtaPatchDto,
    ipAddress?: string,
    userAgent?: string,
  ) {
    // 1. Idempotency check
    const existingByKey = await this.prisma.otaPatch.findUnique({
      where: { idempotencyKey: dto.idempotencyKey.trim() },
    });
    if (existingByKey) {
      return existingByKey;
    }

    const environment = dto.environment ?? 'production';
    const track = (dto.track ?? 'STABLE') as OtaTrack;

    // 2. Branch protection for production
    if (
      environment === 'production' &&
      !this.isTrustedProductionBranch(dto.sourceBranch)
    ) {
      throw new BadRequestException(
        `Production OTA patches can only be deployed from 'main', 'master', or 'release/*' branches (got '${dto.sourceBranch}')`,
      );
    }

    // 3. Validate target release
    const release = await this.prisma.otaRelease.findUnique({
      where: { id: dto.releaseId },
    });
    if (!release) {
      throw new NotFoundException(`Target release '${dto.releaseId}' not found`);
    }
    if (release.platform !== dto.platform) {
      throw new BadRequestException(
        `Release platform (${release.platform}) does not match requested platform (${dto.platform})`,
      );
    }
    if (release.status !== 'PUBLISHED') {
      throw new BadRequestException(
        `Target release must be PUBLISHED before patching (current: ${release.status})`,
      );
    }

    // 4. Acquire deployment lock
    const lockKey = this.getLockKey(dto.platform, environment);
    const activeLock = await this.redis.get<string>(lockKey);
    if (activeLock) {
      throw new ConflictException(
        `A deployment is already in progress for ${dto.platform} (${environment}). Lock holder: ${activeLock}`,
      );
    }

    await this.redis.set(lockKey, dto.idempotencyKey, LOCK_TTL_SECONDS);

    let patch;
    try {
      patch = await this.prisma.$transaction(async (tx) => {
        const created = await tx.otaPatch.create({
          data: {
            releaseId: release.id,
            platform: dto.platform as OtaPlatform,
            track,
            environment,
            description: dto.description.trim(),
            releaseNotes: dto.releaseNotes?.trim() ?? null,
            sourceBranch: dto.sourceBranch.trim(),
            gitCommitSha: dto.gitCommitSha.trim(),
            rolloutPercentage: dto.rolloutPercentage ?? 100,
            deploymentStatus: 'QUEUED',
            idempotencyKey: dto.idempotencyKey.trim(),
            createdByStaffId: staffId,
            approvedByStaffId: staffId,
          },
        });

        await tx.auditLog.create({
          data: {
            actorType: 'staff',
            actorId: staffId,
            action: 'OTA_PATCH_DEPLOYMENT_REQUESTED',
            targetEntity: 'ota_patch',
            ipAddress: ipAddress?.slice(0, 50),
            userAgent: userAgent?.slice(0, 500),
            diffPayload: {
              patchId: created.id,
              releaseId: release.id,
              platform: dto.platform,
              environment,
              track,
              commitSha: dto.gitCommitSha,
            },
          },
        });

        return created;
      });
    } catch (err) {
      await this.redis.del(lockKey);
      throw err;
    }

    // 5. Trigger CI/CD GitHub Actions workflow
    try {
      await this.triggerGithubWorkflow({
        patchId: patch.id,
        action: 'patch',
        platform: dto.platform.toLowerCase(),
        environment,
        releaseVersion: release.version,
        buildNumber: release.buildNumber,
        track: track.toLowerCase(),
        commitSha: dto.gitCommitSha.trim(),
        ref: dto.sourceBranch.trim(),
      });
    } catch (err) {
      await this.redis.del(lockKey);
      const message =
        err instanceof Error ? err.message : 'CI/CD dispatch failed';
      await this.prisma.otaPatch.update({
        where: { id: patch.id },
        data: {
          deploymentStatus: 'FAILED',
          errorMessage: message,
        },
      });
      throw new ServiceUnavailableException(
        `Failed to dispatch Shorebird CI/CD job: ${message}`,
      );
    }

    return patch;
  }

  async rollbackPatch(
    patchId: string,
    staffId: string,
    dto: RollbackOtaPatchDto,
    ipAddress?: string,
    userAgent?: string,
  ) {
    const patch = await this.prisma.otaPatch.findUnique({
      where: { id: patchId },
      include: { release: true },
    });
    if (!patch) {
      throw new NotFoundException(`OTA patch '${patchId}' not found`);
    }
    if (patch.deploymentStatus !== 'PUBLISHED') {
      throw new BadRequestException(
        `Only PUBLISHED patches can be rolled back (current: ${patch.deploymentStatus})`,
      );
    }
    if (!patch.patchNumber) {
      throw new BadRequestException(
        'Cannot rollback patch without a Shorebird patch number',
      );
    }

    const lockKey = this.getLockKey(patch.platform, patch.environment);
    const activeLock = await this.redis.get<string>(lockKey);
    if (activeLock) {
      throw new ConflictException(
        `Another OTA operation is in progress for ${patch.platform} (${patch.environment})`,
      );
    }
    await this.redis.set(lockKey, `rollback:${patch.id}`, LOCK_TTL_SECONDS);

    await this.prisma.$transaction(async (tx) => {
      await tx.otaPatch.update({
        where: { id: patch.id },
        data: {
          deploymentStatus: 'ROLLING_BACK',
          rollbackStatus: 'ROLLING_BACK',
          rollbackLogs: `Rollback requested by staff ${staffId}: ${dto.reason.trim()}`,
        },
      });

      await tx.auditLog.create({
        data: {
          actorType: 'staff',
          actorId: staffId,
          action: 'OTA_PATCH_ROLLBACK_REQUESTED',
          targetEntity: 'ota_patch',
          ipAddress: ipAddress?.slice(0, 50),
          userAgent: userAgent?.slice(0, 500),
          diffPayload: {
            patchId: patch.id,
            patchNumber: patch.patchNumber,
            reason: dto.reason.trim(),
          },
        },
      });
    });

    try {
      await this.triggerGithubWorkflow({
        patchId: patch.id,
        action: 'rollback',
        platform: patch.platform.toLowerCase(),
        environment: patch.environment,
        releaseVersion: patch.release.version,
        buildNumber: patch.release.buildNumber,
        track: patch.track.toLowerCase(),
        commitSha: patch.gitCommitSha,
        ref: patch.sourceBranch,
        patchNumber: patch.patchNumber,
      });
    } catch (err) {
      await this.redis.del(lockKey);
      const message =
        err instanceof Error ? err.message : 'Rollback CI/CD dispatch failed';
      await this.prisma.otaPatch.update({
        where: { id: patch.id },
        data: {
          deploymentStatus: 'PUBLISHED',
          rollbackStatus: 'FAILED',
          errorMessage: message,
        },
      });
      throw new ServiceUnavailableException(
        `Failed to dispatch Shorebird rollback job: ${message}`,
      );
    }

    return this.prisma.otaPatch.findUnique({ where: { id: patch.id } });
  }

  async cancelPatch(
    patchId: string,
    staffId: string,
    ipAddress?: string,
    userAgent?: string,
  ) {
    const patch = await this.prisma.otaPatch.findUnique({
      where: { id: patchId },
    });
    if (!patch) {
      throw new NotFoundException(`OTA patch '${patchId}' not found`);
    }
    const cancellable: OtaDeploymentStatus[] = [
      'DRAFT',
      'PENDING_APPROVAL',
      'APPROVED',
      'QUEUED',
    ];
    if (!cancellable.includes(patch.deploymentStatus)) {
      throw new BadRequestException(
        `Patch in status '${patch.deploymentStatus}' cannot be cancelled`,
      );
    }

    const updated = await this.prisma.$transaction(async (tx) => {
      const res = await tx.otaPatch.update({
        where: { id: patch.id },
        data: { deploymentStatus: 'CANCELLED' },
      });
      await tx.auditLog.create({
        data: {
          actorType: 'staff',
          actorId: staffId,
          action: 'OTA_PATCH_CANCELLED',
          targetEntity: 'ota_patch',
          ipAddress: ipAddress?.slice(0, 50),
          userAgent: userAgent?.slice(0, 500),
          diffPayload: { patchId: patch.id },
        },
      });
      return res;
    });

    await this.redis.del(this.getLockKey(patch.platform, patch.environment));
    return updated;
  }

  async handleCicdCallback(dto: OtaCicdCallbackDto) {
    const patch = await this.prisma.otaPatch.findUnique({
      where: { id: dto.patchId },
    });
    if (!patch) {
      throw new NotFoundException(`OTA patch '${dto.patchId}' not found`);
    }

    const isRollback = dto.action === 'rollback';
    const nextStatus = dto.status as OtaDeploymentStatus;

    const terminalStatuses: OtaDeploymentStatus[] = [
      'PUBLISHED',
      'FAILED',
      'ROLLED_BACK',
      'CANCELLED',
    ];

    const updated = await this.prisma.$transaction(async (tx) => {
      const data: Record<string, unknown> = {
        ...(dto.cicdRunId ? { cicdRunId: dto.cicdRunId } : {}),
        ...(dto.cicdWorkflowUrl ? { cicdWorkflowUrl: dto.cicdWorkflowUrl } : {}),
        ...(dto.errorMessage ? { errorMessage: dto.errorMessage } : {}),
      };

      if (isRollback) {
        data.rollbackStatus = nextStatus;
        if (nextStatus === 'ROLLED_BACK') {
          data.deploymentStatus = 'ROLLED_BACK';
          data.rolledBackAt = new Date();
        } else if (nextStatus === 'FAILED') {
          data.deploymentStatus = 'PUBLISHED';
        }
        if (dto.logs) {
          data.rollbackLogs = dto.logs;
        }
      } else {
        data.deploymentStatus = nextStatus;
        if (dto.patchNumber !== undefined) {
          data.patchNumber = dto.patchNumber;
        }
        if (nextStatus === 'PUBLISHED') {
          data.publishedAt = new Date();
        }
        if (dto.logs) {
          data.deploymentLogs = dto.logs;
        }
      }

      const res = await tx.otaPatch.update({
        where: { id: patch.id },
        data,
      });

      await tx.auditLog.create({
        data: {
          actorType: 'system',
          actorId: 'cicd-webhook',
          action: isRollback
            ? 'OTA_CICD_ROLLBACK_CALLBACK'
            : 'OTA_CICD_DEPLOY_CALLBACK',
          targetEntity: 'ota_patch',
          diffPayload: {
            patchId: patch.id,
            status: nextStatus,
            patchNumber: dto.patchNumber ?? null,
            cicdRunId: dto.cicdRunId ?? null,
          },
        },
      });

      return res;
    });

    if (terminalStatuses.includes(nextStatus)) {
      await this.redis.del(this.getLockKey(patch.platform, patch.environment));
    }

    this.logger.log(
      `OTA CI/CD callback processed for patch ${patch.id}: action=${dto.action ?? 'patch'}, status=${nextStatus}`,
    );

    return updated;
  }

  async recordTelemetry(dto: OtaTelemetryEventDto) {
    return this.prisma.otaTelemetryEvent.create({
      data: {
        platform: dto.platform as OtaPlatform,
        appVersion: dto.appVersion.trim(),
        buildNumber: dto.buildNumber,
        patchNumber: dto.patchNumber ?? null,
        eventType: dto.eventType,
        deviceHash: dto.deviceHash?.trim() ?? null,
        errorMessage: dto.errorMessage?.trim() ?? null,
      },
    });
  }

  async getAnalytics() {
    const [byPlatform, byEventType, versionDistribution, rollbackHistory] =
      await Promise.all([
        this.prisma.otaTelemetryEvent.groupBy({
          by: ['platform'],
          _count: { _all: true },
        }),
        this.prisma.otaTelemetryEvent.groupBy({
          by: ['eventType'],
          _count: { _all: true },
        }),
        this.prisma.otaTelemetryEvent.groupBy({
          by: ['platform', 'appVersion', 'patchNumber'],
          _count: { _all: true },
          orderBy: { _count: { platform: 'desc' } },
          take: 25,
        }),
        this.prisma.otaPatch.findMany({
          where: {
            OR: [
              { deploymentStatus: 'ROLLED_BACK' },
              { rollbackStatus: 'ROLLED_BACK' },
            ],
          },
          orderBy: { rolledBackAt: 'desc' },
          take: 20,
        }),
      ]);

    return {
      telemetryByPlatform: byPlatform,
      telemetryByEventType: byEventType,
      versionDistribution,
      rollbackHistory,
      estimatedActiveDevices: null,
      metricsDisclaimer:
        'Metrics reflect client-reported telemetry events. Shorebird Console provides authoritative CDN patch download analytics.',
    };
  }

  protected async triggerGithubWorkflow(payload: {
    patchId: string;
    action: 'patch' | 'rollback';
    platform: string;
    environment: string;
    releaseVersion: string;
    buildNumber: number;
    track: string;
    commitSha: string;
    ref: string;
    patchNumber?: number;
  }): Promise<void> {
    const token = this.configService.get<string>('GITHUB_TOKEN');
    const repo = this.configService.get<string>('GITHUB_REPOSITORY');
    const workflowId =
      this.configService.get<string>('OTA_GITHUB_WORKFLOW_ID') ??
      'shorebird-ota-deploy.yml';

    if (!token || !repo) {
      throw new Error(
        'GITHUB_TOKEN and GITHUB_REPOSITORY must be configured to trigger Shorebird CI/CD deployments',
      );
    }

    const url = `https://api.github.com/repos/${repo}/actions/workflows/${workflowId}/dispatches`;
    const response = await fetch(url, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${token}`,
        Accept: 'application/vnd.github+json',
        'Content-Type': 'application/json',
        'X-GitHub-Api-Version': '2022-11-28',
      },
      body: JSON.stringify({
        ref: payload.ref,
        inputs: {
          patch_id: payload.patchId,
          action: payload.action,
          platform: payload.platform,
          environment: payload.environment,
          release_version: payload.releaseVersion,
          build_number: String(payload.buildNumber),
          track: payload.track,
          commit_sha: payload.commitSha,
          ...(payload.patchNumber !== undefined
            ? { patch_number: String(payload.patchNumber) }
            : {}),
        },
      }),
    });

    if (!response.ok) {
      const body = await response.text().catch(() => '');
      throw new Error(
        `GitHub Actions dispatch returned ${response.status}: ${body.slice(0, 300)}`,
      );
    }
  }
}
