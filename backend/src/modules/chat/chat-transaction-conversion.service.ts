import {
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { UnifiedTransactionStatus } from '@prisma/client';
import { IsNotEmpty, IsOptional, IsString, MaxLength, MinLength } from 'class-validator';
import { PrismaService } from '../../core/database/prisma.service';
import { WorkflowsService } from '../workflows/workflows.service';

export class StartTransactionFromChatDto {
  @IsString()
  @IsNotEmpty()
  @MinLength(2)
  @MaxLength(60)
  sectionSlug!: string;

  @IsOptional()
  @IsString()
  @MaxLength(50)
  transactionType?: string;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  idempotencyKey?: string;
}

@Injectable()
export class ChatTransactionConversionService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly workflows: WorkflowsService,
  ) {}

  async startTransactionFromConversation(
    userId: string,
    conversationId: string,
    dto: StartTransactionFromChatDto,
    idempotencyKeyHeader?: string,
  ) {
    const conversation = await this.prisma.conversation.findUnique({
      where: { id: conversationId },
    });
    if (!conversation) {
      throw new NotFoundException('Conversation not found');
    }

    const isBuyer = conversation.buyerUserId === userId;
    const sellerMember = isBuyer
      ? null
      : await this.prisma.accountMember.findFirst({
          where: { userId, accountId: conversation.sellerAccountId },
          select: { id: true },
        });

    if (!isBuyer && !sellerMember) {
      throw new ForbiddenException(
        'Only conversation participants can start a transaction',
      );
    }

    const idempotencyKey =
      idempotencyKeyHeader?.trim() || dto.idempotencyKey?.trim() || null;

    if (conversation.activeTransactionId) {
      const existing = await this.prisma.commerceTransaction.findUnique({
        where: { id: conversation.activeTransactionId },
      });
      if (existing) {
        if (idempotencyKey && existing.idempotencyKey === idempotencyKey) {
          return { transaction: existing, idempotent: true };
        }
        throw new ConflictException(
          'An active transaction already exists for this conversation',
        );
      }
    }

    let workflowVersionId: string | null = null;
    let currentStepKey: string | null = null;
    let mainStatus: UnifiedTransactionStatus = UnifiedTransactionStatus.INITIATED;

    try {
      const activeWf = await this.workflows.getActiveWorkflow(
        dto.sectionSlug.trim(),
        dto.transactionType?.trim(),
      );
      workflowVersionId = activeWf.id;
      const firstStep = activeWf.steps[0];
      if (firstStep) {
        currentStepKey = firstStep.stepKey;
        mainStatus = firstStep.mappedMainStatus;
      }
    } catch {
      // Fallback if workflow is not yet seeded for this section
    }

    return this.prisma.$transaction(async (tx) => {
      const transaction = await tx.commerceTransaction.create({
        data: {
          transactionType: dto.transactionType?.trim() || 'CHAT_INITIATED',
          buyerUserId: conversation.buyerUserId,
          sellerAccountId: conversation.sellerAccountId,
          listingId: conversation.listingId,
          conversationId: conversation.id,
          sectionSlug: dto.sectionSlug.trim(),
          workflowVersionId,
          currentStepKey,
          mainStatus,
          currentStatus: mainStatus,
          idempotencyKey,
        },
      });

      // Atomic conditional lock on conversation.activeTransactionId
      const convLock = await tx.conversation.updateMany({
        where: { id: conversation.id, activeTransactionId: null },
        data: { activeTransactionId: transaction.id },
      });
      if (convLock.count === 0) {
        // M2: Re-read winning transaction; if same idempotencyKey, converge idempotently
        const updatedConv = await tx.conversation.findUnique({
          where: { id: conversation.id },
          select: { activeTransactionId: true },
        });
        if (updatedConv?.activeTransactionId && idempotencyKey) {
          const winner = await tx.commerceTransaction.findUnique({
            where: { id: updatedConv.activeTransactionId },
          });
          if (winner && winner.idempotencyKey === idempotencyKey) {
            await tx.commerceTransaction.delete({ where: { id: transaction.id } });
            return { transaction: winner, idempotent: true };
          }
        }
        throw new ConflictException(
          'Concurrent transaction creation detected for this conversation',
        );
      }

      const thread = await tx.negotiationThread.create({
        data: {
          transactionId: transaction.id,
          conversationId: conversation.id,
          buyerUserId: conversation.buyerUserId,
          sellerAccountId: conversation.sellerAccountId,
          status: 'OPEN',
        },
      });

      await tx.transactionParticipant.createMany({
        data: [
          {
            transactionId: transaction.id,
            userId: conversation.buyerUserId,
            role: 'BUYER',
          },
          ...(!isBuyer
            ? [
                {
                  transactionId: transaction.id,
                  userId,
                  accountId: conversation.sellerAccountId,
                  role: 'SELLER',
                },
              ]
            : []),
        ],
        skipDuplicates: true,
      });

      await tx.transactionEvent.create({
        data: {
          transactionId: transaction.id,
          eventType: 'TRANSACTION_CREATED_FROM_CHAT',
          actorType: isBuyer ? 'BUYER' : 'SELLER',
          actorId: userId,
          toStepKey: currentStepKey,
          toStatus: mainStatus,
          summary: 'Formal transaction initiated from conversation',
          payload: { conversationId: conversation.id, threadId: thread.id },
        },
      });

      await tx.outboxEvent.create({
        data: {
          aggregateType: 'CommerceTransaction',
          aggregateId: transaction.id,
          eventType: 'transaction.created_from_chat',
          payload: {
            transactionId: transaction.id,
            conversationId: conversation.id,
            buyerUserId: conversation.buyerUserId,
            sellerAccountId: conversation.sellerAccountId,
          },
        },
      });

      return { transaction, threadId: thread.id, idempotent: false };
    });
  }
}
