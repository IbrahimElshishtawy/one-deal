import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
  Optional,
} from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import { RedisService } from '../../core/redis/redis.service';
import {
  AvailabilityStatus,
  ModerationStatus,
  PublicationStatus,
} from '../../core/enums/domain.enums';
import { CategoryProductsQueryDto } from './dto/category-products-query.dto';
import { CreateCategoryDto } from './dto/create-category.dto';
import { CreateCategoryFieldDto } from './dto/create-category-field.dto';
import {
  ReorderCategoryItemDto,
  UpdateCategoryDto,
  UpdateCategoryFieldDto,
} from './dto/update-category.dto';

const CATEGORIES_CACHE_TTL_SECONDS = 600; // 10 minutes

@Injectable()
export class CategoriesService {
  constructor(
    private readonly prisma: PrismaService,
    @Optional() private readonly redis?: RedisService,
  ) {}

  async getCategoryTree() {
    const cacheKey = 'categories:tree';
    const cached = await this.redis?.get<any[]>(cacheKey);
    if (cached) {
      return cached;
    }

    const tree = await this.prisma.category.findMany({
      where: { parentId: null, isActive: true },
      orderBy: { sortOrder: 'asc' },
      include: {
        children: {
          where: { isActive: true },
          orderBy: { sortOrder: 'asc' },
        },
      },
    });

    await this.redis?.set(cacheKey, tree, CATEGORIES_CACHE_TTL_SECONDS);
    return tree;
  }

  async getRecursiveCategoryTree(options?: {
    countryCode?: string;
    featuredOnly?: boolean;
    showOnHome?: boolean;
  }) {
    const country = options?.countryCode?.trim().toUpperCase() || '';
    const cacheKey = `categories:tree:${country}:${options?.featuredOnly ? 'f' : 'a'}:${options?.showOnHome ? 'h' : 'a'}`;
    const cached = await this.redis?.get<any[]>(cacheKey);
    if (cached) {
      return cached;
    }

    const where: Prisma.CategoryWhereInput = {
      isActive: true,
      archivedAt: null,
    };
    if (country) {
      where.countryCodes = { has: country };
    }

    const [allCategories, countsRaw] = await Promise.all([
      this.prisma.category.findMany({
        where,
        orderBy: [{ sortOrder: 'asc' }, { nameEn: 'asc' }],
        include: {
          fields: {
            where: { isActive: true },
            orderBy: { sortOrder: 'asc' },
          },
        },
      }),
      typeof this.prisma.listing?.groupBy === 'function'
        ? this.prisma.listing.groupBy({
            by: ['categoryId'],
            where: {
              deletedAt: null,
              moderationStatus: ModerationStatus.APPROVED,
              publicationStatus: PublicationStatus.PUBLISHED,
              availabilityStatus: AvailabilityStatus.AVAILABLE,
            },
            _count: { _all: true },
          })
        : Promise.resolve([]),
    ]);

    const directCounts = new Map<string, number>(
      countsRaw.map((row) => [row.categoryId, row._count._all]),
    );

    const nodeMap = new Map<string, any>();
    for (const cat of allCategories) {
      nodeMap.set(cat.id, {
        ...cat,
        listingsCount: directCounts.get(cat.id) ?? 0,
        children: [] as any[],
      });
    }

    const roots: any[] = [];
    for (const cat of allCategories) {
      const node = nodeMap.get(cat.id);
      if (cat.parentId && nodeMap.has(cat.parentId)) {
        nodeMap.get(cat.parentId).children.push(node);
      } else if (!cat.parentId) {
        roots.push(node);
      }
    }

    const rollUpCounts = (node: any): number => {
      let total = node.listingsCount as number;
      for (const child of node.children) {
        total += rollUpCounts(child);
      }
      node.listingsCount = total;
      return total;
    };
    for (const root of roots) {
      rollUpCounts(root);
    }

    let result = roots;
    if (options?.featuredOnly) {
      result = Array.from(nodeMap.values()).filter((n) => n.isFeatured);
    } else if (options?.showOnHome) {
      result = Array.from(nodeMap.values())
        .filter((n) => n.showOnHome)
        .sort((a, b) => a.sortOrder - b.sortOrder);
    }

    await this.redis?.set(cacheKey, result, CATEGORIES_CACHE_TTL_SECONDS);
    return result;
  }

  private async collectDescendantIds(rootId: string): Promise<string[]> {
    const all = await this.prisma.category.findMany({
      where: { isActive: true, archivedAt: null },
      select: { id: true, parentId: true },
    });
    const byParent = new Map<string, string[]>();
    for (const c of all) {
      if (c.parentId) {
        const list = byParent.get(c.parentId) ?? [];
        list.push(c.id);
        byParent.set(c.parentId, list);
      }
    }
    const ids = new Set<string>([rootId]);
    const queue = [rootId];
    while (queue.length > 0) {
      const current = queue.shift()!;
      for (const childId of byParent.get(current) ?? []) {
        if (!ids.has(childId)) {
          ids.add(childId);
          queue.push(childId);
        }
      }
    }
    return Array.from(ids);
  }

  private mapProductCard(item: any) {
    const primaryMedia = item.media?.[0];
    const attrs =
      item.attributes && typeof item.attributes === 'object'
        ? (item.attributes as Record<string, any>)
        : {};
    return {
      id: item.id,
      title: item.title,
      description: item.description,
      price: Number(item.price),
      currency: item.currency,
      listingKind: item.listingKind,
      condition: attrs.condition ?? null,
      brand: attrs.brand ?? null,
      attributes: attrs,
      availabilityStatus: item.availabilityStatus,
      isFeatured: Boolean(
        item.promotedUntil && new Date(item.promotedUntil) > new Date(),
      ),
      viewsCount: item.viewsCount,
      favoritesCount: item.favoritesCount,
      categoryId: item.categoryId,
      categorySlug: item.category?.slug ?? null,
      categoryNameAr: item.category?.nameAr ?? null,
      categoryNameEn: item.category?.nameEn ?? null,
      primaryImageUrl: primaryMedia?.publicUrl ?? null,
      images: (item.media ?? []).map((m: any) => ({
        id: m.id,
        publicUrl: m.publicUrl,
        thumbnailUrl: m.thumbnailUrl,
        isPrimary: m.isPrimary,
      })),
      location:
        item.fullAddress ||
        [item.districtName, item.cityName, item.governorateName]
          .filter(Boolean)
          .join('، ') ||
        item.area?.nameAr ||
        '',
      seller: item.account
        ? {
            accountId: item.account.id,
            name: item.account.displayName,
            avatarUrl: item.account.logoUrl,
            isVerified: item.account.verificationStatus === 'approved',
          }
        : null,
      createdAt: item.createdAt?.toISOString?.() ?? item.createdAt,
    };
  }

  private readonly productInclude = {
    category: {
      select: { id: true, slug: true, nameAr: true, nameEn: true, parentId: true },
    },
    area: { select: { id: true, nameAr: true, nameEn: true } },
    account: {
      select: {
        id: true,
        displayName: true,
        logoUrl: true,
        verificationStatus: true,
      },
    },
    media: {
      orderBy: [{ isPrimary: 'desc' as const }, { sortOrder: 'asc' as const }],
      take: 4,
      select: {
        id: true,
        publicUrl: true,
        thumbnailUrl: true,
        isPrimary: true,
      },
    },
  };

  async getCategoryChildren(identifier: string, countryCode?: string) {
    const category = await this.getCategoryBySlug(identifier);
    const country = countryCode?.trim().toUpperCase();
    const where: Prisma.CategoryWhereInput = {
      parentId: category.id,
      isActive: true,
      archivedAt: null,
      ...(country ? { countryCodes: { has: country } } : {}),
    };
    const children = await this.prisma.category.findMany({
      where,
      orderBy: [{ sortOrder: 'asc' }, { nameEn: 'asc' }],
      include: {
        children: {
          where: { isActive: true, archivedAt: null },
          orderBy: [{ sortOrder: 'asc' }, { nameEn: 'asc' }],
        },
        fields: {
          where: { isActive: true },
          orderBy: { sortOrder: 'asc' },
        },
        _count: { select: { listings: true } },
      },
    });
    return {
      parentId: category.id,
      parentSlug: category.slug,
      items: children.map((c) => ({
        ...c,
        listingsCount: c._count.listings,
      })),
    };
  }

  async getCategoryProducts(
    identifier: string,
    query: CategoryProductsQueryDto,
  ) {
    const category = await this.getCategoryBySlug(identifier);
    const descendantIds = await this.collectDescendantIds(category.id);
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;
    const skip = (page - 1) * limit;

    const andFilters: Prisma.ListingWhereInput[] = [
      { categoryId: { in: descendantIds } },
      { deletedAt: null },
      { moderationStatus: ModerationStatus.APPROVED },
      { publicationStatus: PublicationStatus.PUBLISHED },
      { availabilityStatus: AvailabilityStatus.AVAILABLE },
    ];

    if (query.q && query.q.trim()) {
      const term = query.q.trim();
      andFilters.push({
        OR: [
          { title: { contains: term, mode: 'insensitive' } },
          { description: { contains: term, mode: 'insensitive' } },
        ],
      });
    }

    if (query.minPrice !== undefined || query.maxPrice !== undefined) {
      const priceFilter: Prisma.DecimalFilter = {};
      if (query.minPrice !== undefined) priceFilter.gte = query.minPrice;
      if (query.maxPrice !== undefined) priceFilter.lte = query.maxPrice;
      andFilters.push({ price: priceFilter });
    }

    if (query.condition && query.condition.trim()) {
      andFilters.push({
        attributes: {
          path: ['condition'],
          equals: query.condition.trim(),
        },
      });
    }

    if (query.attributes) {
      try {
        const parsed = JSON.parse(query.attributes) as Record<string, unknown>;
        for (const [key, value] of Object.entries(parsed)) {
          if (value !== null && value !== undefined && `${value}`.trim() !== '') {
            andFilters.push({
              attributes: {
                path: [key],
                equals: value as Prisma.InputJsonValue,
              },
            });
          }
        }
      } catch {
        throw new BadRequestException('Invalid JSON in attributes query parameter');
      }
    }

    const where: Prisma.ListingWhereInput = { AND: andFilters };
    let orderBy: Prisma.ListingOrderByWithRelationInput[] = [
      { refreshedAt: 'desc' },
      { createdAt: 'desc' },
    ];
    switch (query.sort) {
      case 'price_asc':
        orderBy = [{ price: 'asc' }, { refreshedAt: 'desc' }];
        break;
      case 'price_desc':
        orderBy = [{ price: 'desc' }, { refreshedAt: 'desc' }];
        break;
      case 'popular':
        orderBy = [{ viewsCount: 'desc' }, { refreshedAt: 'desc' }];
        break;
      case 'featured':
        orderBy = [{ promotedUntil: 'desc' }, { refreshedAt: 'desc' }];
        break;
      case 'newest':
      default:
        orderBy = [{ refreshedAt: 'desc' }, { createdAt: 'desc' }];
        break;
    }

    // Collect effective filterable fields from this category or its parent
    const fields = await this.prisma.categoryField.findMany({
      where: {
        isActive: true,
        isFilterable: true,
        categoryId: {
          in: [category.id, ...(category.parentId ? [category.parentId] : [])],
        },
      },
      orderBy: { sortOrder: 'asc' },
    });

    const [total, items, featuredRaw] = await Promise.all([
      this.prisma.listing.count({ where }),
      this.prisma.listing.findMany({
        where,
        include: this.productInclude,
        orderBy,
        skip,
        take: limit,
      }),
      page === 1
        ? this.prisma.listing.findMany({
            where: {
              categoryId: { in: descendantIds },
              deletedAt: null,
              moderationStatus: ModerationStatus.APPROVED,
              publicationStatus: PublicationStatus.PUBLISHED,
              availabilityStatus: AvailabilityStatus.AVAILABLE,
              promotedUntil: { gt: new Date() },
            },
            include: this.productInclude,
            orderBy: [{ promotedUntil: 'desc' }, { refreshedAt: 'desc' }],
            take: 8,
          })
        : Promise.resolve([]),
    ]);

    return {
      category,
      filters: fields,
      featured: featuredRaw.map((item) => this.mapProductCard(item)),
      items: items.map((item) => this.mapProductCard(item)),
      pagination: {
        total,
        page,
        limit,
        totalPages: Math.max(1, Math.ceil(total / limit)),
      },
    };
  }

  async getHomeShowcaseSections(countryCode?: string) {
    const country = countryCode?.trim().toUpperCase() || '';
    const cacheKey = `categories:home-sections:${country}`;
    const cached = await this.redis?.get<any[]>(cacheKey);
    if (cached) return cached;

    const homeCategories = await this.prisma.category.findMany({
      where: {
        isActive: true,
        archivedAt: null,
        showOnHome: true,
        ...(country ? { countryCodes: { has: country } } : {}),
      },
      orderBy: [{ sortOrder: 'asc' }, { nameEn: 'asc' }],
      include: {
        children: {
          where: { isActive: true, archivedAt: null },
          orderBy: [{ sortOrder: 'asc' }, { nameEn: 'asc' }],
          take: 8,
        },
      },
    });

    const sections = await Promise.all(
      homeCategories.map(async (cat) => {
        const descendantIds = await this.collectDescendantIds(cat.id);
        const take = Math.min(24, Math.max(1, cat.homeProductsLimit || 6));
        const products = await this.prisma.listing.findMany({
          where: {
            categoryId: { in: descendantIds },
            deletedAt: null,
            moderationStatus: ModerationStatus.APPROVED,
            publicationStatus: PublicationStatus.PUBLISHED,
            availabilityStatus: AvailabilityStatus.AVAILABLE,
          },
          include: this.productInclude,
          orderBy: [{ promotedUntil: 'desc' }, { refreshedAt: 'desc' }],
          take,
        });

        return {
          category: cat,
          subcategories: cat.children,
          products: products.map((p) => this.mapProductCard(p)),
        };
      }),
    );

    await this.redis?.set(cacheKey, sections, 120);
    return sections;
  }

  async getFeaturedProducts(limit = 12, categoryIdentifier?: string) {
    const take = Math.min(30, Math.max(1, limit));
    let categoryFilter: Prisma.ListingWhereInput = {};
    if (categoryIdentifier) {
      const cat = await this.getCategoryBySlug(categoryIdentifier);
      const ids = await this.collectDescendantIds(cat.id);
      categoryFilter = { categoryId: { in: ids } };
    }
    const items = await this.prisma.listing.findMany({
      where: {
        ...categoryFilter,
        deletedAt: null,
        moderationStatus: ModerationStatus.APPROVED,
        publicationStatus: PublicationStatus.PUBLISHED,
        availabilityStatus: AvailabilityStatus.AVAILABLE,
        promotedUntil: { gt: new Date() },
      },
      include: this.productInclude,
      orderBy: [{ promotedUntil: 'desc' }, { refreshedAt: 'desc' }],
      take,
    });
    return { items: items.map((p) => this.mapProductCard(p)) };
  }

  async getLatestProducts(limit = 12, categoryIdentifier?: string) {
    const take = Math.min(30, Math.max(1, limit));
    let categoryFilter: Prisma.ListingWhereInput = {};
    if (categoryIdentifier) {
      const cat = await this.getCategoryBySlug(categoryIdentifier);
      const ids = await this.collectDescendantIds(cat.id);
      categoryFilter = { categoryId: { in: ids } };
    }
    const items = await this.prisma.listing.findMany({
      where: {
        ...categoryFilter,
        deletedAt: null,
        moderationStatus: ModerationStatus.APPROVED,
        publicationStatus: PublicationStatus.PUBLISHED,
        availabilityStatus: AvailabilityStatus.AVAILABLE,
      },
      include: this.productInclude,
      orderBy: [{ refreshedAt: 'desc' }, { createdAt: 'desc' }],
      take,
    });
    return { items: items.map((p) => this.mapProductCard(p)) };
  }

  async getCategoryBySlug(identifier: string) {
    const cacheKey = `categories:item:${identifier}`;
    const cached = await this.redis?.get<any>(cacheKey);
    if (cached) {
      return cached;
    }

    const isUuid =
      /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(
        identifier,
      );
    const category = await this.prisma.category.findUnique({
      where: isUuid ? { id: identifier } : { slug: identifier },
      include: {
        children: {
          where: { isActive: true },
          orderBy: { sortOrder: 'asc' },
        },
      },
    });

    if (!category) {
      throw new NotFoundException(
        `Category with identifier '${identifier}' not found`,
      );
    }

    await this.redis?.set(cacheKey, category, CATEGORIES_CACHE_TTL_SECONDS);
    return category;
  }

  async getCategoryFields(identifier: string) {
    const cacheKey = `categories:fields:${identifier}`;
    const cached = await this.redis?.get<any[]>(cacheKey);
    if (cached) {
      return cached;
    }

    const isUuid =
      /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(
        identifier,
      );
    const category = await this.prisma.category.findUnique({
      where: isUuid ? { id: identifier } : { slug: identifier },
      include: {
        fields: {
          where: { isActive: true },
          orderBy: { sortOrder: 'asc' },
        },
      },
    });

    if (!category) {
      throw new NotFoundException(
        `Category with identifier '${identifier}' not found`,
      );
    }

    await this.redis?.set(
      cacheKey,
      category.fields,
      CATEGORIES_CACHE_TTL_SECONDS,
    );
    return category.fields;
  }

  async listAdminCategories() {
    const all = await this.prisma.category.findMany({
      orderBy: [{ sortOrder: 'asc' }, { nameEn: 'asc' }],
      include: {
        _count: { select: { listings: true, fields: true } },
        fields: { orderBy: { sortOrder: 'asc' } },
      },
    });

    const nodeMap = new Map<string, any>();
    for (const c of all) {
      nodeMap.set(c.id, { ...c, children: [] as any[] });
    }
    const roots: any[] = [];
    for (const c of all) {
      const node = nodeMap.get(c.id);
      if (c.parentId && nodeMap.has(c.parentId)) {
        nodeMap.get(c.parentId).children.push(node);
      } else if (!c.parentId) {
        roots.push(node);
      }
    }
    return roots;
  }

  async createCategory(dto: CreateCategoryDto, actorId?: string) {
    const existing = await this.prisma.category.findUnique({
      where: { slug: dto.slug },
    });

    if (existing) {
      throw new ConflictException(
        `Category with slug '${dto.slug}' already exists`,
      );
    }

    if (!actorId || typeof this.prisma.$transaction !== 'function') {
      const created = await this.prisma.category.create({
        data: {
          slug: dto.slug.trim(),
          nameAr: dto.nameAr.trim(),
          nameEn: dto.nameEn.trim(),
          descriptionAr: dto.descriptionAr?.trim() || null,
          descriptionEn: dto.descriptionEn?.trim() || null,
          iconUrl: dto.iconUrl ?? dto.iconName,
          imageUrl: dto.imageUrl?.trim() || null,
          bannerUrl: dto.bannerUrl?.trim() || null,
          parentId: dto.parentId,
          sortOrder: dto.sortOrder ?? 0,
          isActive: dto.isActive ?? true,
          isFeatured: dto.isFeatured ?? false,
          showOnHome: dto.showOnHome ?? false,
          homeProductsLimit: dto.homeProductsLimit ?? 6,
          countryCodes: dto.countryCodes?.length ? dto.countryCodes : ['EG'],
        },
      });
      await this.invalidateCategoryCaches(created.id, created.slug);
      return created;
    }

    const created = await this.prisma.$transaction(async (tx) => {
      const cat = await tx.category.create({
        data: {
          slug: dto.slug.trim(),
          nameAr: dto.nameAr.trim(),
          nameEn: dto.nameEn.trim(),
          descriptionAr: dto.descriptionAr?.trim() || null,
          descriptionEn: dto.descriptionEn?.trim() || null,
          iconUrl: dto.iconUrl ?? dto.iconName,
          imageUrl: dto.imageUrl?.trim() || null,
          bannerUrl: dto.bannerUrl?.trim() || null,
          parentId: dto.parentId,
          sortOrder: dto.sortOrder ?? 0,
          isActive: dto.isActive ?? true,
          isFeatured: dto.isFeatured ?? false,
          showOnHome: dto.showOnHome ?? false,
          homeProductsLimit: dto.homeProductsLimit ?? 6,
          countryCodes: dto.countryCodes?.length ? dto.countryCodes : ['EG'],
        },
      });

      if (actorId) {
        await tx.auditLog.create({
          data: {
            actorType: 'staff',
            actorId,
            action: 'CATEGORY_CREATED',
            targetEntity: 'category',
            targetId: cat.id,
            diffPayload: {
              slug: cat.slug,
              nameAr: cat.nameAr,
              nameEn: cat.nameEn,
              parentId: cat.parentId,
            },
          },
        });
      }
      return cat;
    });

    await this.invalidateCategoryCaches(created.id, created.slug);
    return created;
  }

  async updateCategory(id: string, dto: UpdateCategoryDto, actorId: string) {
    const existing = await this.prisma.category.findUnique({ where: { id } });
    if (!existing) {
      throw new NotFoundException('Category not found');
    }

    if (dto.parentId === id) {
      throw new BadRequestException('Category cannot be its own parent.');
    }

    if (dto.slug && dto.slug !== existing.slug) {
      const slugTaken = await this.prisma.category.findUnique({
        where: { slug: dto.slug },
      });
      if (slugTaken) {
        throw new ConflictException(
          `Category slug '${dto.slug}' already exists`,
        );
      }
    }

    const updated = await this.prisma.$transaction(async (tx) => {
      const cat = await tx.category.update({
        where: { id },
        data: {
          ...(dto.slug !== undefined ? { slug: dto.slug.trim() } : {}),
          ...(dto.nameAr !== undefined ? { nameAr: dto.nameAr.trim() } : {}),
          ...(dto.nameEn !== undefined ? { nameEn: dto.nameEn.trim() } : {}),
          ...(dto.descriptionAr !== undefined
            ? { descriptionAr: dto.descriptionAr?.trim() || null }
            : {}),
          ...(dto.descriptionEn !== undefined
            ? { descriptionEn: dto.descriptionEn?.trim() || null }
            : {}),
          ...(dto.iconUrl !== undefined ? { iconUrl: dto.iconUrl } : {}),
          ...(dto.imageUrl !== undefined ? { imageUrl: dto.imageUrl } : {}),
          ...(dto.bannerUrl !== undefined ? { bannerUrl: dto.bannerUrl } : {}),
          ...(dto.parentId !== undefined ? { parentId: dto.parentId } : {}),
          ...(dto.sortOrder !== undefined ? { sortOrder: dto.sortOrder } : {}),
          ...(dto.isActive !== undefined ? { isActive: dto.isActive } : {}),
          ...(dto.isFeatured !== undefined ? { isFeatured: dto.isFeatured } : {}),
          ...(dto.showOnHome !== undefined ? { showOnHome: dto.showOnHome } : {}),
          ...(dto.homeProductsLimit !== undefined
            ? { homeProductsLimit: dto.homeProductsLimit }
            : {}),
          ...(dto.countryCodes !== undefined
            ? { countryCodes: dto.countryCodes }
            : {}),
          ...(dto.archived !== undefined
            ? {
                archivedAt: dto.archived ? new Date() : null,
                isActive: dto.archived ? false : dto.isActive ?? true,
              }
            : {}),
        },
      });

      await tx.auditLog.create({
        data: {
          actorType: 'staff',
          actorId,
          action: 'CATEGORY_UPDATED',
          targetEntity: 'category',
          targetId: id,
          diffPayload: {
            previous: {
              nameAr: existing.nameAr,
              nameEn: existing.nameEn,
              isActive: existing.isActive,
              sortOrder: existing.sortOrder,
            },
            next: {
              nameAr: cat.nameAr,
              nameEn: cat.nameEn,
              isActive: cat.isActive,
              sortOrder: cat.sortOrder,
            },
          },
        },
      });
      return cat;
    });

    await this.invalidateCategoryCaches(id, existing.slug, updated.slug);
    return updated;
  }

  async reorderCategories(items: ReorderCategoryItemDto[], actorId: string) {
    await this.prisma.$transaction(async (tx) => {
      for (const item of items) {
        await tx.category.update({
          where: { id: item.id },
          data: { sortOrder: item.sortOrder },
        });
      }
      await tx.auditLog.create({
        data: {
          actorType: 'staff',
          actorId,
          action: 'CATEGORIES_REORDERED',
          targetEntity: 'category',
          diffPayload: { count: items.length },
        },
      });
    });

    await this.invalidateCategoryCaches();
    return { success: true, updatedCount: items.length };
  }

  async deleteOrDeactivateCategory(id: string, actorId: string) {
    const existing = await this.prisma.category.findUnique({
      where: { id },
      include: { _count: { select: { listings: true, children: true } } },
    });
    if (!existing) {
      throw new NotFoundException('Category not found');
    }

    const hasDependencies =
      existing._count.listings > 0 || existing._count.children > 0;

    if (hasDependencies) {
      const updated = await this.prisma.$transaction(async (tx) => {
        const cat = await tx.category.update({
          where: { id },
          data: { isActive: false },
        });
        await tx.auditLog.create({
          data: {
            actorType: 'staff',
            actorId,
            action: 'CATEGORY_DEACTIVATED',
            targetEntity: 'category',
            targetId: id,
            diffPayload: {
              reason: 'HAS_LISTINGS_OR_CHILDREN',
              listingsCount: existing._count.listings,
              childrenCount: existing._count.children,
            },
          },
        });
        return cat;
      });
      await this.invalidateCategoryCaches(id, existing.slug);
      return { action: 'deactivated', category: updated };
    }

    await this.prisma.$transaction(async (tx) => {
      await tx.category.delete({ where: { id } });
      await tx.auditLog.create({
        data: {
          actorType: 'staff',
          actorId,
          action: 'CATEGORY_DELETED',
          targetEntity: 'category',
          targetId: id,
          diffPayload: { slug: existing.slug },
        },
      });
    });
    await this.invalidateCategoryCaches(id, existing.slug);
    return { action: 'deleted', id };
  }

  async listAdminCategoryFields(categoryId: string) {
    const category = await this.prisma.category.findUnique({
      where: { id: categoryId },
      include: { fields: { orderBy: { sortOrder: 'asc' } } },
    });
    if (!category) {
      throw new NotFoundException('Category not found');
    }
    return category.fields;
  }

  async upsertCategoryField(
    categoryId: string,
    dto: CreateCategoryFieldDto,
    actorId?: string,
  ) {
    const category = await this.prisma.category.findUnique({
      where: { id: categoryId },
      select: { id: true, slug: true },
    });
    if (!category) {
      throw new NotFoundException('Category not found');
    }

    const runUpsert = async (client: any) => {
      const field = await client.categoryField.upsert({
        where: {
          uq_cat_field_key: {
            categoryId,
            fieldKey: dto.fieldKey,
          },
        },
        update: {
          fieldType: dto.fieldType,
          labelAr: dto.labelAr,
          labelEn: dto.labelEn,
          isRequired: dto.isRequired ?? false,
          isFilterable: dto.isFilterable ?? true,
          validationRules: (dto.validationRules as any) ?? {},
          sortOrder: dto.sortOrder ?? 0,
          isActive: true,
        },
        create: {
          categoryId,
          fieldKey: dto.fieldKey,
          fieldType: dto.fieldType,
          labelAr: dto.labelAr,
          labelEn: dto.labelEn,
          isRequired: dto.isRequired ?? false,
          isFilterable: dto.isFilterable ?? true,
          validationRules: (dto.validationRules as any) ?? {},
          sortOrder: dto.sortOrder ?? 0,
        },
      });

      if (actorId && client.auditLog?.create) {
        await client.auditLog.create({
          data: {
            actorType: 'staff',
            actorId,
            action: 'CATEGORY_FIELD_UPSERTED',
            targetEntity: 'category_field',
            targetId: field.id,
            diffPayload: {
              categoryId,
              fieldKey: field.fieldKey,
              isRequired: field.isRequired,
              isFilterable: field.isFilterable,
            },
          },
        });
      }
      return field;
    };

    const upserted =
      !actorId || typeof this.prisma.$transaction !== 'function'
        ? await runUpsert(this.prisma)
        : await this.prisma.$transaction((tx) => runUpsert(tx));

    await this.invalidateCategoryCaches(categoryId, category.slug);
    return upserted;
  }

  async updateCategoryField(
    categoryId: string,
    fieldId: string,
    dto: UpdateCategoryFieldDto,
    actorId: string,
  ) {
    const field = await this.prisma.categoryField.findFirst({
      where: { id: fieldId, categoryId },
      include: { category: { select: { slug: true } } },
    });
    if (!field) {
      throw new NotFoundException('Category field not found');
    }

    const updated = await this.prisma.$transaction(async (tx) => {
      const next = await tx.categoryField.update({
        where: { id: fieldId },
        data: {
          ...(dto.fieldType !== undefined ? { fieldType: dto.fieldType } : {}),
          ...(dto.labelAr !== undefined ? { labelAr: dto.labelAr } : {}),
          ...(dto.labelEn !== undefined ? { labelEn: dto.labelEn } : {}),
          ...(dto.isRequired !== undefined
            ? { isRequired: dto.isRequired }
            : {}),
          ...(dto.isFilterable !== undefined
            ? { isFilterable: dto.isFilterable }
            : {}),
          ...(dto.validationRules !== undefined
            ? { validationRules: dto.validationRules as any }
            : {}),
          ...(dto.sortOrder !== undefined ? { sortOrder: dto.sortOrder } : {}),
          ...(dto.isActive !== undefined ? { isActive: dto.isActive } : {}),
        },
      });
      await tx.auditLog.create({
        data: {
          actorType: 'staff',
          actorId,
          action: 'CATEGORY_FIELD_UPDATED',
          targetEntity: 'category_field',
          targetId: fieldId,
          diffPayload: { categoryId, fieldKey: next.fieldKey, ...dto } as any,
        },
      });
      return next;
    });

    await this.invalidateCategoryCaches(categoryId, field.category.slug);
    return updated;
  }

  async deactivateCategoryField(
    categoryId: string,
    fieldId: string,
    actorId: string,
  ) {
    const field = await this.prisma.categoryField.findFirst({
      where: { id: fieldId, categoryId },
      include: { category: { select: { slug: true } } },
    });
    if (!field) {
      throw new NotFoundException('Category field not found');
    }

    const updated = await this.prisma.$transaction(async (tx) => {
      const next = await tx.categoryField.update({
        where: { id: fieldId },
        data: { isActive: false },
      });
      await tx.auditLog.create({
        data: {
          actorType: 'staff',
          actorId,
          action: 'CATEGORY_FIELD_DEACTIVATED',
          targetEntity: 'category_field',
          targetId: fieldId,
          diffPayload: { categoryId, fieldKey: field.fieldKey },
        },
      });
      return next;
    });

    await this.invalidateCategoryCaches(categoryId, field.category.slug);
    return updated;
  }

  private async invalidateCategoryCaches(
    id?: string,
    ...slugs: Array<string | undefined>
  ) {
    const keys = [
      'categories:tree',
      'categories:tree::a:a',
      'categories:tree::f:a',
      'categories:tree::a:h',
      'categories:home-sections:',
    ];
    if (id) {
      keys.push(`categories:item:${id}`, `categories:fields:${id}`);
    }
    for (const s of slugs) {
      if (s) {
        keys.push(`categories:item:${s}`, `categories:fields:${s}`);
      }
    }
    await Promise.all([
      ...keys.map((k) => this.redis?.del(k).catch(() => undefined)),
      this.redis?.incr?.('home:feed:ver').catch(() => undefined),
      this.redis?.incr?.('listings:feed:ver').catch(() => undefined),
    ]);
  }
}
