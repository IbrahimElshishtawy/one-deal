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
  Prisma,
} from '@prisma/client';
import { randomBytes } from 'crypto';
import { PrismaService } from '../../core/database/prisma.service';
import {
  CancelBuyerRequestDto,
  CreateBuyerRequestDto,
  ListBuyerRequestsQueryDto,
  UpdateBuyerRequestDto,
} from './dto/buyer-request.dto';

const UUID_REGEX =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

@Injectable()
export class BuyerRequestsService {
  constructor(private readonly prisma: PrismaService) {}

  private generateReference(): string {
    const suffix = randomBytes(4).toString('hex').toUpperCase();
    return `BR-${Date.now().toString(36).toUpperCase()}-${suffix}`;
  }

  async create(
    buyerUserId: string,
    dto: CreateBuyerRequestDto,
    idempotencyKey?: string,
  ) {
    if (
      dto.budgetMin !== undefined &&
      dto.budgetMax !== undefined &&
      dto.budgetMin > dto.budgetMax
    ) {
      throw new BadRequestException('budgetMin cannot exceed budgetMax');
    }

    // M3: Validate referenced foreign keys before DB insert
    if (dto.sectionId) {
      const section = await this.prisma.section.findUnique({
        where: { id: dto.sectionId },
        select: { id: true, slug: true },
      });
      if (!section) {
        throw new NotFoundException('Referenced section not found');
      }
      if (section.slug !== dto.sectionSlug.trim()) {
        throw new BadRequestException(
          'sectionSlug does not match referenced sectionId',
        );
      }
    }

    if (dto.categoryId) {
      const category = await this.prisma.category.findUnique({
        where: { id: dto.categoryId },
        select: { id: true },
      });
      if (!category) {
        throw new NotFoundException('Referenced category not found');
      }
    }

    if (dto.listingId) {
      const listing = await this.prisma.listing.findUnique({
        where: { id: dto.listingId },
        select: { id: true },
      });
      if (!listing) {
        throw new NotFoundException('Referenced listing not found');
      }
    }

    const status =
      dto.initialStatus === BuyerRequestStatus.DRAFT
        ? BuyerRequestStatus.DRAFT
        : BuyerRequestStatus.PUBLISHED;

    if (idempotencyKey) {
      const existing = await this.prisma.buyerRequest.findUnique({
        where: {
          uq_buyer_request_idempotency: {
            buyerUserId,
            idempotencyKey,
          },
        },
        include: { items: true },
      });
      if (existing) {
        return existing;
      }
    }

    return this.prisma.$transaction(async (tx) => {
      const created = await tx.buyerRequest.create({
        data: {
          reference: this.generateReference(),
          buyerUserId,
          sectionSlug: dto.sectionSlug.trim(),
          sectionId: dto.sectionId,
          categoryId: dto.categoryId,
          listingId: dto.listingId,
          title: dto.title.trim(),
          description: dto.description.trim(),
          budgetMin: dto.budgetMin,
          budgetMax: dto.budgetMax,
          currency: dto.currency ?? 'EGP',
          locationText: dto.locationText,
          requiredByDate: dto.requiredByDate
            ? new Date(dto.requiredByDate)
            : null,
          expiresAt: dto.expiresAt ? new Date(dto.expiresAt) : null,
          acceptanceMode:
            dto.acceptanceMode ?? BuyerRequestAcceptanceMode.EXCLUSIVE,
          status,
          publishedAt: status === BuyerRequestStatus.PUBLISHED ? new Date() : null,
          idempotencyKey: idempotencyKey ?? null,
          domainAttributes: (dto.domainAttributes ?? undefined) as
            | Prisma.InputJsonValue
            | undefined,
          items: dto.items?.length
            ? {
                create: dto.items.map((item, idx) => ({
                  name: item.name.trim(),
                  specification: item.specification,
                  quantity: item.quantity,
                  unit: item.unit ?? 'unit',
                  attributes: (item.attributes ?? undefined) as
                    | Prisma.InputJsonValue
                    | undefined,
                  sortOrder: idx,
                })),
              }
            : undefined,
        },
        include: { items: true },
      });

      if (status === BuyerRequestStatus.PUBLISHED) {
        await tx.outboxEvent.create({
          data: {
            aggregateType: 'BuyerRequest',
            aggregateId: created.id,
            eventType: 'buyer_request.published',
            payload: {
              buyerRequestId: created.id,
              buyerUserId,
              sectionSlug: created.sectionSlug,
              reference: created.reference,
            },
          },
        });
      }

      return created;
    });
  }

  async listMine(buyerUserId: string, query: ListBuyerRequestsQueryDto) {
    const limit = Math.min(100, Math.max(1, query.limit ?? 20));
    const where: Prisma.BuyerRequestWhereInput = {
      buyerUserId,
      ...(query.sectionSlug ? { sectionSlug: query.sectionSlug } : {}),
      ...(query.status ? { status: query.status } : {}),
    };

    const items = await this.prisma.buyerRequest.findMany({
      where,
      take: limit + 1,
      ...(query.cursor ? { cursor: { id: query.cursor }, skip: 1 } : {}),
      orderBy: { createdAt: 'desc' },
      include: {
        items: true,
        _count: { select: { offers: true } },
      },
    });

    const hasMore = items.length > limit;
    const data = hasMore ? items.slice(0, limit) : items;
    const nextCursor = hasMore ? data[data.length - 1]?.id ?? null : null;

    return { data, meta: { limit, nextCursor, hasMore } };
  }

  async getByIdForBuyer(buyerUserId: string, requestId: string) {
    const req = await this.prisma.buyerRequest.findUnique({
      where: { id: requestId },
      include: {
        items: true,
        _count: { select: { offers: true } },
      },
    });
    if (!req) {
      throw new NotFoundException('Buyer request not found');
    }
    if (req.buyerUserId !== buyerUserId) {
      throw new ForbiddenException('You do not have access to this buyer request');
    }
    return req;
  }

  async update(
    buyerUserId: string,
    requestId: string,
    dto: UpdateBuyerRequestDto,
  ) {
    const req = await this.getByIdForBuyer(buyerUserId, requestId);

    if (
      req.status !== BuyerRequestStatus.DRAFT &&
      req.status !== BuyerRequestStatus.PUBLISHED
    ) {
      throw new ConflictException(
        `Cannot edit buyer request in status ${req.status}`,
      );
    }

    return this.prisma.buyerRequest.update({
      where: { id: requestId },
      data: {
        ...(dto.title !== undefined ? { title: dto.title.trim() } : {}),
        ...(dto.description !== undefined
          ? { description: dto.description.trim() }
          : {}),
        ...(dto.budgetMin !== undefined ? { budgetMin: dto.budgetMin } : {}),
        ...(dto.budgetMax !== undefined ? { budgetMax: dto.budgetMax } : {}),
        ...(dto.locationText !== undefined
          ? { locationText: dto.locationText }
          : {}),
        ...(dto.expiresAt !== undefined
          ? { expiresAt: new Date(dto.expiresAt) }
          : {}),
        ...(dto.domainAttributes !== undefined
          ? { domainAttributes: dto.domainAttributes as Prisma.InputJsonValue }
          : {}),
        version: { increment: 1 },
      },
      include: { items: true },
    });
  }

  async close(buyerUserId: string, requestId: string) {
    const req = await this.getByIdForBuyer(buyerUserId, requestId);
    if (
      req.status === BuyerRequestStatus.CLOSED ||
      req.status === BuyerRequestStatus.CANCELLED
    ) {
      throw new ConflictException(`Buyer request is already ${req.status}`);
    }

    const res = await this.prisma.buyerRequest.updateMany({
      where: { id: requestId, version: req.version },
      data: { status: BuyerRequestStatus.CLOSED, version: { increment: 1 } },
    });
    if (res.count === 0) {
      throw new ConflictException('Concurrent update detected; please retry');
    }
    return this.getByIdForBuyer(buyerUserId, requestId);
  }

  async cancel(
    buyerUserId: string,
    requestId: string,
    dto: CancelBuyerRequestDto,
  ) {
    const req = await this.getByIdForBuyer(buyerUserId, requestId);
    if (
      req.status === BuyerRequestStatus.AWARDED &&
      req.acceptanceMode === BuyerRequestAcceptanceMode.EXCLUSIVE
    ) {
      throw new ConflictException(
        'Cannot cancel an awarded exclusive buyer request directly',
      );
    }
    if (req.status === BuyerRequestStatus.CANCELLED) {
      throw new ConflictException('Buyer request is already cancelled');
    }

    const res = await this.prisma.buyerRequest.updateMany({
      where: { id: requestId, version: req.version },
      data: {
        status: BuyerRequestStatus.CANCELLED,
        cancellationReason: dto.reason.trim(),
        version: { increment: 1 },
      },
    });
    if (res.count === 0) {
      throw new ConflictException('Concurrent update detected; please retry');
    }
    return this.getByIdForBuyer(buyerUserId, requestId);
  }

  // H1: Explicit multi-account resolution (never arbitrarily pick with findFirst)
  async resolveSellerAccountId(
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
  async getApprovedSectionSlugs(
    userId: string,
    sellerAccountId: string,
  ): Promise<string[]> {
    const now = new Date();
    const memberships = await this.prisma.sectionMembership.findMany({
      where: {
        status: 'APPROVED',
        suspendedAt: null,
        AND: [
          { OR: [{ expiresAt: null }, { expiresAt: { gt: now } }] },
          { OR: [{ accountId: sellerAccountId }, { userId }] },
        ],
      },
      include: { section: { select: { slug: true } } },
    });

    return Array.from(
      new Set(
        memberships
          .map((m) => m.section?.slug)
          .filter((slug): slug is string => Boolean(slug)),
      ),
    );
  }

  // H4: Invite-only authorization check
  private isInvitedSeller(
    domainAttributes: Prisma.JsonValue | null,
    sellerAccountId: string,
  ): boolean {
    if (!domainAttributes || typeof domainAttributes !== 'object') return false;
    const invited = (domainAttributes as Record<string, unknown>)
      .invitedSellerAccountIds;
    return Array.isArray(invited) && invited.includes(sellerAccountId);
  }

  async listForSeller(
    userId: string,
    query: ListBuyerRequestsQueryDto,
    requestedAccountId?: string,
  ) {
    const sellerAccountId = await this.resolveSellerAccountId(
      userId,
      requestedAccountId,
    );
    const approvedSlugs = await this.getApprovedSectionSlugs(
      userId,
      sellerAccountId,
    );
    if (approvedSlugs.length === 0) {
      return { data: [], meta: { limit: 20, nextCursor: null, hasMore: false } };
    }

    if (query.sectionSlug && !approvedSlugs.includes(query.sectionSlug)) {
      throw new ForbiddenException(
        `Seller account is not approved for section "${query.sectionSlug}"`,
      );
    }

    const limit = Math.min(100, Math.max(1, query.limit ?? 20));
    const now = new Date();

    const where: Prisma.BuyerRequestWhereInput = {
      visibility: 'PUBLIC', // H4: Never expose INVITE_ONLY in public listings
      status: {
        in: [
          BuyerRequestStatus.PUBLISHED,
          BuyerRequestStatus.RECEIVING_OFFERS,
          BuyerRequestStatus.NEGOTIATING,
        ],
      },
      buyerUserId: { not: userId },
      sectionSlug: query.sectionSlug
        ? query.sectionSlug
        : { in: approvedSlugs },
      OR: [{ expiresAt: null }, { expiresAt: { gt: now } }],
    };

    const items = await this.prisma.buyerRequest.findMany({
      where,
      take: limit + 1,
      ...(query.cursor ? { cursor: { id: query.cursor }, skip: 1 } : {}),
      orderBy: { createdAt: 'desc' },
      include: {
        items: true,
        offers: {
          where: { sellerAccountId },
          orderBy: { offerVersion: 'desc' },
          take: 1,
        },
      },
    });

    const hasMore = items.length > limit;
    const data = hasMore ? items.slice(0, limit) : items;
    const nextCursor = hasMore ? data[data.length - 1]?.id ?? null : null;

    return { data, meta: { limit, nextCursor, hasMore } };
  }

  async getByIdForSeller(
    userId: string,
    requestId: string,
    requestedAccountId?: string,
  ) {
    const sellerAccountId = await this.resolveSellerAccountId(
      userId,
      requestedAccountId,
    );
    const req = await this.prisma.buyerRequest.findUnique({
      where: { id: requestId },
      include: {
        items: true,
        offers: {
          where: { sellerAccountId },
          orderBy: { offerVersion: 'desc' },
        },
      },
    });
    if (!req) {
      throw new NotFoundException('Buyer request not found');
    }
    if (req.status === BuyerRequestStatus.DRAFT) {
      throw new ForbiddenException('Draft buyer requests are not visible to sellers');
    }

    // H2: Verify SectionMembership eligibility
    const approvedSlugs = await this.getApprovedSectionSlugs(
      userId,
      sellerAccountId,
    );
    if (!approvedSlugs.includes(req.sectionSlug)) {
      throw new ForbiddenException(
        'Seller account does not have an active SectionMembership for this section',
      );
    }

    // H4: Enforce INVITE_ONLY visibility
    if (
      req.visibility === 'INVITE_ONLY' &&
      !this.isInvitedSeller(req.domainAttributes, sellerAccountId)
    ) {
      throw new ForbiddenException(
        'This buyer request is invite-only and your seller account is not invited',
      );
    }

    return req;
  }
}
