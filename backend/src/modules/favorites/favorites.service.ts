import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { BuyerInterestStatus } from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import { normalizeArabicText } from '../search/arabic-normalizer';
import {
  FavoriteSortOption,
  GetFavoritesQueryDto,
} from './dto/get-favorites-query.dto';

const STATUS_PRIORITY_RANK: Record<string, number> = {
  SHORTLISTED: 1,
  CONTACTED: 2,
  REVIEWING: 3,
  INTERESTED: 4,
  UNCLASSIFIED: 5,
  PURCHASED: 6,
  NOT_INTERESTED: 7,
};

@Injectable()
export class FavoritesService {
  constructor(private readonly prisma: PrismaService) {}

  /**
   * Validates that a listing exists and is eligible to be favorited.
   */
  private async assertListingEligible(listingId: string) {
    const listing = await this.prisma.listing.findUnique({
      where: { id: listingId },
      select: {
        id: true,
        deletedAt: true,
        publicationStatus: true,
        moderationStatus: true,
        availabilityStatus: true,
        expiresAt: true,
      },
    });

    if (!listing || listing.deletedAt) {
      throw new NotFoundException('Listing not found');
    }

    if (
      listing.publicationStatus !== 'published' ||
      listing.moderationStatus !== 'approved'
    ) {
      throw new BadRequestException(
        'Listing is not published or available for favoriting',
      );
    }

    return listing;
  }

  private resolveOrderBy(sortBy: FavoriteSortOption = 'newest') {
    switch (sortBy) {
      case 'price_asc':
        return [{ listing: { price: 'asc' as const } }, { createdAt: 'desc' as const }];
      case 'price_desc':
        return [{ listing: { price: 'desc' as const } }, { createdAt: 'desc' as const }];
      case 'recently_updated':
        return [{ updatedAt: 'desc' as const }, { createdAt: 'desc' as const }];
      case 'newest':
      case 'status_priority':
      default:
        return [{ createdAt: 'desc' as const }];
    }
  }

  /**
   * Retrieves paginated, filterable favorited listings for the authenticated user.
   * Preserves existing response shape while adding interestStatus, privateNote,
   * collectionIds, and updatedAt strictly for the owning buyer.
   */
  async getMyFavorites(userId: string, query: GetFavoritesQueryDto = {}) {
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;
    const skip = (page - 1) * limit;
    const includeUnavailable = query.includeUnavailable ?? false;
    const sortBy: FavoriteSortOption = query.sortBy ?? 'newest';

    let collectionListingIds: string[] | undefined;
    if (query.collectionId) {
      const ownedCollection = await this.prisma.buyerCollection.findFirst({
        where: { id: query.collectionId, userId },
        select: {
          id: true,
          items: { select: { listingId: true } },
        },
      });
      if (!ownedCollection) {
        throw new NotFoundException('Collection not found');
      }
      collectionListingIds = ownedCollection.items.map((i) => i.listingId);
      if (collectionListingIds.length === 0) {
        return {
          data: [],
          meta: { total: 0, page, limit, totalPages: 0 },
        };
      }
    }

    const categoryFilter = query.categoryId
      ? {
          OR: [
            { categoryId: query.categoryId },
            { category: { parentId: query.categoryId } },
          ],
        }
      : query.categorySlug
        ? {
            OR: [
              { category: { slug: query.categorySlug } },
              { category: { parent: { slug: query.categorySlug } } },
            ],
          }
        : undefined;

    const trimmedSearch = query.search?.trim();
    const normalizedSearch = trimmedSearch
      ? normalizeArabicText(trimmedSearch)
      : undefined;

    const searchFilter = trimmedSearch
      ? {
          OR: [
            {
              title: { contains: trimmedSearch, mode: 'insensitive' as const },
            },
            {
              description: {
                contains: trimmedSearch,
                mode: 'insensitive' as const,
              },
            },
            ...(normalizedSearch
              ? [
                  {
                    searchNormalizedText: {
                      contains: normalizedSearch,
                      mode: 'insensitive' as const,
                    },
                  },
                ]
              : []),
          ],
        }
      : undefined;

    const listingWhere: Record<string, any> = {
      deletedAt: null,
      publicationStatus: 'published',
      moderationStatus: 'approved',
      ...(includeUnavailable ? {} : { availabilityStatus: 'available' }),
      ...(categoryFilter ? categoryFilter : {}),
      ...(searchFilter ? searchFilter : {}),
    };

    const interestFilter =
      query.interestStatus === 'UNCLASSIFIED'
        ? { interestStatus: null }
        : query.interestStatus
          ? { interestStatus: query.interestStatus as BuyerInterestStatus }
          : undefined;

    const where: Record<string, any> = {
      userId,
      listing: listingWhere,
      ...(interestFilter ? interestFilter : {}),
      ...(collectionListingIds
        ? { listingId: { in: collectionListingIds } }
        : {}),
    };

    const [total, favorites] = await Promise.all([
      this.prisma.favorite.count({ where }),
      this.prisma.favorite.findMany({
        where,
        include: {
          listing: {
            include: {
              media: {
                where: { mediaType: 'image' },
                orderBy: { sortOrder: 'asc' },
              },
              category: {
                select: {
                  id: true,
                  slug: true,
                  nameAr: true,
                  nameEn: true,
                  parentId: true,
                  parent: {
                    select: {
                      id: true,
                      slug: true,
                      nameAr: true,
                      nameEn: true,
                    },
                  },
                },
              },
              area: {
                include: {
                  city: {
                    include: { governorate: true },
                  },
                },
              },
              account: {
                select: {
                  id: true,
                  displayName: true,
                  accountType: true,
                  logoUrl: true,
                  verificationStatus: true,
                },
              },
            },
          },
        },
        orderBy: this.resolveOrderBy(sortBy),
        skip,
        take: limit,
      }),
    ]);

    const pageListingIds = favorites.map((f) => f.listingId);
    const [notes, collectionMemberships] =
      pageListingIds.length > 0
        ? await Promise.all([
            this.prisma.buyerListingNote
              ? this.prisma.buyerListingNote.findMany({
                  where: { userId, listingId: { in: pageListingIds } },
                  select: { listingId: true, note: true, updatedAt: true },
                })
              : Promise.resolve([]),
            this.prisma.buyerCollectionItem
              ? this.prisma.buyerCollectionItem.findMany({
                  where: {
                    listingId: { in: pageListingIds },
                    collection: { userId },
                  },
                  select: { listingId: true, collectionId: true },
                })
              : Promise.resolve([]),
          ])
        : [[], []];

    const noteMap = new Map(notes.map((n) => [n.listingId, n.note]));
    const collectionMap = new Map<string, string[]>();
    for (const m of collectionMemberships) {
      const list = collectionMap.get(m.listingId) ?? [];
      list.push(m.collectionId);
      collectionMap.set(m.listingId, list);
    }

    let items = favorites.map((fav) => ({
      favoriteId: fav.id,
      savedAt: fav.createdAt,
      updatedAt: fav.updatedAt,
      interestStatus: fav.interestStatus ?? null,
      privateNote: noteMap.get(fav.listingId) ?? null,
      collectionIds: collectionMap.get(fav.listingId) ?? [],
      isAvailable:
        fav.listing.deletedAt === null &&
        fav.listing.publicationStatus === 'published' &&
        fav.listing.availabilityStatus === 'available',
      listing: {
        id: fav.listing.id,
        title: fav.listing.title,
        description: fav.listing.description,
        price: Number(fav.listing.price),
        currency: fav.listing.currency,
        listingKind: fav.listing.listingKind,
        availabilityStatus: fav.listing.availabilityStatus,
        category: fav.listing.category,
        governorateName: fav.listing.area.city.governorate.nameAr,
        cityName: fav.listing.area.city.nameAr,
        areaName: fav.listing.area.nameAr,
        primaryImageUrl: fav.listing.media[0]?.publicUrl ?? null,
        media: fav.listing.media,
        attributes: fav.listing.attributes,
        seller: fav.listing.account,
        account: fav.listing.account,
        sellerName: fav.listing.account.displayName,
        sellerType: fav.listing.account.accountType,
        isVerified: fav.listing.account.verificationStatus === 'approved',
        isFavorite: true,
        refreshedAt: fav.listing.refreshedAt,
        createdAt: fav.listing.createdAt,
      },
    }));

    if (sortBy === 'status_priority') {
      items = [...items].sort((a, b) => {
        const rankA = STATUS_PRIORITY_RANK[a.interestStatus ?? 'UNCLASSIFIED'] ?? 99;
        const rankB = STATUS_PRIORITY_RANK[b.interestStatus ?? 'UNCLASSIFIED'] ?? 99;
        if (rankA !== rankB) return rankA - rankB;
        return new Date(b.savedAt).getTime() - new Date(a.savedAt).getTime();
      });
    }

    return {
      data: items,
      meta: {
        total,
        page,
        limit,
        totalPages: total === 0 ? 0 : Math.ceil(total / limit),
      },
    };
  }

  /**
   * Returns Buyer Journey overview KPIs, interest stage counts (incl. unclassified),
   * category breakdown, recent saved items, and collections preview for the current user.
   */
  async getBuyerSummary(userId: string) {
    const activeListingFilter = {
      deletedAt: null,
      publicationStatus: 'published',
      moderationStatus: 'approved',
    };

    const [
      statusGroups,
      activeFavoritesForBreakdown,
      notesCount,
      collectionsCount,
      recentCollections,
    ] = await Promise.all([
      this.prisma.favorite.groupBy({
        by: ['interestStatus'],
        where: { userId, listing: activeListingFilter },
        _count: { _all: true },
      }),
      this.prisma.favorite.findMany({
        where: { userId, listing: activeListingFilter },
        select: {
          listing: {
            select: {
              price: true,
              category: {
                select: {
                  id: true,
                  slug: true,
                  nameAr: true,
                  nameEn: true,
                  parent: {
                    select: {
                      id: true,
                      slug: true,
                      nameAr: true,
                      nameEn: true,
                    },
                  },
                },
              },
            },
          },
        },
        take: 500,
      }),
      this.prisma.buyerListingNote.count({
        where: { userId },
      }),
      this.prisma.buyerCollection.count({
        where: { userId },
      }),
      this.prisma.buyerCollection.findMany({
        where: { userId },
        orderBy: [{ updatedAt: 'desc' }, { createdAt: 'desc' }],
        take: 4,
        include: {
          _count: { select: { items: true } },
        },
      }),
    ]);

    const statusCounts: Record<string, number> = {
      INTERESTED: 0,
      REVIEWING: 0,
      CONTACTED: 0,
      SHORTLISTED: 0,
      PURCHASED: 0,
      NOT_INTERESTED: 0,
      UNCLASSIFIED: 0,
    };
    let totalSaved = 0;
    for (const g of statusGroups) {
      const key = g.interestStatus ?? 'UNCLASSIFIED';
      statusCounts[key] = g._count._all;
      totalSaved += g._count._all;
    }

    let totalSavedValue = 0;
    const catMap = new Map<
      string,
      { id: string; slug: string; nameAr: string; nameEn: string; count: number }
    >();

    for (const row of activeFavoritesForBreakdown) {
      totalSavedValue += Number(row.listing.price ?? 0);
      const rootCat = row.listing.category.parent ?? row.listing.category;
      const existing = catMap.get(rootCat.slug);
      if (existing) {
        existing.count += 1;
      } else {
        catMap.set(rootCat.slug, {
          id: rootCat.id,
          slug: rootCat.slug,
          nameAr: rootCat.nameAr,
          nameEn: rootCat.nameEn,
          count: 1,
        });
      }
    }

    const recentSavedResult = await this.getMyFavorites(userId, {
      page: 1,
      limit: 5,
      includeUnavailable: true,
    });

    return {
      kpis: {
        totalSaved,
        totalSavedValue,
        notesCount,
        collectionsCount,
        classifiedCount: totalSaved - statusCounts.UNCLASSIFIED,
        unclassifiedCount: statusCounts.UNCLASSIFIED,
      },
      statusCounts,
      categoryBreakdown: Array.from(catMap.values()).sort(
        (a, b) => b.count - a.count,
      ),
      recentSaved: recentSavedResult.data,
      collectionsPreview: recentCollections.map((c) => ({
        id: c.id,
        name: c.name,
        description: c.description,
        colorHex: c.colorHex,
        itemCount: c._count.items,
        updatedAt: c.updatedAt,
      })),
    };
  }

  /**
   * Returns total active available favorites count for Activity Hub summary
   * (aligned with getMyFavorites default includeUnavailable=false predicate).
   */
  async getFavoritesCount(userId: string): Promise<number> {
    return this.prisma.favorite.count({
      where: {
        userId,
        listing: {
          deletedAt: null,
          publicationStatus: 'published',
          moderationStatus: 'approved',
          availabilityStatus: 'available',
        },
      },
    });
  }

  /**
   * Checks whether a specific listing is favorited by the user and whether the listing itself is available.
   */
  async getFavoriteStatus(userId: string, listingId: string) {
    const [favorite, listing, note, collections] = await Promise.all([
      this.prisma.favorite.findUnique({
        where: {
          uq_user_favorite: {
            userId,
            listingId,
          },
        },
        select: {
          id: true,
          createdAt: true,
          interestStatus: true,
        },
      }),
      this.prisma.listing.findUnique({
        where: { id: listingId },
        select: {
          deletedAt: true,
          publicationStatus: true,
          moderationStatus: true,
          availabilityStatus: true,
        },
      }),
      this.prisma.buyerListingNote
        ? this.prisma.buyerListingNote.findUnique({
            where: {
              uq_buyer_listing_note_user_listing: {
                userId,
                listingId,
              },
            },
            select: { id: true },
          })
        : Promise.resolve(null),
      this.prisma.buyerCollectionItem
        ? this.prisma.buyerCollectionItem.findMany({
            where: { listingId, collection: { userId } },
            select: { collectionId: true },
          })
        : Promise.resolve([]),
    ]);

    const isFavorite = Boolean(favorite);
    const isListingAvailable = Boolean(
      listing &&
        listing.deletedAt === null &&
        listing.publicationStatus === 'published' &&
        listing.moderationStatus === 'approved' &&
        listing.availabilityStatus === 'available',
    );

    return {
      listingId,
      isFavorite,
      favoriteId: favorite?.id ?? null,
      savedAt: favorite?.createdAt ?? null,
      isListingAvailable,
      interestStatus: favorite?.interestStatus ?? null,
      hasPrivateNote: Boolean(note),
      collectionIds: collections.map((c) => c.collectionId),
    };
  }

  /**
   * Adds a listing to user's favorites idempotently.
   * Option A1: newly created favorites start with interestStatus = null (UNCLASSIFIED).
   */
  async addFavorite(userId: string, listingId: string) {
    await this.assertListingEligible(listingId);

    const favorite = await this.prisma.favorite.upsert({
      where: {
        uq_user_favorite: {
          userId,
          listingId,
        },
      },
      update: {},
      create: {
        userId,
        listingId,
        // Option A1: explicitly leave interestStatus as null (UNCLASSIFIED)
      },
    });

    return {
      success: true,
      favoriteId: favorite.id,
      listingId,
      isFavorite: true,
      interestStatus: favorite.interestStatus ?? null,
    };
  }

  /**
   * Removes a listing from user's favorites.
   */
  async removeFavorite(userId: string, listingId: string) {
    await this.prisma.favorite
      .delete({
        where: {
          uq_user_favorite: {
            userId,
            listingId,
          },
        },
      })
      .catch(() => {
        // Idempotent delete: ignore if already removed
      });

    return {
      success: true,
      listingId,
      isFavorite: false,
    };
  }

  /**
   * Toggles favorite status for a listing.
   * Option A1: newly created favorites start with interestStatus = null (UNCLASSIFIED).
   */
  async toggleFavorite(userId: string, listingId: string) {
    const existing = await this.prisma.favorite.findUnique({
      where: {
        uq_user_favorite: {
          userId,
          listingId,
        },
      },
    });

    if (existing) {
      await this.prisma.favorite.delete({
        where: { id: existing.id },
      });
      return { success: true, listingId, isFavorite: false };
    }

    await this.assertListingEligible(listingId);

    const created = await this.prisma.favorite.create({
      data: { userId, listingId },
    });
    return {
      success: true,
      favoriteId: created.id,
      listingId,
      isFavorite: true,
      interestStatus: created.interestStatus ?? null,
    };
  }

  /**
   * Updates or resets (null = UNCLASSIFIED) the buyer's interest status on a favorited listing.
   * Strictly owner-scoped and independent of the listing's lifecycle status.
   */
  async updateInterestStatus(
    userId: string,
    listingId: string,
    interestStatus: BuyerInterestStatus | null,
  ) {
    const existing = await this.prisma.favorite.findUnique({
      where: {
        uq_user_favorite: {
          userId,
          listingId,
        },
      },
      select: { id: true },
    });

    if (!existing) {
      throw new NotFoundException('Saved listing not found');
    }

    const updated = await this.prisma.favorite.update({
      where: { id: existing.id },
      data: { interestStatus },
      select: {
        id: true,
        listingId: true,
        interestStatus: true,
        updatedAt: true,
      },
    });

    return {
      favoriteId: updated.id,
      listingId: updated.listingId,
      interestStatus: updated.interestStatus ?? null,
      updatedAt: updated.updatedAt,
    };
  }

  /**
   * Reads the authenticated buyer's own private note for a listing.
   * Strictly scoped to userId; never reveals whether another user has a note.
   */
  async getPrivateNote(userId: string, listingId: string) {
    const note = await this.prisma.buyerListingNote.findUnique({
      where: {
        uq_buyer_listing_note_user_listing: {
          userId,
          listingId,
        },
      },
      select: {
        listingId: true,
        note: true,
        updatedAt: true,
      },
    });

    return {
      listingId,
      privateNote: note?.note ?? null,
      updatedAt: note?.updatedAt ?? null,
    };
  }

  /**
   * Creates, updates, or deletes (when null/empty) the authenticated buyer's private note
   * in the dedicated buyer_listing_notes table.
   */
  async upsertPrivateNote(
    userId: string,
    listingId: string,
    rawNote: string | null,
  ) {
    const trimmed = rawNote === null || rawNote === undefined ? '' : rawNote.trim();

    if (trimmed.length === 0) {
      await this.prisma.buyerListingNote
        .delete({
          where: {
            uq_buyer_listing_note_user_listing: {
              userId,
              listingId,
            },
          },
        })
        .catch(() => {
          // Idempotent delete if no note existed
        });

      return {
        listingId,
        privateNote: null,
        updatedAt: new Date(),
      };
    }

    if (trimmed.length > 1000) {
      throw new BadRequestException('Private note must be at most 1000 characters');
    }

    // Verify listing exists in DB (allows updating notes on unavailable/sold listings safely,
    // while rejecting non-existent UUIDs cleanly without FK 500 error)
    const listingExists = await this.prisma.listing.findUnique({
      where: { id: listingId },
      select: { id: true },
    });
    if (!listingExists) {
      throw new NotFoundException('Listing not found');
    }

    const saved = await this.prisma.buyerListingNote.upsert({
      where: {
        uq_buyer_listing_note_user_listing: {
          userId,
          listingId,
        },
      },
      create: {
        userId,
        listingId,
        note: trimmed,
      },
      update: {
        note: trimmed,
      },
      select: {
        listingId: true,
        note: true,
        updatedAt: true,
      },
    });

    return {
      listingId: saved.listingId,
      privateNote: saved.note,
      updatedAt: saved.updatedAt,
    };
  }
}
