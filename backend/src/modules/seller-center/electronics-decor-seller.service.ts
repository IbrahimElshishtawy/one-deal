import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import { ElectronicsDecorConfigService } from '../commerce-operations/electronics-decor-config.service';

export interface UpdateProductPricingStockDto {
  price?: number;
  originalPrice?: number | null;
  availableQuantity?: number;
  availabilityStatus?: string;
}

@Injectable()
export class ElectronicsDecorSellerService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly configService: ElectronicsDecorConfigService,
  ) {}

  private async resolveSellerAccountId(userId: string): Promise<string> {
    const account = await this.prisma.account.findFirst({
      where: {
        OR: [
          { ownerUserId: userId },
          { members: { some: { userId } } },
        ],
      },
      select: { id: true },
    });
    if (!account) {
      throw new ForbiddenException('No active seller store account found');
    }
    return account.id;
  }

  async getCommerceDashboard(userId: string) {
    const accountId = await this.resolveSellerAccountId(userId);
    const config = await this.configService.getConfig();
    const lowStockThreshold = config.commercialSettings.lowStockThreshold;

    const startOfToday = new Date();
    startOfToday.setHours(0, 0, 0, 0);

    const [
      todayOrdersAgg,
      totalOrdersAgg,
      newOrdersCount,
      inProgressOrdersCount,
      returnRequestsCount,
      activeProductsCount,
      draftProductsCount,
      pendingReviewCount,
      rejectedProductsCount,
      suspendedProductsCount,
      lowStockProductsCount,
      outOfStockProductsCount,
      topProducts,
      recentLowStockItems,
    ] = await Promise.all([
      this.prisma.order.aggregate({
        where: {
          sellerAccountId: accountId,
          createdAt: { gte: startOfToday },
          status: { notIn: ['CANCELLED', 'REJECTED'] },
        },
        _sum: { totalAmount: true },
        _count: { id: true },
      }),
      this.prisma.order.aggregate({
        where: {
          sellerAccountId: accountId,
          status: { notIn: ['CANCELLED', 'REJECTED'] },
        },
        _sum: { totalAmount: true },
        _count: { id: true },
      }),
      this.prisma.order.count({
        where: {
          sellerAccountId: accountId,
          status: { in: ['PENDING_SELLER', 'CONFIRMED'] },
        },
      }),
      this.prisma.order.count({
        where: {
          sellerAccountId: accountId,
          status: { in: ['PROCESSING', 'READY_FOR_SHIPMENT', 'SHIPPED'] },
        },
      }),
      this.prisma.order.count({
        where: {
          sellerAccountId: accountId,
          status: 'DISPUTED',
        },
      }),
      this.prisma.listing.count({
        where: {
          accountId,
          deletedAt: null,
          moderationStatus: 'approved',
          publicationStatus: 'published',
          isAdminSuspended: false,
        },
      }),
      this.prisma.listing.count({
        where: {
          accountId,
          deletedAt: null,
          moderationStatus: 'draft',
        },
      }),
      this.prisma.listing.count({
        where: {
          accountId,
          deletedAt: null,
          moderationStatus: 'pending',
        },
      }),
      this.prisma.listing.count({
        where: {
          accountId,
          deletedAt: null,
          moderationStatus: 'rejected',
        },
      }),
      this.prisma.listing.count({
        where: {
          accountId,
          deletedAt: null,
          isAdminSuspended: true,
        },
      }),
      this.prisma.listing.count({
        where: {
          accountId,
          deletedAt: null,
          availableQuantity: { gt: 0, lte: lowStockThreshold },
        },
      }),
      this.prisma.listing.count({
        where: {
          accountId,
          deletedAt: null,
          OR: [
            { availableQuantity: { lte: 0 } },
            { availabilityStatus: 'out_of_stock' },
          ],
        },
      }),
      this.prisma.listing.findMany({
        where: {
          accountId,
          deletedAt: null,
        },
        orderBy: [{ viewsCount: 'desc' }, { updatedAt: 'desc' }],
        take: 5,
        select: {
          id: true,
          title: true,
          price: true,
          currency: true,
          availableQuantity: true,
          availabilityStatus: true,
          moderationStatus: true,
          publicationStatus: true,
          viewsCount: true,
        },
      }),
      this.prisma.listing.findMany({
        where: {
          accountId,
          deletedAt: null,
          availableQuantity: { lte: lowStockThreshold },
        },
        orderBy: { availableQuantity: 'asc' },
        take: 5,
        select: {
          id: true,
          title: true,
          availableQuantity: true,
          availabilityStatus: true,
        },
      }),
    ]);

    const recentAlerts = [
      ...(newOrdersCount > 0
        ? [
            {
              type: 'new_orders',
              severity: 'warning',
              titleAr: `لديك ${newOrdersCount} طلبات جديدة تحتاج تجهيزاً`,
              titleEn: `You have ${newOrdersCount} new orders needing preparation`,
            },
          ]
        : []),
      ...recentLowStockItems.map((item) => ({
        type: item.availableQuantity <= 0 ? 'out_of_stock' : 'low_stock',
        severity: item.availableQuantity <= 0 ? 'error' : 'warning',
        listingId: item.id,
        titleAr:
          item.availableQuantity <= 0
            ? `نفد المخزون: ${item.title}`
            : `مخزون منخفض (${item.availableQuantity}): ${item.title}`,
        titleEn:
          item.availableQuantity <= 0
            ? `Out of stock: ${item.title}`
            : `Low stock (${item.availableQuantity}): ${item.title}`,
      })),
    ];

    return {
      accountId,
      lowStockThreshold,
      salesTodayEgp: Number(todayOrdersAgg._sum.totalAmount ?? 0),
      ordersTodayCount: todayOrdersAgg._count.id,
      totalSalesEgp: Number(totalOrdersAgg._sum.totalAmount ?? 0),
      totalOrdersCount: totalOrdersAgg._count.id,
      newOrdersCount,
      inProgressOrdersCount,
      returnRequestsCount,
      products: {
        active: activeProductsCount,
        draft: draftProductsCount,
        pendingReview: pendingReviewCount,
        rejected: rejectedProductsCount,
        suspended: suspendedProductsCount,
        lowStock: lowStockProductsCount,
        outOfStock: outOfStockProductsCount,
      },
      topProducts: topProducts.map((p) => ({
        ...p,
        price: Number(p.price),
      })),
      recentAlerts,
      generatedAt: new Date().toISOString(),
    };
  }

  async updateProductPricingAndStock(
    userId: string,
    listingId: string,
    dto: UpdateProductPricingStockDto,
  ) {
    const accountId = await this.resolveSellerAccountId(userId);
    const config = await this.configService.getConfig();

    const listing = await this.prisma.listing.findUnique({
      where: { id: listingId },
      select: {
        id: true,
        accountId: true,
        price: true,
        availableQuantity: true,
        availabilityStatus: true,
        attributes: true,
        deletedAt: true,
      },
    });

    if (!listing || listing.deletedAt) {
      throw new NotFoundException('Product not found');
    }

    if (listing.accountId !== accountId) {
      throw new ForbiddenException(
        'You do not have permission to modify another store product',
      );
    }

    const nextPrice =
      dto.price !== undefined ? Number(dto.price) : Number(listing.price);
    if (!Number.isFinite(nextPrice) || nextPrice <= 0) {
      throw new BadRequestException('Price must be greater than 0');
    }

    const currentAttrs =
      (listing.attributes as Record<string, unknown> | null) ?? {};
    const nextAttrs: Record<string, unknown> = { ...currentAttrs };

    if (dto.originalPrice !== undefined) {
      if (dto.originalPrice === null) {
        delete nextAttrs.originalPrice;
        delete nextAttrs.discountPercent;
      } else {
        const orig = Number(dto.originalPrice);
        if (!Number.isFinite(orig) || orig < nextPrice) {
          throw new BadRequestException(
            'originalPrice must be greater than or equal to current price',
          );
        }
        const discountPercent =
          orig > nextPrice ? Math.round(((orig - nextPrice) / orig) * 100) : 0;
        if (discountPercent > config.commercialSettings.maxDiscountPercent) {
          throw new BadRequestException(
            `Discount ${discountPercent}% exceeds maximum allowed policy of ${config.commercialSettings.maxDiscountPercent}%`,
          );
        }
        nextAttrs.originalPrice = orig;
        nextAttrs.discountPercent = discountPercent;
      }
    }

    const nextQty =
      dto.availableQuantity !== undefined
        ? Math.floor(Number(dto.availableQuantity))
        : listing.availableQuantity;
    if (!Number.isFinite(nextQty) || nextQty < 0) {
      throw new BadRequestException('availableQuantity must be >= 0');
    }

    let nextAvailability = dto.availabilityStatus ?? listing.availabilityStatus;
    if (nextQty === 0) {
      nextAvailability = 'out_of_stock';
    } else if (nextAvailability === 'out_of_stock' && nextQty > 0) {
      nextAvailability = 'available';
    }

    const updated = await this.prisma.$transaction(async (tx) => {
      const res = await tx.listing.update({
        where: { id: listingId },
        data: {
          price: new Prisma.Decimal(nextPrice),
          availableQuantity: nextQty,
          availabilityStatus: nextAvailability,
          attributes: nextAttrs as Prisma.InputJsonValue,
        },
        select: {
          id: true,
          title: true,
          price: true,
          availableQuantity: true,
          availabilityStatus: true,
          attributes: true,
          updatedAt: true,
        },
      });

      await tx.auditLog.create({
        data: {
          actorType: 'user',
          actorId: userId,
          action: 'SELLER_PRODUCT_PRICING_STOCK_UPDATED',
          targetEntity: 'listing',
          targetId: listingId,
          diffPayload: {
            previousPrice: Number(listing.price),
            nextPrice,
            previousQuantity: listing.availableQuantity,
            nextQuantity: nextQty,
            nextAvailability,
          },
        },
      });

      return res;
    });

    return {
      ...updated,
      price: Number(updated.price),
    };
  }
}
