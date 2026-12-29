import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { EngineeringProviderKind } from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import { ListEngineeringFavoritesQueryDto } from './dto/engineering-favorites.dto';
import { ENGINEERING_SECTION_SLUG } from './engineering-locations.service';

const ENGINEERING_SECTION_SLUGS = new Set([
  ENGINEERING_SECTION_SLUG,
  'home-services',
  'engineering-services',
  'services-engineering',
]);

@Injectable()
export class EngineeringFavoritesService {
  constructor(private readonly prisma: PrismaService) {}

  private isEngineeringCategorySlug(slug?: string | null): boolean {
    if (!slug) return false;
    return ENGINEERING_SECTION_SLUGS.has(slug.toLowerCase().trim());
  }

  private resolveProviderKind(accountType?: string | null): EngineeringProviderKind {
    const normalized = (accountType ?? '').toLowerCase().trim();
    if (
      normalized === 'office' ||
      normalized === 'company' ||
      normalized === 'agency' ||
      normalized === 'firm' ||
      normalized === 'store'
    ) {
      return EngineeringProviderKind.OFFICE;
    }
    return EngineeringProviderKind.ENGINEER;
  }

  async listFavorites(userId: string, query: ListEngineeringFavoritesQueryDto) {
    const tab = query.tab ?? 'services';
    const page = query.page ?? 1;
    const limit = Math.min(query.limit ?? 20, 50);
    const skip = (page - 1) * limit;
    const search = query.search?.trim();

    if (tab === 'services') {
      const categoryFilter = {
        OR: [
          { slug: { in: Array.from(ENGINEERING_SECTION_SLUGS) } },
          { parent: { slug: { in: Array.from(ENGINEERING_SECTION_SLUGS) } } },
        ],
      };

      const where = {
        userId,
        listing: {
          publicationStatus: 'published',
          isAdminSuspended: false,
          deletedAt: null,
          category: categoryFilter,
          ...(search
            ? {
                title: { contains: search, mode: 'insensitive' as const },
              }
            : {}),
        },
      };

      const [rows, total] = await Promise.all([
        this.prisma.favorite.findMany({
          where,
          orderBy: { createdAt: 'desc' },
          skip,
          take: limit,
          include: {
            listing: {
              select: {
                id: true,
                title: true,
                price: true,
                currency: true,
                publicationStatus: true,
                category: { select: { id: true, slug: true, nameAr: true, nameEn: true } },
                account: {
                  select: {
                    id: true,
                    displayName: true,
                    accountType: true,
                    logoUrl: true,
                    verificationStatus: true,
                  },
                },
                media: {
                  take: 1,
                  orderBy: { sortOrder: 'asc' },
                  select: { publicUrl: true, thumbnailUrl: true },
                },
              },
            },
          },
        }),
        this.prisma.favorite.count({ where }),
      ]);

      return {
        tab,
        sectionSlug: ENGINEERING_SECTION_SLUG,
        items: rows.map((row) => ({
          favoriteId: row.id,
          createdAt: row.createdAt,
          listingId: row.listingId,
          title: row.listing.title,
          price: row.listing.price ? Number(row.listing.price) : null,
          currency: row.listing.currency,
          thumbnailUrl:
            row.listing.media[0]?.thumbnailUrl ??
            row.listing.media[0]?.publicUrl ??
            null,
          category: row.listing.category,
          provider: row.listing.account,
        })),
        meta: { page, limit, total, hasMore: skip + rows.length < total },
      };
    }

    const providerKind =
      tab === 'offices'
        ? EngineeringProviderKind.OFFICE
        : EngineeringProviderKind.ENGINEER;

    const where = {
      userId,
      sectionSlug: ENGINEERING_SECTION_SLUG,
      providerKind,
      account: {
        isActive: true,
        ...(search
          ? {
              displayName: { contains: search, mode: 'insensitive' as const },
            }
          : {}),
      },
    };

    const [rows, total] = await Promise.all([
      this.prisma.engineeringProviderFavorite.findMany({
        where,
        orderBy: { createdAt: 'desc' },
        skip,
        take: limit,
        include: {
          account: {
            select: {
              id: true,
              displayName: true,
              slug: true,
              accountType: true,
              logoUrl: true,
              verificationStatus: true,
            },
          },
        },
      }),
      this.prisma.engineeringProviderFavorite.count({ where }),
    ]);

    return {
      tab,
      sectionSlug: ENGINEERING_SECTION_SLUG,
      items: rows.map((row) => ({
        favoriteId: row.id,
        createdAt: row.createdAt,
        accountId: row.accountId,
        providerKind: row.providerKind,
        displayName: row.account.displayName,
        slug: row.account.slug,
        accountType: row.account.accountType,
        logoUrl: row.account.logoUrl,
        verificationStatus: row.account.verificationStatus,
      })),
      meta: { page, limit, total, hasMore: skip + rows.length < total },
    };
  }

  async addServiceFavorite(userId: string, listingId: string) {
    const listing = await this.prisma.listing.findFirst({
      where: { id: listingId, deletedAt: null },
      select: {
        id: true,
        publicationStatus: true,
        isAdminSuspended: true,
        category: {
          select: {
            slug: true,
            parent: { select: { slug: true } },
          },
        },
      },
    });

    if (!listing) {
      throw new NotFoundException('Engineering service listing not found');
    }

    if (listing.publicationStatus !== 'published' || listing.isAdminSuspended) {
      throw new BadRequestException(
        'Cannot favorite an unpublished or unavailable service',
      );
    }

    const belongsToEngineering =
      this.isEngineeringCategorySlug(listing.category?.slug) ||
      this.isEngineeringCategorySlug(listing.category?.parent?.slug);

    if (!belongsToEngineering) {
      throw new BadRequestException(
        'Listing does not belong to the Engineering Services section',
      );
    }

    const favorite = await this.prisma.favorite.upsert({
      where: {
        uq_user_favorite: { userId, listingId },
      },
      create: { userId, listingId },
      update: {},
    });

    return {
      favorited: true,
      sectionSlug: ENGINEERING_SECTION_SLUG,
      favoriteId: favorite.id,
      listingId,
    };
  }

  async removeServiceFavorite(userId: string, listingId: string) {
    await this.prisma.favorite.deleteMany({
      where: { userId, listingId },
    });
    return { removed: true, listingId };
  }

  async addProviderFavorite(userId: string, accountId: string) {
    const account = await this.prisma.account.findFirst({
      where: { id: accountId, isActive: true },
      select: {
        id: true,
        accountType: true,
        sectionMemberships: {
          where: {
            status: 'APPROVED',
            section: {
              slug: { in: Array.from(ENGINEERING_SECTION_SLUGS) },
            },
          },
          select: { id: true },
          take: 1,
        },
      },
    });

    if (!account) {
      throw new NotFoundException('Engineering provider account not found');
    }

    if (account.sectionMemberships.length === 0) {
      throw new BadRequestException(
        'Provider is not an approved Engineering Services account',
      );
    }

    const providerKind = this.resolveProviderKind(account.accountType);

    const favorite = await this.prisma.engineeringProviderFavorite.upsert({
      where: {
        uq_eng_provider_favorite_user_account: { userId, accountId },
      },
      create: {
        userId,
        accountId,
        sectionSlug: ENGINEERING_SECTION_SLUG,
        providerKind,
      },
      update: { providerKind },
    });

    return {
      favorited: true,
      sectionSlug: ENGINEERING_SECTION_SLUG,
      favoriteId: favorite.id,
      accountId,
      providerKind,
    };
  }

  async removeProviderFavorite(userId: string, accountId: string) {
    await this.prisma.engineeringProviderFavorite.deleteMany({
      where: {
        userId,
        accountId,
        sectionSlug: ENGINEERING_SECTION_SLUG,
      },
    });
    return { removed: true, accountId };
  }
}
