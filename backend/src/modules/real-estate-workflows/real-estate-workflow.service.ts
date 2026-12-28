import {
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import {
  Prisma,
  RealEstateOfferStatus,
  RealEstatePaymentMethod,
  RealEstateWorkflowType,
} from '@prisma/client';
import { randomBytes } from 'crypto';
import { PrismaService } from '../../core/database/prisma.service';
import {
  CounterOfferDto,
  CreateProjectInquiryDto,
  CreateRentalRequestDto,
  ListWorkflowsQueryDto,
  SubmitOfferDto,
  TransitionWorkflowDto,
} from './dto/real-estate-workflow.dto';
import { assertValidTransition } from './real-estate-workflow.state-machine';

@Injectable()
export class RealEstateWorkflowService {
  constructor(private readonly prisma: PrismaService) {}

  private buildReference(prefix: string): string {
    const token = randomBytes(4).toString('hex').toUpperCase();
    return `RE-${prefix}-${Date.now().toString(36).toUpperCase()}-${token}`;
  }

  private async resolveListing(listingId: string) {
    const listing = await this.prisma.listing.findUnique({
      where: { id: listingId },
      select: {
        id: true,
        accountId: true,
        price: true,
        currency: true,
        projectId: true,
      },
    });
    if (!listing) {
      throw new NotFoundException('Property listing not found');
    }
    return listing;
  }

  private async isAccountMember(userId: string, accountId: string): Promise<boolean> {
    const member = await this.prisma.accountMember.findFirst({
      where: { userId, accountId },
      select: { id: true },
    });
    return Boolean(member);
  }

  async submitOffer(userId: string, dto: SubmitOfferDto) {
    const listing = await this.resolveListing(dto.listingId);
    const idempotencyKey = dto.idempotencyKey?.trim() || null;

    if (idempotencyKey) {
      const existing = await this.prisma.realEstateWorkflowSession.findFirst({
        where: {
          initiatorUserId: userId,
          workflowType: RealEstateWorkflowType.NEGOTIATION,
          idempotencyKey,
        },
        include: { offers: { orderBy: { createdAt: 'desc' } }, transitions: true },
      });
      if (existing) return existing;
    }

    const activeOfferForListing =
      await this.prisma.realEstateWorkflowSession.findFirst({
        where: {
          initiatorUserId: userId,
          listingId: listing.id,
          workflowType: RealEstateWorkflowType.NEGOTIATION,
          currentStatus: { in: ['PENDING', 'COUNTER_OFFERED', 'ACCEPTED'] },
        },
        select: { id: true },
      });
    if (activeOfferForListing) {
      throw new ConflictException(
        'لديك عرض سعر قائم بالفعل لهذا العقار، يمكنك متابعته من صفحة طلباتي',
      );
    }

    return this.prisma.$transaction(async (tx) => {
      const workflow = await tx.realEstateWorkflowSession.create({
        data: {
          reference: this.buildReference('NEG'),
          listingId: listing.id,
          initiatorUserId: userId,
          ownerAccountId: listing.accountId,
          workflowType: RealEstateWorkflowType.NEGOTIATION,
          currentStatus: 'PENDING',
          idempotencyKey,
          metadata: {
            initialListingPrice: listing.price?.toString() ?? null,
            paymentMethod: dto.paymentMethod,
          },
        },
      });

      await tx.realEstateOffer.create({
        data: {
          workflowId: workflow.id,
          offeredByUserId: userId,
          offeredByRole: 'BUYER',
          proposedPrice: new Prisma.Decimal(dto.proposedPrice),
          currency: dto.currency ?? listing.currency ?? 'EGP',
          paymentMethod: dto.paymentMethod,
          notes: dto.notes ?? null,
          status: RealEstateOfferStatus.PENDING,
        },
      });

      await tx.realEstateWorkflowTransition.create({
        data: {
          workflowId: workflow.id,
          previousState: null,
          newState: 'PENDING',
          actorId: userId,
          actorRole: 'BUYER',
          reason: dto.notes ?? 'Initial price offer submitted',
        },
      });

      await tx.outboxEvent.create({
        data: {
          aggregateType: 'REAL_ESTATE_WORKFLOW',
          aggregateId: workflow.id,
          eventType: 'REAL_ESTATE_OFFER_SUBMITTED',
          payload: {
            workflowId: workflow.id,
            reference: workflow.reference,
            listingId: listing.id,
            ownerAccountId: listing.accountId,
            buyerUserId: userId,
            proposedPrice: dto.proposedPrice,
            paymentMethod: dto.paymentMethod,
          },
        },
      });

      return tx.realEstateWorkflowSession.findUnique({
        where: { id: workflow.id },
        include: {
          offers: { orderBy: { createdAt: 'desc' } },
          transitions: { orderBy: { createdAt: 'asc' } },
        },
      });
    });
  }

  async counterOffer(userId: string, workflowId: string, dto: CounterOfferDto) {
    const workflow = await this.prisma.realEstateWorkflowSession.findUnique({
      where: { id: workflowId },
      include: { offers: { orderBy: { createdAt: 'desc' }, take: 1 } },
    });
    if (!workflow) throw new NotFoundException('Workflow session not found');
    if (workflow.workflowType !== RealEstateWorkflowType.NEGOTIATION) {
      throw new ConflictException('Workflow is not a negotiation session');
    }

    const isOwner = await this.isAccountMember(userId, workflow.ownerAccountId);
    const isBuyer = workflow.initiatorUserId === userId;
    if (!isOwner && !isBuyer) {
      throw new ForbiddenException('Not authorized to respond to this negotiation');
    }

    assertValidTransition(workflow.workflowType, workflow.currentStatus, 'COUNTER_OFFERED');

    const latestOffer = workflow.offers[0];
    const actorRole = isOwner ? 'OWNER' : 'BUYER';

    return this.prisma.$transaction(async (tx) => {
      if (latestOffer && latestOffer.status === RealEstateOfferStatus.PENDING) {
        await tx.realEstateOffer.update({
          where: { id: latestOffer.id },
          data: { status: RealEstateOfferStatus.COUNTER_OFFERED, respondedAt: new Date() },
        });
      }

      await tx.realEstateOffer.create({
        data: {
          workflowId: workflow.id,
          parentOfferId: latestOffer?.id ?? null,
          offeredByUserId: userId,
          offeredByRole: actorRole,
          proposedPrice: new Prisma.Decimal(dto.proposedPrice),
          currency: latestOffer?.currency ?? 'EGP',
          paymentMethod:
            dto.paymentMethod ?? latestOffer?.paymentMethod ?? RealEstatePaymentMethod.CASH,
          notes: dto.notes ?? null,
          status: RealEstateOfferStatus.PENDING,
        },
      });

      const updated = await tx.realEstateWorkflowSession.updateMany({
        where: { id: workflow.id, version: workflow.version },
        data: {
          currentStatus: 'COUNTER_OFFERED',
          version: { increment: 1 },
        },
      });
      if (updated.count === 0) {
        throw new ConflictException('Workflow was modified concurrently; please retry');
      }

      await tx.realEstateWorkflowTransition.create({
        data: {
          workflowId: workflow.id,
          previousState: workflow.currentStatus,
          newState: 'COUNTER_OFFERED',
          actorId: userId,
          actorRole,
          reason: dto.notes ?? 'Counter-offer submitted',
        },
      });

      await tx.outboxEvent.create({
        data: {
          aggregateType: 'REAL_ESTATE_WORKFLOW',
          aggregateId: workflow.id,
          eventType: 'REAL_ESTATE_COUNTER_OFFER_SUBMITTED',
          payload: {
            workflowId: workflow.id,
            listingId: workflow.listingId,
            actorId: userId,
            actorRole,
            proposedPrice: dto.proposedPrice,
          },
        },
      });

      return tx.realEstateWorkflowSession.findUnique({
        where: { id: workflow.id },
        include: {
          offers: { orderBy: { createdAt: 'desc' } },
          transitions: { orderBy: { createdAt: 'asc' } },
        },
      });
    });
  }

  async createRentalRequest(userId: string, dto: CreateRentalRequestDto) {
    const listing = await this.resolveListing(dto.listingId);
    const idempotencyKey = dto.idempotencyKey?.trim() || null;

    if (idempotencyKey) {
      const existing = await this.prisma.realEstateWorkflowSession.findFirst({
        where: {
          initiatorUserId: userId,
          workflowType: RealEstateWorkflowType.RENTAL,
          idempotencyKey,
        },
        include: { rentalRequest: true, transitions: true },
      });
      if (existing) return existing;
    }

    return this.prisma.$transaction(async (tx) => {
      const workflow = await tx.realEstateWorkflowSession.create({
        data: {
          reference: this.buildReference('RNT'),
          listingId: listing.id,
          initiatorUserId: userId,
          ownerAccountId: listing.accountId,
          workflowType: RealEstateWorkflowType.RENTAL,
          currentStatus: 'PENDING',
          idempotencyKey,
        },
      });

      await tx.realEstateRentalRequest.create({
        data: {
          workflowId: workflow.id,
          moveInDate: new Date(dto.moveInDate),
          leaseDurationMonths: dto.leaseDurationMonths,
          rentalAmount:
            dto.rentalAmount !== undefined ? new Prisma.Decimal(dto.rentalAmount) : listing.price,
          securityDeposit:
            dto.securityDeposit !== undefined ? new Prisma.Decimal(dto.securityDeposit) : null,
          currency: listing.currency ?? 'EGP',
          paymentTerms: dto.paymentTerms ?? null,
          notes: dto.notes ?? null,
          status: 'PENDING',
        },
      });

      await tx.realEstateWorkflowTransition.create({
        data: {
          workflowId: workflow.id,
          previousState: null,
          newState: 'PENDING',
          actorId: userId,
          actorRole: 'BUYER',
          reason: dto.notes ?? 'Rental request created',
        },
      });

      await tx.outboxEvent.create({
        data: {
          aggregateType: 'REAL_ESTATE_WORKFLOW',
          aggregateId: workflow.id,
          eventType: 'REAL_ESTATE_RENTAL_REQUESTED',
          payload: {
            workflowId: workflow.id,
            listingId: listing.id,
            ownerAccountId: listing.accountId,
            buyerUserId: userId,
            moveInDate: dto.moveInDate,
            leaseDurationMonths: dto.leaseDurationMonths,
          },
        },
      });

      return tx.realEstateWorkflowSession.findUnique({
        where: { id: workflow.id },
        include: {
          rentalRequest: true,
          transitions: { orderBy: { createdAt: 'asc' } },
        },
      });
    });
  }

  async createProjectInquiry(userId: string, dto: CreateProjectInquiryDto) {
    const listing = await this.resolveListing(dto.listingId);
    const workflowType =
      dto.inquiryType === 'UNIT_RESERVATION'
        ? RealEstateWorkflowType.UNIT_RESERVATION
        : dto.inquiryType === 'VIEWING_REQUEST'
          ? RealEstateWorkflowType.VIEWING
          : RealEstateWorkflowType.PAYMENT_PLAN_INQUIRY;

    const idempotencyKey = dto.idempotencyKey?.trim() || null;
    if (idempotencyKey) {
      const existing = await this.prisma.realEstateWorkflowSession.findFirst({
        where: { initiatorUserId: userId, workflowType, idempotencyKey },
        include: { projectInquiry: true, transitions: true },
      });
      if (existing) return existing;
    }

    const initialStatus = dto.inquiryType === 'UNIT_RESERVATION' ? 'UNIT_RESERVED' : 'PENDING';
    const projectId = dto.projectId ?? listing.projectId ?? null;

    try {
      return await this.prisma.$transaction(async (tx) => {
        if (dto.inquiryType === 'UNIT_RESERVATION' && projectId && dto.unitCode) {
          const activeReservation = await tx.realEstateProjectInquiry.findFirst({
            where: {
              projectId,
              unitCode: dto.unitCode,
              inquiryType: 'UNIT_RESERVATION',
              status: { in: ['UNIT_RESERVED', 'APPROVED'] },
            },
            select: { id: true },
          });
          if (activeReservation) {
            throw new ConflictException('Unit is already reserved');
          }
        }

        const workflow = await tx.realEstateWorkflowSession.create({
          data: {
            reference: this.buildReference(dto.inquiryType === 'UNIT_RESERVATION' ? 'RES' : 'PRJ'),
            listingId: listing.id,
            initiatorUserId: userId,
            ownerAccountId: listing.accountId,
            workflowType,
            currentStatus: initialStatus,
            idempotencyKey,
          },
        });

        await tx.realEstateProjectInquiry.create({
          data: {
            workflowId: workflow.id,
            inquiryType: dto.inquiryType,
            projectId,
            unitCode: dto.unitCode ?? null,
            preferredPlan: dto.preferredPlan ?? null,
            notes: dto.notes ?? null,
            status: initialStatus,
            reservedAt: dto.inquiryType === 'UNIT_RESERVATION' ? new Date() : null,
          },
        });

        await tx.realEstateWorkflowTransition.create({
          data: {
            workflowId: workflow.id,
            previousState: null,
            newState: initialStatus,
            actorId: userId,
            actorRole: 'BUYER',
            reason: dto.notes ?? `Created ${dto.inquiryType}`,
          },
        });

        await tx.outboxEvent.create({
          data: {
            aggregateType: 'REAL_ESTATE_WORKFLOW',
            aggregateId: workflow.id,
            eventType: `REAL_ESTATE_${dto.inquiryType}_CREATED`,
            payload: {
              workflowId: workflow.id,
              listingId: listing.id,
              ownerAccountId: listing.accountId,
              buyerUserId: userId,
              projectId,
              unitCode: dto.unitCode ?? null,
            },
          },
        });

        return tx.realEstateWorkflowSession.findUnique({
          where: { id: workflow.id },
          include: {
            projectInquiry: true,
            transitions: { orderBy: { createdAt: 'asc' } },
          },
        });
      });
    } catch (err) {
      if (
        err instanceof Prisma.PrismaClientKnownRequestError &&
        err.code === 'P2002'
      ) {
        throw new ConflictException('Unit is already reserved or duplicate request');
      }
      throw err;
    }
  }

  async transitionWorkflow(
    actorId: string,
    workflowId: string,
    dto: TransitionWorkflowDto,
    isAdmin = false,
  ) {
    const workflow = await this.prisma.realEstateWorkflowSession.findUnique({
      where: { id: workflowId },
    });
    if (!workflow) throw new NotFoundException('Workflow session not found');

    const isOwner = await this.isAccountMember(actorId, workflow.ownerAccountId);
    const isBuyer = workflow.initiatorUserId === actorId;
    if (!isAdmin && !isOwner && !isBuyer) {
      throw new ForbiddenException('Not authorized to transition this workflow');
    }

    assertValidTransition(workflow.workflowType, workflow.currentStatus, dto.toStatus);
    const actorRole = isAdmin ? 'ADMIN' : isOwner ? 'OWNER' : 'BUYER';

    return this.prisma.$transaction(async (tx) => {
      const updated = await tx.realEstateWorkflowSession.updateMany({
        where: { id: workflow.id, version: workflow.version },
        data: {
          currentStatus: dto.toStatus,
          version: { increment: 1 },
          cancellationReason:
            dto.toStatus === 'CANCELLED' ? dto.reason ?? workflow.cancellationReason : undefined,
        },
      });
      if (updated.count === 0) {
        throw new ConflictException('Workflow was modified concurrently; please retry');
      }

      if (workflow.workflowType === RealEstateWorkflowType.RENTAL) {
        await tx.realEstateRentalRequest.updateMany({
          where: { workflowId: workflow.id },
          data: { status: dto.toStatus },
        });
      }

      if (
        workflow.workflowType === RealEstateWorkflowType.PAYMENT_PLAN_INQUIRY ||
        workflow.workflowType === RealEstateWorkflowType.UNIT_RESERVATION
      ) {
        await tx.realEstateProjectInquiry.updateMany({
          where: { workflowId: workflow.id },
          data: {
            status: dto.toStatus,
            developerResponse: dto.developerResponse ?? undefined,
          },
        });
      }

      await tx.realEstateWorkflowTransition.create({
        data: {
          workflowId: workflow.id,
          previousState: workflow.currentStatus,
          newState: dto.toStatus,
          actorId,
          actorRole,
          reason: dto.reason ?? null,
          correlationId: dto.correlationId ?? null,
        },
      });

      if (isAdmin) {
        await tx.auditLog.create({
          data: {
            actorType: 'staff',
            actorId,
            action: `REAL_ESTATE_WORKFLOW_${dto.toStatus}`,
            targetEntity: 'REAL_ESTATE_WORKFLOW',
            targetId: workflow.id,
            diffPayload: {
              previousState: workflow.currentStatus,
              newState: dto.toStatus,
              reason: dto.reason ?? null,
            },
          },
        });
      }

      await tx.outboxEvent.create({
        data: {
          aggregateType: 'REAL_ESTATE_WORKFLOW',
          aggregateId: workflow.id,
          eventType: 'REAL_ESTATE_WORKFLOW_TRANSITIONED',
          payload: {
            workflowId: workflow.id,
            workflowType: workflow.workflowType,
            previousState: workflow.currentStatus,
            newState: dto.toStatus,
            actorId,
            actorRole,
          },
        },
      });

      return tx.realEstateWorkflowSession.findUnique({
        where: { id: workflow.id },
        include: {
          offers: { orderBy: { createdAt: 'desc' } },
          rentalRequest: true,
          projectInquiry: true,
          transitions: { orderBy: { createdAt: 'asc' } },
        },
      });
    });
  }

  async getByIdForUser(userId: string, workflowId: string, isAdmin = false) {
    const workflow = await this.prisma.realEstateWorkflowSession.findUnique({
      where: { id: workflowId },
      include: {
        offers: { orderBy: { createdAt: 'desc' } },
        rentalRequest: true,
        projectInquiry: true,
        transitions: { orderBy: { createdAt: 'asc' } },
      },
    });
    if (!workflow) throw new NotFoundException('Workflow session not found');

    if (!isAdmin) {
      const isOwner = await this.isAccountMember(userId, workflow.ownerAccountId);
      if (workflow.initiatorUserId !== userId && !isOwner) {
        throw new ForbiddenException('Not authorized to access this workflow session');
      }
    }
    return workflow;
  }

  async listMyWorkflows(userId: string, query: ListWorkflowsQueryDto) {
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;
    const where: Prisma.RealEstateWorkflowSessionWhereInput = {
      initiatorUserId: userId,
      ...(query.workflowType ? { workflowType: query.workflowType } : {}),
      ...(query.status ? { currentStatus: query.status } : {}),
      ...(query.listingId ? { listingId: query.listingId } : {}),
    };

    const [items, total] = await Promise.all([
      this.prisma.realEstateWorkflowSession.findMany({
        where,
        orderBy: { updatedAt: 'desc' },
        skip: (page - 1) * limit,
        take: limit,
        include: {
          offers: { orderBy: { createdAt: 'desc' }, take: 1 },
          rentalRequest: true,
          projectInquiry: true,
        },
      }),
      this.prisma.realEstateWorkflowSession.count({ where }),
    ]);

    return { items, total, page, limit };
  }

  async getAdminDashboardStats() {
    const grouped = await this.prisma.realEstateWorkflowSession.groupBy({
      by: ['workflowType', 'currentStatus'],
      _count: { _all: true },
    });

    const stats = {
      totalViewings: 0,
      pendingViewings: 0,
      confirmedViewings: 0,
      completedViewings: 0,
      activeNegotiations: 0,
      pendingOffers: 0,
      rentalRequests: 0,
      projectInquiries: 0,
      unitReservations: 0,
      cancelledOrExpired: 0,
    };

    for (const row of grouped) {
      const count = row._count._all;
      if (row.currentStatus === 'CANCELLED' || row.currentStatus === 'EXPIRED') {
        stats.cancelledOrExpired += count;
      }
      if (row.workflowType === RealEstateWorkflowType.VIEWING) {
        stats.totalViewings += count;
        if (row.currentStatus === 'PENDING') stats.pendingViewings += count;
        if (row.currentStatus === 'CONFIRMED') stats.confirmedViewings += count;
        if (row.currentStatus === 'COMPLETED') stats.completedViewings += count;
      } else if (row.workflowType === RealEstateWorkflowType.NEGOTIATION) {
        if (!['REJECTED', 'WITHDRAWN', 'CANCELLED', 'EXPIRED', 'AGREEMENT_REACHED'].includes(row.currentStatus)) {
          stats.activeNegotiations += count;
        }
        if (row.currentStatus === 'PENDING' || row.currentStatus === 'COUNTER_OFFERED') {
          stats.pendingOffers += count;
        }
      } else if (row.workflowType === RealEstateWorkflowType.RENTAL) {
        stats.rentalRequests += count;
      } else if (row.workflowType === RealEstateWorkflowType.PAYMENT_PLAN_INQUIRY) {
        stats.projectInquiries += count;
      } else if (row.workflowType === RealEstateWorkflowType.UNIT_RESERVATION) {
        stats.unitReservations += count;
      }
    }

    return stats;
  }

  async listAdminOperations(query: ListWorkflowsQueryDto) {
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;
    const where: Prisma.RealEstateWorkflowSessionWhereInput = {
      ...(query.workflowType ? { workflowType: query.workflowType } : {}),
      ...(query.status ? { currentStatus: query.status } : {}),
      ...(query.listingId ? { listingId: query.listingId } : {}),
      ...(query.search
        ? { reference: { contains: query.search.trim(), mode: 'insensitive' } }
        : {}),
    };

    const [items, total] = await Promise.all([
      this.prisma.realEstateWorkflowSession.findMany({
        where,
        orderBy: { updatedAt: 'desc' },
        skip: (page - 1) * limit,
        take: limit,
        include: {
          offers: { orderBy: { createdAt: 'desc' }, take: 3 },
          rentalRequest: true,
          projectInquiry: true,
          transitions: { orderBy: { createdAt: 'desc' }, take: 5 },
        },
      }),
      this.prisma.realEstateWorkflowSession.count({ where }),
    ]);

    return { items, total, page, limit };
  }
}
