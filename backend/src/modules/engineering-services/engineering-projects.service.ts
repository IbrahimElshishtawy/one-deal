import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import {
  EngineeringMemberStatus,
  EngineeringMilestoneStatus,
  EngineeringProjectStatus,
} from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import {
  CreateEngineeringProjectDto,
  CreateMilestoneDto,
  InviteProjectMemberDto,
  LinkProjectTransactionDto,
  ListEngineeringProjectsQueryDto,
  RespondInvitationDto,
  ReviewMilestoneDto,
  UpdateEngineeringProjectDto,
  UpdateMilestoneProgressDto,
} from './dto/engineering-projects.dto';
import { ENGINEERING_SECTION_SLUG } from './engineering-locations.service';

const ENGINEERING_SLUGS = new Set([
  ENGINEERING_SECTION_SLUG,
  'home-services',
  'engineering-services',
  'services-engineering',
]);

@Injectable()
export class EngineeringProjectsService {
  constructor(private readonly prisma: PrismaService) {}

  private async assertProjectAccess(
    projectId: string,
    userId: string,
    requireOwner = false,
  ) {
    const project = await this.prisma.engineeringProject.findFirst({
      where: {
        id: projectId,
        sectionSlug: ENGINEERING_SECTION_SLUG,
        deletedAt: null,
      },
      include: {
        members: {
          where: { userId, status: EngineeringMemberStatus.ACCEPTED },
          take: 1,
        },
      },
    });

    if (!project) {
      throw new NotFoundException('Engineering project not found');
    }

    const isOwner = project.ownerUserId === userId;
    const isAcceptedMember = project.members.length > 0;

    if (requireOwner && !isOwner) {
      throw new ForbiddenException(
        'Only the project owner can perform this action',
      );
    }

    if (!isOwner && !isAcceptedMember) {
      throw new ForbiddenException(
        'You do not have access to this engineering project',
      );
    }

    return { project, isOwner, member: project.members[0] ?? null };
  }

  // =========================================================================
  // PROJECT CRUD
  // =========================================================================

  async listMyProjects(userId: string, query: ListEngineeringProjectsQueryDto) {
    const page = query.page ?? 1;
    const limit = Math.min(query.limit ?? 20, 50);
    const skip = (page - 1) * limit;

    const where: any = {
      sectionSlug: ENGINEERING_SECTION_SLUG,
      deletedAt: null,
      ...(query.status ? { status: query.status } : {}),
      OR: [
        { ownerUserId: userId },
        {
          members: {
            some: {
              userId,
              status: EngineeringMemberStatus.ACCEPTED,
            },
          },
        },
      ],
    };

    const [items, total] = await Promise.all([
      this.prisma.engineeringProject.findMany({
        where,
        orderBy: { updatedAt: 'desc' },
        skip,
        take: limit,
        include: {
          _count: {
            select: { transactions: true, members: true, milestones: true },
          },
        },
      }),
      this.prisma.engineeringProject.count({ where }),
    ]);

    return {
      sectionSlug: ENGINEERING_SECTION_SLUG,
      items: items.map((p: any) => ({
        ...p,
        estimatedBudget: p.estimatedBudget ? Number(p.estimatedBudget) : null,
        counts: p._count,
      })),
      meta: { page, limit, total, hasMore: skip + items.length < total },
    };
  }

  async createProject(userId: string, dto: CreateEngineeringProjectDto) {
    const created = await this.prisma.engineeringProject.create({
      data: {
        ownerUserId: userId,
        sectionSlug: ENGINEERING_SECTION_SLUG,
        name: dto.name.trim(),
        projectTypeKey: dto.projectTypeKey.trim(),
        specialtyKey: dto.specialtyKey?.trim() || null,
        description: dto.description?.trim() || null,
        savedLocationId: dto.savedLocationId ?? null,
        address: dto.address?.trim() || null,
        latitude: dto.latitude ?? null,
        longitude: dto.longitude ?? null,
        estimatedBudget: dto.estimatedBudget ?? null,
        startDate: dto.startDate ? new Date(dto.startDate) : null,
        expectedEndDate: dto.expectedEndDate
          ? new Date(dto.expectedEndDate)
          : null,
        status: EngineeringProjectStatus.PLANNING,
      },
    });
    return {
      ...created,
      estimatedBudget: created.estimatedBudget
        ? Number(created.estimatedBudget)
        : null,
    };
  }

  async getProjectDetail(userId: string, projectId: string) {
    await this.assertProjectAccess(projectId, userId, false);

    const project = await this.prisma.engineeringProject.findUnique({
      where: { id: projectId },
      include: {
        transactions: { orderBy: { createdAt: 'desc' } },
        members: { orderBy: { createdAt: 'desc' } },
        milestones: {
          orderBy: { sortOrder: 'asc' },
          include: {
            updates: { orderBy: { createdAt: 'desc' }, take: 5 },
          },
        },
      },
    });

    if (!project) {
      throw new NotFoundException('Engineering project not found');
    }

    const totalMilestones = project.milestones.length;
    const avgProgress =
      totalMilestones === 0
        ? 0
        : Math.round(
            project.milestones.reduce((acc, m) => acc + m.progressPercent, 0) /
              totalMilestones,
          );

    return {
      ...project,
      estimatedBudget: project.estimatedBudget
        ? Number(project.estimatedBudget)
        : null,
      overallProgressPercent: avgProgress,
    };
  }

  async updateProject(
    userId: string,
    projectId: string,
    dto: UpdateEngineeringProjectDto,
  ) {
    const { project } = await this.assertProjectAccess(projectId, userId, true);

    if (
      dto.expectedVersion !== undefined &&
      project.version !== dto.expectedVersion
    ) {
      throw new ConflictException(
        'Project was modified concurrently; please refresh and retry',
      );
    }

    const updated = await this.prisma.engineeringProject.update({
      where: { id: projectId },
      data: {
        ...(dto.name !== undefined ? { name: dto.name.trim() } : {}),
        ...(dto.projectTypeKey !== undefined
          ? { projectTypeKey: dto.projectTypeKey.trim() }
          : {}),
        ...(dto.description !== undefined
          ? { description: dto.description?.trim() || null }
          : {}),
        ...(dto.status !== undefined ? { status: dto.status } : {}),
        ...(dto.estimatedBudget !== undefined
          ? { estimatedBudget: dto.estimatedBudget }
          : {}),
        version: { increment: 1 },
      },
    });

    return {
      ...updated,
      estimatedBudget: updated.estimatedBudget
        ? Number(updated.estimatedBudget)
        : null,
    };
  }

  // =========================================================================
  // TRANSACTION LINKING (ENFORCES sectionSlug = services & OWNERSHIP)
  // =========================================================================

  async linkTransaction(
    userId: string,
    projectId: string,
    dto: LinkProjectTransactionDto,
  ) {
    await this.assertProjectAccess(projectId, userId, true);

    const tx = await this.prisma.commerceTransaction.findFirst({
      where: { id: dto.transactionId },
      select: { id: true, buyerUserId: true, sectionSlug: true },
    });

    if (!tx) {
      throw new NotFoundException('Transaction not found');
    }

    if (tx.buyerUserId !== userId) {
      throw new ForbiddenException(
        'You can only link transactions that you own',
      );
    }

    if (!tx.sectionSlug || !ENGINEERING_SLUGS.has(tx.sectionSlug.toLowerCase())) {
      throw new BadRequestException(
        'Only Engineering Services transactions can be linked to an Engineering Project',
      );
    }

    return this.prisma.engineeringProjectTransaction.upsert({
      where: {
        uq_eng_project_transaction: {
          projectId,
          transactionId: dto.transactionId,
        },
      },
      create: {
        projectId,
        transactionId: dto.transactionId,
        linkedByUserId: userId,
      },
      update: {},
    });
  }

  // =========================================================================
  // MEMBERS & INVITATIONS
  // =========================================================================

  async inviteMember(
    userId: string,
    projectId: string,
    dto: InviteProjectMemberDto,
  ) {
    await this.assertProjectAccess(projectId, userId, true);

    if (!dto.accountId && !dto.userId) {
      throw new BadRequestException(
        'Either accountId or userId is required to invite a project member',
      );
    }

    return this.prisma.engineeringProjectMember.create({
      data: {
        projectId,
        accountId: dto.accountId ?? null,
        userId: dto.userId ?? null,
        transactionId: dto.transactionId ?? null,
        role: dto.role.trim(),
        permissionsJson: dto.permissionsJson ?? {},
        status: EngineeringMemberStatus.PENDING,
        invitedByUserId: userId,
      },
    });
  }

  async respondToInvitation(
    userId: string,
    memberId: string,
    dto: RespondInvitationDto,
  ) {
    const member = await this.prisma.engineeringProjectMember.findFirst({
      where: { id: memberId, userId },
    });

    if (!member) {
      throw new NotFoundException('Project invitation not found');
    }

    if (member.status !== EngineeringMemberStatus.PENDING) {
      throw new BadRequestException('Invitation has already been responded to');
    }

    return this.prisma.engineeringProjectMember.update({
      where: { id: memberId },
      data: {
        status:
          dto.decision === 'ACCEPTED'
            ? EngineeringMemberStatus.ACCEPTED
            : EngineeringMemberStatus.REJECTED,
        respondedAt: new Date(),
      },
    });
  }

  async revokeMember(userId: string, projectId: string, memberId: string) {
    await this.assertProjectAccess(projectId, userId, true);

    const member = await this.prisma.engineeringProjectMember.findFirst({
      where: { id: memberId, projectId },
    });

    if (!member) {
      throw new NotFoundException('Project member not found');
    }

    return this.prisma.engineeringProjectMember.update({
      where: { id: memberId },
      data: {
        status: EngineeringMemberStatus.REVOKED,
        revokedAt: new Date(),
      },
    });
  }

  // =========================================================================
  // MILESTONES LIFECYCLE & BUYER REVIEW (OPTIMISTIC CONCURRENCY + AUDIT)
  // =========================================================================

  async createMilestone(
    userId: string,
    projectId: string,
    dto: CreateMilestoneDto,
  ) {
    await this.assertProjectAccess(projectId, userId, true);

    return this.prisma.$transaction(async (tx) => {
      const milestone = await tx.engineeringProjectMilestone.create({
        data: {
          projectId,
          transactionId: dto.transactionId ?? null,
          assignedAccountId: dto.assignedAccountId ?? null,
          title: dto.title.trim(),
          description: dto.description?.trim() || null,
          sortOrder: dto.sortOrder ?? 0,
          startDate: dto.startDate ? new Date(dto.startDate) : null,
          expectedEndDate: dto.expectedEndDate
            ? new Date(dto.expectedEndDate)
            : null,
          status: EngineeringMilestoneStatus.PENDING,
        },
      });

      await tx.engineeringProjectMilestoneUpdate.create({
        data: {
          milestoneId: milestone.id,
          actorUserId: userId,
          action: 'CREATED',
          newStatus: EngineeringMilestoneStatus.PENDING,
          progressPercent: 0,
        },
      });

      return milestone;
    });
  }

  async updateMilestoneProgress(
    userId: string,
    projectId: string,
    milestoneId: string,
    dto: UpdateMilestoneProgressDto,
  ) {
    const { isOwner } = await this.assertProjectAccess(
      projectId,
      userId,
      false,
    );

    if (isOwner) {
      throw new ForbiddenException(
        'Project owner cannot directly mutate provider progress; use the milestone review workflow',
      );
    }

    return this.prisma.$transaction(async (tx) => {
      const milestone = await tx.engineeringProjectMilestone.findFirst({
        where: { id: milestoneId, projectId },
      });

      if (!milestone) {
        throw new NotFoundException('Milestone not found');
      }

      if (milestone.status === EngineeringMilestoneStatus.APPROVED) {
        throw new BadRequestException(
          'Approved milestones cannot be modified without a formal change workflow',
        );
      }

      if (
        dto.expectedVersion !== undefined &&
        milestone.version !== dto.expectedVersion
      ) {
        throw new ConflictException(
          'Milestone was updated concurrently; please refresh and retry',
        );
      }

      const updated = await tx.engineeringProjectMilestone.update({
        where: { id: milestoneId },
        data: {
          status: dto.status,
          ...(dto.progressPercent !== undefined
            ? { progressPercent: dto.progressPercent }
            : {}),
          ...(dto.note !== undefined ? { providerNotes: dto.note.trim() } : {}),
          version: { increment: 1 },
        },
      });

      await tx.engineeringProjectMilestoneUpdate.create({
        data: {
          milestoneId,
          actorUserId: userId,
          action: 'PROGRESS_UPDATED',
          previousStatus: milestone.status,
          newStatus: dto.status,
          progressPercent: dto.progressPercent ?? milestone.progressPercent,
          note: dto.note?.trim() || null,
        },
      });

      return updated;
    });
  }

  async reviewMilestone(
    userId: string,
    projectId: string,
    milestoneId: string,
    dto: ReviewMilestoneDto,
  ) {
    await this.assertProjectAccess(projectId, userId, true);

    if (dto.decision === 'REJECT' && (!dto.reason || !dto.reason.trim())) {
      throw new BadRequestException(
        'A rejection reason is required when rejecting a milestone',
      );
    }

    return this.prisma.$transaction(async (tx) => {
      const milestone = await tx.engineeringProjectMilestone.findFirst({
        where: { id: milestoneId, projectId },
      });

      if (!milestone) {
        throw new NotFoundException('Milestone not found');
      }

      if (
        milestone.status !== EngineeringMilestoneStatus.SUBMITTED &&
        milestone.status !== EngineeringMilestoneStatus.UNDER_REVIEW
      ) {
        throw new BadRequestException(
          'Only submitted or under-review milestones can be reviewed',
        );
      }

      if (
        dto.expectedVersion !== undefined &&
        milestone.version !== dto.expectedVersion
      ) {
        throw new ConflictException(
          'Milestone was updated concurrently; please refresh and retry',
        );
      }

      const nextStatus =
        dto.decision === 'APPROVE'
          ? EngineeringMilestoneStatus.APPROVED
          : EngineeringMilestoneStatus.REJECTED;

      const updated = await tx.engineeringProjectMilestone.update({
        where: { id: milestoneId },
        data: {
          status: nextStatus,
          ...(dto.decision === 'APPROVE'
            ? { completedAt: new Date(), progressPercent: 100 }
            : {}),
          buyerNotes: dto.reason?.trim() || null,
          version: { increment: 1 },
        },
      });

      await tx.engineeringProjectMilestoneUpdate.create({
        data: {
          milestoneId,
          actorUserId: userId,
          action: dto.decision === 'APPROVE' ? 'BUYER_APPROVED' : 'BUYER_REJECTED',
          previousStatus: milestone.status,
          newStatus: nextStatus,
          progressPercent: updated.progressPercent,
          note: dto.reason?.trim() || null,
        },
      });

      return updated;
    });
  }
}
