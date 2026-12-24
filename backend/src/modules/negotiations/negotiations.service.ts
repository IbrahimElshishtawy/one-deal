import {
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../../core/database/prisma.service';
import {
  ListNegotiationMessagesQueryDto,
  SendNegotiationMessageDto,
} from './dto/negotiation.dto';

@Injectable()
export class NegotiationsService {
  constructor(private readonly prisma: PrismaService) {}

  private async verifyParticipant(userId: string, threadId: string) {
    const thread = await this.prisma.negotiationThread.findUnique({
      where: { id: threadId },
    });
    if (!thread) {
      throw new NotFoundException('Negotiation thread not found');
    }

    if (thread.buyerUserId === userId) {
      return { thread, role: 'BUYER' as const };
    }

    const member = await this.prisma.accountMember.findFirst({
      where: { userId, accountId: thread.sellerAccountId },
      select: { id: true },
    });
    if (member) {
      return { thread, role: 'SELLER' as const };
    }

    throw new ForbiddenException(
      'You are not a participant in this negotiation thread',
    );
  }

  async getThread(userId: string, threadId: string) {
    const { thread } = await this.verifyParticipant(userId, threadId);
    return thread;
  }

  async listMessages(
    userId: string,
    threadId: string,
    query: ListNegotiationMessagesQueryDto,
  ) {
    await this.verifyParticipant(userId, threadId);
    const limit = Math.min(100, Math.max(1, query.limit ?? 30));

    const items = await this.prisma.negotiationMessage.findMany({
      where: { threadId },
      take: limit + 1,
      ...(query.cursor ? { cursor: { id: query.cursor }, skip: 1 } : {}),
      orderBy: { createdAt: 'desc' },
      include: {
        offer: {
          select: {
            id: true,
            reference: true,
            offerVersion: true,
            totalAmount: true,
            currency: true,
            status: true,
          },
        },
      },
    });

    const hasMore = items.length > limit;
    const data = hasMore ? items.slice(0, limit) : items;
    const nextCursor = hasMore ? data[data.length - 1]?.id ?? null : null;

    return { data, meta: { limit, nextCursor, hasMore } };
  }

  async sendMessage(
    userId: string,
    threadId: string,
    dto: SendNegotiationMessageDto,
    idempotencyKey?: string,
  ) {
    const { thread, role } = await this.verifyParticipant(userId, threadId);
    if (thread.status !== 'OPEN') {
      throw new ConflictException('Negotiation thread is closed');
    }

    const clientMessageId =
      dto.clientMessageId?.trim() || idempotencyKey?.trim() || null;

    if (clientMessageId) {
      const existing = await this.prisma.negotiationMessage.findUnique({
        where: {
          uq_neg_msg_idempotency: {
            threadId,
            senderUserId: userId,
            clientMessageId,
          },
        },
      });
      if (existing) return existing;
    }

    return this.prisma.negotiationMessage.create({
      data: {
        threadId,
        senderRole: role,
        senderUserId: userId,
        clientMessageId,
        messageType: 'TEXT',
        body: dto.body.trim(),
      },
    });
  }
}
