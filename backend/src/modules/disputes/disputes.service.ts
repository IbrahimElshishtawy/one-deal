import {
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import {
  TransactionDisputeStatus,
  UnifiedTransactionStatus,
} from '@prisma/client';
import { randomBytes } from 'crypto';
import { PrismaService } from '../../core/database/prisma.service';
import {
  AddDisputeEvidenceDto,
  AddDisputeMessageDto,
  AssignDisputeDto,
  OpenDisputeDto,
  ResolveDisputeDto,
} from './dto/dispute.dto';

@Injectable()
export class DisputesService {
  constructor(private readonly prisma: PrismaService) {}

  private generateReference(): string {
    const suffix = randomBytes(4).toString('hex').toUpperCase();
    return `DSP-${Date.now().toString(36).toUpperCase()}-${suffix}`;
  }

  private async verifyParticipant(userId: string, transactionId: string) {
    const tx = await this.prisma.commerceTransaction.findUnique({
      where: { id: transactionId },
    });
    if (!tx) throw new NotFoundException('Transaction not found');

    if (tx.buyerUserId === userId) {
      return { transaction: tx, role: 'BUYER' as const };
    }
    const member = await this.prisma.accountMember.findFirst({
      where: { userId, accountId: tx.sellerAccountId },
      select: { id: true },
    });
    if (member) {
      return { transaction: tx, role: 'SELLER' as const };
    }
    throw new ForbiddenException(
      'You are not an authorized participant in this transaction',
    );
  }

  async openDispute(
    userId: string,
    transactionId: string,
    dto: OpenDisputeDto,
  ) {
    const { role } = await this.verifyParticipant(userId, transactionId);

    const existingOpen = await this.prisma.transactionDispute.findFirst({
      where: {
        transactionId,
        status: {
          notIn: [
            TransactionDisputeStatus.RESOLVED,
            TransactionDisputeStatus.REJECTED,
            TransactionDisputeStatus.CLOSED,
          ],
        },
      },
      select: { id: true },
    });
    if (existingOpen) {
      throw new ConflictException(
        'An active dispute already exists for this transaction',
      );
    }

    return this.prisma.$transaction(async (tx) => {
      const dispute = await tx.transactionDispute.create({
        data: {
          reference: this.generateReference(),
          transactionId,
          openedByRole: role,
          openedByUserId: userId,
          category: dto.category,
          reason: dto.reason.trim(),
          status: TransactionDisputeStatus.OPEN,
        },
      });

      await tx.commerceTransaction.update({
        where: { id: transactionId },
        data: {
          isDisputed: true,
          mainStatus: UnifiedTransactionStatus.DISPUTED,
          currentStatus: UnifiedTransactionStatus.DISPUTED,
          version: { increment: 1 },
        },
      });

      await tx.transactionEvent.create({
        data: {
          transactionId,
          eventType: 'DISPUTE_OPENED',
          actorType: role,
          actorId: userId,
          toStatus: UnifiedTransactionStatus.DISPUTED,
          summary: `Dispute ${dispute.reference} opened (${dto.category})`,
          payload: { disputeId: dispute.id, category: dto.category },
        },
      });

      await tx.outboxEvent.create({
        data: {
          aggregateType: 'TransactionDispute',
          aggregateId: dispute.id,
          eventType: 'dispute.opened',
          payload: { disputeId: dispute.id, transactionId, category: dto.category },
        },
      });

      return dispute;
    });
  }

  async listForTransaction(userId: string, transactionId: string) {
    await this.verifyParticipant(userId, transactionId);
    return this.prisma.transactionDispute.findMany({
      where: { transactionId },
      orderBy: { createdAt: 'desc' },
      include: {
        evidences: { orderBy: { createdAt: 'asc' } },
        messages: {
          where: { isInternal: false },
          orderBy: { createdAt: 'asc' },
        },
      },
    });
  }

  async getById(userId: string, disputeId: string) {
    const dispute = await this.prisma.transactionDispute.findUnique({
      where: { id: disputeId },
      include: {
        evidences: { orderBy: { createdAt: 'asc' } },
        messages: {
          where: { isInternal: false },
          orderBy: { createdAt: 'asc' },
        },
      },
    });
    if (!dispute) throw new NotFoundException('Dispute not found');
    await this.verifyParticipant(userId, dispute.transactionId);
    return dispute;
  }

  async addEvidence(
    userId: string,
    disputeId: string,
    dto: AddDisputeEvidenceDto,
  ) {
    const dispute = await this.prisma.transactionDispute.findUnique({
      where: { id: disputeId },
    });
    if (!dispute) throw new NotFoundException('Dispute not found');
    const { role } = await this.verifyParticipant(userId, dispute.transactionId);

    if (
      dispute.status === TransactionDisputeStatus.RESOLVED ||
      dispute.status === TransactionDisputeStatus.CLOSED
    ) {
      throw new ConflictException('Cannot add evidence to a closed dispute');
    }

    return this.prisma.disputeEvidence.create({
      data: {
        disputeId,
        uploadedByRole: role,
        uploadedByUserId: userId,
        mediaKey: dto.mediaKey.trim(),
        mimeType: dto.mimeType,
        description: dto.description,
      },
    });
  }

  async addMessage(
    userId: string,
    disputeId: string,
    dto: AddDisputeMessageDto,
  ) {
    const dispute = await this.prisma.transactionDispute.findUnique({
      where: { id: disputeId },
    });
    if (!dispute) throw new NotFoundException('Dispute not found');
    const { role } = await this.verifyParticipant(userId, dispute.transactionId);

    if (dispute.status === TransactionDisputeStatus.CLOSED) {
      throw new ConflictException('Cannot post messages to a closed dispute');
    }

    return this.prisma.disputeMessage.create({
      data: {
        disputeId,
        senderRole: role,
        senderUserId: userId,
        body: dto.body.trim(),
        isInternal: false,
      },
    });
  }

  async assignAdmin(
    actingStaffId: string,
    disputeId: string,
    dto: AssignDisputeDto,
  ) {
    const dispute = await this.prisma.transactionDispute.findUnique({
      where: { id: disputeId },
    });
    if (!dispute) throw new NotFoundException('Dispute not found');

    return this.prisma.$transaction(async (tx) => {
      const updated = await tx.transactionDispute.update({
        where: { id: disputeId },
        data: {
          assignedStaffId: dto.staffId,
          status:
            dispute.status === TransactionDisputeStatus.OPEN
              ? TransactionDisputeStatus.UNDER_REVIEW
              : dispute.status,
          version: { increment: 1 },
        },
      });

      await tx.auditLog.create({
        data: {
          actorId: actingStaffId,
          actorType: 'staff',
          action: 'DISPUTE_ASSIGNED',
          targetEntity: 'TransactionDispute',
          targetId: disputeId,
          transactionId: dispute.transactionId,
          diffPayload: {
            before: { assignedStaffId: dispute.assignedStaffId },
            after: { assignedStaffId: dto.staffId },
          },
        },
      });

      return updated;
    });
  }

  async resolveAdmin(
    staffId: string,
    disputeId: string,
    dto: ResolveDisputeDto,
  ) {
    const dispute = await this.prisma.transactionDispute.findUnique({
      where: { id: disputeId },
    });
    if (!dispute) throw new NotFoundException('Dispute not found');

    if (
      dispute.status === TransactionDisputeStatus.RESOLVED ||
      dispute.status === TransactionDisputeStatus.CLOSED
    ) {
      throw new ConflictException('Dispute is already resolved or closed');
    }

    // Never directly mutate payment status here; only record refundRecommended for verified refund workflow
    return this.prisma.$transaction(async (tx) => {
      const lock = await tx.transactionDispute.updateMany({
        where: { id: disputeId, version: dispute.version },
        data: {
          status: TransactionDisputeStatus.RESOLVED,
          resolutionDecision: dto.decision,
          resolutionNotes: dto.resolutionNotes.trim(),
          refundRecommended: dto.refundRecommended ?? false,
          resolvedByStaffId: staffId,
          resolvedAt: new Date(),
          version: { increment: 1 },
        },
      });
      if (lock.count === 0) {
        throw new ConflictException('Concurrent dispute resolution conflict');
      }

      await tx.commerceTransaction.update({
        where: { id: dispute.transactionId },
        data: { isDisputed: false, version: { increment: 1 } },
      });

      await tx.auditLog.create({
        data: {
          actorId: staffId,
          actorType: 'staff',
          action: 'DISPUTE_RESOLVED',
          targetEntity: 'TransactionDispute',
          targetId: disputeId,
          transactionId: dispute.transactionId,
          diffPayload: {
            before: { status: dispute.status },
            after: {
              status: TransactionDisputeStatus.RESOLVED,
              decision: dto.decision,
              refundRecommended: dto.refundRecommended ?? false,
            },
            notes: dto.resolutionNotes.trim(),
          },
        },
      });

      await tx.transactionEvent.create({
        data: {
          transactionId: dispute.transactionId,
          eventType: 'DISPUTE_RESOLVED',
          actorType: 'ADMIN',
          actorId: staffId,
          summary: `Dispute ${dispute.reference} resolved (${dto.decision})`,
          payload: {
            disputeId,
            decision: dto.decision,
            refundRecommended: dto.refundRecommended ?? false,
          },
        },
      });

      await tx.outboxEvent.create({
        data: {
          aggregateType: 'TransactionDispute',
          aggregateId: disputeId,
          eventType: 'dispute.resolved',
          payload: {
            disputeId,
            transactionId: dispute.transactionId,
            decision: dto.decision,
          },
        },
      });

      return {
        disputeId,
        status: TransactionDisputeStatus.RESOLVED,
        decision: dto.decision,
        refundRecommended: dto.refundRecommended ?? false,
      };
    });
  }
}
