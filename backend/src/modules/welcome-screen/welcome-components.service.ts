import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import * as crypto from 'crypto';
import { AppConfigStatus, Prisma } from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import { SecurityAuditService } from '../../core/security/security-audit.service';
import {
  AttachComponentMediaDto,
  CreateWelcomeComponentDto,
  ReorderWelcomeComponentsDto,
  UpdateWelcomeComponentDto,
} from './dto/welcome-screen.dto';
import {
  validateComponentContentConfig,
  validateComponentStyleConfig,
  validateNavigationTarget,
  validateSafeMediaUrl,
} from './dto/welcome-component.validation';
import { WelcomeScreenService } from './welcome-screen.service';

const COMPONENT_INCLUDE = {
  media: { orderBy: { sortOrder: 'asc' as const } },
} satisfies Prisma.WelcomeComponentInclude;

@Injectable()
export class WelcomeComponentsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly screenService: WelcomeScreenService,
    private readonly securityAudit: SecurityAuditService,
  ) {}

  private validateScheduleWindow(
    startsAt?: string | Date | null,
    endsAt?: string | Date | null,
  ) {
    if (!startsAt || !endsAt) return;
    const start = new Date(startsAt);
    const end = new Date(endsAt);
    if (end <= start) {
      throw new BadRequestException(
        'endsAt must be strictly greater than startsAt.',
      );
    }
  }

  private async touchDraftEtag(versionId: string) {
    const components = await this.prisma.welcomeComponent.findMany({
      where: { versionId },
      orderBy: { sortOrder: 'asc' },
      include: COMPONENT_INCLUDE,
    });
    const etag = this.screenService.computeEtag(
      components.map((c) => this.screenService.projectPublicComponent(c)),
    );
    await this.prisma.welcomeScreenVersion.update({
      where: { id: versionId },
      data: { etag },
    });
  }

  async getComponentById(componentId: string, tenantId?: string | null) {
    const component = await this.prisma.welcomeComponent.findUnique({
      where: { id: componentId },
      include: {
        ...COMPONENT_INCLUDE,
        screenVersion: { include: { screen: true } },
      },
    });
    if (!component) {
      throw new NotFoundException(
        `Welcome component "${componentId}" not found.`,
      );
    }
    if (
      tenantId !== undefined &&
      component.screenVersion.screen.tenantId !== tenantId
    ) {
      throw new NotFoundException(
        `Welcome component "${componentId}" not found.`,
      );
    }
    return this.screenService.projectPublicComponent(component);
  }

  async createComponent(dto: CreateWelcomeComponentDto, staffId: string) {
    const slug = dto.slug ?? 'default';
    const tenantId = dto.tenantId ?? null;
    const { draft } = await this.screenService.getOrCreateDraftVersion(
      slug,
      tenantId,
      staffId,
    );

    validateNavigationTarget(dto.navigationType, dto.navigationTarget);
    this.validateScheduleWindow(dto.startsAt, dto.endsAt);

    const validatedStyle = validateComponentStyleConfig(dto.styleConfig);
    const validatedContent = validateComponentContentConfig(
      dto.type,
      dto.contentConfig,
    );

    if (dto.media) {
      for (const m of dto.media) {
        if (!validateSafeMediaUrl(m.url)) {
          throw new BadRequestException(`Unsafe media URL "${m.url}".`);
        }
      }
    }

    const stableKey =
      dto.stableKey?.trim() ||
      `${dto.type.toLowerCase().replace(/_/g, '-')}-${crypto.randomBytes(4).toString('hex')}`;

    const nextSortOrder =
      dto.sortOrder !== undefined ? dto.sortOrder : draft.components.length;

    const created = await this.prisma.welcomeComponent.create({
      data: {
        versionId: draft.id,
        stableKey,
        type: dto.type,
        sortOrder: nextSortOrder,
        isEnabled: dto.isEnabled ?? true,
        isVisible: dto.isVisible ?? true,
        titleAr: dto.titleAr ?? null,
        titleEn: dto.titleEn ?? null,
        subtitleAr: dto.subtitleAr ?? null,
        subtitleEn: dto.subtitleEn ?? null,
        bodyAr: dto.bodyAr ?? null,
        bodyEn: dto.bodyEn ?? null,
        ctaLabelAr: dto.ctaLabelAr ?? null,
        ctaLabelEn: dto.ctaLabelEn ?? null,
        navigationTarget: dto.navigationTarget ?? null,
        navigationType: dto.navigationType ?? 'route',
        styleConfig: validatedStyle as Prisma.InputJsonValue,
        contentConfig: validatedContent as Prisma.InputJsonValue,
        startsAt: dto.startsAt ? new Date(dto.startsAt) : null,
        endsAt: dto.endsAt ? new Date(dto.endsAt) : null,
        media: dto.media?.length
          ? {
              create: dto.media.map((m, idx) => ({
                slot: m.slot ?? 'primary',
                url: m.url,
                storageKey: m.storageKey ?? null,
                altAr: m.altAr ?? null,
                altEn: m.altEn ?? null,
                contentType: m.contentType ?? null,
                sizeBytes: m.sizeBytes ?? null,
                sortOrder: m.sortOrder ?? idx,
              })),
            }
          : undefined,
      },
      include: COMPONENT_INCLUDE,
    });

    await this.touchDraftEtag(draft.id);

    await this.securityAudit.logEvent({
      action: 'WELCOME_COMPONENT_CREATED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'WelcomeComponent',
      targetId: created.id,
      metadata: {
        versionId: draft.id,
        stableKey: created.stableKey,
        type: created.type,
      },
    });

    return this.screenService.projectPublicComponent(created);
  }

  async updateComponent(
    componentId: string,
    dto: UpdateWelcomeComponentDto,
    staffId: string,
    tenantId?: string | null,
  ) {
    const existing = await this.prisma.welcomeComponent.findUnique({
      where: { id: componentId },
      include: {
        screenVersion: { include: { screen: true } },
      },
    });

    if (!existing) {
      throw new NotFoundException(
        `Welcome component "${componentId}" not found.`,
      );
    }

    if (
      tenantId !== undefined &&
      existing.screenVersion.screen.tenantId !== tenantId
    ) {
      throw new NotFoundException(
        `Welcome component "${componentId}" not found.`,
      );
    }

    if (existing.screenVersion.status !== AppConfigStatus.DRAFT) {
      throw new BadRequestException(
        'Cannot modify a component on a non-draft version. Edit the current draft instead.',
      );
    }

    if (
      dto.expectedRevision !== undefined &&
      existing.revision !== dto.expectedRevision
    ) {
      throw new ConflictException(
        `Component was modified concurrently (expected revision ${dto.expectedRevision}, current is ${existing.revision}).`,
      );
    }

    const effectiveType = dto.type ?? existing.type;
    const effectiveNavType = dto.navigationType ?? existing.navigationType;
    const effectiveNavTarget =
      dto.navigationTarget !== undefined
        ? dto.navigationTarget
        : existing.navigationTarget;

    validateNavigationTarget(effectiveNavType, effectiveNavTarget);

    const effectiveStartsAt =
      dto.startsAt !== undefined ? dto.startsAt : existing.startsAt;
    const effectiveEndsAt =
      dto.endsAt !== undefined ? dto.endsAt : existing.endsAt;
    this.validateScheduleWindow(effectiveStartsAt, effectiveEndsAt);

    const validatedStyle =
      dto.styleConfig !== undefined
        ? validateComponentStyleConfig(dto.styleConfig)
        : undefined;
    const validatedContent =
      dto.contentConfig !== undefined
        ? validateComponentContentConfig(effectiveType, dto.contentConfig)
        : undefined;

    const updated = await this.prisma.welcomeComponent.update({
      where: { id: componentId },
      data: {
        ...(dto.type !== undefined ? { type: dto.type } : {}),
        ...(dto.sortOrder !== undefined ? { sortOrder: dto.sortOrder } : {}),
        ...(dto.isEnabled !== undefined ? { isEnabled: dto.isEnabled } : {}),
        ...(dto.isVisible !== undefined ? { isVisible: dto.isVisible } : {}),
        ...(dto.titleAr !== undefined ? { titleAr: dto.titleAr } : {}),
        ...(dto.titleEn !== undefined ? { titleEn: dto.titleEn } : {}),
        ...(dto.subtitleAr !== undefined ? { subtitleAr: dto.subtitleAr } : {}),
        ...(dto.subtitleEn !== undefined ? { subtitleEn: dto.subtitleEn } : {}),
        ...(dto.bodyAr !== undefined ? { bodyAr: dto.bodyAr } : {}),
        ...(dto.bodyEn !== undefined ? { bodyEn: dto.bodyEn } : {}),
        ...(dto.ctaLabelAr !== undefined ? { ctaLabelAr: dto.ctaLabelAr } : {}),
        ...(dto.ctaLabelEn !== undefined ? { ctaLabelEn: dto.ctaLabelEn } : {}),
        ...(dto.navigationTarget !== undefined
          ? { navigationTarget: dto.navigationTarget }
          : {}),
        ...(dto.navigationType !== undefined
          ? { navigationType: dto.navigationType }
          : {}),
        ...(validatedStyle !== undefined
          ? { styleConfig: validatedStyle as Prisma.InputJsonValue }
          : {}),
        ...(validatedContent !== undefined
          ? { contentConfig: validatedContent as Prisma.InputJsonValue }
          : {}),
        ...(dto.startsAt !== undefined
          ? { startsAt: dto.startsAt ? new Date(dto.startsAt) : null }
          : {}),
        ...(dto.endsAt !== undefined
          ? { endsAt: dto.endsAt ? new Date(dto.endsAt) : null }
          : {}),
        revision: { increment: 1 },
      },
      include: COMPONENT_INCLUDE,
    });

    await this.touchDraftEtag(existing.versionId);

    await this.securityAudit.logEvent({
      action: 'WELCOME_COMPONENT_UPDATED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'WelcomeComponent',
      targetId: updated.id,
      metadata: {
        versionId: existing.versionId,
        stableKey: updated.stableKey,
        revision: updated.revision,
      },
    });

    return this.screenService.projectPublicComponent(updated);
  }

  async deleteComponent(
    componentId: string,
    staffId: string,
    tenantId?: string | null,
  ) {
    const existing = await this.prisma.welcomeComponent.findUnique({
      where: { id: componentId },
      include: {
        screenVersion: { include: { screen: true } },
      },
    });

    if (!existing) {
      throw new NotFoundException(
        `Welcome component "${componentId}" not found.`,
      );
    }
    if (
      tenantId !== undefined &&
      existing.screenVersion.screen.tenantId !== tenantId
    ) {
      throw new NotFoundException(
        `Welcome component "${componentId}" not found.`,
      );
    }
    if (existing.screenVersion.status !== AppConfigStatus.DRAFT) {
      throw new BadRequestException(
        'Cannot delete a component from a non-draft version.',
      );
    }

    await this.prisma.$transaction(async (tx) => {
      await tx.welcomeComponent.delete({ where: { id: componentId } });
      const remaining = await tx.welcomeComponent.findMany({
        where: { versionId: existing.versionId },
        orderBy: { sortOrder: 'asc' },
        select: { id: true },
      });
      for (let i = 0; i < remaining.length; i++) {
        await tx.welcomeComponent.update({
          where: { id: remaining[i].id },
          data: { sortOrder: i },
        });
      }
    });

    await this.touchDraftEtag(existing.versionId);

    await this.securityAudit.logEvent({
      action: 'WELCOME_COMPONENT_DELETED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'WelcomeComponent',
      targetId: componentId,
      metadata: {
        versionId: existing.versionId,
        stableKey: existing.stableKey,
      },
    });

    return { deleted: true, id: componentId };
  }

  async reorderComponents(dto: ReorderWelcomeComponentsDto, staffId: string) {
    const slug = dto.slug ?? 'default';
    const tenantId = dto.tenantId ?? null;
    const { draft } = await this.screenService.getOrCreateDraftVersion(
      slug,
      tenantId,
      staffId,
    );

    const draftIds = new Set(draft.components.map((c) => c.id));
    for (const id of dto.componentIds) {
      if (!draftIds.has(id)) {
        throw new BadRequestException(
          `Component "${id}" does not belong to the current draft version.`,
        );
      }
    }

    await this.prisma.$transaction(async (tx) => {
      for (let i = 0; i < dto.componentIds.length; i++) {
        await tx.welcomeComponent.update({
          where: { id: dto.componentIds[i] },
          data: { sortOrder: i },
        });
      }
    });

    await this.touchDraftEtag(draft.id);

    await this.securityAudit.logEvent({
      action: 'WELCOME_COMPONENTS_REORDERED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'WelcomeScreenVersion',
      targetId: draft.id,
      metadata: { order: dto.componentIds },
    });

    const reordered = await this.prisma.welcomeComponent.findMany({
      where: { versionId: draft.id },
      orderBy: { sortOrder: 'asc' },
      include: COMPONENT_INCLUDE,
    });

    return reordered.map((c) => this.screenService.projectPublicComponent(c));
  }

  async attachMedia(
    componentId: string,
    dto: AttachComponentMediaDto,
    staffId: string,
  ) {
    if (!validateSafeMediaUrl(dto.url)) {
      throw new BadRequestException(`Unsafe media URL "${dto.url}".`);
    }

    const existing = await this.prisma.welcomeComponent.findUnique({
      where: { id: componentId },
      include: { screenVersion: true },
    });
    if (!existing) {
      throw new NotFoundException(
        `Welcome component "${componentId}" not found.`,
      );
    }
    if (existing.screenVersion.status !== AppConfigStatus.DRAFT) {
      throw new BadRequestException(
        'Cannot attach media to a non-draft component.',
      );
    }

    const slot = dto.slot ?? 'primary';
    const replaceSlot = dto.replaceSlot ?? true;

    const media = await this.prisma.$transaction(async (tx) => {
      if (replaceSlot) {
        await tx.welcomeComponentMedia.deleteMany({
          where: { componentId, slot },
        });
      }
      const created = await tx.welcomeComponentMedia.create({
        data: {
          componentId,
          slot,
          url: dto.url,
          storageKey: dto.storageKey ?? null,
          altAr: dto.altAr ?? null,
          altEn: dto.altEn ?? null,
          contentType: dto.contentType ?? null,
          sizeBytes: dto.sizeBytes ?? null,
          sortOrder: dto.sortOrder ?? 0,
        },
      });
      await tx.welcomeComponent.update({
        where: { id: componentId },
        data: { revision: { increment: 1 } },
      });
      return created;
    });

    await this.touchDraftEtag(existing.versionId);

    await this.securityAudit.logEvent({
      action: 'WELCOME_COMPONENT_MEDIA_ATTACHED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'WelcomeComponentMedia',
      targetId: media.id,
      metadata: { componentId, slot, url: media.url },
    });

    return media;
  }

  async removeMedia(componentId: string, mediaId: string, staffId: string) {
    const media = await this.prisma.welcomeComponentMedia.findFirst({
      where: { id: mediaId, componentId },
      include: { component: { include: { screenVersion: true } } },
    });
    if (!media) {
      throw new NotFoundException(
        `Media "${mediaId}" not found on component "${componentId}".`,
      );
    }
    if (media.component.screenVersion.status !== AppConfigStatus.DRAFT) {
      throw new BadRequestException(
        'Cannot delete media from a non-draft component.',
      );
    }

    await this.prisma.$transaction([
      this.prisma.welcomeComponentMedia.delete({ where: { id: mediaId } }),
      this.prisma.welcomeComponent.update({
        where: { id: componentId },
        data: { revision: { increment: 1 } },
      }),
    ]);

    await this.touchDraftEtag(media.component.versionId);

    await this.securityAudit.logEvent({
      action: 'WELCOME_COMPONENT_MEDIA_REMOVED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'WelcomeComponentMedia',
      targetId: mediaId,
      metadata: { componentId },
    });

    return { deleted: true, id: mediaId };
  }
}
