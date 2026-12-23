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

  private static readonly DEFAULT_SECTION_SLUG = 'home-appliances';

  private buildCategoryWhere(sectionSlug: string) {
    return {
      category: {
        OR: [
          { slug: sectionSlug },
          { parent: { slug: sectionSlug } },
          { parent: { parent: { slug: sectionSlug } } },
        ],
      },
    };
  }

  private async ensureDepartmentPermission(
    accountId: string,
    sectionSlug: string,
  ): Promise<void> {
    const permissionDelegate = (this.prisma as any).sellerCategoryPermission;
    if (!permissionDelegate?.findFirst) {
      return;
    }
    const approved = await permissionDelegate.findFirst({
      where: {
        accountId,
        categorySlug: sectionSlug,
        status: 'APPROVED',
      },
      select: { id: true },
    });
    if (!approved) {
      throw new ForbiddenException({
        code: 'DEPARTMENT_SELLER_ACCESS_DENIED',
        message: `You do not have approved seller access for department '${sectionSlug}'.`,
        departmentSlug: sectionSlug,
      });
    }
  }

  async getCommerceDashboard(
    userId: string,
    sectionSlug = ElectronicsDecorSellerService.DEFAULT_SECTION_SLUG,
  ) {
    const accountId = await this.resolveSellerAccountId(userId);
    const normalizedSlug = sectionSlug?.trim() || ElectronicsDecorSellerService.DEFAULT_SECTION_SLUG;
    await this.ensureDepartmentPermission(accountId, normalizedSlug);

    const config = await this.configService.getConfig();
    const lowStockThreshold = config.commercialSettings.lowStockThreshold;
    const categoryWhere = this.buildCategoryWhere(normalizedSlug);

    const deptListings = await this.prisma.listing.findMany({
      where: {
        accountId,
        deletedAt: null,
        ...categoryWhere,
      },
      select: { id: true },
    });
    const deptListingIds = deptListings.map((l) => l.id);
    const orderCategoryWhere: Prisma.OrderWhereInput =
      deptListingIds.length > 0
        ? {
            items: {
              some: {
                listingId: { in: deptListingIds },
              },
            },
          }
        : { id: { in: [] } };

    const startOfToday = new Date();
    startOfToday.setHours(0, 0, 0, 0);
    const startOfYesterday = new Date(startOfToday);
    startOfYesterday.setDate(startOfYesterday.getDate() - 1);

    const [
      todayOrdersAgg,
      yesterdayOrdersAgg,
      totalOrdersAgg,
      completedOrdersAgg,
      pendingConfirmationCount,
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
      unreadMessagesCount,
      topProducts,
      recentLowStockItems,
    ] = await Promise.all([
      this.prisma.order.aggregate({
        where: {
          sellerAccountId: accountId,
          ...orderCategoryWhere,
          createdAt: { gte: startOfToday },
          status: { notIn: ['CANCELLED', 'REJECTED'] },
        },
        _sum: { totalAmount: true },
        _count: { id: true },
      }),
      this.prisma.order.aggregate({
        where: {
          sellerAccountId: accountId,
          ...orderCategoryWhere,
          createdAt: { gte: startOfYesterday, lt: startOfToday },
          status: { notIn: ['CANCELLED', 'REJECTED'] },
        },
        _sum: { totalAmount: true },
        _count: { id: true },
      }),
      this.prisma.order.aggregate({
        where: {
          sellerAccountId: accountId,
          ...orderCategoryWhere,
          status: { notIn: ['CANCELLED', 'REJECTED'] },
        },
        _sum: { totalAmount: true },
        _count: { id: true },
      }),
      this.prisma.order.aggregate({
        where: {
          sellerAccountId: accountId,
          ...orderCategoryWhere,
          status: { in: ['DELIVERED', 'COMPLETED'] },
        },
        _sum: { totalAmount: true },
        _count: { id: true },
      }),
      this.prisma.order.count({
        where: {
          sellerAccountId: accountId,
          ...orderCategoryWhere,
          status: 'PENDING_SELLER',
        },
      }),
      this.prisma.order.count({
        where: {
          sellerAccountId: accountId,
          ...orderCategoryWhere,
          status: { in: ['PENDING_SELLER', 'CONFIRMED'] },
        },
      }),
      this.prisma.order.count({
        where: {
          sellerAccountId: accountId,
          ...orderCategoryWhere,
          status: { in: ['PROCESSING', 'READY_FOR_SHIPMENT', 'SHIPPED'] },
        },
      }),
      this.prisma.order.count({
        where: {
          sellerAccountId: accountId,
          ...orderCategoryWhere,
          status: 'DISPUTED',
        },
      }),
      this.prisma.listing.count({
        where: {
          accountId,
          deletedAt: null,
          ...categoryWhere,
          moderationStatus: 'approved',
          publicationStatus: 'published',
          isAdminSuspended: false,
        },
      }),
      this.prisma.listing.count({
        where: {
          accountId,
          deletedAt: null,
          ...categoryWhere,
          moderationStatus: 'draft',
        },
      }),
      this.prisma.listing.count({
        where: {
          accountId,
          deletedAt: null,
          ...categoryWhere,
          moderationStatus: 'pending',
        },
      }),
      this.prisma.listing.count({
        where: {
          accountId,
          deletedAt: null,
          ...categoryWhere,
          moderationStatus: 'rejected',
        },
      }),
      this.prisma.listing.count({
        where: {
          accountId,
          deletedAt: null,
          ...categoryWhere,
          isAdminSuspended: true,
        },
      }),
      this.prisma.listing.count({
        where: {
          accountId,
          deletedAt: null,
          ...categoryWhere,
          availableQuantity: { gt: 0, lte: lowStockThreshold },
        },
      }),
      this.prisma.listing.count({
        where: {
          accountId,
          deletedAt: null,
          ...categoryWhere,
          OR: [
            { availableQuantity: { lte: 0 } },
            { availabilityStatus: 'out_of_stock' },
          ],
        },
      }),
      this.prisma.message?.count
        ? this.prisma.message.count({
            where: {
              senderUserId: { not: userId },
              readAt: null,
              conversation: {
                sellerAccountId: accountId,
                listing: categoryWhere,
              },
            },
          })
        : Promise.resolve(0),
      this.prisma.listing.findMany({
        where: {
          accountId,
          deletedAt: null,
          ...categoryWhere,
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
          ...categoryWhere,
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

    const salesTodayEgp = Number(todayOrdersAgg._sum.totalAmount ?? 0);
    const salesYesterdayEgp = Number(yesterdayOrdersAgg._sum.totalAmount ?? 0);
    const salesChangePercent =
      salesYesterdayEgp > 0
        ? Math.round(
            ((salesTodayEgp - salesYesterdayEgp) / salesYesterdayEgp) * 100,
          )
        : null;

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
      categorySlug: normalizedSlug,
      lowStockThreshold,
      salesTodayEgp,
      salesYesterdayEgp,
      salesChangePercent,
      ordersTodayCount: todayOrdersAgg._count.id,
      totalSalesEgp: Number(totalOrdersAgg._sum.totalAmount ?? 0),
      totalOrdersCount: totalOrdersAgg._count.id,
      completedSalesEgp: Number(completedOrdersAgg._sum.totalAmount ?? 0),
      completedOrdersCount: completedOrdersAgg._count.id,
      newOrdersCount,
      pendingConfirmationCount,
      inProgressOrdersCount,
      returnRequestsCount,
      unreadMessagesCount,
      badges: {
        newOrdersNeedingConfirmation: pendingConfirmationCount,
        unreadMessages: unreadMessagesCount,
        hasOutOfStockProducts: outOfStockProductsCount > 0,
      },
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
    await this.ensureDepartmentPermission(
      accountId,
      ElectronicsDecorSellerService.DEFAULT_SECTION_SLUG,
    );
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
        category: {
          select: {
            slug: true,
            parent: {
              select: {
                slug: true,
                parent: { select: { slug: true } },
              },
            },
          },
        },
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

    const categorySlugs = [
      listing.category?.slug,
      listing.category?.parent?.slug,
      listing.category?.parent?.parent?.slug,
    ].filter(Boolean);
    if (
      categorySlugs.length > 0 &&
      !categorySlugs.includes(ElectronicsDecorSellerService.DEFAULT_SECTION_SLUG)
    ) {
      throw new ForbiddenException(
        'Product does not belong to the Home Appliances & Decor department',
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
