import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../../core/database/prisma.service';

const AUTOMOTIVE_CATEGORY_SLUGS = [
  'cars-maintenance',
  'cars',
  'vehicles',
  'spare-parts',
  'auto-parts',
  'maintenance',
  'maintenance-centers',
  'car-inspection',
  'inspection',
];

@Injectable()
export class AutomotiveActivityService {
  constructor(private readonly prisma: PrismaService) {}

  async getAutomotiveConfig(): Promise<Record<string, any>> {
    const setting = await this.prisma.platformSetting.findFirst({
      where: { key: 'automotive.config' },
    });
    const val = (setting?.value as Record<string, any>) ?? {};
    return {
      maxComparisonCars: typeof val.maxComparisonCars === 'number' ? val.maxComparisonCars : 4,
      searchHistoryRetentionDays: typeof val.searchHistoryRetentionDays === 'number' ? val.searchHistoryRetentionDays : 90,
      maxDocumentSizeMb: typeof val.maxDocumentSizeMb === 'number' ? val.maxDocumentSizeMb : 15,
      allowedDocumentMimeTypes: Array.isArray(val.allowedDocumentMimeTypes)
        ? val.allowedDocumentMimeTypes
        : ['application/pdf', 'image/jpeg', 'image/png', 'image/webp'],
      maxReschedulesPerAppointment: typeof val.maxReschedulesPerAppointment === 'number' ? val.maxReschedulesPerAppointment : 2,
      cancellationHoursBeforeViewing: typeof val.cancellationHoursBeforeViewing === 'number' ? val.cancellationHoursBeforeViewing : 6,
      comparisonSpecs: Array.isArray(val.comparisonSpecs)
        ? val.comparisonSpecs
        : ['price', 'make', 'model', 'trim', 'year', 'mileage', 'condition', 'engine', 'transmission', 'fuelType', 'fuelConsumption', 'safety', 'features'],
      ...val,
    };
  }

  // ── Page 1: Automotive Favorites ──────────────────────────────────────────

  async listFavorites(
    userId: string,
    query: { itemType?: string; collectionId?: string; page?: number; limit?: number },
  ) {
    const page = Math.max(1, Number(query.page) || 1);
    const limit = Math.min(50, Math.max(1, Number(query.limit) || 20));
    const skip = (page - 1) * limit;

    let listingIdsFilter: string[] | undefined;
    if (query.collectionId) {
      const colItems = await this.prisma.buyerCollectionItem.findMany({
        where: {
          collectionId: query.collectionId,
          collection: { userId },
        },
        select: { listingId: true },
      });
      listingIdsFilter = colItems.map((c) => c.listingId);
      if (listingIdsFilter.length === 0) {
        return { items: [], total: 0, page, limit, collections: await this.listUserCollections(userId) };
      }
    }

    const favorites = await this.prisma.favorite.findMany({
      where: {
        userId,
        ...(listingIdsFilter ? { listingId: { in: listingIdsFilter } } : {}),
        listing: {
          category: {
            slug: { in: AUTOMOTIVE_CATEGORY_SLUGS },
          },
        },
      },
      include: {
        listing: {
          include: {
            category: { select: { id: true, slug: true, nameAr: true, nameEn: true } },
            media: { take: 1, orderBy: { sortOrder: 'asc' } },
          },
        },
      },
      orderBy: { createdAt: 'desc' },
      skip,
      take: limit,
    });

    const total = await this.prisma.favorite.count({
      where: {
        userId,
        ...(listingIdsFilter ? { listingId: { in: listingIdsFilter } } : {}),
        listing: {
          category: {
            slug: { in: AUTOMOTIVE_CATEGORY_SLUGS },
          },
        },
      },
    });

    const items = favorites
      .map((fav) => {
        const l = fav.listing;
        const catSlug = l.category?.slug ?? '';
        const itemType = this.resolveAutomotiveItemType(catSlug);
        const availabilityStatus =
          l.availabilityStatus === 'sold'
            ? 'SOLD'
            : l.publicationStatus === 'published' && l.availabilityStatus === 'available'
              ? 'AVAILABLE'
              : 'UNAVAILABLE';
        return {
          id: fav.id,
          listingId: l.id,
          itemType,
          title: l.title,
          price: l.price ? Number(l.price) : null,
          currency: l.currency,
          availabilityStatus,
          thumbnailUrl: l.media[0]?.thumbnailUrl ?? l.media[0]?.publicUrl ?? null,
          categorySlug: catSlug,
          categoryNameAr: l.category?.nameAr ?? null,
          categoryNameEn: l.category?.nameEn ?? null,
          sellerId: l.accountId,
          favoritedAt: fav.createdAt,
        };
      })
      .filter((item) => !query.itemType || query.itemType === 'all' || item.itemType === query.itemType);

    const collections = await this.listUserCollections(userId);
    return { items, total, page, limit, collections };
  }

  async removeFavorite(userId: string, listingId: string) {
    await this.prisma.favorite.deleteMany({
      where: { userId, listingId },
    });
    return { removed: true, listingId };
  }

  async moveFavoriteToCollection(userId: string, listingId: string, collectionId: string) {
    const collection = await this.prisma.buyerCollection.findFirst({
      where: { id: collectionId, userId },
    });
    if (!collection) {
      throw new NotFoundException('Collection not found');
    }
    const existing = await this.prisma.buyerCollectionItem.findFirst({
      where: { collectionId, listingId },
    });
    if (!existing) {
      await this.prisma.buyerCollectionItem.create({
        data: { collectionId, listingId },
      });
    }
    return { moved: true, collectionId, listingId };
  }

  private async listUserCollections(userId: string) {
    return this.prisma.buyerCollection.findMany({
      where: { userId },
      select: { id: true, name: true, createdAt: true },
      orderBy: { createdAt: 'desc' },
    });
  }

  private resolveAutomotiveItemType(slug: string): string {
    if (slug.includes('part')) return 'spare_parts';
    if (slug.includes('inspect')) return 'inspection';
    if (slug.includes('maint')) return 'maintenance';
    return 'cars';
  }

  // ── Page 2: Car Comparison ────────────────────────────────────────────────

  async getComparison(userId: string) {
    const config = await this.getAutomotiveConfig();
    const maxCars: number = config.maxComparisonCars;

    const set = await this.prisma.automotiveComparisonSet.findUnique({
      where: { userId },
    });
    const listingIds: string[] = Array.isArray(set?.listingIds)
      ? (set.listingIds as string[])
      : [];

    if (listingIds.length === 0) {
      return { maxCars, items: [], differences: [], specsOrder: config.comparisonSpecs };
    }

    const listings = await this.prisma.listing.findMany({
      where: { id: { in: listingIds } },
      include: {
        media: { take: 1, orderBy: { sortOrder: 'asc' } },
      },
    });

    const ordered = listingIds
      .map((id) => listings.find((l) => l.id === id))
      .filter((l): l is NonNullable<typeof l> => Boolean(l));

    const items = ordered.map((l) => {
      const attrs: Record<string, any> =
        l.attributes && typeof l.attributes === 'object' && !Array.isArray(l.attributes)
          ? (l.attributes as Record<string, any>)
          : {};
      return {
        listingId: l.id,
        title: l.title,
        price: l.price ? Number(l.price) : null,
        currency: l.currency,
        thumbnailUrl: l.media[0]?.thumbnailUrl ?? l.media[0]?.publicUrl ?? null,
        sellerId: l.accountId,
        sellerName: null,
        specs: {
          price: l.price ? Number(l.price) : null,
          make: attrs.make ?? attrs.brand ?? null,
          model: attrs.model ?? null,
          trim: attrs.trim ?? null,
          year: attrs.year ?? null,
          mileage: attrs.mileage ?? attrs.odometer_km ?? null,
          condition: attrs.condition ?? null,
          engine: attrs.engine ?? attrs.engine_capacity ?? null,
          transmission: attrs.transmission ?? null,
          fuelType: attrs.fuel_type ?? attrs.fuelType ?? null,
          fuelConsumption: attrs.fuel_consumption ?? null,
          safety: attrs.safety ?? null,
          features: attrs.features ?? null,
        },
      };
    });

    const differences: string[] = [];
    if (items.length >= 2) {
      const specKeys = Object.keys(items[0].specs);
      for (const key of specKeys) {
        const values = new Set(items.map((it) => JSON.stringify((it.specs as any)[key] ?? null)));
        if (values.size > 1) {
          differences.push(key);
        }
      }
    }

    return { maxCars, items, differences, specsOrder: config.comparisonSpecs };
  }

  async addOrReplaceComparisonCar(
    userId: string,
    dto: { listingId: string; replaceListingId?: string },
  ) {
    const config = await this.getAutomotiveConfig();
    const maxCars: number = config.maxComparisonCars;

    const listing = await this.prisma.listing.findUnique({ where: { id: dto.listingId } });
    if (!listing) throw new NotFoundException('Listing not found');

    const existing = await this.prisma.automotiveComparisonSet.findUnique({
      where: { userId },
    });
    let ids: string[] = Array.isArray(existing?.listingIds)
      ? [...(existing.listingIds as string[])]
      : [];

    if (dto.replaceListingId) {
      const idx = ids.indexOf(dto.replaceListingId);
      if (idx >= 0) {
        ids[idx] = dto.listingId;
      } else {
        ids.push(dto.listingId);
      }
    } else if (!ids.includes(dto.listingId)) {
      if (ids.length >= maxCars) {
        throw new BadRequestException(`Maximum ${maxCars} cars allowed in comparison`);
      }
      ids.push(dto.listingId);
    }

    // Deduplicate while preserving order
    ids = Array.from(new Set(ids)).slice(0, maxCars);

    await this.prisma.automotiveComparisonSet.upsert({
      where: { userId },
      create: { userId, listingIds: ids },
      update: { listingIds: ids },
    });

    return this.getComparison(userId);
  }

  async removeComparisonCar(userId: string, listingId: string) {
    const existing = await this.prisma.automotiveComparisonSet.findUnique({
      where: { userId },
    });
    const ids: string[] = Array.isArray(existing?.listingIds)
      ? (existing.listingIds as string[]).filter((id) => id !== listingId)
      : [];

    await this.prisma.automotiveComparisonSet.upsert({
      where: { userId },
      create: { userId, listingIds: ids },
      update: { listingIds: ids },
    });

    return this.getComparison(userId);
  }

  // ── Page 3: Search & Viewing History ──────────────────────────────────────

  async listSearchHistory(userId: string, page = 1, limit = 20) {
    const config = await this.getAutomotiveConfig();
    const cutoff = new Date(Date.now() - config.searchHistoryRetentionDays * 86400 * 1000);
    const take = Math.min(50, Math.max(1, limit));
    const skip = (Math.max(1, page) - 1) * take;

    const [items, total] = await Promise.all([
      this.prisma.automotiveSearchHistory.findMany({
        where: { userId, createdAt: { gte: cutoff } },
        orderBy: { createdAt: 'desc' },
        skip,
        take,
      }),
      this.prisma.automotiveSearchHistory.count({
        where: { userId, createdAt: { gte: cutoff } },
      }),
    ]);

    return { items, total, page, limit: take };
  }

  async recordSearchHistory(
    userId: string,
    dto: { queryText?: string; filtersJson?: Record<string, any>; resultCount?: number },
  ) {
    return this.prisma.automotiveSearchHistory.create({
      data: {
        userId,
        queryText: dto.queryText?.trim() || null,
        filtersJson: dto.filtersJson ?? {},
        resultCount: dto.resultCount ?? 0,
      },
    });
  }

  async deleteSearchHistoryItem(userId: string, id: string) {
    await this.prisma.automotiveSearchHistory.deleteMany({
      where: { id, userId },
    });
    return { deleted: true };
  }

  async clearSearchHistory(userId: string) {
    const res = await this.prisma.automotiveSearchHistory.deleteMany({ where: { userId } });
    return { clearedCount: res.count };
  }

  async listViewingHistory(userId: string, page = 1, limit = 20) {
    const take = Math.min(50, Math.max(1, limit));
    const skip = (Math.max(1, page) - 1) * take;

    const [rows, total] = await Promise.all([
      this.prisma.userRecentlyViewed.findMany({
        where: { userId },
        orderBy: { viewedAt: 'desc' },
        skip,
        take,
      }),
      this.prisma.userRecentlyViewed.count({ where: { userId } }),
    ]);

    const listingIds = rows.map((r) => r.listingId);
    const listings = listingIds.length
      ? await this.prisma.listing.findMany({
          where: {
            id: { in: listingIds },
            category: { slug: { in: AUTOMOTIVE_CATEGORY_SLUGS } },
          },
          include: {
            category: { select: { slug: true, nameAr: true, nameEn: true } },
            media: { take: 1, orderBy: { sortOrder: 'asc' } },
          },
        })
      : [];
    const listingMap = new Map(listings.map((l) => [l.id, l]));

    const items = rows
      .map((r) => {
        const l = listingMap.get(r.listingId);
        if (!l) return null;
        return {
          id: r.id,
          listingId: r.listingId,
          viewedAt: r.viewedAt,
          title: l.title,
          price: l.price ? Number(l.price) : null,
          currency: l.currency,
          thumbnailUrl: l.media[0]?.thumbnailUrl ?? l.media[0]?.publicUrl ?? null,
          categorySlug: l.category?.slug ?? null,
          itemType: this.resolveAutomotiveItemType(l.category?.slug ?? ''),
        };
      })
      .filter((x): x is NonNullable<typeof x> => Boolean(x));

    return { items, total, page, limit: take };
  }

  async deleteViewingHistoryItem(userId: string, listingId: string) {
    await this.prisma.userRecentlyViewed.deleteMany({ where: { userId, listingId } });
    return { deleted: true };
  }

  async clearViewingHistory(userId: string) {
    const res = await this.prisma.userRecentlyViewed.deleteMany({ where: { userId } });
    return { clearedCount: res.count };
  }

  // ── Page 4: Automotive Conversations (Unified Chat Projection) ────────────

  async listAutomotiveConversations(
    userId: string,
    query: { contextType?: string; page?: number; limit?: number },
  ) {
    const page = Math.max(1, Number(query.page) || 1);
    const limit = Math.min(50, Math.max(1, Number(query.limit) || 20));
    const skip = (page - 1) * limit;

    const conversations = await this.prisma.conversation.findMany({
      where: {
        buyerUserId: userId,
      },
      orderBy: { lastMessageAt: 'desc' },
      skip,
      take: limit,
    });

    const listingIds = conversations
      .map((c) => c.listingId)
      .filter((id): id is string => Boolean(id));
    const listings = listingIds.length
      ? await this.prisma.listing.findMany({
          where: {
            id: { in: listingIds },
            category: { slug: { in: AUTOMOTIVE_CATEGORY_SLUGS } },
          },
          include: {
            category: { select: { slug: true, nameAr: true, nameEn: true } },
            media: { take: 1, orderBy: { sortOrder: 'asc' } },
          },
        })
      : [];
    const listingMap = new Map(listings.map((l) => [l.id, l]));

    const items = conversations
      .map((c) => {
        const l = c.listingId ? listingMap.get(c.listingId) : undefined;
        if (!l && !c.contextType.toLowerCase().includes('auto') && !c.contextType.toLowerCase().includes('maint')) {
          return null;
        }
        const contextType = l
          ? this.resolveAutomotiveItemType(l.category?.slug ?? '')
          : 'maintenance';
        return {
          conversationId: c.id,
          contextType,
          status: c.status,
          counterpartId: c.sellerAccountId,
          counterpartName: null,
          counterpartAvatarUrl: null,
          listingId: c.listingId,
          listingTitle: l?.title ?? null,
          listingThumbnailUrl: l?.media?.[0]?.thumbnailUrl ?? l?.media?.[0]?.publicUrl ?? null,
          activeTransactionId: c.activeTransactionId,
          lastMessagePreview: c.lastMessageText,
          lastMessageAt: c.lastMessageAt,
          unreadCount: 0,
        };
      })
      .filter((c): c is NonNullable<typeof c> => Boolean(c))
      .filter((c) => !query.contextType || query.contextType === 'all' || c.contextType === query.contextType);

    return { items, page, limit };
  }
}
