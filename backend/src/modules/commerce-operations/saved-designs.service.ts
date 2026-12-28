import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import * as crypto from 'crypto';
import { PrismaService } from '../../core/database/prisma.service';
import {
  CreateSavedDesignDto,
  ShowroomsMapQueryDto,
  UpdateSavedDesignDto,
} from './dto/saved-designs.dto';

@Injectable()
export class SavedDesignsService {
  constructor(private readonly prisma: PrismaService) {}

  async listUserDesigns(
    userId: string,
    page = 1,
    limit = 20,
    roomSlug?: string,
  ) {
    const safePage = Math.max(1, page);
    const safeLimit = Math.min(50, Math.max(1, limit));
    const where: any = {
      userId,
      sectionSlug: 'home-appliances',
      deletedAt: null,
      ...(roomSlug ? { roomSlug } : {}),
    };

    const [items, total] = await Promise.all([
      this.prisma.savedDesign.findMany({
        where,
        include: {
          items: { orderBy: { sortOrder: 'asc' } },
        },
        orderBy: { createdAt: 'desc' },
        skip: (safePage - 1) * safeLimit,
        take: safeLimit,
      }),
      this.prisma.savedDesign.count({ where }),
    ]);

    const enriched = await Promise.all(
      items.map((d) => this.hydrateDesignItems(d)),
    );

    return {
      items: enriched,
      pagination: {
        page: safePage,
        limit: safeLimit,
        total,
        totalPages: Math.ceil(total / safeLimit),
      },
    };
  }

  async createDesign(userId: string, dto: CreateSavedDesignDto) {
    let imageUrl = dto.imageUrl ?? null;
    let roomSlug = dto.roomSlug ?? null;
    const itemInputs: Array<{ listingId: string; quantity: number }> = [];

    if (dto.sourceLookDesignId) {
      const look = await this.prisma.lookDesign.findFirst({
        where: { id: dto.sourceLookDesignId, deletedAt: null },
        include: { hotspots: true },
      });
      if (!look) {
        throw new NotFoundException('Source look design not found');
      }
      imageUrl = imageUrl ?? look.imageUrl;
      roomSlug = roomSlug ?? look.roomSlug;
      for (const h of look.hotspots) {
        if (h.listingId) {
          itemInputs.push({ listingId: h.listingId, quantity: 1 });
        }
      }
    }

    if (dto.items?.length) {
      for (const item of dto.items) {
        if (item.listingId) {
          itemInputs.push({
            listingId: item.listingId,
            quantity: item.quantity ?? 1,
          });
        }
      }
    }

    const uniqueListingIds = [...new Set(itemInputs.map((i) => i.listingId))];
    const listings = uniqueListingIds.length
      ? await this.prisma.listing.findMany({
          where: { id: { in: uniqueListingIds } },
          select: {
            id: true,
            title: true,
            price: true,
            categoryId: true,
            accountId: true,
            account: { select: { displayName: true } },
            media: {
              take: 1,
              orderBy: { sortOrder: 'asc' },
              select: { publicUrl: true },
            },
          },
        })
      : [];
    const listingMap = new Map<string, any>(listings.map((l: any) => [l.id, l]));

    const itemsToCreate = itemInputs
      .filter((i) => listingMap.has(i.listingId))
      .map((i, idx) => {
        const l = listingMap.get(i.listingId)!;
        return {
          listingId: l.id,
          storeAccountId: l.accountId,
          categoryId: l.categoryId,
          snapshotTitle: l.title,
          snapshotPrice: l.price ?? null,
          snapshotImageUrl: l.media?.[0]?.publicUrl ?? null,
          snapshotStore: l.account?.displayName ?? null,
          quantity: i.quantity,
          sortOrder: idx,
        };
      });

    const created = await this.prisma.savedDesign.create({
      data: {
        userId,
        sourceLookDesignId: dto.sourceLookDesignId ?? null,
        sectionSlug: 'home-appliances',
        roomSlug,
        title: dto.title.trim(),
        description: dto.description?.trim() ?? null,
        imageUrl,
        notes: dto.notes?.trim() ?? null,
        items: { create: itemsToCreate },
      },
      include: { items: { orderBy: { sortOrder: 'asc' } } },
    });

    return this.hydrateDesignItems(created);
  }

  async getDesignById(userId: string, id: string) {
    const design = await this.prisma.savedDesign.findFirst({
      where: { id, deletedAt: null },
      include: { items: { orderBy: { sortOrder: 'asc' } } },
    });
    if (!design) {
      throw new NotFoundException('Saved design not found');
    }
    if (design.userId !== userId) {
      throw new ForbiddenException('You do not have access to this design');
    }
    return this.hydrateDesignItems(design);
  }

  async updateDesign(userId: string, id: string, dto: UpdateSavedDesignDto) {
    const existing = await this.prisma.savedDesign.findFirst({
      where: { id, deletedAt: null },
    });
    if (!existing) {
      throw new NotFoundException('Saved design not found');
    }
    if (existing.userId !== userId) {
      throw new ForbiddenException('Only the owner can edit this design');
    }

    const updated = await this.prisma.savedDesign.update({
      where: { id },
      data: {
        ...(dto.title !== undefined ? { title: dto.title.trim() } : {}),
        ...(dto.roomSlug !== undefined ? { roomSlug: dto.roomSlug } : {}),
        ...(dto.description !== undefined
          ? { description: dto.description?.trim() ?? null }
          : {}),
        ...(dto.notes !== undefined ? { notes: dto.notes?.trim() ?? null } : {}),
      },
      include: { items: { orderBy: { sortOrder: 'asc' } } },
    });
    return this.hydrateDesignItems(updated);
  }

  async deleteDesign(userId: string, id: string) {
    const existing = await this.prisma.savedDesign.findFirst({
      where: { id, deletedAt: null },
    });
    if (!existing) {
      throw new NotFoundException('Saved design not found');
    }
    if (existing.userId !== userId) {
      throw new ForbiddenException('Only the owner can delete this design');
    }

    await this.prisma.savedDesign.update({
      where: { id },
      data: { deletedAt: new Date(), isPublic: false },
    });
    return { deleted: true, id };
  }

  async duplicateDesign(userId: string, id: string) {
    const existing = await this.prisma.savedDesign.findFirst({
      where: { id, deletedAt: null },
      include: { items: { orderBy: { sortOrder: 'asc' } } },
    });
    if (!existing) {
      throw new NotFoundException('Saved design not found');
    }
    if (existing.userId !== userId && !existing.isPublic) {
      throw new ForbiddenException('Cannot duplicate a private design');
    }

    const copy = await this.prisma.savedDesign.create({
      data: {
        userId,
        sourceLookDesignId: existing.sourceLookDesignId,
        sectionSlug: existing.sectionSlug,
        roomSlug: existing.roomSlug,
        title: `${existing.title} (نسخة)`,
        description: existing.description,
        imageUrl: existing.imageUrl,
        notes: existing.notes,
        items: {
          create: existing.items.map((i) => ({
            listingId: i.listingId,
            storeAccountId: i.storeAccountId,
            categoryId: i.categoryId,
            snapshotTitle: i.snapshotTitle,
            snapshotPrice: i.snapshotPrice,
            snapshotImageUrl: i.snapshotImageUrl,
            snapshotStore: i.snapshotStore,
            quantity: i.quantity,
            sortOrder: i.sortOrder,
          })),
        },
      },
      include: { items: { orderBy: { sortOrder: 'asc' } } },
    });
    return this.hydrateDesignItems(copy);
  }

  async toggleShare(userId: string, id: string, isPublic: boolean) {
    const existing = await this.prisma.savedDesign.findFirst({
      where: { id, deletedAt: null },
    });
    if (!existing) {
      throw new NotFoundException('Saved design not found');
    }
    if (existing.userId !== userId) {
      throw new ForbiddenException('Only the owner can share this design');
    }

    const shareToken =
      isPublic && !existing.shareToken
        ? crypto.randomBytes(16).toString('hex')
        : existing.shareToken;

    const updated = await this.prisma.savedDesign.update({
      where: { id },
      data: { isPublic, shareToken },
      select: { id: true, isPublic: true, shareToken: true },
    });
    return updated;
  }

  async getSharedDesign(shareToken: string) {
    const design = await this.prisma.savedDesign.findFirst({
      where: { shareToken, isPublic: true, deletedAt: null },
      include: { items: { orderBy: { sortOrder: 'asc' } } },
    });
    if (!design) {
      throw new NotFoundException('Shared design not found or is private');
    }
    const hydrated = await this.hydrateDesignItems(design);
    // Strip userId & private notes from public share response
    const { userId: _uid, notes: _notes, ...safeDesign } = hydrated;
    return safeDesign;
  }

  async addDesignItemsToCart(userId: string, id: string) {
    const design = await this.getDesignById(userId, id);
    const availableItems = design.items.filter(
      (i: any) => i.availabilityStatus === 'AVAILABLE' && i.listingId,
    );
    if (!availableItems.length) {
      throw new BadRequestException(
        'No available products in this design to add to cart',
      );
    }

    let addedCount = 0;
    for (const item of availableItems) {
      await this.prisma.cartItem.upsert({
        where: {
          uq_cart_user_listing_variant: {
            userId,
            listingId: item.listingId,
            variantKey: 'default',
          },
        },
        update: {
          quantity: { increment: item.quantity },
        },
        create: {
          userId,
          listingId: item.listingId,
          variantKey: 'default',
          quantity: item.quantity,
          unitPriceSnapshot: item.currentPrice ?? item.snapshotPrice ?? 0,
        },
      });
      addedCount++;
    }

    return {
      addedCount,
      skippedCount: design.items.length - addedCount,
    };
  }

  async getShowroomsMap(query: ShowroomsMapQueryDto) {
    const limit = Math.min(100, Math.max(1, query.limit ?? 50));
    const where: any = {
      latitude: { not: null },
      longitude: { not: null },
      ...(query.governorateId ? { governorateId: query.governorateId } : {}),
      ...(query.cityId ? { cityId: query.cityId } : {}),
      ...(query.search
        ? {
            OR: [
              { name: { contains: query.search, mode: 'insensitive' } },
              {
                account: {
                  displayName: { contains: query.search, mode: 'insensitive' },
                },
              },
            ],
          }
        : {}),
    };

    const branches = await this.prisma.branch.findMany({
      where,
      take: limit,
      include: {
        account: {
          select: {
            id: true,
            displayName: true,
            logoUrl: true,
          },
        },
      },
    });

    const mapped = branches.map((b: any) => {
      const lat = Number(b.latitude);
      const lng = Number(b.longitude);
      let distanceKm: number | null = null;
      if (
        typeof query.lat === 'number' &&
        typeof query.lng === 'number' &&
        !Number.isNaN(query.lat) &&
        !Number.isNaN(query.lng)
      ) {
        distanceKm = this.haversineKm(query.lat, query.lng, lat, lng);
      }

      return {
        branchId: b.id,
        storeAccountId: b.accountId,
        storeName: b.account?.displayName ?? b.name,
        branchName: b.name,
        logoUrl: b.account?.logoUrl ?? null,
        isVerified: b.account?.isVerified ?? false,
        phone: b.phone ?? b.account?.phone ?? null,
        address: b.address ?? null,
        governorate: b.governorate ?? null,
        city: b.city ?? null,
        latitude: lat,
        longitude: lng,
        distanceKm,
        // Never fabricate operating hours or open-now status if missing
        operatingHours: b.workingHours ?? null,
        hasReliableLocation: true,
      };
    });

    if (query.lat !== undefined && query.lng !== undefined) {
      mapped.sort((a, b) => (a.distanceKm ?? 99999) - (b.distanceKm ?? 99999));
    }

    return { items: mapped, total: mapped.length };
  }

  private async hydrateDesignItems(design: any) {
    const listingIds = design.items
      .map((i: any) => i.listingId)
      .filter((id: any): id is string => Boolean(id));

    const liveListings = listingIds.length
      ? await this.prisma.listing.findMany({
          where: { id: { in: listingIds }, deletedAt: null },
          select: {
            id: true,
            title: true,
            price: true,
            account: { select: { id: true, displayName: true } },
          },
        })
      : [];
    const liveMap = new Map(liveListings.map((l: any) => [l.id, l]));

    const hydratedItems = design.items.map((item: any) => {
      const live = item.listingId ? liveMap.get(item.listingId) : null;
      const availabilityStatus: 'AVAILABLE' | 'OUT_OF_STOCK' | 'UNAVAILABLE' =
        live ? 'AVAILABLE' : 'UNAVAILABLE';

      return {
        ...item,
        currentPrice: live?.price ?? null,
        currentTitle: live?.title ?? item.snapshotTitle,
        currentStoreName: live?.account?.displayName ?? item.snapshotStore,
        availabilityStatus,
      };
    });

    return {
      ...design,
      items: hydratedItems,
    };
  }

  private haversineKm(lat1: number, lon1: number, lat2: number, lon2: number) {
    const R = 6371;
    const dLat = ((lat2 - lat1) * Math.PI) / 180;
    const dLon = ((lon2 - lon1) * Math.PI) / 180;
    const a =
      Math.sin(dLat / 2) * Math.sin(dLat / 2) +
      Math.cos((lat1 * Math.PI) / 180) *
        Math.cos((lat2 * Math.PI) / 180) *
        Math.sin(dLon / 2) *
        Math.sin(dLon / 2);
    return Number((R * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a))).toFixed(2));
  }
}
