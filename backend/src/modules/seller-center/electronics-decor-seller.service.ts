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
  salePrice?: number | null;
  discountPercentage?: number | null;
  offerStartDate?: string | null;
  offerExpiryDate?: string | null;
  availableQuantity?: number;
  lowStockThreshold?: number;
  availabilityStatus?: string;
}

export type BulkPriceOperation =
  | 'increase_percent'
  | 'decrease_percent'
  | 'increase_fixed'
  | 'decrease_fixed';

export interface BulkUpdatePricingDto {
  listingIds: string[];
  operation: BulkPriceOperation;
  value: number;
  idempotencyKey?: string;
}

export interface BulkPriceItemResult {
  listingId: string;
  title?: string;
  status: 'updated' | 'failed';
  oldPrice?: number;
  newPrice?: number;
  error?: string;
}

export interface BulkUpdatePricingResult {
  operation: BulkPriceOperation;
  value: number;
  totalRequested: number;
  succeeded: number;
  failed: number;
  idempotentReplay: boolean;
  results: BulkPriceItemResult[];
}

@Injectable()
export class ElectronicsDecorSellerService {
  private readonly bulkIdempotencyCache = new Map<
    string,
    { expiresAt: number; result: BulkUpdatePricingResult }
  >();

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

    if (dto.salePrice !== undefined) {
      if (dto.salePrice === null) {
        delete nextAttrs.salePrice;
        delete nextAttrs.discountPercentage;
      } else {
        const sp = Number(dto.salePrice);
        if (!Number.isFinite(sp) || sp < 0 || sp >= nextPrice) {
          throw new BadRequestException(
            'salePrice must be >= 0 and strictly less than base price',
          );
        }
        const computedDiscount = Math.round(
          ((nextPrice - sp) / nextPrice) * 100,
        );
        if (computedDiscount > config.commercialSettings.maxDiscountPercent) {
          throw new BadRequestException(
            `Discount ${computedDiscount}% exceeds maximum allowed policy of ${config.commercialSettings.maxDiscountPercent}%`,
          );
        }
        nextAttrs.salePrice = sp;
        nextAttrs.discountPercentage = computedDiscount;
      }
    } else if (dto.discountPercentage !== undefined) {
      if (dto.discountPercentage === null) {
        delete nextAttrs.discountPercentage;
        delete nextAttrs.salePrice;
      } else {
        const pct = Number(dto.discountPercentage);
        if (!Number.isFinite(pct) || pct < 0 || pct >= 100) {
          throw new BadRequestException(
            'discountPercentage must be between 0 and 99',
          );
        }
        if (pct > config.commercialSettings.maxDiscountPercent) {
          throw new BadRequestException(
            `Discount ${pct}% exceeds maximum allowed policy of ${config.commercialSettings.maxDiscountPercent}%`,
          );
        }
        nextAttrs.discountPercentage = pct;
        nextAttrs.salePrice =
          pct > 0 ? Math.round(nextPrice * (1 - pct / 100)) : nextPrice;
      }
    }

    if (dto.offerStartDate !== undefined) {
      if (dto.offerStartDate === null || dto.offerStartDate === '') {
        delete nextAttrs.offerStartDate;
      } else {
        const startDt = new Date(dto.offerStartDate);
        if (Number.isNaN(startDt.getTime())) {
          throw new BadRequestException('Invalid offerStartDate');
        }
        nextAttrs.offerStartDate = startDt.toISOString();
      }
    }

    if (dto.offerExpiryDate !== undefined) {
      if (dto.offerExpiryDate === null || dto.offerExpiryDate === '') {
        delete nextAttrs.offerExpiryDate;
      } else {
        const expDt = new Date(dto.offerExpiryDate);
        if (Number.isNaN(expDt.getTime())) {
          throw new BadRequestException('Invalid offerExpiryDate');
        }
        nextAttrs.offerExpiryDate = expDt.toISOString();
      }
    }

    if (nextAttrs.offerStartDate && nextAttrs.offerExpiryDate) {
      const startMs = new Date(String(nextAttrs.offerStartDate)).getTime();
      const expMs = new Date(String(nextAttrs.offerExpiryDate)).getTime();
      if (expMs < startMs) {
        throw new BadRequestException(
          'offerExpiryDate cannot be earlier than offerStartDate',
        );
      }
    }

    if (dto.lowStockThreshold !== undefined) {
      const threshold = Math.floor(Number(dto.lowStockThreshold));
      if (!Number.isFinite(threshold) || threshold < 0) {
        throw new BadRequestException('lowStockThreshold must be >= 0');
      }
      nextAttrs.lowStockThreshold = threshold;
    }

    const previousPriceNum = Number(listing.price);
    if (previousPriceNum !== nextPrice) {
      const nowIso = new Date().toISOString();
      nextAttrs.lastPriceUpdatedAt = nowIso;
      const existingHistory = Array.isArray(currentAttrs.priceHistory)
        ? (currentAttrs.priceHistory as Array<Record<string, unknown>>)
        : [];
      nextAttrs.priceHistory = [
        {
          oldPrice: previousPriceNum,
          newPrice: nextPrice,
          updatedAt: nowIso,
          actorId: userId,
        },
        ...existingHistory,
      ].slice(0, 20);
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

  async getPricingInventorySummary(
    userId: string,
    sectionSlug = ElectronicsDecorSellerService.DEFAULT_SECTION_SLUG,
    options?: {
      search?: string;
      filter?: string;
      page?: number;
      limit?: number;
    },
  ) {
    const accountId = await this.resolveSellerAccountId(userId);
    await this.ensureDepartmentPermission(accountId, sectionSlug);

    const listings = await this.prisma.listing.findMany({
      where: {
        accountId,
        deletedAt: null,
        ...this.buildCategoryWhere(sectionSlug),
      },
      orderBy: { updatedAt: 'desc' },
      select: {
        id: true,
        title: true,
        price: true,
        availableQuantity: true,
        availabilityStatus: true,
        publicationStatus: true,
        attributes: true,
        updatedAt: true,
        media: {
          orderBy: { sortOrder: 'asc' },
          take: 1,
          select: { publicUrl: true },
        },
      },
    });

    const nowMs = Date.now();
    let lowStockCount = 0;
    let outOfStockCount = 0;
    let activeOffersCount = 0;
    let expiredOffersCount = 0;
    const recentPriceUpdates: Array<{
      listingId: string;
      title: string;
      oldPrice: number;
      newPrice: number;
      updatedAt: string;
      actorId?: string;
    }> = [];

    const products = listings.map((item) => {
      const attrs = (item.attributes as Record<string, unknown> | null) ?? {};
      const price = Number(item.price);
      const qty = item.availableQuantity ?? 0;
      const lowStockThreshold =
        typeof attrs.lowStockThreshold === 'number'
          ? attrs.lowStockThreshold
          : Number(attrs.lowStockThreshold ?? 5) || 5;

      if (qty <= 0 || item.availabilityStatus === 'out_of_stock') {
        outOfStockCount++;
      } else if (qty <= lowStockThreshold) {
        lowStockCount++;
      }

      const salePrice =
        attrs.salePrice !== undefined && attrs.salePrice !== null
          ? Number(attrs.salePrice)
          : null;
      const discountPercentage =
        attrs.discountPercentage !== undefined &&
        attrs.discountPercentage !== null
          ? Number(attrs.discountPercentage)
          : null;
      const offerStartDate = attrs.offerStartDate
        ? String(attrs.offerStartDate)
        : null;
      const offerExpiryDate = attrs.offerExpiryDate
        ? String(attrs.offerExpiryDate)
        : null;
      const hasOffer =
        (salePrice !== null && salePrice > 0 && salePrice < price) ||
        (discountPercentage !== null && discountPercentage > 0);

      if (hasOffer) {
        const expMs = offerExpiryDate ? new Date(offerExpiryDate).getTime() : NaN;
        if (!Number.isNaN(expMs) && expMs < nowMs) {
          expiredOffersCount++;
        } else {
          activeOffersCount++;
        }
      }

      const history = Array.isArray(attrs.priceHistory)
        ? (attrs.priceHistory as Array<Record<string, unknown>>)
        : [];
      for (const entry of history.slice(0, 3)) {
        if (entry.oldPrice !== undefined && entry.newPrice !== undefined) {
          recentPriceUpdates.push({
            listingId: item.id,
            title: item.title,
            oldPrice: Number(entry.oldPrice),
            newPrice: Number(entry.newPrice),
            updatedAt: String(entry.updatedAt ?? item.updatedAt.toISOString()),
            actorId: entry.actorId ? String(entry.actorId) : undefined,
          });
        }
      }

      return {
        id: item.id,
        title: item.title,
        price,
        salePrice,
        discountPercentage,
        offerStartDate,
        offerExpiryDate,
        availableQuantity: qty,
        lowStockThreshold,
        availabilityStatus: item.availabilityStatus,
        publicationStatus: item.publicationStatus,
        lastPriceUpdatedAt: attrs.lastPriceUpdatedAt
          ? String(attrs.lastPriceUpdatedAt)
          : item.updatedAt.toISOString(),
        thumbnailUrl: item.media[0]?.publicUrl ?? null,
      };
    });

    recentPriceUpdates.sort(
      (a, b) =>
        new Date(b.updatedAt).getTime() - new Date(a.updatedAt).getTime(),
    );

    const searchTerm = options?.search?.trim().toLowerCase() ?? '';
    const filterKey = (options?.filter ?? 'all').trim().toLowerCase();

    const filteredProducts = products.filter((p) => {
      if (searchTerm && !p.title.toLowerCase().includes(searchTerm)) {
        return false;
      }
      const isOut =
        p.availableQuantity <= 0 || p.availabilityStatus === 'out_of_stock';
      const isLow = !isOut && p.availableQuantity <= p.lowStockThreshold;
      const hasOffer =
        (p.salePrice !== null && p.salePrice > 0 && p.salePrice < p.price) ||
        (p.discountPercentage !== null && p.discountPercentage > 0);
      const expMs = p.offerExpiryDate
        ? new Date(p.offerExpiryDate).getTime()
        : NaN;
      const hasActiveOffer =
        hasOffer && (Number.isNaN(expMs) || expMs >= nowMs);

      switch (filterKey) {
        case 'active':
          return p.publicationStatus === 'published' && !isOut;
        case 'out_of_stock':
          return isOut;
        case 'low_stock':
          return isLow;
        case 'active_offers':
          return hasActiveOffer;
        default:
          return true;
      }
    });

    const page = Math.max(1, Number.isFinite(options?.page) ? Math.floor(options!.page!) : 1);
    const limit = Math.min(
      100,
      Math.max(1, Number.isFinite(options?.limit) ? Math.floor(options!.limit!) : 50),
    );
    const totalFiltered = filteredProducts.length;
    const totalPages = Math.max(1, Math.ceil(totalFiltered / limit));
    const startIdx = (page - 1) * limit;
    const pagedProducts = filteredProducts.slice(startIdx, startIdx + limit);

    return {
      totalProducts: products.length,
      lowStockCount,
      outOfStockCount,
      activeOffersCount,
      expiredOffersCount,
      recentPriceUpdates: recentPriceUpdates.slice(0, 15),
      products: pagedProducts,
      pagination: {
        total: totalFiltered,
        page,
        limit,
        totalPages,
      },
    };
  }

  async bulkUpdatePricing(
    userId: string,
    dto: BulkUpdatePricingDto,
  ): Promise<BulkUpdatePricingResult> {
    const accountId = await this.resolveSellerAccountId(userId);
    await this.ensureDepartmentPermission(
      accountId,
      ElectronicsDecorSellerService.DEFAULT_SECTION_SLUG,
    );

    const validOps: BulkPriceOperation[] = [
      'increase_percent',
      'decrease_percent',
      'increase_fixed',
      'decrease_fixed',
    ];
    if (!dto || !validOps.includes(dto.operation)) {
      throw new BadRequestException('Invalid bulk pricing operation');
    }
    const value = Number(dto.value);
    if (!Number.isFinite(value) || value <= 0) {
      throw new BadRequestException('Bulk pricing value must be greater than 0');
    }
    if (
      (dto.operation === 'increase_percent' ||
        dto.operation === 'decrease_percent') &&
      value >= 100
    ) {
      throw new BadRequestException('Percentage value must be less than 100');
    }
    const uniqueIds = Array.from(
      new Set(
        Array.isArray(dto.listingIds)
          ? dto.listingIds.filter((id) => typeof id === 'string' && id.trim())
          : [],
      ),
    );
    if (uniqueIds.length === 0 || uniqueIds.length > 100) {
      throw new BadRequestException(
        'listingIds must contain between 1 and 100 product IDs',
      );
    }

    const idempotencyKey = dto.idempotencyKey?.trim();
    const cacheKey = idempotencyKey ? `${accountId}:${idempotencyKey}` : null;
    if (cacheKey) {
      const cached = this.bulkIdempotencyCache.get(cacheKey);
      if (cached && cached.expiresAt > Date.now()) {
        return { ...cached.result, idempotentReplay: true };
      }
    }

    const listings = await this.prisma.listing.findMany({
      where: {
        id: { in: uniqueIds },
        deletedAt: null,
      },
      select: {
        id: true,
        title: true,
        accountId: true,
        price: true,
        attributes: true,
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
    const byId = new Map(listings.map((l) => [l.id, l]));
    const results: BulkPriceItemResult[] = [];
    let succeeded = 0;
    let failed = 0;
    const nowIso = new Date().toISOString();

    for (const listingId of uniqueIds) {
      const listing = byId.get(listingId);
      if (!listing) {
        failed++;
        results.push({
          listingId,
          status: 'failed',
          error: 'Product not found',
        });
        continue;
      }
      if (listing.accountId !== accountId) {
        failed++;
        results.push({
          listingId,
          title: listing.title,
          status: 'failed',
          error: 'Not authorized to modify this product',
        });
        continue;
      }

      const oldPrice = Number(listing.price);
      let rawNewPrice = oldPrice;
      switch (dto.operation) {
        case 'increase_percent':
          rawNewPrice = oldPrice * (1 + value / 100);
          break;
        case 'decrease_percent':
          rawNewPrice = oldPrice * (1 - value / 100);
          break;
        case 'increase_fixed':
          rawNewPrice = oldPrice + value;
          break;
        case 'decrease_fixed':
          rawNewPrice = oldPrice - value;
          break;
      }
      const newPrice = Math.round(rawNewPrice);
      if (!Number.isFinite(newPrice) || newPrice <= 0) {
        failed++;
        results.push({
          listingId,
          title: listing.title,
          status: 'failed',
          oldPrice,
          error: 'Resulting price must be greater than 0',
        });
        continue;
      }

      try {
        const currentAttrs =
          (listing.attributes as Record<string, unknown> | null) ?? {};
        const existingHistory = Array.isArray(currentAttrs.priceHistory)
          ? (currentAttrs.priceHistory as Array<Record<string, unknown>>)
          : [];
        const nextAttrs: Record<string, unknown> = {
          ...currentAttrs,
          lastPriceUpdatedAt: nowIso,
          priceHistory: [
            {
              oldPrice,
              newPrice,
              updatedAt: nowIso,
              actorId: userId,
              bulkOperation: dto.operation,
            },
            ...existingHistory,
          ].slice(0, 20),
        };

        await this.prisma.$transaction(async (tx) => {
          await tx.listing.update({
            where: { id: listingId },
            data: {
              price: new Prisma.Decimal(newPrice),
              attributes: nextAttrs as Prisma.InputJsonValue,
            },
          });
          await tx.auditLog.create({
            data: {
              actorType: 'user',
              actorId: userId,
              action: 'SELLER_PRODUCT_BULK_PRICE_UPDATED',
              targetEntity: 'listing',
              targetId: listingId,
              diffPayload: {
                operation: dto.operation,
                value,
                oldPrice,
                newPrice,
                idempotencyKey: idempotencyKey ?? null,
              },
            },
          });
        });

        succeeded++;
        results.push({
          listingId,
          title: listing.title,
          status: 'updated',
          oldPrice,
          newPrice,
        });
      } catch (err) {
        failed++;
        results.push({
          listingId,
          title: listing.title,
          status: 'failed',
          oldPrice,
          error: err instanceof Error ? err.message : 'Update failed',
        });
      }
    }

    const response: BulkUpdatePricingResult = {
      operation: dto.operation,
      value,
      totalRequested: uniqueIds.length,
      succeeded,
      failed,
      idempotentReplay: false,
      results,
    };

    if (cacheKey) {
      this.bulkIdempotencyCache.set(cacheKey, {
        expiresAt: Date.now() + 10 * 60 * 1000,
        result: response,
      });
    }

    return response;
  }
}
