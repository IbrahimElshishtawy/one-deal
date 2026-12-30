import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../../core/database/prisma.service';

const FINANCIAL_MESSAGE_TYPES = new Set([
  'quotation',
  'counter_offer',
  'invoice',
  'payment',
  'financing_status',
]);

@Injectable()
export class AutomotiveMaintenanceChatService {
  constructor(private readonly prisma: PrismaService) {}

  async resolveChatParticipant(requestId: string, userId: string) {
    const req = await this.prisma.maintenanceRequest.findUnique({
      where: { id: requestId },
      include: { workOrders: true },
    });
    if (!req) {
      throw new NotFoundException('Maintenance request not found');
    }

    const sellerAccountId =
      req.assignedCenterId ?? req.workOrders[0]?.providerAccountId ?? null;

    if (req.buyerUserId === userId) {
      return { request: req, role: 'BUYER' as const, sellerAccountId };
    }

    for (const wo of req.workOrders) {
      if (wo.assignedTechnicianUserId === userId) {
        return { request: req, role: 'TECHNICIAN' as const, sellerAccountId: wo.providerAccountId };
      }
      if (wo.supervisorUserId === userId) {
        return { request: req, role: 'SUPERVISOR' as const, sellerAccountId: wo.providerAccountId };
      }
    }

    if (sellerAccountId) {
      const acc = await this.prisma.account.findFirst({
        where: {
          id: sellerAccountId,
          OR: [{ ownerUserId: userId }, { members: { some: { userId } } }],
        },
        select: { id: true },
      });
      if (acc) {
        return { request: req, role: 'PROVIDER' as const, sellerAccountId };
      }
    }

    throw new ForbiddenException(
      'You are not authorized to access conversations for this maintenance request',
    );
  }

  async getOrCreateRequestConversation(userId: string, requestId: string) {
    const { request, sellerAccountId } = await this.resolveChatParticipant(
      requestId,
      userId,
    );

    if (request.conversationId) {
      const existing = await this.prisma.conversation.findUnique({
        where: { id: request.conversationId },
      });
      if (existing) return existing;
    }

    if (!sellerAccountId) {
      throw new BadRequestException(
        'Cannot open conversation before a maintenance center is assigned',
      );
    }

    const existingByContext = await this.prisma.conversation.findFirst({
      where: {
        contextType: 'MAINTENANCE_REQUEST',
        contextId: request.id,
        buyerUserId: request.buyerUserId,
        sellerAccountId,
      },
    });
    if (existingByContext) {
      await this.prisma.maintenanceRequest.update({
        where: { id: request.id },
        data: { conversationId: existingByContext.id },
      });
      return existingByContext;
    }

    return this.prisma.$transaction(async (tx) => {
      const created = await tx.conversation.create({
        data: {
          contextType: 'MAINTENANCE_REQUEST',
          contextId: request.id,
          buyerUserId: request.buyerUserId,
          sellerAccountId,
          status: 'open',
        },
      });
      await tx.maintenanceRequest.update({
        where: { id: request.id },
        data: { conversationId: created.id },
      });
      return created;
    });
  }

  async sendMaintenanceMessage(
    userId: string,
    requestId: string,
    dto: {
      body: string;
      clientMessageId?: string;
      messageType?: string;
    },
  ) {
    if (!dto.body?.trim()) {
      throw new BadRequestException('Message body is required');
    }
    const { role } = await this.resolveChatParticipant(requestId, userId);
    const msgType = (dto.messageType ?? 'text').toLowerCase();

    if (role === 'TECHNICIAN' && FINANCIAL_MESSAGE_TYPES.has(msgType)) {
      throw new ForbiddenException(
        'Technicians are not permitted to send financial messages',
      );
    }

    const conversation = await this.getOrCreateRequestConversation(
      userId,
      requestId,
    );

    if (dto.clientMessageId?.trim()) {
      const existing = await this.prisma.message.findUnique({
        where: {
          uq_messages_sender_conversation_client_id: {
            conversationId: conversation.id,
            senderUserId: userId,
            clientMessageId: dto.clientMessageId.trim(),
          },
        },
      });
      if (existing) return existing;
    }

    return this.prisma.$transaction(async (tx) => {
      const created = await tx.message.create({
        data: {
          conversationId: conversation.id,
          senderUserId: userId,
          clientMessageId: dto.clientMessageId?.trim() ?? null,
          messageType: msgType,
          body: dto.body.trim(),
        },
      });

      await tx.conversation.update({
        where: { id: conversation.id },
        data: {
          lastMessageText: dto.body.trim().slice(0, 480),
          lastMessageAt: new Date(),
        },
      });

      return created;
    });
  }

  async listMaintenanceMessages(
    userId: string,
    requestId: string,
    limit = 50,
  ) {
    const { role } = await this.resolveChatParticipant(requestId, userId);
    const conversation = await this.getOrCreateRequestConversation(
      userId,
      requestId,
    );
    const take = Math.min(100, Math.max(1, limit));

    const messages = await this.prisma.message.findMany({
      where: {
        conversationId: conversation.id,
        ...(role === 'TECHNICIAN'
          ? { messageType: { notIn: Array.from(FINANCIAL_MESSAGE_TYPES) } }
          : {}),
      },
      orderBy: { sentAt: 'asc' },
      take,
    });

    return {
      conversationId: conversation.id,
      role,
      messages,
    };
  }
}
