import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { BundleStatus } from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';

export interface BundleItemInputDto {
  listingId: string;
  quantity: number;
  sortOrder?: number;
}

export interface CreateSellerBundleDto {
  slug?: string;
  titleAr: string;
  titleEn: string;
  descriptionAr?: string;
  descriptionEn?: string;
  roomSlug?: string;
  coverImageUrl?: string;
  bundlePrice: number;
  startsAt?: string;
  endsAt?: string;
  submitForReview?: boolean;
  items: BundleItemInputDto[];
}

export interface ReviewBundleDto {
  action: 'PUBLISH' | 'REJECT' | 'PAUSE';
  rejectionReason?: string;
}

@Injectable()
export class SmartBundlesService {
  constructor(private readonly prisma: PrismaService) {}

  /**
   * Computes live shared inventory availability for a bundle.
   * Never cached: if any item is unavailable, deleted, or has fewer units
   * than required, availableBundleStock is 0.
   */
  computeLiveBundleAvailability(items: Array<{ quantity: number; listing: any }>) {
    if (!items || items.length === 0) {
      return { isAvailable: false, availableBundleStock: 0 };
    }
    let minBundles = Number.MAX_SAFE_INTEGER;
    for (const item of items) {
      const listing = item.listing;
      const requiredQty = Math.max(1, item.quantity || 1);
      const listingAvailable =
        listing != null &&
        listing.deletedAt === null &&
        listing.publicationStatus === 'published' &&
        listing.availabilityStatus === 'available' &&
        (listing.availableQuantity ?? 0) >= requiredQty;

      if (!listingAvailable) {
        return { isAvailable: false, availableBundleStock: 0 };
      }
      const possibleBundles = Math.floor(
        (listing.availableQuantity ?? 0) / requiredQty,
      );
      if (possibleBundles < minBundles) {
        minBundles = possibleBundles;
      }
    }
    const stock = minBundles === Number.MAX_SAFE_INTEGER ? 0 : minBundles;
    return { isAvailable: stock > 0, availableBundleStock: stock };
  }

  private mapBundleForBuyer(bundle: any) {
    const { isAvailable, availableBundleStock } =
      this.computeLiveBundleAvailability(bundle.items ?? []);

    const mappedItems = (bundle.items ?? []).map((item: any) => ({
      id: item.id,
      listingId: item.listingId,
      quantity: item.quantity,
      title: item.listing?.title ?? '',
      unitPrice: item.listing ? Number(item.listing.price) : 0,
      currency: item.listing?.currency ?? 'EGP',
      imageUrl: item.listing?.media?.[0]?.publicUrl ?? null,
      availableQuantity: item.listing?.availableQuantity ?? 0,
      isAvailable:
        item.listing != null &&
        item.listing.deletedAt === null &&
        item.listing.publicationStatus === 'published' &&
        item.listing.availabilityStatus === 'available' &&
        (item.listing.availableQuantity ?? 0) >= item.quantity,
    }));

    return {
      id: bundle.id,
      slug: bundle.slug,
      sellerAccountId: bundle.sellerAccountId,
      roomSlug: bundle.roomSlug,
      titleAr: bundle.titleAr,
      titleEn: bundle.titleEn,
      descriptionAr: bundle.descriptionAr,
      descriptionEn: bundle.descriptionEn,
      coverImageUrl: bundle.coverImageUrl,
      bundlePrice: Number(bundle.bundlePrice),
      originalTotalPrice: Number(bundle.originalTotalPrice),
      discountPercent: bundle.discountPercent,
      isAvailable,
      availableBundleStock,
      startsAt: bundle.startsAt,
      endsAt: bundle.endsAt,
      items: mappedItems,
    };
  }

  async listPublishedBundles(
    options: { roomSlug?: string; maxBudget?: number; limit?: number } = {},
  ) {
    const limit = Math.min(Math.max(options.limit ?? 10, 1), 30);
    const now = new Date();
    const bundles = await this.prisma.bundleDefinition.findMany({
      where: {
        sectionSlug: 'home-appliances',
        status: BundleStatus.PUBLISHED,
        deletedAt: null,
        AND: [
          { OR: [{ startsAt: null }, { startsAt: { lte: now } }] },
          { OR: [{ endsAt: null }, { endsAt: { gte: now } }] },
        ],
        ...(options.roomSlug ? { roomSlug: options.roomSlug } : {}),
        ...(typeof options.maxBudget === 'number' && !Number.isNaN(options.maxBudget)
          ? { bundlePrice: { lte: options.maxBudget } }
          : {}),
      },
      include: {
        items: {
          orderBy: { sortOrder: 'asc' },
          include: {
            listing: {
              select: {
                id: true,
                title: true,
                price: true,
                currency: true,
                publicationStatus: true,
                availabilityStatus: true,
                availableQuantity: true,
                deletedAt: true,
                media: {
                  where: { mediaType: 'image' },
                  orderBy: { sortOrder: 'asc' },
                  take: 1,
                  select: { publicUrl: true },
                },
              },
            },
          },
        },
      },
      orderBy: [{ sortOrder: 'asc' }, { createdAt: 'desc' }],
      take: limit,
    });

    return bundles.map((b) => this.mapBundleForBuyer(b));
  }

  async getPublishedBundleById(id: string) {
    const bundle = await this.prisma.bundleDefinition.findFirst({
      where: {
        id,
        sectionSlug: 'home-appliances',
        status: BundleStatus.PUBLISHED,
        deletedAt: null,
      },
      include: {
        items: {
          orderBy: { sortOrder: 'asc' },
          include: {
            listing: {
              select: {
                id: true,
                title: true,
                price: true,
                currency: true,
                publicationStatus: true,
                availabilityStatus: true,
                availableQuantity: true,
                deletedAt: true,
                media: {
                  where: { mediaType: 'image' },
                  orderBy: { sortOrder: 'asc' },
                  take: 1,
                  select: { publicUrl: true },
                },
              },
            },
          },
        },
      },
    });
    if (!bundle) {
      throw new NotFoundException('Bundle not found');
    }
    return this.mapBundleForBuyer(bundle);
  }

  async createSellerBundle(sellerAccountId: string, dto: CreateSellerBundleDto) {
    if (!Array.isArray(dto.items) || dto.items.length < 2) {
      throw new BadRequestException(
        'A smart bundle must contain at least 2 distinct products',
      );
    }
    if (dto.bundlePrice <= 0) {
      throw new BadRequestException('Bundle price must be greater than zero');
    }

    const listingIds = [...new Set(dto.items.map((i) => i.listingId))];
    if (listingIds.length !== dto.items.length) {
      throw new BadRequestException('Duplicate products in bundle are not allowed');
    }

    const ownedListings = await this.prisma.listing.findMany({
      where: {
        id: { in: listingIds },
        accountId: sellerAccountId,
        deletedAt: null,
      },
      select: { id: true, price: true },
    });

    if (ownedListings.length !== listingIds.length) {
      throw new ForbiddenException(
        'Sellers may only create bundles using products they own',
      );
    }

    const priceById = new Map(ownedListings.map((l) => [l.id, Number(l.price)]));
    const originalTotalPrice = dto.items.reduce(
      (sum, item) => sum + (priceById.get(item.listingId) ?? 0) * Math.max(1, item.quantity),
      0,
    );
    const discountPercent =
      originalTotalPrice > dto.bundlePrice
        ? Math.round(((originalTotalPrice - dto.bundlePrice) / originalTotalPrice) * 100)
        : 0;

    const slug =
      dto.slug?.trim() ||
      `bundle-${Date.now()}-${Math.random().toString(36).slice(2, 7)}`;

    return this.prisma.bundleDefinition.create({
      data: {
        slug,
        sectionSlug: 'home-appliances',
        sellerAccountId,
        roomSlug: dto.roomSlug ?? null,
        titleAr: dto.titleAr.trim(),
        titleEn: dto.titleEn.trim(),
        descriptionAr: dto.descriptionAr?.trim() ?? null,
        descriptionEn: dto.descriptionEn?.trim() ?? null,
        coverImageUrl: dto.coverImageUrl?.trim() ?? null,
        bundlePrice: dto.bundlePrice,
        originalTotalPrice,
        discountPercent,
        status: dto.submitForReview
          ? BundleStatus.PENDING_REVIEW
          : BundleStatus.DRAFT,
        startsAt: dto.startsAt ? new Date(dto.startsAt) : null,
        endsAt: dto.endsAt ? new Date(dto.endsAt) : null,
        items: {
          create: dto.items.map((item, idx) => ({
            listingId: item.listingId,
            quantity: Math.max(1, item.quantity),
            sortOrder: item.sortOrder ?? idx,
          })),
        },
      },
      include: { items: true },
    });
  }

  async adminListBundles(status?: BundleStatus) {
    return this.prisma.bundleDefinition.findMany({
      where: {
        sectionSlug: 'home-appliances',
        deletedAt: null,
        ...(status ? { status } : {}),
      },
      include: { items: { orderBy: { sortOrder: 'asc' } } },
      orderBy: [{ sortOrder: 'asc' }, { updatedAt: 'desc' }],
    });
  }

  async adminReviewBundle(bundleId: string, dto: ReviewBundleDto) {
    const existing = await this.prisma.bundleDefinition.findFirst({
      where: { id: bundleId, deletedAt: null },
      select: { id: true },
    });
    if (!existing) {
      throw new NotFoundException('Bundle not found');
    }
    if (dto.action === 'REJECT' && !dto.rejectionReason?.trim()) {
      throw new BadRequestException('Rejection reason is required');
    }
    const nextStatus =
      dto.action === 'PUBLISH'
        ? BundleStatus.PUBLISHED
        : dto.action === 'REJECT'
          ? BundleStatus.REJECTED
          : BundleStatus.PAUSED;

    return this.prisma.bundleDefinition.update({
      where: { id: bundleId },
      data: {
        status: nextStatus,
        rejectionReason:
          dto.action === 'REJECT' ? dto.rejectionReason!.trim() : null,
      },
      include: { items: true },
    });
  }
}
