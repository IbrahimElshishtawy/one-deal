import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Prisma, WorkflowVersionStatus } from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import {
  CreateWorkflowDefinitionDto,
  CreateWorkflowVersionDto,
  PublishWorkflowVersionDto,
  ToggleWorkflowDto,
  UpsertTransactionStatusConfigDto,
} from './dto/workflow.dto';
import { validateWorkflowGraph } from './workflow-validator';

@Injectable()
export class WorkflowsService {
  constructor(private readonly prisma: PrismaService) {}

  async listDefinitions(sectionSlug?: string) {
    return this.prisma.workflowDefinition.findMany({
      where: sectionSlug ? { sectionSlug } : undefined,
      include: {
        versions: {
          orderBy: { versionNumber: 'desc' },
          take: 5,
        },
      },
      orderBy: [{ sectionSlug: 'asc' }, { code: 'asc' }],
    });
  }

  async getActiveWorkflow(sectionSlug: string, transactionType?: string) {
    if (!sectionSlug || sectionSlug.trim().length < 2) {
      throw new BadRequestException('A valid sectionSlug is required');
    }

    const def = await this.prisma.workflowDefinition.findFirst({
      where: {
        sectionSlug: sectionSlug.trim(),
        isEnabled: true,
        ...(transactionType ? { transactionType: transactionType.trim() } : {}),
        activeVersionId: { not: null },
      },
      orderBy: { updatedAt: 'desc' },
    });

    if (!def || !def.activeVersionId) {
      throw new NotFoundException(
        `No active workflow found for section "${sectionSlug}"`,
      );
    }

    return this.getVersionDetails(def.activeVersionId);
  }

  async getVersionDetails(versionId: string) {
    const version = await this.prisma.workflowVersion.findUnique({
      where: { id: versionId },
      include: {
        definition: true,
        steps: { orderBy: { sortOrder: 'asc' } },
        transitions: true,
      },
    });

    if (!version) {
      throw new NotFoundException('Workflow version not found');
    }

    return version;
  }

  async getAllowedActions(
    workflowVersionId: string,
    currentStepKey: string,
    actorRole: string,
  ) {
    const transitions = await this.prisma.workflowTransition.findMany({
      where: { workflowVersionId, fromStepKey: currentStepKey },
    });

    return transitions.filter((t) => {
      const roles = Array.isArray(t.allowedRoles)
        ? (t.allowedRoles as string[])
        : [];
      return roles.includes(actorRole);
    });
  }

  async evaluateTransition(
    workflowVersionId: string,
    currentStepKey: string,
    actionKey: string,
    actorRole: string,
  ) {
    const transition = await this.prisma.workflowTransition.findUnique({
      where: {
        uq_workflow_transition_action: {
          workflowVersionId,
          fromStepKey: currentStepKey,
          actionKey,
        },
      },
    });

    if (!transition) {
      throw new ConflictException(
        `Illegal workflow transition: action "${actionKey}" is not valid from step "${currentStepKey}"`,
      );
    }

    const allowedRoles = Array.isArray(transition.allowedRoles)
      ? (transition.allowedRoles as string[])
      : [];

    if (!allowedRoles.includes(actorRole)) {
      throw new ForbiddenException(
        `Role "${actorRole}" is not authorized to perform "${actionKey}" at step "${currentStepKey}"`,
      );
    }

    const targetStep = await this.prisma.workflowStep.findUnique({
      where: {
        uq_workflow_step_key: {
          workflowVersionId,
          stepKey: transition.toStepKey,
        },
      },
    });

    if (!targetStep) {
      throw new ConflictException(
        `Target workflow step "${transition.toStepKey}" not found in version`,
      );
    }

    return { transition, targetStep };
  }

  async createDefinition(staffId: string, dto: CreateWorkflowDefinitionDto) {
    const existing = await this.prisma.workflowDefinition.findUnique({
      where: { code: dto.code },
    });
    if (existing) {
      throw new ConflictException(
        `Workflow definition with code "${dto.code}" already exists`,
      );
    }

    return this.prisma.workflowDefinition.create({
      data: {
        code: dto.code,
        sectionSlug: dto.sectionSlug,
        transactionType: dto.transactionType,
        nameEn: dto.nameEn,
        nameAr: dto.nameAr,
        descriptionEn: dto.descriptionEn,
        descriptionAr: dto.descriptionAr,
        createdById: staffId,
      },
    });
  }

  async toggleDefinition(
    staffId: string,
    definitionId: string,
    dto: ToggleWorkflowDto,
  ) {
    const def = await this.prisma.workflowDefinition.findUnique({
      where: { id: definitionId },
    });
    if (!def) {
      throw new NotFoundException('Workflow definition not found');
    }

    return this.prisma.$transaction(async (tx) => {
      const updated = await tx.workflowDefinition.update({
        where: { id: definitionId },
        data: { isEnabled: dto.isEnabled },
      });

      await tx.auditLog.create({
        data: {
          actorId: staffId,
          actorType: 'staff',
          action: dto.isEnabled ? 'WORKFLOW_ENABLED' : 'WORKFLOW_DISABLED',
          targetEntity: 'WorkflowDefinition',
          targetId: definitionId,
          diffPayload: {
            before: { isEnabled: def.isEnabled },
            after: { isEnabled: dto.isEnabled },
            reason: dto.reason,
          },
        },
      });

      return updated;
    });
  }

  async createDraftVersion(
    staffId: string,
    definitionId: string,
    dto: CreateWorkflowVersionDto,
  ) {
    const validation = validateWorkflowGraph(dto.steps, dto.transitions);
    if (!validation.valid) {
      throw new BadRequestException({
        message: 'Workflow configuration is invalid',
        errors: validation.errors,
        warnings: validation.warnings,
      });
    }

    try {
      return await this.prisma.$transaction(async (tx) => {
        const def = await tx.workflowDefinition.findUnique({
          where: { id: definitionId },
        });
        if (!def) {
          throw new NotFoundException('Workflow definition not found');
        }

        const latest = await tx.workflowVersion.findFirst({
          where: { workflowDefinitionId: definitionId },
          orderBy: { versionNumber: 'desc' },
        });
        const nextVersionNumber = (latest?.versionNumber ?? 0) + 1;

        return tx.workflowVersion.create({
          data: {
            workflowDefinitionId: definitionId,
            versionNumber: nextVersionNumber,
            status: WorkflowVersionStatus.DRAFT,
            changelog: dto.changelog,
            createdById: staffId,
            steps: {
              create: dto.steps.map((s) => ({
                stepKey: s.stepKey,
                nameEn: s.nameEn,
                nameAr: s.nameAr,
                descriptionEn: s.descriptionEn,
                descriptionAr: s.descriptionAr,
                sortOrder: s.sortOrder,
                mappedMainStatus: s.mappedMainStatus,
                isMandatory: s.isMandatory ?? true,
                isTerminal: s.isTerminal ?? false,
                allowCancellation: s.allowCancellation ?? true,
                responsibleRoles: s.responsibleRoles,
                requiredAction: s.requiredAction,
                requiredDocuments: s.requiredDocuments ?? [],
                approvalsRequired: s.approvalsRequired ?? [],
                slaHours: s.slaHours,
              })),
            },
            transitions: {
              create: dto.transitions.map((t) => ({
                fromStepKey: t.fromStepKey,
                toStepKey: t.toStepKey,
                actionKey: t.actionKey,
                labelEn: t.labelEn,
                labelAr: t.labelAr,
                allowedRoles: t.allowedRoles,
                notifyEvents: t.notifyEvents ?? [],
              })),
            },
          },
          include: {
            steps: { orderBy: { sortOrder: 'asc' } },
            transitions: true,
          },
        });
      });
    } catch (err) {
      if (
        err instanceof Prisma.PrismaClientKnownRequestError &&
        err.code === 'P2002'
      ) {
        throw new ConflictException(
          'Concurrent draft version creation detected; please retry.',
        );
      }
      throw err;
    }
  }

  async previewVersion(versionId: string) {
    const version = await this.getVersionDetails(versionId);
    const validation = validateWorkflowGraph(
      version.steps.map((s) => ({
        stepKey: s.stepKey,
        nameEn: s.nameEn,
        nameAr: s.nameAr,
        sortOrder: s.sortOrder,
        mappedMainStatus: s.mappedMainStatus,
        isMandatory: s.isMandatory,
        isTerminal: s.isTerminal,
        allowCancellation: s.allowCancellation,
        responsibleRoles: (s.responsibleRoles as string[]) ?? [],
      })),
      version.transitions.map((t) => ({
        fromStepKey: t.fromStepKey,
        toStepKey: t.toStepKey,
        actionKey: t.actionKey,
        labelEn: t.labelEn,
        labelAr: t.labelAr,
        allowedRoles: (t.allowedRoles as string[]) ?? [],
      })),
    );

    const prevActiveId = version.definition.activeVersionId;
    const activeTransactionsUsingOldVersion = prevActiveId
      ? await this.prisma.commerceTransaction.count({
          where: {
            workflowVersionId: prevActiveId,
            mainStatus: { notIn: ['COMPLETED', 'CANCELLED', 'EXPIRED'] },
          },
        })
      : 0;

    return {
      version,
      validation,
      impact: {
        activeTransactionsRetainingPreviousVersion:
          activeTransactionsUsingOldVersion,
        policy:
          'Existing active transactions continue on their locked workflow version; new transactions will use this version upon publish.',
      },
    };
  }

  async publishVersion(
    staffId: string,
    versionId: string,
    dto: PublishWorkflowVersionDto,
  ) {
    return this.prisma.$transaction(async (tx) => {
      const version = await tx.workflowVersion.findUnique({
        where: { id: versionId },
        include: {
          definition: true,
          steps: { orderBy: { sortOrder: 'asc' } },
          transitions: true,
        },
      });

      if (!version) {
        throw new NotFoundException('Workflow version not found');
      }

      if (version.status !== WorkflowVersionStatus.DRAFT) {
        throw new ConflictException(
          `Only DRAFT workflow versions can be published (current status: ${version.status})`,
        );
      }

      const validation = validateWorkflowGraph(
        version.steps.map((s) => ({
          stepKey: s.stepKey,
          nameEn: s.nameEn,
          nameAr: s.nameAr,
          sortOrder: s.sortOrder,
          mappedMainStatus: s.mappedMainStatus,
          isMandatory: s.isMandatory,
          isTerminal: s.isTerminal,
          allowCancellation: s.allowCancellation,
          responsibleRoles: (s.responsibleRoles as string[]) ?? [],
        })),
        version.transitions.map((t) => ({
          fromStepKey: t.fromStepKey,
          toStepKey: t.toStepKey,
          actionKey: t.actionKey,
          labelEn: t.labelEn,
          labelAr: t.labelAr,
          allowedRoles: (t.allowedRoles as string[]) ?? [],
        })),
      );

      if (!validation.valid) {
        throw new BadRequestException({
          message: 'Cannot publish invalid workflow version',
          errors: validation.errors,
        });
      }

      const prevActiveId = version.definition.activeVersionId;

      // Atomic conditional update on WorkflowDefinition to prevent concurrent publishes
      const defUpdate = await tx.workflowDefinition.updateMany({
        where: {
          id: version.workflowDefinitionId,
          activeVersionId: prevActiveId,
        },
        data: { activeVersionId: versionId },
      });

      if (defUpdate.count === 0) {
        throw new ConflictException(
          'Concurrent workflow publish detected; active version changed. Please retry.',
        );
      }

      if (prevActiveId) {
        await tx.workflowVersion.update({
          where: { id: prevActiveId },
          data: { status: WorkflowVersionStatus.ARCHIVED },
        });
      }

      const published = await tx.workflowVersion.update({
        where: { id: versionId },
        data: {
          status: WorkflowVersionStatus.PUBLISHED,
          publishedAt: new Date(),
          publishedById: staffId,
        },
      });

      await tx.auditLog.create({
        data: {
          actorId: staffId,
          actorType: 'staff',
          action: 'WORKFLOW_VERSION_PUBLISHED',
          targetEntity: 'WorkflowVersion',
          targetId: versionId,
          diffPayload: {
            before: { activeVersionId: prevActiveId },
            after: {
              activeVersionId: versionId,
              versionNumber: version.versionNumber,
            },
            reason: dto.reason,
          },
        },
      });

      return published;
    });
  }

  async listStatusConfigs() {
    return this.prisma.transactionStatusConfig.findMany({
      orderBy: { statusKey: 'asc' },
    });
  }

  async upsertStatusConfig(
    staffId: string,
    dto: UpsertTransactionStatusConfigDto,
  ) {
    return this.prisma.$transaction(async (tx) => {
      const existing = await tx.transactionStatusConfig.findUnique({
        where: { statusKey: dto.statusKey },
      });

      const saved = await tx.transactionStatusConfig.upsert({
        where: { statusKey: dto.statusKey },
        create: {
          statusKey: dto.statusKey,
          labelEn: dto.labelEn,
          labelAr: dto.labelAr,
          isTerminal: dto.isTerminal,
          allowedDomains: dto.allowedDomains,
          allowedRoles: dto.allowedRoles,
          notifyTemplate: dto.notifyTemplate,
          updatedById: staffId,
        },
        update: {
          labelEn: dto.labelEn,
          labelAr: dto.labelAr,
          isTerminal: dto.isTerminal,
          allowedDomains: dto.allowedDomains,
          allowedRoles: dto.allowedRoles,
          notifyTemplate: dto.notifyTemplate,
          updatedById: staffId,
        },
      });

      await tx.auditLog.create({
        data: {
          actorId: staffId,
          actorType: 'staff',
          action: existing
            ? 'TRANSACTION_STATUS_CONFIG_UPDATED'
            : 'TRANSACTION_STATUS_CONFIG_CREATED',
          targetEntity: 'TransactionStatusConfig',
          targetId: saved.id,
          diffPayload: {
            before: existing
              ? {
                  labelEn: existing.labelEn,
                  labelAr: existing.labelAr,
                  isTerminal: existing.isTerminal,
                  allowedDomains: existing.allowedDomains,
                  allowedRoles: existing.allowedRoles,
                }
              : null,
            after: {
              statusKey: saved.statusKey,
              labelEn: saved.labelEn,
              labelAr: saved.labelAr,
              isTerminal: saved.isTerminal,
              allowedDomains: saved.allowedDomains,
              allowedRoles: saved.allowedRoles,
            },
            reason: dto.reason,
          },
        },
      });

      return saved;
    });
  }
}
