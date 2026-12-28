import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { BuyerWarrantyStatus, OrderReturnStatus } from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import {
  ClaimWarrantyDto,
  CreateAppliancesSupportTicketDto,
  CreateReturnRequestDto,
  ReplySupportTicketDto,
  TransitionReturnDto,
} from './dto/buyer-quick-actions.dto';

const RETURN_ALLOWED_TRANSITIONS: Record<OrderReturnStatus, OrderReturnStatus[]> =
  {
    REQUESTED: ['UNDER_REVIEW', 'APPROVED', 'REJECTED', 'CANCELLED'],
    UNDER_REVIEW: ['APPROVED', 'REJECTED', 'CANCELLED'],
    APPROVED: ['PICKUP_SCHEDULED', 'ITEM_RECEIVED', 'CANCELLED'],
    PICKUP_SCHEDULED: ['ITEM_RECEIVED', 'CANCELLED'],
    ITEM_RECEIVED: ['INSPECTION'],
    INSPECTION: ['REFUND_PENDING', 'REJECTED'],
    REFUND_PENDING: ['REFUND_PROCESSING'],
    REFUND_PROCESSING: ['REFUNDED'],
    REFUNDED: ['CLOSED'],
    REJECTED: [],
    CLOSED: [],
    CANCELLED: [],
  };

const EXPIRING_SOON_DAYS = 30;
const RECENTLY_VIEWED_DEDUP_MS = 5 * 60 * 1000;
const RECENTLY_VIEWED_MAX_ITEMS = 100;

@Injectable()
export class BuyerQuickActionsService {
  constructor(private readonly prisma: PrismaService) {}

  // =========================================================================
  // MODULE 05: INVOICES & WARRANTIES
  // =========================================================================

  async listBuyerInvoices(userId: string, page = 1, limit = 20) {
    const safePage = Math.max(1, page);
    const safeLimit = Math.min(50, Math.max(1, limit));
    const where = { buyerUserId: userId, sectionSlug: 'home-appliances' };

    const [items, total] = await Promise.all([
      this.prisma.orderInvoice.findMany({
        where,
        orderBy: { issuedAt: 'desc' },
        skip: (safePage - 1) * safeLimit,
        take: safeLimit,
      }),
      this.prisma.orderInvoice.count({ where }),
    ]);

    return {
      items,
      pagination: {
        page: safePage,
        limit: safeLimit,
        total,
        totalPages: Math.ceil(total / safeLimit),
      },
    };
  }

  async getBuyerInvoiceById(userId: string, invoiceId: string) {
    const invoice = await this.prisma.orderInvoice.findUnique({
      where: { id: invoiceId },
    });
    if (!invoice) {
      throw new NotFoundException('Invoice not found');
    }
    if (invoice.buyerUserId !== userId) {
      throw new ForbiddenException('You do not have access to this invoice');
    }
    return invoice;
  }

  async listBuyerWarranties(userId: string, page = 1, limit = 20) {
    const safePage = Math.max(1, page);
    const safeLimit = Math.min(50, Math.max(1, limit));
    const where = { buyerUserId: userId, sectionSlug: 'home-appliances' };

    const [items, total] = await Promise.all([
      this.prisma.buyerWarranty.findMany({
        where,
        orderBy: { expiresAt: 'asc' },
        skip: (safePage - 1) * safeLimit,
        take: safeLimit,
      }),
      this.prisma.buyerWarranty.count({ where }),
    ]);

    const now = new Date();
    const soonThreshold = new Date(
      now.getTime() + EXPIRING_SOON_DAYS * 24 * 60 * 60 * 1000,
    );

    const normalized = items.map((w) => {
      let effectiveStatus: BuyerWarrantyStatus = w.status;
      if (w.status !== 'VOID' && w.status !== 'CLAIMED') {
        if (w.expiresAt <= now) {
          effectiveStatus = 'EXPIRED';
        } else if (w.expiresAt <= soonThreshold) {
          effectiveStatus = 'EXPIRING_SOON';
        } else {
          effectiveStatus = 'ACTIVE';
        }
      }
      return {
        ...w,
        effectiveStatus,
        isExpired: w.expiresAt <= now,
        isExpiringSoon: w.expiresAt > now && w.expiresAt <= soonThreshold,
      };
    });

    return {
      items: normalized,
      pagination: {
        page: safePage,
        limit: safeLimit,
        total,
        totalPages: Math.ceil(total / safeLimit),
      },
    };
  }

  async claimWarranty(
    userId: string,
    warrantyId: string,
    dto: ClaimWarrantyDto,
  ) {
    const warranty = await this.prisma.buyerWarranty.findUnique({
      where: { id: warrantyId },
    });
    if (!warranty) {
      throw new NotFoundException('Warranty not found');
    }
    if (warranty.buyerUserId !== userId) {
      throw new ForbiddenException('You do not own this warranty');
    }
    if (warranty.status === 'VOID' || warranty.expiresAt <= new Date()) {
      throw new BadRequestException(
        'Cannot file a claim for an expired or void warranty',
      );
    }
    if (warranty.status === 'CLAIMED' && warranty.claimTicketId) {
      throw new ConflictException(
        'A warranty claim ticket is already open for this item',
      );
    }

    const ref = `WRN-${Date.now().toString(36).toUpperCase()}`;
    const ticket = await this.prisma.supportTicket.create({
      data: {
        referenceNumber: ref,
        userId,
        subject: `مطالبة ضمان (${warranty.warrantyType})`,
        description: dto.issueDescription.trim(),
        category: 'warranty',
        sectionSlug: 'home-appliances',
        issueType: 'WARRANTY_ISSUE',
        responsibleParty: 'AUTHORIZED_SERVICE_CENTER',
        relatedOrderId: warranty.orderId,
        relatedListingId: warranty.listingId,
        relatedWarrantyId: warranty.id,
        attachments: dto.attachments ?? [],
        status: 'OPEN',
        priority: 'high',
      },
    });

    const updated = await this.prisma.buyerWarranty.update({
      where: { id: warranty.id },
      data: { status: 'CLAIMED', claimTicketId: ticket.id },
    });

    return { warranty: updated, ticket };
  }

  // =========================================================================
  // MODULE 06: RETURNS & REFUNDS (STATE MACHINE + IDEMPOTENCY)
  // =========================================================================

  async listBuyerReturns(userId: string, page = 1, limit = 20) {
    const safePage = Math.max(1, page);
    const safeLimit = Math.min(50, Math.max(1, limit));
    const where = { buyerUserId: userId, sectionSlug: 'home-appliances' };

    const [items, total] = await Promise.all([
      this.prisma.orderReturnRequest.findMany({
        where,
        include: { history: { orderBy: { createdAt: 'desc' } } },
        orderBy: { createdAt: 'desc' },
        skip: (safePage - 1) * safeLimit,
        take: safeLimit,
      }),
      this.prisma.orderReturnRequest.count({ where }),
    ]);

    return {
      items,
      pagination: {
        page: safePage,
        limit: safeLimit,
        total,
        totalPages: Math.ceil(total / safeLimit),
      },
    };
  }

  async createReturnRequest(userId: string, dto: CreateReturnRequestDto) {
    // Idempotency check
    const existingByKey = await this.prisma.orderReturnRequest.findUnique({
      where: {
        uq_order_return_idempotency: {
          orderId: dto.orderId,
          idempotencyKey: dto.idempotencyKey,
        },
      },
      include: { history: { orderBy: { createdAt: 'desc' } } },
    });
    if (existingByKey) {
      if (existingByKey.buyerUserId !== userId) {
        throw new ForbiddenException('Access denied');
      }
      return existingByKey;
    }

    const order = await this.prisma.order.findUnique({
      where: { id: dto.orderId },
      include: { items: true },
    });
    if (!order) {
      throw new NotFoundException('Order not found');
    }
    if (order.buyerUserId !== userId) {
      throw new ForbiddenException('You can only return items from your own orders');
    }

    const orderItem = order.items.find((i) => i.id === dto.orderItemId);
    if (!orderItem) {
      throw new NotFoundException('Order item not found in this order');
    }

    // Check remaining returnable quantity across non-cancelled/non-rejected requests
    const activeReturns = await this.prisma.orderReturnRequest.findMany({
      where: {
        orderItemId: dto.orderItemId,
        status: { notIn: ['CANCELLED', 'REJECTED'] },
      },
      select: { quantity: true },
    });
    const alreadyRequestedQty = activeReturns.reduce(
      (sum, r) => sum + r.quantity,
      0,
    );
    if (alreadyRequestedQty + dto.quantity > orderItem.quantity) {
      throw new BadRequestException(
        `Requested quantity exceeds eligible remaining quantity (${orderItem.quantity - alreadyRequestedQty})`,
      );
    }

    const referenceNumber = `RET-${Date.now().toString(36).toUpperCase()}`;
    const policySnapshotJson = {
      returnWindowDays: 14,
      capturedAt: new Date().toISOString(),
      orderStatusAtRequest: order.status,
    };

    return this.prisma.orderReturnRequest.create({
      data: {
        referenceNumber,
        orderId: order.id,
        orderItemId: orderItem.id,
        buyerUserId: userId,
        sellerAccountId: order.sellerAccountId,
        sectionSlug: 'home-appliances',
        quantity: dto.quantity,
        reasonCode: dto.reasonCode,
        description: dto.description.trim(),
        evidenceUrls: dto.evidenceUrls ?? [],
        policySnapshotJson,
        pickupMethod: dto.pickupMethod ?? null,
        idempotencyKey: dto.idempotencyKey,
        status: 'REQUESTED',
        history: {
          create: {
            fromStatus: null,
            toStatus: 'REQUESTED',
            actorType: 'BUYER',
            actorId: userId,
            note: 'Buyer submitted return request',
          },
        },
      },
      include: { history: { orderBy: { createdAt: 'desc' } } },
    });
  }

  async cancelBuyerReturn(userId: string, returnId: string) {
    const req = await this.prisma.orderReturnRequest.findUnique({
      where: { id: returnId },
    });
    if (!req) {
      throw new NotFoundException('Return request not found');
    }
    if (req.buyerUserId !== userId) {
      throw new ForbiddenException('Only the buyer can cancel this return');
    }
    if (req.status !== 'REQUESTED' && req.status !== 'UNDER_REVIEW') {
      throw new BadRequestException(
        `Cannot cancel return in status ${req.status}`,
      );
    }

    return this.transitionReturnStatus(
      returnId,
      {
        toStatus: 'CANCELLED',
        expectedVersion: req.version,
        note: 'Cancelled by buyer',
      },
      'BUYER',
      userId,
    );
  }

  async transitionReturnStatus(
    returnId: string,
    dto: TransitionReturnDto,
    actorType: 'BUYER' | 'SELLER' | 'ADMIN',
    actorId: string,
  ) {
    const req = await this.prisma.orderReturnRequest.findUnique({
      where: { id: returnId },
    });
    if (!req) {
      throw new NotFoundException('Return request not found');
    }

    const allowed = RETURN_ALLOWED_TRANSITIONS[req.status] ?? [];
    if (!allowed.includes(dto.toStatus)) {
      throw new BadRequestException(
        `Invalid return state transition from ${req.status} to ${dto.toStatus}`,
      );
    }

    const updated = await this.prisma.orderReturnRequest.updateMany({
      where: { id: returnId, version: dto.expectedVersion },
      data: {
        status: dto.toStatus,
        version: { increment: 1 },
        ...(actorType === 'SELLER' && dto.note
          ? { sellerResponse: dto.note }
          : {}),
        ...(actorType === 'ADMIN' && dto.note
          ? { adminDecision: dto.note }
          : {}),
      },
    });

    if (updated.count === 0) {
      throw new ConflictException(
        'Concurrent modification detected; please refresh and retry',
      );
    }

    await this.prisma.orderReturnStatusHistory.create({
      data: {
        returnRequestId: returnId,
        fromStatus: req.status,
        toStatus: dto.toStatus,
        actorType,
        actorId,
        note: dto.note ?? null,
      },
    });

    return this.prisma.orderReturnRequest.findUnique({
      where: { id: returnId },
      include: { history: { orderBy: { createdAt: 'desc' } } },
    });
  }

  // =========================================================================
  // MODULE 07: RECENTLY VIEWED
  // =========================================================================

  async trackRecentlyViewed(userId: string, listingId: string) {
    const existing = await this.prisma.userRecentlyViewed.findUnique({
      where: {
        uq_user_recently_viewed: { userId, listingId },
      },
    });

    const now = new Date();
    if (
      existing &&
      now.getTime() - existing.viewedAt.getTime() < RECENTLY_VIEWED_DEDUP_MS
    ) {
      return { deduplicated: true, record: existing };
    }

    const record = await this.prisma.userRecentlyViewed.upsert({
      where: { uq_user_recently_viewed: { userId, listingId } },
      update: { viewedAt: now, viewCount: { increment: 1 } },
      create: {
        userId,
        listingId,
        sectionSlug: 'home-appliances',
        viewedAt: now,
        viewCount: 1,
      },
    });

    // Enforce max cap per user
    const overflow = await this.prisma.userRecentlyViewed.findMany({
      where: { userId, sectionSlug: 'home-appliances' },
      orderBy: { viewedAt: 'desc' },
      skip: RECENTLY_VIEWED_MAX_ITEMS,
      select: { id: true },
    });
    if (overflow.length) {
      await this.prisma.userRecentlyViewed.deleteMany({
        where: { id: { in: overflow.map((o) => o.id) } },
      });
    }

    return { deduplicated: false, record };
  }

  async listRecentlyViewed(userId: string, page = 1, limit = 20) {
    const safePage = Math.max(1, page);
    const safeLimit = Math.min(50, Math.max(1, limit));
    const where = { userId, sectionSlug: 'home-appliances' };

    const [rows, total] = await Promise.all([
      this.prisma.userRecentlyViewed.findMany({
        where,
        orderBy: { viewedAt: 'desc' },
        skip: (safePage - 1) * safeLimit,
        take: safeLimit,
      }),
      this.prisma.userRecentlyViewed.count({ where }),
    ]);

    const listingIds = rows.map((r) => r.listingId);
    const listings = listingIds.length
      ? await this.prisma.listing.findMany({
          where: { id: { in: listingIds }, deletedAt: null },
          select: {
            id: true,
            title: true,
            price: true,
            currency: true,
            media: {
              take: 1,
              orderBy: { sortOrder: 'asc' },
              select: { publicUrl: true },
            },
          },
        })
      : [];
    const listingMap = new Map(listings.map((l) => [l.id, l]));

    const items = rows.map((r) => {
      const l = listingMap.get(r.listingId);
      return {
        ...r,
        isAvailable: Boolean(l),
        listing: l
          ? {
              id: l.id,
              title: l.title,
              price: l.price,
              currency: l.currency,
              imageUrl: l.media[0]?.publicUrl ?? null,
            }
          : null,
      };
    });

    return {
      items,
      pagination: {
        page: safePage,
        limit: safeLimit,
        total,
        totalPages: Math.ceil(total / safeLimit),
      },
    };
  }

  async deleteRecentlyViewedItem(userId: string, listingId: string) {
    await this.prisma.userRecentlyViewed.deleteMany({
      where: { userId, listingId },
    });
    return { deleted: true, listingId };
  }

  async clearRecentlyViewed(userId: string) {
    const res = await this.prisma.userRecentlyViewed.deleteMany({
      where: { userId, sectionSlug: 'home-appliances' },
    });
    return { clearedCount: res.count };
  }

  // =========================================================================
  // MODULE 08: TECHNICAL SUPPORT (HOME APPLIANCES ROUTING)
  // =========================================================================

  resolveResponsibleParty(issueType: string): string {
    switch (issueType.toUpperCase()) {
      case 'WARRANTY_ISSUE':
      case 'OPERATION_ISSUE':
        return 'AUTHORIZED_SERVICE_CENTER';
      case 'DELIVERY_ISSUE':
      case 'INSTALLATION_ISSUE':
      case 'SELLER_ISSUE':
        return 'SELLER_SUPPORT';
      default:
        return 'DEAL_ONE_SUPPORT';
    }
  }

  async listBuyerSupportTickets(userId: string, page = 1, limit = 20) {
    const safePage = Math.max(1, page);
    const safeLimit = Math.min(50, Math.max(1, limit));
    const where = { userId, sectionSlug: 'home-appliances' };

    const [items, total] = await Promise.all([
      this.prisma.supportTicket.findMany({
        where,
        orderBy: { createdAt: 'desc' },
        skip: (safePage - 1) * safeLimit,
        take: safeLimit,
      }),
      this.prisma.supportTicket.count({ where }),
    ]);

    return {
      items,
      pagination: {
        page: safePage,
        limit: safeLimit,
        total,
        totalPages: Math.ceil(total / safeLimit),
      },
    };
  }

  async createAppliancesSupportTicket(
    userId: string,
    dto: CreateAppliancesSupportTicketDto,
  ) {
    if (dto.relatedOrderId) {
      const order = await this.prisma.order.findUnique({
        where: { id: dto.relatedOrderId },
        select: { buyerUserId: true },
      });
      if (!order || order.buyerUserId !== userId) {
        throw new ForbiddenException(
          'Related order not found or does not belong to you',
        );
      }
    }

    if (dto.relatedWarrantyId) {
      const warranty = await this.prisma.buyerWarranty.findUnique({
        where: { id: dto.relatedWarrantyId },
        select: { buyerUserId: true },
      });
      if (!warranty || warranty.buyerUserId !== userId) {
        throw new ForbiddenException(
          'Related warranty not found or does not belong to you',
        );
      }
    }

    const responsibleParty = this.resolveResponsibleParty(dto.issueType);
    const referenceNumber = `SUP-${Date.now().toString(36).toUpperCase()}`;

    return this.prisma.supportTicket.create({
      data: {
        referenceNumber,
        userId,
        subject: dto.subject.trim(),
        description: dto.description.trim(),
        category: 'home-appliances',
        sectionSlug: 'home-appliances',
        issueType: dto.issueType.toUpperCase(),
        responsibleParty,
        relatedOrderId: dto.relatedOrderId ?? null,
        relatedListingId: dto.relatedListingId ?? null,
        relatedWarrantyId: dto.relatedWarrantyId ?? null,
        attachments: dto.attachments ?? [],
        status: 'OPEN',
        priority: 'medium',
        statusHistory: [
          {
            status: 'OPEN',
            at: new Date().toISOString(),
            actor: 'BUYER',
          },
        ],
      },
    });
  }

  async replySupportTicket(
    userId: string,
    ticketId: string,
    dto: ReplySupportTicketDto,
  ) {
    const ticket = await this.prisma.supportTicket.findUnique({
      where: { id: ticketId },
    });
    if (!ticket) {
      throw new NotFoundException('Support ticket not found');
    }
    if (ticket.userId !== userId) {
      throw new ForbiddenException('You do not have access to this ticket');
    }
    if (ticket.status === 'CLOSED') {
      throw new BadRequestException('Cannot reply to a closed ticket');
    }

    const responses = Array.isArray(ticket.responses)
      ? [...(ticket.responses as any[])]
      : [];
    responses.push({
      sender: 'BUYER',
      senderId: userId,
      message: dto.message.trim(),
      attachments: dto.attachments ?? [],
      createdAt: new Date().toISOString(),
    });

    return this.prisma.supportTicket.update({
      where: { id: ticketId },
      data: { responses },
    });
  }

  async closeSupportTicket(userId: string, ticketId: string) {
    const ticket = await this.prisma.supportTicket.findUnique({
      where: { id: ticketId },
    });
    if (!ticket) {
      throw new NotFoundException('Support ticket not found');
    }
    if (ticket.userId !== userId) {
      throw new ForbiddenException('Only the ticket owner can close it');
    }

    return this.prisma.supportTicket.update({
      where: { id: ticketId },
      data: { status: 'CLOSED', closedAt: new Date() },
    });
  }

  // =========================================================================
  // ADMIN OPERATIONS (RBAC-GATED)
  // =========================================================================

  async listAdminReturns(status?: string, page = 1, limit = 20) {
    const safePage = Math.max(1, page);
    const safeLimit = Math.min(50, Math.max(1, limit));
    const where: any = {
      sectionSlug: 'home-appliances',
      ...(status ? { status } : {}),
    };

    const [items, total] = await Promise.all([
      this.prisma.orderReturnRequest.findMany({
        where,
        include: { history: { orderBy: { createdAt: 'desc' } } },
        orderBy: { createdAt: 'desc' },
        skip: (safePage - 1) * safeLimit,
        take: safeLimit,
      }),
      this.prisma.orderReturnRequest.count({ where }),
    ]);

    return {
      items,
      pagination: {
        page: safePage,
        limit: safeLimit,
        total,
        totalPages: Math.ceil(total / safeLimit),
      },
    };
  }

  async listAdminSupportTickets(page = 1, limit = 20) {
    const safePage = Math.max(1, page);
    const safeLimit = Math.min(50, Math.max(1, limit));
    const where = { sectionSlug: 'home-appliances' };

    const [items, total] = await Promise.all([
      this.prisma.supportTicket.findMany({
        where,
        orderBy: { createdAt: 'desc' },
        skip: (safePage - 1) * safeLimit,
        take: safeLimit,
      }),
      this.prisma.supportTicket.count({ where }),
    ]);

    return {
      items,
      pagination: {
        page: safePage,
        limit: safeLimit,
        total,
        totalPages: Math.ceil(total / safeLimit),
      },
    };
  }
}
