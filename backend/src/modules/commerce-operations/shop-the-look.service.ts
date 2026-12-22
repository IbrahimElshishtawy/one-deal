import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { LookDesignStatus } from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';

export interface HotspotInputDto {
  listingId: string;
  xPercent: number;
  yPercent: number;
  labelAr?: string;
  labelEn?: string;
  sortOrder?: number;
}

export interface UpsertLookDesignDto {
  slug?: string;
  titleAr: string;
  titleEn: string;
  descriptionAr?: string;
  descriptionEn?: string;
  roomSlug?: string;
  imageUrl: string;
  imageWidth?: number;
  imageHeight?: number;
  sortOrder?: number;
  submitForReview?: boolean;
  hotspots: HotspotInputDto[];
}

export interface ReviewLookDesignDto {
  action: 'PUBLISH' | 'REJECT' | 'ARCHIVE';
  rejectionReason?: string;
}

@Injectable()
export class ShopTheLookService {
  constructor(private readonly prisma: PrismaService) {}

  private validateHotspots(hotspots: HotspotInputDto[]) {
    if (!Array.isArray(hotspots) || hotspots.length === 0) {
      throw new BadRequestException(
        'At least one hotspot linked to a product is required',
      );
    }
    if (hotspots.length > 20) {
      throw new BadRequestException('A look design cannot exceed 20 hotspots');
    }
    for (const hs of hotspots) {
      if (
        typeof hs.xPercent !== 'number' ||
        typeof hs.yPercent !== 'number' ||
        hs.xPercent < 0 ||
        hs.xPercent > 100 ||
        hs.yPercent < 0 ||
        hs.yPercent > 100
      ) {
        throw new BadRequestException(
          'Hotspot coordinates (xPercent, yPercent) must be between 0 and 100',
        );
      }
    }
  }

  private mapLookForBuyer(look: any) {
    const hotspots = (look.hotspots ?? []).map((hs: any) => {
      const listing = hs.listing;
      const isAvailable =
        listing != null &&
        listing.deletedAt === null &&
        listing.publicationStatus === 'published' &&
        listing.availabilityStatus === 'available' &&
        (listing.availableQuantity ?? 0) > 0;

      return {
        id: hs.id,
        listingId: hs.listingId,
        xPercent: hs.xPercent,
        yPercent: hs.yPercent,
        labelAr: hs.labelAr,
        labelEn: hs.labelEn,
        sortOrder: hs.sortOrder,
        product: listing
          ? {
              id: listing.id,
              title: listing.title,
              price: Number(listing.price),
              currency: listing.currency ?? 'EGP',
              imageUrl: listing.media?.[0]?.publicUrl ?? null,
              availabilityStatus: listing.availabilityStatus,
              availableQuantity: listing.availableQuantity ?? 0,
              isAvailable,
            }
          : null,
      };
    });

    return {
      id: look.id,
      slug: look.slug,
      titleAr: look.titleAr,
      titleEn: look.titleEn,
      descriptionAr: look.descriptionAr,
      descriptionEn: look.descriptionEn,
      roomSlug: look.roomSlug,
      imageUrl: look.imageUrl,
      imageWidth: look.imageWidth,
      imageHeight: look.imageHeight,
      version: look.version,
      sortOrder: look.sortOrder,
      hotspots,
      availableProductsCount: hotspots.filter((h: any) => h.product?.isAvailable)
        .length,
    };
  }

  async listPublishedLooks(options: { roomSlug?: string; limit?: number } = {}) {
    const limit = Math.min(Math.max(options.limit ?? 10, 1), 30);
    const looks = await this.prisma.lookDesign.findMany({
      where: {
        sectionSlug: 'home-appliances',
        status: LookDesignStatus.PUBLISHED,
        deletedAt: null,
        ...(options.roomSlug ? { roomSlug: options.roomSlug } : {}),
      },
      include: {
        hotspots: {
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
      orderBy: [{ sortOrder: 'asc' }, { publishedAt: 'desc' }],
      take: limit,
    });

    return looks.map((look) => this.mapLookForBuyer(look));
  }

  async getPublishedLookById(id: string) {
    const look = await this.prisma.lookDesign.findFirst({
      where: {
        id,
        sectionSlug: 'home-appliances',
        status: LookDesignStatus.PUBLISHED,
        deletedAt: null,
      },
      include: {
        hotspots: {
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
    if (!look) {
      throw new NotFoundException('Look design not found');
    }
    return this.mapLookForBuyer(look);
  }

  async createSellerLook(sellerAccountId: string, dto: UpsertLookDesignDto) {
    this.validateHotspots(dto.hotspots);

    const listingIds = [...new Set(dto.hotspots.map((h) => h.listingId))];
    const ownedListings = await this.prisma.listing.findMany({
      where: {
        id: { in: listingIds },
        accountId: sellerAccountId,
        deletedAt: null,
      },
      select: { id: true },
    });

    if (ownedListings.length !== listingIds.length) {
      throw new ForbiddenException(
        'Sellers may only link hotspots to products they own',
      );
    }

    const slug =
      dto.slug?.trim() ||
      `look-${Date.now()}-${Math.random().toString(36).slice(2, 7)}`;

    return this.prisma.lookDesign.create({
      data: {
        slug,
        sectionSlug: 'home-appliances',
        sellerAccountId,
        roomSlug: dto.roomSlug ?? null,
        titleAr: dto.titleAr,
        titleEn: dto.titleEn,
        descriptionAr: dto.descriptionAr ?? null,
        descriptionEn: dto.descriptionEn ?? null,
        imageUrl: dto.imageUrl,
        imageWidth: dto.imageWidth ?? null,
        imageHeight: dto.imageHeight ?? null,
        // Sellers can never self-publish; must pass admin review
        status: dto.submitForReview
          ? LookDesignStatus.PENDING_REVIEW
          : LookDesignStatus.DRAFT,
        sortOrder: dto.sortOrder ?? 0,
        hotspots: {
          create: dto.hotspots.map((h, idx) => ({
            listingId: h.listingId,
            xPercent: h.xPercent,
            yPercent: h.yPercent,
            labelAr: h.labelAr ?? null,
            labelEn: h.labelEn ?? null,
            sortOrder: h.sortOrder ?? idx,
          })),
        },
      },
      include: { hotspots: true },
    });
  }

  async adminListLooks(status?: LookDesignStatus) {
    return this.prisma.lookDesign.findMany({
      where: {
        sectionSlug: 'home-appliances',
        deletedAt: null,
        ...(status ? { status } : {}),
      },
      include: {
        hotspots: { orderBy: { sortOrder: 'asc' } },
      },
      orderBy: [{ sortOrder: 'asc' }, { updatedAt: 'desc' }],
    });
  }

  async adminCreateLook(staffId: string, dto: UpsertLookDesignDto) {
    this.validateHotspots(dto.hotspots);
    const slug =
      dto.slug?.trim() ||
      `look-${Date.now()}-${Math.random().toString(36).slice(2, 7)}`;

    return this.prisma.lookDesign.create({
      data: {
        slug,
        sectionSlug: 'home-appliances',
        roomSlug: dto.roomSlug ?? null,
        titleAr: dto.titleAr,
        titleEn: dto.titleEn,
        descriptionAr: dto.descriptionAr ?? null,
        descriptionEn: dto.descriptionEn ?? null,
        imageUrl: dto.imageUrl,
        imageWidth: dto.imageWidth ?? null,
        imageHeight: dto.imageHeight ?? null,
        status: LookDesignStatus.DRAFT,
        createdByStaffId: staffId,
        sortOrder: dto.sortOrder ?? 0,
        hotspots: {
          create: dto.hotspots.map((h, idx) => ({
            listingId: h.listingId,
            xPercent: h.xPercent,
            yPercent: h.yPercent,
            labelAr: h.labelAr ?? null,
            labelEn: h.labelEn ?? null,
            sortOrder: h.sortOrder ?? idx,
          })),
        },
      },
      include: { hotspots: true },
    });
  }

  async adminReviewLook(
    staffId: string,
    lookId: string,
    dto: ReviewLookDesignDto,
  ) {
    const existing = await this.prisma.lookDesign.findFirst({
      where: { id: lookId, deletedAt: null },
      select: { id: true, version: true },
    });
    if (!existing) {
      throw new NotFoundException('Look design not found');
    }

    if (dto.action === 'REJECT' && !dto.rejectionReason?.trim()) {
      throw new BadRequestException('Rejection reason is required');
    }

    const nextStatus =
      dto.action === 'PUBLISH'
        ? LookDesignStatus.PUBLISHED
        : dto.action === 'REJECT'
          ? LookDesignStatus.REJECTED
          : LookDesignStatus.ARCHIVED;

    return this.prisma.lookDesign.update({
      where: { id: lookId },
      data: {
        status: nextStatus,
        version:
          dto.action === 'PUBLISH' ? existing.version + 1 : existing.version,
        publishedAt: dto.action === 'PUBLISH' ? new Date() : undefined,
        rejectionReason:
          dto.action === 'REJECT' ? dto.rejectionReason!.trim() : null,
        createdByStaffId: staffId,
      },
      include: { hotspots: true },
    });
  }
}
