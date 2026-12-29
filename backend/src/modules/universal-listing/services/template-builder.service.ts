import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Prisma, UleTemplateStatus } from '@prisma/client';
import { PrismaService } from '../../../core/database/prisma.service';
import { RedisService } from '../../../core/redis/redis.service';
import {
  ULE_ALLOWED_COMPONENTS,
  ULE_CACHE_KEYS,
  ULE_SECTION_SLUGS,
} from '../constants/ule-sections.constant';
import {
  CreateUleTemplateDto,
  RollbackUleTemplateDto,
  SaveUleTemplateDraftDto,
  UleTemplateSlotDto,
} from '../dto/ule-templates.dto';

@Injectable()
export class UleTemplateBuilderService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly redis: RedisService,
  ) {}

  async getOverview() {
    const [
      templatesByStatus,
      attributeGroupsCount,
      attributeDefsCount,
      actionPoliciesCount,
      recentAuditLogs,
    ] = await Promise.all([
      this.prisma.ulePageTemplate.groupBy({
        by: ['status'],
        _count: { _all: true },
      }),
      this.prisma.uleAttributeGroup.count(),
      this.prisma.uleAttributeDefinition.count(),
      this.prisma.uleActionPolicy.count(),
      this.prisma.auditLog.findMany({
        where: {
          targetEntity: {
            in: [
              'ule_page_template',
              'ule_action_policy',
              'ule_attribute_definition',
            ],
          },
        },
        orderBy: { createdAt: 'desc' },
        take: 10,
        select: {
          id: true,
          actorId: true,
          action: true,
          targetEntity: true,
          targetId: true,
          createdAt: true,
        },
      }),
    ]);

    const statusCounts: Record<string, number> = {
      DRAFT: 0,
      PUBLISHED: 0,
      ARCHIVED: 0,
    };
    for (const row of templatesByStatus) {
      statusCounts[row.status] = row._count._all;
    }

    return {
      sectionsCount: ULE_SECTION_SLUGS.length,
      sections: ULE_SECTION_SLUGS,
      allowedComponents: ULE_ALLOWED_COMPONENTS,
      templates: {
        total:
          statusCounts.DRAFT + statusCounts.PUBLISHED + statusCounts.ARCHIVED,
        draft: statusCounts.DRAFT,
        published: statusCounts.PUBLISHED,
        archived: statusCounts.ARCHIVED,
      },
      attributeGroupsCount,
      attributeDefinitionsCount: attributeDefsCount,
      actionPoliciesCount,
      recentAuditLogs,
    };
  }

  async listTemplates(sectionSlug?: string) {
    return this.prisma.ulePageTemplate.findMany({
      where: sectionSlug ? { sectionSlug } : undefined,
      include: {
        versions: {
          orderBy: { versionNumber: 'desc' },
          take: 10,
        },
      },
      orderBy: [{ sectionSlug: 'asc' }, { updatedAt: 'desc' }],
    });
  }

  validateLayoutSections(sections: UleTemplateSlotDto[]): {
    valid: boolean;
    errors: string[];
  } {
    const errors: string[] = [];
    if (!Array.isArray(sections) || sections.length === 0) {
      errors.push('Template must contain at least one whitelisted section component.');
      return { valid: false, errors };
    }

    const seen = new Set<string>();
    for (const slot of sections) {
      if (!(ULE_ALLOWED_COMPONENTS as readonly string[]).includes(slot.componentKey)) {
        errors.push(`Component "${slot.componentKey}" is not in ULE_ALLOWED_COMPONENTS.`);
      }
      if (seen.has(slot.componentKey)) {
        errors.push(`Duplicate component "${slot.componentKey}" in layout.`);
      }
      seen.add(slot.componentKey);
    }

    return { valid: errors.length === 0, errors };
  }

  async createTemplate(dto: CreateUleTemplateDto, adminId: string) {
    const validation = this.validateLayoutSections(dto.sections);
    if (!validation.valid) {
      throw new BadRequestException({
        message: 'Invalid template layout',
        errors: validation.errors,
      });
    }

    const existing = await this.prisma.ulePageTemplate.findUnique({
      where: {
        uq_ule_page_template_section_code: {
          sectionSlug: dto.sectionSlug,
          code: dto.code,
        },
      },
    });
    if (existing) {
      throw new ConflictException(
        `Template "${dto.code}" already exists in section "${dto.sectionSlug}".`,
      );
    }

    const created = await this.prisma.$transaction(async (tx) => {
      const tpl = await tx.ulePageTemplate.create({
        data: {
          sectionSlug: dto.sectionSlug,
          listingTypeId: dto.listingTypeId ?? null,
          code: dto.code,
          nameAr: dto.nameAr,
          nameEn: dto.nameEn,
          status: UleTemplateStatus.DRAFT,
          isDefault: dto.isDefault ?? false,
          createdByAdminId: adminId,
          updatedByAdminId: adminId,
        },
      });

      const v1 = await tx.ulePageTemplateVersion.create({
        data: {
          templateId: tpl.id,
          versionNumber: 1,
          status: UleTemplateStatus.DRAFT,
          layoutSchemaJson: { sections: dto.sections } as unknown as Prisma.InputJsonValue,
          changeSummary: dto.changeSummary ?? 'Initial draft',
          createdByAdminId: adminId,
        },
      });

      const updated = await tx.ulePageTemplate.update({
        where: { id: tpl.id },
        data: { draftVersionId: v1.id },
        include: { versions: true },
      });

      await tx.auditLog.create({
        data: {
          actorType: 'staff',
          actorId: adminId,
          action: 'ULE_TEMPLATE_CREATE',
          targetEntity: 'ule_page_template',
          targetId: tpl.id,
          diffPayload: { code: dto.code, sectionSlug: dto.sectionSlug, versionNumber: 1 },
        },
      });

      return updated;
    });

    return created;
  }

  async saveDraftVersion(
    templateId: string,
    dto: SaveUleTemplateDraftDto,
    adminId: string,
  ) {
    const validation = this.validateLayoutSections(dto.sections);
    if (!validation.valid) {
      throw new BadRequestException({
        message: 'Invalid template layout',
        errors: validation.errors,
      });
    }

    const template = await this.prisma.ulePageTemplate.findUnique({
      where: { id: templateId },
      include: {
        versions: { orderBy: { versionNumber: 'desc' }, take: 1 },
      },
    });
    if (!template) {
      throw new NotFoundException('Template not found.');
    }

    const nextVersionNumber = (template.versions[0]?.versionNumber ?? 0) + 1;

    return this.prisma.$transaction(async (tx) => {
      const version = await tx.ulePageTemplateVersion.create({
        data: {
          templateId,
          versionNumber: nextVersionNumber,
          status: UleTemplateStatus.DRAFT,
          layoutSchemaJson: { sections: dto.sections } as unknown as Prisma.InputJsonValue,
          themeOverridesJson: (dto.themeOverridesJson ?? {}) as Prisma.InputJsonValue,
          changeSummary: dto.changeSummary ?? `Draft v${nextVersionNumber}`,
          createdByAdminId: adminId,
        },
      });

      await tx.ulePageTemplate.update({
        where: { id: templateId },
        data: {
          draftVersionId: version.id,
          updatedByAdminId: adminId,
        },
      });

      await tx.auditLog.create({
        data: {
          actorType: 'staff',
          actorId: adminId,
          action: 'ULE_TEMPLATE_SAVE_DRAFT',
          targetEntity: 'ule_page_template',
          targetId: templateId,
          diffPayload: { versionId: version.id, versionNumber: nextVersionNumber },
        },
      });

      return version;
    });
  }

  async publishTemplate(templateId: string, adminId: string) {
    const template = await this.prisma.ulePageTemplate.findUnique({
      where: { id: templateId },
      include: { versions: true },
    });
    if (!template) {
      throw new NotFoundException('Template not found.');
    }

    const draftVersion = template.versions.find(
      (v) => v.id === template.draftVersionId,
    );
    if (!draftVersion) {
      throw new BadRequestException('No draft version available to publish.');
    }

    const layout = draftVersion.layoutSchemaJson as {
      sections?: UleTemplateSlotDto[];
    };
    const validation = this.validateLayoutSections(layout?.sections ?? []);
    if (!validation.valid) {
      throw new BadRequestException({
        message: 'Cannot publish invalid template version',
        errors: validation.errors,
      });
    }

    const published = await this.prisma.$transaction(async (tx) => {
      if (template.activeVersionId) {
        await tx.ulePageTemplateVersion.update({
          where: { id: template.activeVersionId },
          data: { status: UleTemplateStatus.ARCHIVED },
        });
      }

      const vPub = await tx.ulePageTemplateVersion.update({
        where: { id: draftVersion.id },
        data: {
          status: UleTemplateStatus.PUBLISHED,
          publishedAt: new Date(),
          publishedByAdminId: adminId,
        },
      });

      const tplPub = await tx.ulePageTemplate.update({
        where: { id: templateId },
        data: {
          status: UleTemplateStatus.PUBLISHED,
          activeVersionId: vPub.id,
          draftVersionId: null,
          updatedByAdminId: adminId,
        },
      });

      await tx.auditLog.create({
        data: {
          actorType: 'staff',
          actorId: adminId,
          action: 'ULE_TEMPLATE_PUBLISH',
          targetEntity: 'ule_page_template',
          targetId: templateId,
          diffPayload: {
            previousVersionId: template.activeVersionId,
            publishedVersionId: vPub.id,
            versionNumber: vPub.versionNumber,
          },
        },
      });

      return tplPub;
    });

    await this.redis
      .del(ULE_CACHE_KEYS.sectionConfig(template.sectionSlug))
      .catch(() => undefined);

    return published;
  }

  async rollbackTemplate(
    templateId: string,
    dto: RollbackUleTemplateDto,
    adminId: string,
  ) {
    const template = await this.prisma.ulePageTemplate.findUnique({
      where: { id: templateId },
      include: { versions: true },
    });
    if (!template) {
      throw new NotFoundException('Template not found.');
    }

    const target = template.versions.find((v) => v.id === dto.targetVersionId);
    if (!target) {
      throw new NotFoundException('Target template version not found.');
    }

    const rolled = await this.prisma.$transaction(async (tx) => {
      if (template.activeVersionId && template.activeVersionId !== target.id) {
        await tx.ulePageTemplateVersion.update({
          where: { id: template.activeVersionId },
          data: { status: UleTemplateStatus.ARCHIVED },
        });
      }

      await tx.ulePageTemplateVersion.update({
        where: { id: target.id },
        data: {
          status: UleTemplateStatus.PUBLISHED,
          publishedAt: new Date(),
          publishedByAdminId: adminId,
        },
      });

      const updated = await tx.ulePageTemplate.update({
        where: { id: templateId },
        data: {
          status: UleTemplateStatus.PUBLISHED,
          activeVersionId: target.id,
          updatedByAdminId: adminId,
        },
      });

      await tx.auditLog.create({
        data: {
          actorType: 'staff',
          actorId: adminId,
          action: 'ULE_TEMPLATE_ROLLBACK',
          targetEntity: 'ule_page_template',
          targetId: templateId,
          diffPayload: {
            previousVersionId: template.activeVersionId,
            targetVersionId: target.id,
            reason: dto.reason ?? null,
          },
        },
      });

      return updated;
    });

    await this.redis
      .del(ULE_CACHE_KEYS.sectionConfig(template.sectionSlug))
      .catch(() => undefined);

    return rolled;
  }
}
