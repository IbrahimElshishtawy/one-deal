import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';

export interface UpsertRoomCategoryDto {
  slug: string;
  nameAr: string;
  nameEn: string;
  descriptionAr?: string;
  descriptionEn?: string;
  coverImageUrl?: string;
  sortOrder?: number;
  isActive?: boolean;
  linkedCategorySlugs?: string[];
  defaultFiltersJson?: Record<string, unknown>;
}

export interface RoomProductsQueryDto {
  page?: number;
  limit?: number;
  minPrice?: number;
  maxPrice?: number;
  sortBy?: 'newest' | 'price_asc' | 'price_desc';
}

@Injectable()
export class RoomsService {
  constructor(private readonly prisma: PrismaService) {}

  async listActiveRooms(limit = 12) {
    const safeLimit = Math.min(Math.max(limit, 1), 30);
    const rooms = await this.prisma.roomCategory.findMany({
      where: {
        sectionSlug: 'home-appliances',
        isActive: true,
        deletedAt: null,
      },
      include: {
        _count: {
          select: { listings: true },
        },
      },
      orderBy: [{ sortOrder: 'asc' }, { createdAt: 'asc' }],
      take: safeLimit,
    });

    return rooms.map((room) => ({
      id: room.id,
      slug: room.slug,
      nameAr: room.nameAr,
      nameEn: room.nameEn,
      descriptionAr: room.descriptionAr,
      descriptionEn: room.descriptionEn,
      coverImageUrl: room.coverImageUrl,
      sortOrder: room.sortOrder,
      linkedCategorySlugs: Array.isArray(room.linkedCategorySlugs)
        ? room.linkedCategorySlugs
        : [],
      defaultFilters:
        room.defaultFiltersJson && typeof room.defaultFiltersJson === 'object'
          ? room.defaultFiltersJson
          : {},
      productsCount: room._count?.listings ?? 0,
    }));
  }

  async getRoomProducts(slug: string, query: RoomProductsQueryDto = {}) {
    const room = await this.prisma.roomCategory.findFirst({
      where: {
        slug,
        sectionSlug: 'home-appliances',
        isActive: true,
        deletedAt: null,
      },
    });
    if (!room) {
      throw new NotFoundException(`Room '${slug}' not found`);
    }

    const page = Math.max(query.page ?? 1, 1);
    const limit = Math.min(Math.max(query.limit ?? 20, 1), 50);
    const skip = (page - 1) * limit;

    const linkedSlugs = Array.isArray(room.linkedCategorySlugs)
      ? (room.linkedCategorySlugs as string[]).filter(
          (s) => typeof s === 'string' && s.trim().length > 0,
        )
      : [];

    const roomMatchOr: Prisma.ListingWhereInput[] = [
      { roomListings: { some: { roomId: room.id } } },
    ];
    if (linkedSlugs.length > 0) {
      roomMatchOr.push({
        category: {
          OR: [
            { slug: { in: linkedSlugs } },
            { parent: { slug: { in: linkedSlugs } } },
          ],
        },
      });
    }

    const priceFilter: Prisma.DecimalFilter = {};
    if (typeof query.minPrice === 'number' && !Number.isNaN(query.minPrice)) {
      priceFilter.gte = query.minPrice;
    }
    if (typeof query.maxPrice === 'number' && !Number.isNaN(query.maxPrice)) {
      priceFilter.lte = query.maxPrice;
    }

    const where: Prisma.ListingWhereInput = {
      deletedAt: null,
      publicationStatus: 'published',
      moderationStatus: 'approved',
      availabilityStatus: 'available',
      OR: roomMatchOr,
      ...(Object.keys(priceFilter).length > 0 ? { price: priceFilter } : {}),
    };

    const orderBy: Prisma.ListingOrderByWithRelationInput =
      query.sortBy === 'price_asc'
        ? { price: 'asc' }
        : query.sortBy === 'price_desc'
          ? { price: 'desc' }
          : { refreshedAt: 'desc' };

    const [total, items] = await Promise.all([
      this.prisma.listing.count({ where }),
      this.prisma.listing.findMany({
        where,
        select: {
          id: true,
          title: true,
          price: true,
          currency: true,
          availabilityStatus: true,
          availableQuantity: true,
          category: {
            select: { id: true, slug: true, nameAr: true, nameEn: true },
          },
          account: {
            select: {
              id: true,
              displayName: true,
              verificationStatus: true,
            },
          },
          media: {
            where: { mediaType: 'image' },
            orderBy: { sortOrder: 'asc' },
            take: 1,
            select: { publicUrl: true, thumbnailUrl: true },
          },
        },
        orderBy,
        skip,
        take: limit,
      }),
    ]);

    return {
      room: {
        id: room.id,
        slug: room.slug,
        nameAr: room.nameAr,
        nameEn: room.nameEn,
        descriptionAr: room.descriptionAr,
        descriptionEn: room.descriptionEn,
        coverImageUrl: room.coverImageUrl,
      },
      items: items.map((item) => ({
        id: item.id,
        title: item.title,
        price: Number(item.price),
        currency: item.currency,
        availabilityStatus: item.availabilityStatus,
        availableQuantity: item.availableQuantity,
        imageUrl: item.media[0]?.thumbnailUrl ?? item.media[0]?.publicUrl ?? null,
        category: item.category,
        seller: item.account,
      })),
      pagination: {
        page,
        limit,
        total,
        hasMore: skip + items.length < total,
      },
    };
  }

  async adminListRooms() {
    return this.prisma.roomCategory.findMany({
      where: { sectionSlug: 'home-appliances', deletedAt: null },
      include: { _count: { select: { listings: true } } },
      orderBy: [{ sortOrder: 'asc' }, { createdAt: 'asc' }],
    });
  }

  async adminCreateRoom(dto: UpsertRoomCategoryDto) {
    const slug = dto.slug?.trim().toLowerCase();
    if (!slug) {
      throw new BadRequestException('Room slug is required');
    }
    return this.prisma.roomCategory.create({
      data: {
        slug,
        sectionSlug: 'home-appliances',
        nameAr: dto.nameAr.trim(),
        nameEn: dto.nameEn.trim(),
        descriptionAr: dto.descriptionAr?.trim() ?? null,
        descriptionEn: dto.descriptionEn?.trim() ?? null,
        coverImageUrl: dto.coverImageUrl?.trim() ?? null,
        sortOrder: dto.sortOrder ?? 0,
        isActive: dto.isActive ?? true,
        linkedCategorySlugs: dto.linkedCategorySlugs ?? [],
        defaultFiltersJson: (dto.defaultFiltersJson ?? {}) as Prisma.InputJsonValue,
      },
    });
  }

  async adminUpdateRoom(id: string, dto: Partial<UpsertRoomCategoryDto>) {
    const existing = await this.prisma.roomCategory.findFirst({
      where: { id, deletedAt: null },
      select: { id: true },
    });
    if (!existing) {
      throw new NotFoundException('Room not found');
    }
    return this.prisma.roomCategory.update({
      where: { id },
      data: {
        ...(dto.nameAr !== undefined ? { nameAr: dto.nameAr.trim() } : {}),
        ...(dto.nameEn !== undefined ? { nameEn: dto.nameEn.trim() } : {}),
        ...(dto.descriptionAr !== undefined
          ? { descriptionAr: dto.descriptionAr?.trim() ?? null }
          : {}),
        ...(dto.descriptionEn !== undefined
          ? { descriptionEn: dto.descriptionEn?.trim() ?? null }
          : {}),
        ...(dto.coverImageUrl !== undefined
          ? { coverImageUrl: dto.coverImageUrl?.trim() ?? null }
          : {}),
        ...(dto.sortOrder !== undefined ? { sortOrder: dto.sortOrder } : {}),
        ...(dto.isActive !== undefined ? { isActive: dto.isActive } : {}),
        ...(dto.linkedCategorySlugs !== undefined
          ? { linkedCategorySlugs: dto.linkedCategorySlugs }
          : {}),
        ...(dto.defaultFiltersJson !== undefined
          ? { defaultFiltersJson: dto.defaultFiltersJson as Prisma.InputJsonValue }
          : {}),
      },
    });
  }
}
