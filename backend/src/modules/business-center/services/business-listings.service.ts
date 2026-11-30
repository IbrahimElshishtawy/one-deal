import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../../core/database/prisma.service';
import { BusinessListingsQueryDto } from '../dto/business-center.dto';
import { BusinessContextHelper } from './business-context.helper';

@Injectable()
export class BusinessListingsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly ctxHelper: BusinessContextHelper,
  ) {}

  async getListings(userId: string, query: BusinessListingsQueryDto) {
    const ctx = await this.ctxHelper.resolveContext(userId);
    const filteredSection = this.ctxHelper.assertSectionAccessible(
      ctx,
      query.sectionSlug,
    );

    const page = query.page ?? 1;
    const limit = query.limit ?? 15;

    if (ctx.accountIds.length === 0 || ctx.approvedSections.length === 0) {
      return {
        summary: {
          total: 0,
          active: 0,
          pending: 0,
          rejected: 0,
          draft: 0,
          expired: 0,
        },
        items: [],
        pagination: { page, limit, total: 0, totalPages: 0 },
      };
    }

    const allOwned = await this.prisma.listing.findMany({
      where: {
        accountId: { in: ctx.accountIds },
        deletedAt: null,
        ...(query.search?.trim()
          ? { title: { contains: query.search.trim(), mode: 'insensitive' } }
          : {}),
      },
      orderBy: { updatedAt: 'desc' },
      include: {
        category: {
          select: {
            id: true,
            slug: true,
            nameAr: true,
            nameEn: true,
            parent: {
              select: { slug: true, parent: { select: { slug: true } } },
            },
          },
        },
        media: { take: 1, orderBy: { sortOrder: 'asc' } },
      },
    });

    // Enforce section authorization: only return listings in user's approved sections
    const authorizedListings = allOwned
      .map((l) => ({
        listing: l,
        sectionSlug: this.ctxHelper.resolveSectionSlugFromCategory(l.category),
      }))
      .filter((entry) => {
        if (!ctx.approvedSections.includes(entry.sectionSlug)) return false;
        if (filteredSection && entry.sectionSlug !== filteredSection) return false;
        return true;
      });

    const summary = {
      total: authorizedListings.length,
      active: 0,
      pending: 0,
      rejected: 0,
      draft: 0,
      expired: 0,
    };

    for (const { listing } of authorizedListings) {
      const mod = listing.moderationStatus.toLowerCase();
      const pub = listing.publicationStatus.toLowerCase();
      if (mod === 'approved' && pub === 'published') summary.active++;
      else if (mod === 'pending') summary.pending++;
      else if (mod === 'rejected' || mod === 'changes_required') summary.rejected++;
      else if (mod === 'draft') summary.draft++;
      else if (pub === 'expired') summary.expired++;
    }

    const statusFilter = (query.status ?? 'all').toLowerCase();
    const filtered = authorizedListings.filter(({ listing }) => {
      if (statusFilter === 'all') return true;
      const mod = listing.moderationStatus.toLowerCase();
      const pub = listing.publicationStatus.toLowerCase();
      if (statusFilter === 'active') return mod === 'approved' && pub === 'published';
      if (statusFilter === 'pending') return mod === 'pending';
      if (statusFilter === 'rejected') {
        return mod === 'rejected' || mod === 'changes_required';
      }
      if (statusFilter === 'draft') return mod === 'draft';
      if (statusFilter === 'expired') return pub === 'expired';
      if (statusFilter === 'archived') return pub === 'archived';
      return true;
    });

    const total = filtered.length;
    const start = (page - 1) * limit;
    const pageItems = filtered.slice(start, start + limit).map(({ listing, sectionSlug }) => ({
      id: listing.id,
      title: listing.title,
      price: Number(listing.price),
      currency: listing.currency,
      listingKind: listing.listingKind,
      sectionSlug,
      categoryNameAr: listing.category?.nameAr ?? '',
      categoryNameEn: listing.category?.nameEn ?? '',
      moderationStatus: listing.moderationStatus,
      publicationStatus: listing.publicationStatus,
      availabilityStatus: listing.availabilityStatus,
      viewsCount: listing.viewsCount,
      thumbnailUrl: listing.media?.[0]?.thumbnailUrl ?? listing.media?.[0]?.publicUrl ?? null,
      updatedAt: listing.updatedAt,
    }));

    return {
      summary,
      items: pageItems,
      pagination: {
        page,
        limit,
        total,
        totalPages: Math.ceil(total / limit),
      },
    };
  }
}
