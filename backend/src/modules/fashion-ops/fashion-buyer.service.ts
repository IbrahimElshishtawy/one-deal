import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import {
  FashionReturnType,
  FashionSizeCategory,
  FashionSizeSystem,
  Prisma,
} from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';

@Injectable()
export class FashionBuyerService {
  constructor(private readonly prisma: PrismaService) {}

  // ---- Viewing History ----

  async recordViewedItem(userId: string, listingId: string) {
    return this.prisma.fashionViewedItem.upsert({
      where: { uq_fashion_viewed_user_listing: { userId, listingId } },
      create: { userId, listingId },
      update: { viewedAt: new Date() },
    });
  }

  async listViewedHistory(userId: string) {
    return this.prisma.fashionViewedItem.findMany({
      where: { userId },
      orderBy: { viewedAt: 'desc' },
      take: 50,
    });
  }

  async removeViewedItem(userId: string, listingId: string) {
    await this.prisma.fashionViewedItem.deleteMany({ where: { userId, listingId } });
    return { removed: true };
  }

  async clearViewedHistory(userId: string) {
    await this.prisma.fashionViewedItem.deleteMany({ where: { userId } });
    return { cleared: true };
  }

  // ---- Multiple Wishlists ----

  async createWishlist(
    userId: string,
    dto: { name: string; occasion?: string; category?: string; isShareable?: boolean },
  ) {
    if (!dto.name?.trim()) {
      throw new BadRequestException('Wishlist name is required');
    }
    return this.prisma.fashionWishlist.create({
      data: {
        ownerUserId: userId,
        name: dto.name.trim(),
        occasion: dto.occasion?.trim() ?? null,
        category: dto.category?.trim() ?? null,
        isShareable: dto.isShareable ?? false,
        shareToken: dto.isShareable
          ? `wl_${Math.random().toString(36).slice(2, 12)}`
          : null,
      },
    });
  }

  async listWishlists(userId: string) {
    return this.prisma.fashionWishlist.findMany({
      where: { ownerUserId: userId },
      orderBy: { createdAt: 'desc' },
      include: { items: { orderBy: { addedAt: 'desc' } } },
    });
  }

  async addWishlistItem(
    userId: string,
    wishlistId: string,
    dto: { listingId: string; variantId?: string; notes?: string },
  ) {
    const wl = await this.prisma.fashionWishlist.findUnique({ where: { id: wishlistId } });
    if (!wl) throw new NotFoundException('Wishlist not found');
    if (wl.ownerUserId !== userId) throw new ForbiddenException('Not your wishlist');

    return this.prisma.fashionWishlistItem.upsert({
      where: {
        uq_fashion_wishlist_listing: { wishlistId, listingId: dto.listingId },
      },
      create: {
        wishlistId,
        listingId: dto.listingId,
        variantId: dto.variantId ?? null,
        notes: dto.notes?.trim() ?? null,
      },
      update: {
        variantId: dto.variantId ?? null,
        notes: dto.notes?.trim() ?? null,
        addedAt: new Date(),
      },
    });
  }

  async removeWishlistItem(userId: string, wishlistId: string, listingId: string) {
    const wl = await this.prisma.fashionWishlist.findUnique({ where: { id: wishlistId } });
    if (!wl || wl.ownerUserId !== userId) throw new ForbiddenException('Not your wishlist');
    await this.prisma.fashionWishlistItem.deleteMany({ where: { wishlistId, listingId } });
    return { removed: true };
  }

  // ---- Store Following ----

  async followStore(userId: string, storeAccountId: string) {
    return this.prisma.fashionStoreFollow.upsert({
      where: {
        uq_fashion_store_follow: { followerUserId: userId, storeAccountId },
      },
      create: { followerUserId: userId, storeAccountId },
      update: {},
    });
  }

  async unfollowStore(userId: string, storeAccountId: string) {
    await this.prisma.fashionStoreFollow.deleteMany({
      where: { followerUserId: userId, storeAccountId },
    });
    return { unfollowed: true };
  }

  async listFollowedStores(userId: string) {
    return this.prisma.fashionStoreFollow.findMany({
      where: { followerUserId: userId },
      orderBy: { createdAt: 'desc' },
    });
  }

  // ---- My Sizes & Fashion Preferences ----

  async listMySizes(userId: string) {
    return this.prisma.fashionSizeProfile.findMany({
      where: { userId },
      orderBy: [{ category: 'asc' }, { updatedAt: 'desc' }],
    });
  }

  async upsertSizeProfile(
    userId: string,
    dto: {
      category: FashionSizeCategory;
      sizeSystem: FashionSizeSystem;
      sizeValue: string;
      brandName?: string;
      fitNote?: string;
      measurements?: Record<string, unknown>;
    },
  ) {
    if (!dto.sizeValue?.trim()) {
      throw new BadRequestException('sizeValue is required');
    }
    return this.prisma.fashionSizeProfile.create({
      data: {
        userId,
        category: dto.category,
        sizeSystem: dto.sizeSystem,
        sizeValue: dto.sizeValue.trim(),
        brandName: dto.brandName?.trim() ?? null,
        fitNote: dto.fitNote?.trim() ?? null,
        measurements: (dto.measurements ?? {}) as Prisma.InputJsonValue,
      },
    });
  }

  async deleteSizeProfile(userId: string, sizeId: string) {
    const existing = await this.prisma.fashionSizeProfile.findUnique({ where: { id: sizeId } });
    if (!existing) throw new NotFoundException('Size profile not found');
    if (existing.userId !== userId) throw new ForbiddenException('Not your size profile');
    await this.prisma.fashionSizeProfile.delete({ where: { id: sizeId } });
    return { deleted: true };
  }

  async getPreferences(userId: string) {
    const pref = await this.prisma.fashionPreference.findUnique({ where: { userId } });
    return (
      pref ?? {
        userId,
        favoriteColors: [],
        favoriteBrands: [],
        preferredStyles: [],
        preferredCategories: [],
        minPrice: null,
        maxPrice: null,
        useForPersonalization: true,
      }
    );
  }

  async updatePreferences(
    userId: string,
    dto: {
      favoriteColors?: string[];
      favoriteBrands?: string[];
      preferredStyles?: string[];
      preferredCategories?: string[];
      minPrice?: number | null;
      maxPrice?: number | null;
      useForPersonalization?: boolean;
    },
  ) {
    return this.prisma.fashionPreference.upsert({
      where: { userId },
      create: {
        userId,
        favoriteColors: (dto.favoriteColors ?? []) as Prisma.InputJsonValue,
        favoriteBrands: (dto.favoriteBrands ?? []) as Prisma.InputJsonValue,
        preferredStyles: (dto.preferredStyles ?? []) as Prisma.InputJsonValue,
        preferredCategories: (dto.preferredCategories ?? []) as Prisma.InputJsonValue,
        minPrice: dto.minPrice != null ? new Prisma.Decimal(dto.minPrice) : null,
        maxPrice: dto.maxPrice != null ? new Prisma.Decimal(dto.maxPrice) : null,
        useForPersonalization: dto.useForPersonalization ?? true,
      },
      update: {
        ...(dto.favoriteColors !== undefined
          ? { favoriteColors: dto.favoriteColors as Prisma.InputJsonValue }
          : {}),
        ...(dto.favoriteBrands !== undefined
          ? { favoriteBrands: dto.favoriteBrands as Prisma.InputJsonValue }
          : {}),
        ...(dto.preferredStyles !== undefined
          ? { preferredStyles: dto.preferredStyles as Prisma.InputJsonValue }
          : {}),
        ...(dto.preferredCategories !== undefined
          ? { preferredCategories: dto.preferredCategories as Prisma.InputJsonValue }
          : {}),
        ...(dto.minPrice !== undefined
          ? { minPrice: dto.minPrice != null ? new Prisma.Decimal(dto.minPrice) : null }
          : {}),
        ...(dto.maxPrice !== undefined
          ? { maxPrice: dto.maxPrice != null ? new Prisma.Decimal(dto.maxPrice) : null }
          : {}),
        ...(dto.useForPersonalization !== undefined
          ? { useForPersonalization: dto.useForPersonalization }
          : {}),
      },
    });
  }

  // ---- Active Coupons ----

  async listAvailableCoupons() {
    const now = new Date();
    return this.prisma.fashionCoupon.findMany({
      where: {
        isActive: true,
        startsAt: { lte: now },
        endsAt: { gte: now },
      },
      orderBy: { endsAt: 'asc' },
    });
  }

  // ---- Buyer Returns & Exchanges ----

  async createReturnRequest(
    buyerUserId: string,
    dto: {
      orderId: string;
      orderItemId: string;
      variantId?: string;
      returnType: FashionReturnType;
      quantity: number;
      reason: string;
      notes?: string;
      requestedSize?: string;
      requestedColor?: string;
      evidenceUrls?: string[];
    },
  ) {
    if (!dto.quantity || dto.quantity <= 0) {
      throw new BadRequestException('Return quantity must be positive');
    }
    if (!dto.reason?.trim()) {
      throw new BadRequestException('Return reason is required');
    }

    const orderItem = await this.prisma.orderItem.findUnique({
      where: { id: dto.orderItemId },
      include: { order: true },
    });
    if (!orderItem || orderItem.orderId !== dto.orderId) {
      throw new NotFoundException('Order item not found');
    }
    if (orderItem.order.buyerUserId !== buyerUserId) {
      throw new ForbiddenException('You do not own this order');
    }

    // Hard integrity rule: NEVER allow returning more than purchased quantity
    const existingReturns = await this.prisma.fashionReturnRequest.aggregate({
      where: {
        orderItemId: dto.orderItemId,
        status: { notIn: ['REJECTED', 'CANCELLED'] },
      },
      _sum: { quantity: true },
    });
    const alreadyRequested = existingReturns._sum.quantity ?? 0;
    if (alreadyRequested + dto.quantity > orderItem.quantity) {
      throw new BadRequestException(
        `Requested return quantity (${dto.quantity}) exceeds remaining returnable quantity (${orderItem.quantity - alreadyRequested})`,
      );
    }

    const ref = `FRET-${Date.now().toString().slice(-6)}-${Math.random()
      .toString(36)
      .slice(2, 6)
      .toUpperCase()}`;

    return this.prisma.fashionReturnRequest.create({
      data: {
        reference: ref,
        orderId: dto.orderId,
        orderItemId: dto.orderItemId,
        variantId: dto.variantId ?? null,
        buyerUserId,
        sellerAccountId: orderItem.order.sellerAccountId,
        returnType: dto.returnType,
        quantity: dto.quantity,
        reason: dto.reason.trim(),
        notes: dto.notes?.trim() ?? null,
        requestedSize: dto.requestedSize?.trim() ?? null,
        requestedColor: dto.requestedColor?.trim() ?? null,
        evidenceUrls: (dto.evidenceUrls ?? []) as Prisma.InputJsonValue,
        auditLog: [
          {
            at: new Date().toISOString(),
            actorUserId: buyerUserId,
            action: 'CREATED',
            quantity: dto.quantity,
          },
        ] as Prisma.InputJsonValue,
      },
    });
  }

  async listBuyerReturns(buyerUserId: string) {
    return this.prisma.fashionReturnRequest.findMany({
      where: { buyerUserId },
      orderBy: { createdAt: 'desc' },
    });
  }
}
