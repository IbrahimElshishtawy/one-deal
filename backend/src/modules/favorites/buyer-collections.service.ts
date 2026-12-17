import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import {
  CreateCollectionDto,
  GetCollectionsQueryDto,
  UpdateCollectionDto,
} from './dto/buyer-collection.dto';

/**
 * Normalizes a collection display name consistently with PostgreSQL's
 * CHECK ("normalized_name" = lower(btrim("normalized_name"))) constraint:
 * - trims leading/trailing whitespace
 * - collapses repeated internal whitespace to a single space
 * - applies Unicode NFC normalization
 * - lowercases the normalized comparison key while preserving display casing
 */
export function normalizeCollectionName(raw: string): {
  displayName: string;
  normalizedName: string;
} {
  const displayName = raw.normalize('NFC').trim().replace(/\s+/g, ' ');
  if (displayName.length === 0) {
    throw new BadRequestException('Collection name cannot be empty');
  }
  if (displayName.length > 100) {
    throw new BadRequestException('Collection name must be at most 100 characters');
  }
  const normalizedName = displayName.toLowerCase();
  return { displayName, normalizedName };
}

@Injectable()
export class BuyerCollectionsService {
  constructor(private readonly prisma: PrismaService) {}

  private mapPrismaUniqueError(err: unknown): never {
    if (
      err instanceof Prisma.PrismaClientKnownRequestError &&
      err.code === 'P2002'
    ) {
      throw new ConflictException(
        'A collection with this name already exists',
      );
    }
    throw err;
  }

  async listCollections(userId: string, query: GetCollectionsQueryDto = {}) {
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;
    const skip = (page - 1) * limit;

    const where = { userId };

    const [total, collections] = await Promise.all([
      this.prisma.buyerCollection.count({ where }),
      this.prisma.buyerCollection.findMany({
        where,
        orderBy: [{ updatedAt: 'desc' }, { createdAt: 'desc' }],
        skip,
        take: limit,
        include: {
          items: {
            orderBy: { addedAt: 'desc' },
            include: {
              listing: {
                select: {
                  id: true,
                  price: true,
                  deletedAt: true,
                  publicationStatus: true,
                  moderationStatus: true,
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
      }),
    ]);

    const data = collections.map((col) => {
      const validItems = col.items.filter(
        (item) =>
          item.listing &&
          item.listing.deletedAt === null &&
          item.listing.publicationStatus === 'published' &&
          item.listing.moderationStatus === 'approved',
      );
      const totalValue = validItems.reduce(
        (sum, item) => sum + Number(item.listing.price ?? 0),
        0,
      );
      const previewImages = validItems
        .map((item) => item.listing.media[0]?.publicUrl ?? null)
        .filter((url): url is string => Boolean(url))
        .slice(0, 4);

      return {
        id: col.id,
        name: col.name,
        description: col.description,
        colorHex: col.colorHex,
        itemCount: validItems.length,
        totalValue,
        listingIds: validItems.map((item) => item.listingId),
        previewImages,
        createdAt: col.createdAt,
        updatedAt: col.updatedAt,
      };
    });

    return {
      data,
      meta: {
        total,
        page,
        limit,
        totalPages: total === 0 ? 0 : Math.ceil(total / limit),
      },
    };
  }

  async createCollection(userId: string, dto: CreateCollectionDto) {
    const { displayName, normalizedName } = normalizeCollectionName(dto.name);
    const description = dto.description?.trim() || null;
    const colorHex = dto.colorHex?.trim() || null;

    try {
      const created = await this.prisma.buyerCollection.create({
        data: {
          userId,
          name: displayName,
          normalizedName,
          description,
          colorHex,
        },
      });

      return {
        id: created.id,
        name: created.name,
        description: created.description,
        colorHex: created.colorHex,
        itemCount: 0,
        totalValue: 0,
        listingIds: [] as string[],
        previewImages: [] as string[],
        createdAt: created.createdAt,
        updatedAt: created.updatedAt,
      };
    } catch (err) {
      this.mapPrismaUniqueError(err);
    }
  }

  async getCollectionDetails(
    userId: string,
    collectionId: string,
    query: GetCollectionsQueryDto = {},
  ) {
    const collection = await this.prisma.buyerCollection.findFirst({
      where: { id: collectionId, userId },
    });
    if (!collection) {
      throw new NotFoundException('Collection not found');
    }

    const page = query.page ?? 1;
    const limit = query.limit ?? 20;
    const skip = (page - 1) * limit;

    const itemWhere = {
      collectionId: collection.id,
      listing: {
        deletedAt: null,
        publicationStatus: 'published',
        moderationStatus: 'approved',
      },
    };

    const [total, items] = await Promise.all([
      this.prisma.buyerCollectionItem.count({ where: itemWhere }),
      this.prisma.buyerCollectionItem.findMany({
        where: itemWhere,
        orderBy: { addedAt: 'desc' },
        skip,
        take: limit,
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
                },
              },
              area: {
                include: {
                  city: { include: { governorate: true } },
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
      }),
    ]);

    const listingIds = items.map((i) => i.listingId);
    const [favorites, notes] =
      listingIds.length > 0
        ? await Promise.all([
            this.prisma.favorite.findMany({
              where: { userId, listingId: { in: listingIds } },
              select: {
                id: true,
                listingId: true,
                interestStatus: true,
                createdAt: true,
                updatedAt: true,
              },
            }),
            this.prisma.buyerListingNote.findMany({
              where: { userId, listingId: { in: listingIds } },
              select: { listingId: true, note: true },
            }),
          ])
        : [[], []];

    const favMap = new Map(favorites.map((f) => [f.listingId, f]));
    const noteMap = new Map(notes.map((n) => [n.listingId, n.note]));

    return {
      collection: {
        id: collection.id,
        name: collection.name,
        description: collection.description,
        colorHex: collection.colorHex,
        itemCount: total,
        createdAt: collection.createdAt,
        updatedAt: collection.updatedAt,
      },
      data: items.map((item) => {
        const fav = favMap.get(item.listingId);
        return {
          collectionItemId: item.id,
          addedAt: item.addedAt,
          favoriteId: fav?.id ?? null,
          savedAt: fav?.createdAt ?? item.addedAt,
          interestStatus: fav?.interestStatus ?? null,
          privateNote: noteMap.get(item.listingId) ?? null,
          isAvailable: item.listing.availabilityStatus === 'available',
          listing: {
            id: item.listing.id,
            title: item.listing.title,
            description: item.listing.description,
            price: Number(item.listing.price),
            currency: item.listing.currency,
            listingKind: item.listing.listingKind,
            availabilityStatus: item.listing.availabilityStatus,
            category: item.listing.category,
            governorateName: item.listing.area.city.governorate.nameAr,
            cityName: item.listing.area.city.nameAr,
            areaName: item.listing.area.nameAr,
            primaryImageUrl: item.listing.media[0]?.publicUrl ?? null,
            media: item.listing.media,
            attributes: item.listing.attributes,
            sellerName: item.listing.account.displayName,
            sellerType: item.listing.account.accountType,
            isVerified: item.listing.account.verificationStatus === 'approved',
            isFavorite: Boolean(fav),
            refreshedAt: item.listing.refreshedAt,
            createdAt: item.listing.createdAt,
          },
        };
      }),
      meta: {
        total,
        page,
        limit,
        totalPages: total === 0 ? 0 : Math.ceil(total / limit),
      },
    };
  }

  async updateCollection(
    userId: string,
    collectionId: string,
    dto: UpdateCollectionDto,
  ) {
    const existing = await this.prisma.buyerCollection.findFirst({
      where: { id: collectionId, userId },
    });
    if (!existing) {
      throw new NotFoundException('Collection not found');
    }

    const updateData: Prisma.BuyerCollectionUpdateInput = {};
    if (dto.name !== undefined) {
      const { displayName, normalizedName } = normalizeCollectionName(dto.name);
      updateData.name = displayName;
      updateData.normalizedName = normalizedName;
    }
    if (dto.description !== undefined) {
      updateData.description =
        dto.description === null ? null : dto.description.trim() || null;
    }
    if (dto.colorHex !== undefined) {
      updateData.colorHex =
        dto.colorHex === null ? null : dto.colorHex.trim() || null;
    }

    try {
      const updated = await this.prisma.buyerCollection.update({
        where: { id: existing.id },
        data: updateData,
      });

      return {
        id: updated.id,
        name: updated.name,
        description: updated.description,
        colorHex: updated.colorHex,
        createdAt: updated.createdAt,
        updatedAt: updated.updatedAt,
      };
    } catch (err) {
      this.mapPrismaUniqueError(err);
    }
  }

  async deleteCollection(userId: string, collectionId: string) {
    const existing = await this.prisma.buyerCollection.findFirst({
      where: { id: collectionId, userId },
      select: { id: true },
    });
    if (!existing) {
      throw new NotFoundException('Collection not found');
    }

    await this.prisma.buyerCollection.delete({
      where: { id: existing.id },
    });

    return {
      success: true,
      collectionId: existing.id,
    };
  }

  async addListingToCollection(
    userId: string,
    collectionId: string,
    listingId: string,
  ) {
    const [collection, listing] = await Promise.all([
      this.prisma.buyerCollection.findFirst({
        where: { id: collectionId, userId },
        select: { id: true },
      }),
      this.prisma.listing.findUnique({
        where: { id: listingId },
        select: {
          id: true,
          deletedAt: true,
          publicationStatus: true,
          moderationStatus: true,
        },
      }),
    ]);

    if (!collection) {
      throw new NotFoundException('Collection not found');
    }
    if (!listing || listing.deletedAt) {
      throw new NotFoundException('Listing not found');
    }
    if (
      listing.publicationStatus !== 'published' ||
      listing.moderationStatus !== 'approved'
    ) {
      throw new BadRequestException(
        'Listing is not published or available to add to a collection',
      );
    }

    await this.prisma.buyerCollectionItem.upsert({
      where: {
        uq_buyer_collection_item: {
          collectionId: collection.id,
          listingId: listing.id,
        },
      },
      update: {},
      create: {
        collectionId: collection.id,
        listingId: listing.id,
      },
    });

    await this.prisma.buyerCollection.update({
      where: { id: collection.id },
      data: { updatedAt: new Date() },
    });

    return {
      success: true,
      collectionId: collection.id,
      listingId: listing.id,
    };
  }

  async removeListingFromCollection(
    userId: string,
    collectionId: string,
    listingId: string,
  ) {
    const collection = await this.prisma.buyerCollection.findFirst({
      where: { id: collectionId, userId },
      select: { id: true },
    });
    if (!collection) {
      throw new NotFoundException('Collection not found');
    }

    await this.prisma.buyerCollectionItem
      .delete({
        where: {
          uq_buyer_collection_item: {
            collectionId: collection.id,
            listingId,
          },
        },
      })
      .catch(() => {
        // Idempotent remove
      });

    await this.prisma.buyerCollection.update({
      where: { id: collection.id },
      data: { updatedAt: new Date() },
    });

    return {
      success: true,
      collectionId: collection.id,
      listingId,
    };
  }
}
