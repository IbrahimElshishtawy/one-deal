import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../../core/database/prisma.service';
import { BusinessInquiriesQueryDto } from '../dto/business-center.dto';
import { BusinessContextHelper } from './business-context.helper';

@Injectable()
export class BusinessInquiriesService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly ctxHelper: BusinessContextHelper,
  ) {}

  async getInquiries(userId: string, query: BusinessInquiriesQueryDto) {
    const ctx = await this.ctxHelper.resolveContext(userId);
    const filteredSection = this.ctxHelper.assertSectionAccessible(
      ctx,
      query.sectionSlug,
    );

    const page = query.page ?? 1;
    const limit = query.limit ?? 15;

    if (ctx.accountIds.length === 0 || ctx.approvedSections.length === 0) {
      return {
        summary: { newCount: 0, pending: 0, responded: 0, closed: 0, total: 0 },
        items: [],
        pagination: { page, limit, total: 0, totalPages: 0 },
      };
    }

    const bookings = await this.prisma.booking.findMany({
      where: { providerAccountId: { in: ctx.accountIds } },
      orderBy: { updatedAt: 'desc' },
      include: {
        user: { select: { id: true, fullName: true, phone: true } },
        listing: { select: { id: true, title: true } },
        category: {
          select: {
            slug: true,
            nameAr: true,
            nameEn: true,
            parent: {
              select: { slug: true, parent: { select: { slug: true } } },
            },
          },
        },
      },
    });

    const mapped = bookings
      .map((b) => {
        const sectionSlug = this.ctxHelper.resolveSectionSlugFromCategory(
          b.category,
        );
        const normalizedStatus = this.mapBookingStatus(b.status);
        return {
          id: b.id,
          reference: b.reference,
          type: 'booking',
          sectionSlug,
          relatedTitle: b.listing?.title ?? b.bookingType,
          relatedListingId: b.listingId,
          customerName: b.user?.fullName ?? 'Customer',
          status: normalizedStatus,
          rawStatus: b.status,
          lastActivityAt: b.updatedAt,
        };
      })
      .filter((item) => {
        if (!ctx.approvedSections.includes(item.sectionSlug)) return false;
        if (filteredSection && item.sectionSlug !== filteredSection) return false;
        return true;
      });

    const summary = {
      newCount: mapped.filter((i) => i.status === 'new').length,
      pending: mapped.filter((i) => i.status === 'pending').length,
      responded: mapped.filter((i) => i.status === 'responded').length,
      closed: mapped.filter((i) => i.status === 'closed').length,
      total: mapped.length,
    };

    const statusFilter = (query.status ?? 'all').toLowerCase();
    const filtered =
      statusFilter === 'all'
        ? mapped
        : mapped.filter((i) => i.status === statusFilter);

    const total = filtered.length;
    const start = (page - 1) * limit;

    return {
      summary,
      items: filtered.slice(start, start + limit),
      pagination: {
        page,
        limit,
        total,
        totalPages: Math.ceil(total / limit),
      },
    };
  }

  private mapBookingStatus(
    raw: string,
  ): 'new' | 'pending' | 'responded' | 'closed' {
    switch (raw.toUpperCase()) {
      case 'PENDING':
        return 'new';
      case 'RESCHEDULED':
        return 'pending';
      case 'CONFIRMED':
        return 'responded';
      case 'COMPLETED':
      case 'CANCELLED':
        return 'closed';
      default:
        return 'pending';
    }
  }
}
