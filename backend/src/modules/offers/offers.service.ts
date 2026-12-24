import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import {
  BuyerRequestAcceptanceMode,
  BuyerRequestStatus,
  OfferStatus,
  UnifiedTransactionStatus,
} from '@prisma/client';
import { randomBytes } from 'crypto';
import { PrismaService } from '../../core/database/prisma.service';
import { WorkflowsService } from '../workflows/workflows.service';
import {
  CreateOfferDto,
  ListOffersQueryDto,
  RejectOfferDto,
} from './dto/offer.dto';

const UUID_REGEX =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

@Injectable()
export class OffersService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly workflows: WorkflowsService,
  ) {}

  private generateReference(): string {
    const suffix = randomBytes(4).toString('hex').toUpperCase();
    return `OF-${Date.now().toString(36).toUpperCase()}-${suffix}`;
  }

  private async isMemberOfAccount(
    userId: string,
    accountId: string,
  ): Promise<boolean> {
    const member = await this.prisma.accountMember.findFirst({
      where: { userId, accountId },
      select: { id: true },
    });
    return Boolean(member);
  }

  // H1: Explicit multi-account resolution (never arbitrarily pick with findFirst)
  private async resolveSellerAccountId(
    userId: string,
    requestedAccountId?: string,
  ): Promise<string> {
    if (requestedAccountId) {
      const trimmed = requestedAccountId.trim();
      if (!UUID_REGEX.test(trimmed)) {
        throw new BadRequestException('Invalid x-account-id header');
      }
      const member = await this.prisma.accountMember.findFirst({
        where: { userId, accountId: trimmed },
        select: { accountId: true },
      });
      if (!member) {
        throw new ForbiddenException(
          'User is not an active member of the specified seller account',
        );
      }
      return member.accountId;
    }

    const memberships = await this.prisma.accountMember.findMany({
      where: { userId },
      select: { accountId: true },
      take: 2,
    });
    if (memberships.length === 0) {
      throw new ForbiddenException('User is not a member of any seller account');
    }
    if (memberships.length > 1) {
      throw new BadRequestException(
        'Multiple seller accounts found; specify x-account-id header',
      );
    }
    return memberships[0].accountId;
  }

  // H2: Authoritative SectionMembership eligibility check
  private async assertSectionMembership(
    userId: string,
    sellerAccountId: string,
    sectionSlug: string,
  ): Promise<void> {
    const now = new Date();
    const membership = await this.prisma.sectionMembership.findFirst({
      where: {
        status: 'APPROVED',
        suspendedAt: null,
        section: { slug: sectionSlug },
        AND: [
          { OR: [{ expiresAt: null }, { expiresAt: { gt: now } }] },
          { OR: [{ accountId: sellerAccountId }, { userId }] },
        ],
      },
      select: { id: true },
    });
    if (!membership) {
      throw new ForbiddenException(
        `Seller account does not have an active SectionMembership for section "${sectionSlug}"`,
      );
    }
  }

  async submitSellerOffer(
    userId: string,
    buyerRequestId: string,
    dto: CreateOfferDto,
    idempotencyKey?: string,
    requestedAccountId?: string,
  ) {
    const sellerAccountId = await this.resolveSellerAccountId(
      userId,
      requestedAccountId,
    );

    if (idempotencyKey) {
      const existing = await this.prisma.offer.findUnique({
        where: {
          uq_offer_proposer_idempotency: {
            proposerUserId: userId,
            idempotencyKey,
          },
        },
        include: { items: true },
      });
      if (existing) return existing;
    }

    const request = await this.prisma.buyerRequest.findUnique({
      where: { id: buyerRequestId },
    });
    if (!request) {
      throw new NotFoundException('Buyer request not found');
    }
    if (request.buyerUserId === userId) {
      throw new ForbiddenException('Buyer cannot submit an offer on own request');
    }
    if (
      request.status !== BuyerRequestStatus.PUBLISHED &&
      request.status !== BuyerRequestStatus.RECEIVING_OFFERS &&
      request.status !== BuyerRequestStatus.NEGOTIATING
    ) {
      throw new ConflictException(
        `Buyer request is not accepting offers (status: ${request.status})`,
      );
    }
    // H3: Reject expired buyer requests
    if (request.expiresAt && request.expiresAt.getTime() <= Date.now()) {
      throw new ConflictException('Buyer request has expired');
    }
    // H2: Verify SectionMembership eligibility
    await this.assertSectionMembership(
      userId,
      sellerAccountId,
      request.sectionSlug,
    );
    // H4: Enforce INVITE_ONLY visibility
    if (request.visibility === 'INVITE_ONLY') {
      const attrs = request.domainAttributes as Record<string, unknown> | null;
      const invited = attrs?.invitedSellerAccountIds;
      if (!Array.isArray(invited) || !invited.includes(sellerAccountId)) {
        throw new ForbiddenException(
          'This buyer request is invite-only and your seller account is not invited',
        );
      }
    }

    const deliveryFee = dto.deliveryFee ?? 0;
    const totalAmount = dto.subtotalAmount + deliveryFee;

    return this.prisma.$transaction(async (tx) => {
      const offer = await tx.offer.create({
        data: {
          reference: this.generateReference(),
          buyerRequestId,
          sellerAccountId,
          buyerUserId: request.buyerUserId,
          proposerRole: 'SELLER',
          proposerUserId: userId,
          subtotalAmount: dto.subtotalAmount,
          deliveryFee,
          totalAmount,
          currency: dto.currency ?? request.currency,
          estimatedDays: dto.estimatedDays,
          terms: dto.terms,
          notes: dto.notes,
          validUntil: dto.validUntil ? new Date(dto.validUntil) : null,
          status: OfferStatus.SUBMITTED,
          idempotencyKey: idempotencyKey ?? null,
          items: dto.items?.length
            ? {
                create: dto.items.map((item) => ({
                  name: item.name.trim(),
                  quantity: item.quantity,
                  unit: item.unit ?? 'unit',
                  unitPrice: item.unitPrice,
                  lineTotal: Number((item.quantity * item.unitPrice).toFixed(2)),
                  notes: item.notes,
                })),
              }
            : undefined,
        },
        include: { items: true },
      });

      const thread = await tx.negotiationThread.upsert({
        where: {
          uq_neg_thread_req_seller: {
            buyerRequestId,
            sellerAccountId,
          },
        },
        create: {
          buyerRequestId,
          buyerUserId: request.buyerUserId,
          sellerAccountId,
          status: 'OPEN',
        },
        update: {},
      });

      await tx.negotiationMessage.create({
        data: {
          threadId: thread.id,
          senderRole: 'SELLER',
          senderUserId: userId,
          messageType: 'OFFER_CARD',
          offerId: offer.id,
          body: dto.notes?.trim() || `Offer ${offer.reference} submitted`,
          payload: { totalAmount, currency: offer.currency },
        },
      });

      if (request.status === BuyerRequestStatus.PUBLISHED) {
        await tx.buyerRequest.update({
          where: { id: buyerRequestId },
          data: { status: BuyerRequestStatus.RECEIVING_OFFERS },
        });
      }

      await tx.outboxEvent.create({
        data: {
          aggregateType: 'Offer',
          aggregateId: offer.id,
          eventType: 'offer.submitted',
          payload: {
            offerId: offer.id,
            buyerRequestId,
            buyerUserId: request.buyerUserId,
            sellerAccountId,
            totalAmount,
          },
        },
      });

      return { ...offer, threadId: thread.id };
    });
  }

  async listOffersForRequest(
    buyerUserId: string,
    buyerRequestId: string,
    query: ListOffersQueryDto,
  ) {
    const req = await this.prisma.buyerRequest.findUnique({
      where: { id: buyerRequestId },
      select: { id: true, buyerUserId: true },
    });
    if (!req) throw new NotFoundException('Buyer request not found');
    if (req.buyerUserId !== buyerUserId) {
      throw new ForbiddenException('Only the request owner can view all offers');
    }

    const limit = Math.min(100, Math.max(1, query.limit ?? 20));
    const items = await this.prisma.offer.findMany({
      where: { buyerRequestId },
      take: limit + 1,
      ...(query.cursor ? { cursor: { id: query.cursor }, skip: 1 } : {}),
      orderBy: [{ createdAt: 'desc' }],
      include: { items: true },
    });

    const hasMore = items.length > limit;
    const data = hasMore ? items.slice(0, limit) : items;
    const nextCursor = hasMore ? data[data.length - 1]?.id ?? null : null;

    return { data, meta: { limit, nextCursor, hasMore } };
  }

  async getOfferById(userId: string, offerId: string) {
    const offer = await this.prisma.offer.findUnique({
      where: { id: offerId },
      include: { items: true },
    });
    if (!offer) throw new NotFoundException('Offer not found');

    const isBuyer = offer.buyerUserId === userId;
    const isSeller = await this.isMemberOfAccount(userId, offer.sellerAccountId);
    if (!isBuyer && !isSeller) {
      throw new ForbiddenException('You are not a participant in this offer');
    }
    return offer;
  }

  async counterOffer(
    userId: string,
    offerId: string,
    dto: CreateOfferDto,
    idempotencyKey?: string,
  ) {
    const prev = await this.getOfferById(userId, offerId);
    if (prev.status !== OfferStatus.SUBMITTED) {
      throw new ConflictException(
        `Cannot counter offer in status ${prev.status}`,
      );
    }
    if (prev.proposerUserId === userId) {
      throw new ForbiddenException('Cannot counter your own active offer');
    }

    if (idempotencyKey) {
      const existing = await this.prisma.offer.findUnique({
        where: {
          uq_offer_proposer_idempotency: {
            proposerUserId: userId,
            idempotencyKey,
          },
        },
        include: { items: true },
      });
      if (existing) return existing;
    }

    const proposerRole = prev.buyerUserId === userId ? 'BUYER' : 'SELLER';
    const deliveryFee = dto.deliveryFee ?? Number(prev.deliveryFee);
    const totalAmount = dto.subtotalAmount + deliveryFee;

    return this.prisma.$transaction(async (tx) => {
      const lock = await tx.offer.updateMany({
        where: {
          id: prev.id,
          version: prev.version,
          status: OfferStatus.SUBMITTED,
        },
        data: {
          status: OfferStatus.COUNTERED,
          respondedAt: new Date(),
          version: { increment: 1 },
        },
      });
      if (lock.count === 0) {
        throw new ConflictException(
          'Offer was already modified concurrently; please refresh',
        );
      }

      const nextOffer = await tx.offer.create({
        data: {
          reference: this.generateReference(),
          buyerRequestId: prev.buyerRequestId,
          transactionId: prev.transactionId,
          parentOfferId: prev.id,
          offerVersion: prev.offerVersion + 1,
          sellerAccountId: prev.sellerAccountId,
          buyerUserId: prev.buyerUserId,
          proposerRole,
          proposerUserId: userId,
          subtotalAmount: dto.subtotalAmount,
          deliveryFee,
          totalAmount,
          currency: dto.currency ?? prev.currency,
          estimatedDays: dto.estimatedDays ?? prev.estimatedDays,
          terms: dto.terms ?? prev.terms,
          notes: dto.notes,
          validUntil: dto.validUntil ? new Date(dto.validUntil) : prev.validUntil,
          status: OfferStatus.SUBMITTED,
          idempotencyKey: idempotencyKey ?? null,
          items: dto.items?.length
            ? {
                create: dto.items.map((item) => ({
                  name: item.name.trim(),
                  quantity: item.quantity,
                  unit: item.unit ?? 'unit',
                  unitPrice: item.unitPrice,
                  lineTotal: Number((item.quantity * item.unitPrice).toFixed(2)),
                  notes: item.notes,
                })),
              }
            : undefined,
        },
        include: { items: true },
      });

      if (prev.buyerRequestId) {
        const thread = await tx.negotiationThread.findUnique({
          where: {
            uq_neg_thread_req_seller: {
              buyerRequestId: prev.buyerRequestId,
              sellerAccountId: prev.sellerAccountId,
            },
          },
        });
        if (thread) {
          await tx.negotiationMessage.create({
            data: {
              threadId: thread.id,
              senderRole: proposerRole,
              senderUserId: userId,
              messageType: 'COUNTER_OFFER',
              offerId: nextOffer.id,
              body:
                dto.notes?.trim() ||
                `Counter-offer v${nextOffer.offerVersion} submitted`,
              payload: { totalAmount, currency: nextOffer.currency },
            },
          });
        }
      }

      await tx.outboxEvent.create({
        data: {
          aggregateType: 'Offer',
          aggregateId: nextOffer.id,
          eventType: 'offer.countered',
          payload: {
            offerId: nextOffer.id,
            parentOfferId: prev.id,
            proposerRole,
            totalAmount,
          },
        },
      });

      return nextOffer;
    });
  }

  async acceptOffer(userId: string, offerId: string) {
    const offer = await this.getOfferById(userId, offerId);
    if (offer.status !== OfferStatus.SUBMITTED) {
      throw new ConflictException(
        `Offer cannot be accepted in status ${offer.status}`,
      );
    }
    if (offer.proposerUserId === userId) {
      throw new ForbiddenException('Cannot accept your own offer');
    }
    if (offer.validUntil && offer.validUntil.getTime() < Date.now()) {
      throw new ConflictException('Offer has expired');
    }

    return this.prisma.$transaction(async (tx) => {
      const offerLock = await tx.offer.updateMany({
        where: {
          id: offer.id,
          version: offer.version,
          status: OfferStatus.SUBMITTED,
        },
        data: {
          status: OfferStatus.ACCEPTED,
          respondedAt: new Date(),
          version: { increment: 1 },
        },
      });
      if (offerLock.count === 0) {
        throw new ConflictException(
          'Offer was already accepted or modified concurrently',
        );
      }

      let sectionSlug = 'general';
      let listingId: string | null = null;

      if (offer.buyerRequestId) {
        const req = await tx.buyerRequest.findUnique({
          where: { id: offer.buyerRequestId },
        });
        if (!req) throw new NotFoundException('Buyer request not found');
        // H3: Check request expiration inside transaction
        if (req.expiresAt && req.expiresAt.getTime() <= Date.now()) {
          throw new ConflictException('Associated buyer request has expired');
        }
        sectionSlug = req.sectionSlug;
        listingId = req.listingId;

        if (req.acceptanceMode === BuyerRequestAcceptanceMode.EXCLUSIVE) {
          const reqLock = await tx.buyerRequest.updateMany({
            where: {
              id: req.id,
              version: req.version,
              acceptedOfferId: null,
            },
            data: {
              acceptedOfferId: offer.id,
              status: BuyerRequestStatus.AWARDED,
              version: { increment: 1 },
            },
          });
          if (reqLock.count === 0) {
            throw new ConflictException(
              'Exclusive buyer request already has an accepted offer',
            );
          }

          await tx.offer.updateMany({
            where: {
              buyerRequestId: req.id,
              id: { not: offer.id },
              status: { in: [OfferStatus.SUBMITTED, OfferStatus.COUNTERED] },
            },
            data: {
              status: OfferStatus.REJECTED,
              rejectionReason: 'Another offer was accepted for this request',
              respondedAt: new Date(),
            },
          });
        }
      }

      let workflowVersionId: string | null = null;
      let currentStepKey: string | null = null;
      let mainStatus: UnifiedTransactionStatus =
        UnifiedTransactionStatus.AGREEMENT_PENDING;

      try {
        const activeWf = await this.workflows.getActiveWorkflow(sectionSlug);
        workflowVersionId = activeWf.id;
        const firstStep = activeWf.steps[0];
        if (firstStep) {
          currentStepKey = firstStep.stepKey;
          mainStatus = firstStep.mappedMainStatus;
        }
      } catch {
        // Fallback when no published workflow exists for section yet
      }

      const transaction = offer.transactionId
        ? await tx.commerceTransaction.update({
            where: { id: offer.transactionId },
            data: {
              acceptedOfferId: offer.id,
              offerStatus: OfferStatus.ACCEPTED,
              mainStatus,
              currentStatus: mainStatus,
              version: { increment: 1 },
            },
          })
        : await tx.commerceTransaction.create({
            data: {
              transactionType: 'BUYER_REQUEST_OFFER',
              buyerUserId: offer.buyerUserId,
              sellerAccountId: offer.sellerAccountId,
              listingId,
              buyerRequestId: offer.buyerRequestId,
              acceptedOfferId: offer.id,
              sectionSlug,
              workflowVersionId,
              currentStepKey,
              mainStatus,
              offerStatus: OfferStatus.ACCEPTED,
              currentStatus: mainStatus,
            },
          });

      await tx.offer.update({
        where: { id: offer.id },
        data: { transactionId: transaction.id },
      });

      // M1: Link NegotiationThread to the newly created CommerceTransaction atomically
      if (offer.buyerRequestId) {
        await tx.negotiationThread.updateMany({
          where: {
            buyerRequestId: offer.buyerRequestId,
            sellerAccountId: offer.sellerAccountId,
            transactionId: null,
          },
          data: { transactionId: transaction.id },
        });
      }

      await tx.transactionParticipant.createMany({
        data: [
          {
            transactionId: transaction.id,
            userId: offer.buyerUserId,
            role: 'BUYER',
          },
          {
            transactionId: transaction.id,
            userId:
              offer.proposerRole === 'SELLER' ? offer.proposerUserId : userId,
            accountId: offer.sellerAccountId,
            role: 'SELLER',
          },
        ],
        skipDuplicates: true,
      });

      await tx.transactionEvent.create({
        data: {
          transactionId: transaction.id,
          eventType: 'OFFER_ACCEPTED',
          actorType: offer.buyerUserId === userId ? 'BUYER' : 'SELLER',
          actorId: userId,
          toStepKey: currentStepKey,
          toStatus: mainStatus,
          summary: `Offer ${offer.reference} accepted`,
          payload: { offerId: offer.id, totalAmount: Number(offer.totalAmount) },
        },
      });

      await tx.outboxEvent.create({
        data: {
          aggregateType: 'CommerceTransaction',
          aggregateId: transaction.id,
          eventType: 'offer.accepted',
          payload: {
            transactionId: transaction.id,
            offerId: offer.id,
            buyerUserId: offer.buyerUserId,
            sellerAccountId: offer.sellerAccountId,
          },
        },
      });

      return { offerId: offer.id, status: OfferStatus.ACCEPTED, transaction };
    });
  }

  async rejectOffer(userId: string, offerId: string, dto: RejectOfferDto) {
    const offer = await this.getOfferById(userId, offerId);
    if (offer.status !== OfferStatus.SUBMITTED) {
      throw new ConflictException(
        `Offer cannot be rejected in status ${offer.status}`,
      );
    }
    if (offer.proposerUserId === userId) {
      throw new ForbiddenException('Use withdraw to cancel your own offer');
    }

    const res = await this.prisma.offer.updateMany({
      where: {
        id: offer.id,
        version: offer.version,
        status: OfferStatus.SUBMITTED,
      },
      data: {
        status: OfferStatus.REJECTED,
        rejectionReason: dto.reason?.trim() ?? null,
        respondedAt: new Date(),
        version: { increment: 1 },
      },
    });
    if (res.count === 0) {
      throw new ConflictException('Offer was already modified concurrently');
    }
    return { id: offer.id, status: OfferStatus.REJECTED };
  }

  async withdrawOffer(userId: string, offerId: string) {
    const offer = await this.getOfferById(userId, offerId);
    if (offer.proposerUserId !== userId) {
      throw new ForbiddenException('Only the offer proposer can withdraw it');
    }
    if (offer.status !== OfferStatus.SUBMITTED) {
      throw new ConflictException(
        `Offer cannot be withdrawn in status ${offer.status}`,
      );
    }

    const res = await this.prisma.offer.updateMany({
      where: {
        id: offer.id,
        version: offer.version,
        status: OfferStatus.SUBMITTED,
      },
      data: {
        status: OfferStatus.WITHDRAWN,
        respondedAt: new Date(),
        version: { increment: 1 },
      },
    });
    if (res.count === 0) {
      throw new ConflictException('Offer was already modified concurrently');
    }
    return { id: offer.id, status: OfferStatus.WITHDRAWN };
  }
}
