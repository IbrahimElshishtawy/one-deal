import {
  Injectable,
  NotFoundException,
  ForbiddenException,
  BadRequestException,
  Optional,
  Logger,
  MessageEvent,
  OnModuleDestroy,
} from '@nestjs/common';
import { Observable, Subject } from 'rxjs';
import { PrismaService } from '../../core/database/prisma.service';
import { RedisService } from '../../core/redis/redis.service';
import { MobileConfigService } from '../mobile-config/mobile-config.service';
import { StartContextualConversationDto } from './dto/start-contextual-conversation.dto';
import { ALLOWED_CLIENT_MESSAGE_TYPES } from './dto/send-message.dto';

@Injectable()
export class ChatService implements OnModuleDestroy {
  private readonly logger = new Logger(ChatService.name);
  private readonly localStreams = new Map<string, Subject<MessageEvent>>();
  private sharedSubscriber: ReturnType<RedisService['createSubscriber']> = null;
  private sharedSubscriberInitPromise: Promise<void> | null = null;

  constructor(
    private readonly prisma: PrismaService,
    @Optional() private readonly redis?: RedisService,
    @Optional() private readonly mobileConfig?: MobileConfigService,
  ) {}

  /**
   * Starts or returns an existing conversation bound to (listing, buyer, seller).
   */
  async getOrCreateConversation(listingId: string, buyerUserId: string) {
    await this.mobileConfig?.assertFeatureAllowed({
      emergencySwitch: 'disableChat',
      featureFlagKey: 'chat_enabled',
      userId: buyerUserId,
    });
    const listing = await this.prisma.listing.findUnique({
      where: { id: listingId },
      include: { account: true },
    });

    if (!listing || listing.publicationStatus !== 'published') {
      throw new NotFoundException(
        'Listing not found or is no longer published',
      );
    }

    if (listing.account.ownerUserId === buyerUserId) {
      throw new BadRequestException(
        'You cannot start a conversation on your own listing',
      );
    }

    const existing = await this.prisma.conversation.findUnique({
      where: {
        uq_conversation_pair: {
          listingId,
          buyerUserId,
        },
      },
      include: {
        listing: { select: { id: true, title: true, price: true } },
        sellerAccount: {
          select: { id: true, displayName: true, logoUrl: true },
        },
      },
    });

    if (existing) {
      return existing;
    }

    return this.prisma.conversation.create({
      data: {
        listingId,
        buyerUserId,
        sellerAccountId: listing.accountId,
        contextType: 'LISTING',
      },
      include: {
        listing: { select: { id: true, title: true, price: true } },
        sellerAccount: {
          select: { id: true, displayName: true, logoUrl: true },
        },
      },
    });
  }

  /**
   * Starts or retrieves a General Store or Context-Aware conversation for a Business.
   * Prevents duplicate GENERAL_STORE and contextual conversations per (buyer, business, context).
   */
  async getOrCreateContextualConversation(
    buyerUserId: string,
    dto: StartContextualConversationDto,
  ) {
    await this.mobileConfig?.assertFeatureAllowed({
      emergencySwitch: 'disableChat',
      featureFlagKey: 'chat_enabled',
      userId: buyerUserId,
    });

    const business = await this.prisma.sellerBusinessProfile.findUnique({
      where: { id: dto.businessId },
      include: { account: true },
    });

    if (!business || !business.account.isActive) {
      throw new NotFoundException('Business profile not found or inactive');
    }

    if (business.account.ownerUserId === buyerUserId) {
      throw new BadRequestException(
        'You cannot start a conversation with your own business',
      );
    }

    if (dto.contextType !== 'GENERAL_STORE' && !dto.contextId) {
      throw new BadRequestException(
        `contextId is required for contextType ${dto.contextType}`,
      );
    }

    // Verify context ownership / existence to prevent IDOR
    if (dto.contextType === 'PACKAGE' && dto.contextId) {
      const bundle = await this.prisma.bundleDefinition.findFirst({
        where: {
          id: dto.contextId,
          sellerAccountId: business.accountId,
          deletedAt: null,
        },
        select: { id: true },
      });
      if (!bundle) {
        throw new NotFoundException('Package not found for this business');
      }
    } else if (dto.contextType === 'ORDER' && dto.contextId) {
      const order = await this.prisma.order.findUnique({
        where: { id: dto.contextId },
        select: { id: true, buyerUserId: true, sellerAccountId: true },
      });
      if (!order) {
        throw new NotFoundException('Order not found');
      }
      if (
        order.buyerUserId !== buyerUserId ||
        order.sellerAccountId !== business.accountId
      ) {
        throw new ForbiddenException(
          'You are not authorized to open a conversation on this order',
        );
      }
    } else if (dto.contextType === 'QUOTATION' && dto.contextId) {
      const quotation = await this.prisma.quotation.findUnique({
        where: { id: dto.contextId },
        include: { rfq: { select: { userId: true } } },
      });
      if (!quotation) {
        throw new NotFoundException('Quotation not found');
      }
      if (
        quotation.rfq.userId !== buyerUserId ||
        quotation.supplierAccountId !== business.accountId
      ) {
        throw new ForbiddenException(
          'You are not authorized to open a conversation on this quotation',
        );
      }
    }

    const existing = await this.prisma.conversation.findFirst({
      where: {
        buyerUserId,
        businessId: business.id,
        contextType: dto.contextType,
        ...(dto.contextType === 'GENERAL_STORE'
          ? {}
          : { contextId: dto.contextId }),
      },
      include: {
        business: {
          select: { id: true, businessName: true, logoUrl: true },
        },
        sellerAccount: {
          select: { id: true, displayName: true, logoUrl: true },
        },
      },
    });

    if (existing) {
      return existing;
    }

    try {
      return await this.prisma.conversation.create({
        data: {
          buyerUserId,
          businessId: business.id,
          sellerAccountId: business.accountId,
          contextType: dto.contextType,
          contextId:
            dto.contextType === 'GENERAL_STORE' ? null : (dto.contextId ?? null),
        },
        include: {
          business: {
            select: { id: true, businessName: true, logoUrl: true },
          },
          sellerAccount: {
            select: { id: true, displayName: true, logoUrl: true },
          },
        },
      });
    } catch (err: any) {
      if (err?.code === 'P2002') {
        const raced = await this.prisma.conversation.findFirst({
          where: {
            buyerUserId,
            businessId: business.id,
            contextType: dto.contextType,
            ...(dto.contextType === 'GENERAL_STORE'
              ? {}
              : { contextId: dto.contextId }),
          },
          include: {
            business: {
              select: { id: true, businessName: true, logoUrl: true },
            },
            sellerAccount: {
              select: { id: true, displayName: true, logoUrl: true },
            },
          },
        });
        if (raced) return raced;
      }
      throw err;
    }
  }

  /**
   * Retrieves active conversations for the authenticated user.
   */
  async getUserConversations(userId: string) {
    return this.prisma.conversation.findMany({
      where: {
        OR: [
          { buyerUserId: userId },
          { sellerAccount: { ownerUserId: userId } },
        ],
      },
      orderBy: { lastMessageAt: 'desc' },
      take: 50,
      include: {
        listing: {
          select: {
            id: true,
            title: true,
            price: true,
            media: {
              take: 1,
              orderBy: { sortOrder: 'asc' },
              select: { publicUrl: true },
            },
          },
        },
        buyer: { select: { id: true, fullName: true, avatarUrl: true } },
        sellerAccount: {
          select: { id: true, displayName: true, logoUrl: true },
        },
      },
    });
  }

  /**
   * Retrieves paginated messages in a conversation, ensuring participant authorization (IDOR check).
   */
  async getMessages(
    conversationId: string,
    userId: string,
    page = 1,
    limit = 30,
  ) {
    const conversation = await this.prisma.conversation.findUnique({
      where: { id: conversationId },
      include: { sellerAccount: true },
    });

    if (!conversation) {
      throw new NotFoundException('Conversation not found');
    }

    if (
      conversation.buyerUserId !== userId &&
      conversation.sellerAccount.ownerUserId !== userId
    ) {
      throw new ForbiddenException(
        'You are not a participant in this conversation',
      );
    }

    // Mark unread messages sent by the other party as read
    await this.prisma.message.updateMany({
      where: {
        conversationId,
        senderUserId: { not: userId },
        status: { not: 'read' },
      },
      data: {
        status: 'read',
        readAt: new Date(),
      },
    });

    const skip = (page - 1) * limit;

    const [total, messages] = await Promise.all([
      this.prisma.message.count({ where: { conversationId } }),
      this.prisma.message.findMany({
        where: { conversationId },
        skip,
        take: limit,
        orderBy: { sentAt: 'asc' },
        include: {
          sender: { select: { id: true, fullName: true, avatarUrl: true } },
        },
      }),
    ]);

    return {
      messages,
      meta: {
        total,
        page,
        limit,
        totalPages: Math.ceil(total / limit),
      },
    };
  }

  /**
   * Sends a text message inside a verified conversation with optional client-generated
   * idempotency key (`clientMessageId`) and transactional outbox push notification dispatch.
   */
  async sendMessage(
    conversationId: string,
    senderId: string,
    text: string,
    clientMessageId?: string,
    messageType = 'text',
    payload?: Record<string, unknown>,
  ) {
    if (messageType === 'system') {
      throw new ForbiddenException('Clients cannot send system messages');
    }
    if (
      !ALLOWED_CLIENT_MESSAGE_TYPES.includes(
        messageType as (typeof ALLOWED_CLIENT_MESSAGE_TYPES)[number],
      )
    ) {
      throw new BadRequestException(`Unsupported messageType: ${messageType}`);
    }
    if (messageType !== 'text' && (!payload || typeof payload !== 'object')) {
      throw new BadRequestException(
        `Structured messageType ${messageType} requires a valid payload object`,
      );
    }

    const conversation = await this.prisma.conversation.findUnique({
      where: { id: conversationId },
      include: { sellerAccount: true },
    });

    if (!conversation) {
      throw new NotFoundException('Conversation not found');
    }

    if (
      conversation.buyerUserId !== senderId &&
      conversation.sellerAccount.ownerUserId !== senderId
    ) {
      throw new ForbiddenException(
        'You are not a participant in this conversation',
      );
    }

    const normalizedClientMessageId = clientMessageId?.trim() || undefined;

    // Fast-path idempotency check (after participant authorization)
    if (normalizedClientMessageId && this.prisma.message?.findFirst) {
      const existing = await this.prisma.message.findFirst({
        where: {
          conversationId,
          senderUserId: senderId,
          clientMessageId: normalizedClientMessageId,
        },
        include: {
          sender: { select: { id: true, fullName: true, avatarUrl: true } },
        },
      });
      if (existing) {
        return existing;
      }
    }

    const recipientUserId =
      conversation.buyerUserId === senderId
        ? conversation.sellerAccount.ownerUserId
        : conversation.buyerUserId;

    let message: any;
    try {
      message = await this.prisma.$transaction(async (tx) => {
        const created = await tx.message.create({
          data: {
            conversationId,
            senderUserId: senderId,
            ...(normalizedClientMessageId
              ? { clientMessageId: normalizedClientMessageId }
              : {}),
            messageType,
            ...(payload ? { payload: payload as any } : {}),
            body: text,
          },
          include: {
            sender: { select: { id: true, fullName: true, avatarUrl: true } },
          },
        });

        await tx.conversation.update({
          where: { id: conversationId },
          data: {
            lastMessageText: text.slice(0, 500),
            lastMessageAt: new Date(),
          },
        });

        // Enqueue asynchronous push notification via Transactional Outbox
        // (keeps message persistence independent of FCM availability & avoids blocking)
        if (
          recipientUserId &&
          recipientUserId !== senderId &&
          (tx as any).outboxEvent?.create
        ) {
          await (tx as any).outboxEvent.create({
            data: {
              aggregateType: 'Conversation',
              aggregateId: conversationId,
              eventType: 'PUSH_NOTIFICATION',
              payload: {
                targetUserId: recipientUserId,
                title: created.sender?.fullName || 'New Message',
                body: text.slice(0, 140),
                dataPayload: {
                  type: 'CHAT_MESSAGE',
                  conversationId,
                  messageId: created.id,
                },
              },
            },
          });
        }

        return created;
      });
    } catch (err: any) {
      // Handle concurrent duplicate race cleanly via DB unique constraint P2002
      if (
        normalizedClientMessageId &&
        err?.code === 'P2002' &&
        this.prisma.message?.findFirst
      ) {
        const existing = await this.prisma.message.findFirst({
          where: {
            conversationId,
            senderUserId: senderId,
            clientMessageId: normalizedClientMessageId,
          },
          include: {
            sender: { select: { id: true, fullName: true, avatarUrl: true } },
          },
        });
        if (existing) {
          return existing;
        }
      }
      throw err;
    }

    const eventPayload = JSON.stringify({
      type: 'chat.message',
      conversationId,
      message,
    });
    const recipients = new Set<string>([
      conversation.buyerUserId,
      conversation.sellerAccount.ownerUserId,
    ]);
    await Promise.allSettled(
      Array.from(recipients).map((uid) =>
        this.publishChatEvent(uid, eventPayload),
      ),
    );

    return message;
  }

  private getOrCreateLocalStream(userId: string): Subject<MessageEvent> {
    let subject = this.localStreams.get(userId);
    if (!subject) {
      subject = new Subject<MessageEvent>();
      this.localStreams.set(userId, subject);
    }
    return subject;
  }

  async onModuleDestroy() {
    if (this.sharedSubscriber) {
      const sub = this.sharedSubscriber;
      this.sharedSubscriber = null;
      this.sharedSubscriberInitPromise = null;
      await sub.punsubscribe?.('chat:user:*').catch(() => undefined);
      await sub.quit?.().catch(() => undefined);
    }
    for (const subject of this.localStreams.values()) {
      subject.complete();
    }
    this.localStreams.clear();
  }

  private ensureSharedSubscriber(): void {
    if (this.sharedSubscriber || this.sharedSubscriberInitPromise) {
      return;
    }
    const subscriber = this.redis?.createSubscriber?.();
    if (!subscriber) {
      return;
    }

    this.sharedSubscriber = subscriber;
    subscriber.on(
      'pmessage',
      (_pattern: string, incomingChannel: string, rawPayload: string) => {
        if (!incomingChannel.startsWith('chat:user:')) return;
        const targetUserId = incomingChannel.slice('chat:user:'.length);
        this.localStreams.get(targetUserId)?.next({ data: rawPayload });
      },
    );
    subscriber.on('error', (err: Error) => {
      this.logger.warn(
        `Chat SSE shared Redis subscriber error: ${err?.message || err}`,
      );
    });

    this.sharedSubscriberInitPromise = (
      subscriber.psubscribe?.('chat:user:*') ?? Promise.resolve()
    )
      .then(() => undefined)
      .catch((err) => {
        this.logger.warn(
          `Chat SSE shared Redis psubscribe failed, using local streams: ${err?.message || err}`,
        );
      });
  }

  /**
   * Real-time Server-Sent Events (SSE) stream for incoming messages across all replicas via shared Redis Pub/Sub.
   */
  subscribeToUserStream(userId: string): Observable<MessageEvent> {
    this.ensureSharedSubscriber();
    return this.getOrCreateLocalStream(userId).asObservable();
  }

  private async publishChatEvent(
    userId: string,
    serializedPayload: string,
  ): Promise<void> {
    const channel = `chat:user:${userId}`;
    if (this.redis?.isCacheClientConnected?.()) {
      await this.redis.publish(channel, serializedPayload);
      return;
    }
    this.localStreams.get(userId)?.next({ data: serializedPayload });
  }
}
