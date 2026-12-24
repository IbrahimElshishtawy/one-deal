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

  async resolveSellerAccountId(userId: string): Promise<string> {
    const member = await this.prisma.accountMember.findFirst({
      where: { userId },
      select: { accountId: true },
    });
    if (!member) {
      throw new ForbiddenException('User is not a member of any seller account');
    }
    return member.accountId;
  }

  async listForSeller(userId: string, query: ListBuyerRequestsQueryDto) {
    const sellerAccountId = await this.resolveSellerAccountId(userId);
    const limit = Math.min(100, Math.max(1, query.limit ?? 20));

    const where: Prisma.BuyerRequestWhereInput = {
      status: {
        in: [
          BuyerRequestStatus.PUBLISHED,
          BuyerRequestStatus.RECEIVING_OFFERS,
          BuyerRequestStatus.NEGOTIATING,
        ],
      },
      buyerUserId: { not: userId },
      ...(query.sectionSlug ? { sectionSlug: query.sectionSlug } : {}),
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

  async getByIdForSeller(userId: string, requestId: string) {
    const sellerAccountId = await this.resolveSellerAccountId(userId);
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
    return req;
  }
}
