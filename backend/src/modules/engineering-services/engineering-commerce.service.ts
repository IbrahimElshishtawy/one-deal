import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../../core/database/prisma.service';
import {
  EngineeringCompareDto,
  ListEngineeringDocumentsQueryDto,
  ListEngineeringTransactionsQueryDto,
  SubmitEngineeringReviewDto,
} from './dto/engineering-phase3.dto';
import { ENGINEERING_SECTION_SLUG } from './engineering-locations.service';

const ENGINEERING_SLUGS = [
  ENGINEERING_SECTION_SLUG,
  'home-services',
  'engineering-services',
  'services-engineering',
];

@Injectable()
export class EngineeringCommerceService {
  constructor(private readonly prisma: PrismaService) {}

  private isEngineeringSlug(slug?: string | null): boolean {
    if (!slug) return false;
    return ENGINEERING_SLUGS.includes(slug.toLowerCase().trim());
  }

  // =========================================================================
  // 1. SECTION-ISOLATED ENGINEERING TRANSACTIONS
  // =========================================================================

  async listBuyerTransactions(
    userId: string,
    query: ListEngineeringTransactionsQueryDto,
  ) {
    const page = query.page ?? 1;
    const limit = Math.min(query.limit ?? 20, 50);
    const skip = (page - 1) * limit;
    const bucket = query.statusBucket ?? 'all';

    const statusFilter = this.mapBucketToFilter(bucket);

    const where: any = {
      buyerUserId: userId,
      sectionSlug: { in: ENGINEERING_SLUGS },
      ...statusFilter,
    };

    const [rows, total] = await Promise.all([
      this.prisma.commerceTransaction.findMany({
        where,
        orderBy: { updatedAt: 'desc' },
        skip,
        take: limit,
        include: {
          agreement: {
            select: {
              id: true,
              status: true,
              totalAmount: true,
              currency: true,
              confirmedAt: true,
            },
          },
          paymentIntents: {
            orderBy: { createdAt: 'desc' },
            take: 1,
            select: {
              id: true,
              status: true,
              amount: true,
              currency: true,
              succeededAt: true,
            },
          },
        },
      }),
      this.prisma.commerceTransaction.count({ where }),
    ]);

    return {
      sectionSlug: ENGINEERING_SECTION_SLUG,
      items: rows.map((tx: any) => ({
        id: tx.id,
        transactionType: tx.transactionType,
        currentStatus: tx.currentStatus,
        isDisputed: tx.isDisputed,
        conversationId: tx.conversationId,
        listingId: tx.listingId,
        sellerAccountId: tx.sellerAccountId,
        agreedAmount: tx.agreement?.totalAmount
          ? Number(tx.agreement.totalAmount)
          : null,
        currency: tx.agreement?.currency ?? 'EGP',
        agreementStatus: tx.agreement?.status ?? null,
        paymentStatus: tx.paymentIntents?.[0]?.status ?? null,
        createdAt: tx.createdAt,
        updatedAt: tx.updatedAt,
        completedAt: tx.completedAt,
      })),
      meta: { page, limit, total, hasMore: skip + rows.length < total },
    };
  }

  private mapBucketToFilter(bucket: string): Record<string, any> {
    switch (bucket) {
      case 'disputed':
        return { isDisputed: true };
      case 'completed':
        return { currentStatus: { in: ['COMPLETED', 'CLOSED', 'DONE'] } };
      case 'cancelled':
        return { currentStatus: { in: ['CANCELLED', 'CANCELED', 'EXPIRED'] } };
      case 'in_progress':
        return {
          currentStatus: {
            in: ['IN_PROGRESS', 'FULFILLING', 'ACTIVE', 'PAID'],
          },
        };
      case 'awaiting_agreement':
        return {
          currentStatus: {
            in: ['PENDING_AGREEMENT', 'AWAITING_AGREEMENT', 'ACCEPTED'],
          },
        };
      case 'negotiating':
        return {
          currentStatus: { in: ['NEGOTIATING', 'COUNTER_OFFERED'] },
        };
      case 'quoted':
        return {
          currentStatus: { in: ['QUOTED', 'OFFERS_RECEIVED'] },
        };
      case 'pending':
        return {
          currentStatus: { in: ['PENDING', 'OPEN', 'NEW', 'AWAITING_RESPONSE'] },
        };
      default:
        return {};
    }
  }

  // =========================================================================
  // 2. UNIFIED ENGINEERING DOCUMENT CENTER (AGGREGATE — ZERO DUPLICATION)
  // =========================================================================

  async listBuyerDocuments(
    userId: string,
    query: ListEngineeringDocumentsQueryDto,
  ) {
    const category = query.category ?? 'all';
    const page = query.page ?? 1;
    const limit = Math.min(query.limit ?? 20, 50);
    const search = query.search?.trim().toLowerCase();

    const txScope = {
      buyerUserId: userId,
      sectionSlug: { in: ENGINEERING_SLUGS },
    };

    const [agreements, offers, payments] = await Promise.all([
      category === 'all' || category === 'agreement'
        ? this.prisma.transactionAgreement.findMany({
            where: { transaction: txScope },
            orderBy: { updatedAt: 'desc' },
            take: 50,
            include: {
              transaction: {
                select: {
                  id: true,
                  listingId: true,
                  sellerAccountId: true,
                },
              },
            },
          })
        : Promise.resolve([]),
      category === 'all' || category === 'quote'
        ? this.prisma.offer.findMany({
            where: {
              buyerUserId: userId,
              transaction: { sectionSlug: { in: ENGINEERING_SLUGS } },
            },
            orderBy: { updatedAt: 'desc' },
            take: 50,
            select: {
              id: true,
              transactionId: true,
              status: true,
              totalAmount: true,
              currency: true,
              createdAt: true,
              updatedAt: true,
              sellerAccount: { select: { displayName: true } },
            },
          })
        : Promise.resolve([]),
      category === 'all' || category === 'payment'
        ? this.prisma.transactionPaymentIntent.findMany({
            where: { transaction: txScope },
            orderBy: { updatedAt: 'desc' },
            take: 50,
            select: {
              id: true,
              transactionId: true,
              status: true,
              amount: true,
              currency: true,
              succeededAt: true,
              createdAt: true,
              updatedAt: true,
            },
          })
        : Promise.resolve([]),
    ]);

    let docs = [
      ...agreements.map((a: any) => ({
        id: a.id,
        category: 'agreement' as const,
        transactionId: a.transactionId,
        title: a.transaction?.listing?.title
          ? `اتفاقية: ${a.transaction.listing.title}`
          : `اتفاقية تعامل #${a.transactionId.slice(0, 8)}`,
        providerName: a.transaction?.sellerAccount?.displayName ?? null,
        status: a.status,
        versionNumber: a.currentVersionNumber,
        amount: Number(a.totalAmount),
        currency: a.currency,
        createdAt: a.createdAt,
        updatedAt: a.updatedAt,
      })),
      ...offers.map((o: any) => ({
        id: o.id,
        category: 'quote' as const,
        transactionId: o.transactionId,
        title: `عرض سعر #${o.id.slice(0, 8)}`,
        providerName: o.sellerAccount?.displayName ?? null,
        status: o.status,
        versionNumber: 1,
        amount: Number(o.totalAmount),
        currency: o.currency,
        createdAt: o.createdAt,
        updatedAt: o.updatedAt,
      })),
      ...payments.map((p: any) => ({
        id: p.id,
        category: 'payment' as const,
        transactionId: p.transactionId,
        title: `إيصال دفع #${p.id.slice(0, 8)}`,
        providerName: null,
        status: p.status,
        versionNumber: 1,
        amount: Number(p.amount),
        currency: p.currency,
        createdAt: p.createdAt,
        updatedAt: p.updatedAt,
      })),
    ];

    if (search) {
      docs = docs.filter(
        (d) =>
          d.title.toLowerCase().includes(search) ||
          (d.providerName ?? '').toLowerCase().includes(search) ||
          d.status.toLowerCase().includes(search),
      );
    }

    docs.sort(
      (a, b) =>
        new Date(b.updatedAt).getTime() - new Date(a.updatedAt).getTime(),
    );

    const total = docs.length;
    const start = (page - 1) * limit;
    const items = docs.slice(start, start + limit);

    return {
      sectionSlug: ENGINEERING_SECTION_SLUG,
      items,
      meta: { page, limit, total, hasMore: start + items.length < total },
    };
  }

  // =========================================================================
  // 3. ENGINEERING COMPARISON (SERVICES / PROVIDERS / SAME-REQUEST OFFERS)
  // =========================================================================

  async compareItems(userId: string, dto: EngineeringCompareDto) {
    const uniqueIds = Array.from(new Set(dto.ids));
    if (uniqueIds.length < 2) {
      throw new BadRequestException(
        'At least 2 distinct items are required for comparison',
      );
    }

    if (dto.targetType === 'services') {
      const listings = await this.prisma.listing.findMany({
        where: {
          id: { in: uniqueIds },
          publicationStatus: 'published',
          isAdminSuspended: false,
          deletedAt: null,
        },
        select: {
          id: true,
          title: true,
          price: true,
          currency: true,
          governorateName: true,
          cityName: true,
          category: {
            select: {
              slug: true,
              nameAr: true,
              nameEn: true,
              parent: { select: { slug: true } },
            },
          },
          account: {
            select: {
              id: true,
              displayName: true,
              accountType: true,
              verificationStatus: true,
            },
          },
        },
      });

      const invalid = listings.some(
        (l: any) =>
          !this.isEngineeringSlug(l.category?.slug) &&
          !this.isEngineeringSlug(l.category?.parent?.slug),
      );
      if (invalid || listings.length < 2) {
        throw new BadRequestException(
          'All compared services must be published Engineering Services listings',
        );
      }

      return {
        targetType: 'services',
        sectionSlug: ENGINEERING_SECTION_SLUG,
        items: listings.map((l: any) => ({
          id: l.id,
          title: l.title,
          price: Number(l.price),
          currency: l.currency,
          specialty: l.category?.nameAr ?? l.category?.nameEn ?? null,
          location: [l.governorateName, l.cityName].filter(Boolean).join(' - '),
          providerName: l.account?.displayName ?? null,
          providerType: l.account?.accountType ?? null,
          verificationStatus: l.account?.verificationStatus ?? null,
        })),
      };
    }

    if (dto.targetType === 'providers') {
      const accounts = await this.prisma.account.findMany({
        where: {
          id: { in: uniqueIds },
          isActive: true,
          sectionMemberships: {
            some: {
              status: 'APPROVED',
              section: { slug: { in: ENGINEERING_SLUGS } },
            },
          },
        },
        select: {
          id: true,
          displayName: true,
          accountType: true,
          verificationStatus: true,
          logoUrl: true,
          _count: { select: { listings: true } },
        },
      });

      if (accounts.length < 2) {
        throw new BadRequestException(
          'At least 2 approved Engineering Services providers are required',
        );
      }

      return {
        targetType: 'providers',
        sectionSlug: ENGINEERING_SECTION_SLUG,
        items: accounts.map((a: any) => ({
          id: a.id,
          displayName: a.displayName,
          accountType: a.accountType,
          verificationStatus: a.verificationStatus,
          logoUrl: a.logoUrl,
          publishedServicesCount: a._count?.listings ?? 0,
        })),
      };
    }

    // Offers comparison — strictly owned by userId & belonging to the SAME buyerRequestId
    const offers = await this.prisma.offer.findMany({
      where: {
        id: { in: uniqueIds },
        buyerUserId: userId,
      },
      select: {
        id: true,
        buyerRequestId: true,
        transactionId: true,
        status: true,
        totalAmount: true,
        currency: true,
        notes: true,
        sellerAccount: {
          select: { id: true, displayName: true, verificationStatus: true },
        },
      },
    });

    if (offers.length < 2) {
      throw new ForbiddenException(
        'Cannot compare offers you do not own or that do not exist',
      );
    }

    const requestIds = new Set(offers.map((o: any) => o.buyerRequestId));
    if (requestIds.size > 1) {
      throw new BadRequestException(
        'Offers can only be compared when they belong to the same engineering request',
      );
    }

    return {
      targetType: 'offers',
      sectionSlug: ENGINEERING_SECTION_SLUG,
      items: offers.map((o: any) => ({
        id: o.id,
        buyerRequestId: o.buyerRequestId,
        transactionId: o.transactionId,
        status: o.status,
        totalAmount: Number(o.totalAmount),
        currency: o.currency,
        notes: o.notes,
        providerName: o.sellerAccount?.displayName ?? null,
        verificationStatus: o.sellerAccount?.verificationStatus ?? null,
      })),
    };
  }

  // =========================================================================
  // 4. ENGINEERING REVIEWS & RATINGS (REUSES ListingReview)
  // =========================================================================

  async listBuyerReviews(userId: string) {
    const [submitted, completedTxs] = await Promise.all([
      this.prisma.listingReview.findMany({
        where: {
          reviewerUserId: userId,
          deletedAt: null,
          listing: {
            category: {
              OR: [
                { slug: { in: ENGINEERING_SLUGS } },
                { parent: { slug: { in: ENGINEERING_SLUGS } } },
              ],
            },
          },
        },
        orderBy: { createdAt: 'desc' },
        take: 50,
        include: {
          listing: {
            select: {
              id: true,
              title: true,
              account: { select: { id: true, displayName: true } },
            },
          },
        },
      }),
      this.prisma.commerceTransaction.findMany({
        where: {
          buyerUserId: userId,
          sectionSlug: { in: ENGINEERING_SLUGS },
          listingId: { not: null },
          OR: [
            { currentStatus: { in: ['COMPLETED', 'CLOSED', 'DONE'] } },
            { completedAt: { not: null } },
          ],
        },
        orderBy: { completedAt: 'desc' },
        take: 50,
        select: {
          id: true,
          listingId: true,
          sellerAccountId: true,
          completedAt: true,
        },
      }),
    ]);

    const reviewedListingIds = new Set(submitted.map((r: any) => r.listingId));
    const pending = completedTxs
      .filter((tx: any) => tx.listingId && !reviewedListingIds.has(tx.listingId))
      .map((tx: any) => ({
        transactionId: tx.id,
        listingId: tx.listingId,
        sellerAccountId: tx.sellerAccountId,
        completedAt: tx.completedAt,
      }));

    return {
      sectionSlug: ENGINEERING_SECTION_SLUG,
      submitted: submitted.map((r: any) => ({
        id: r.id,
        listingId: r.listingId,
        serviceTitle: r.listing?.title ?? null,
        providerName: r.listing?.account?.displayName ?? null,
        rating: r.rating,
        comment: r.comment,
        sellerReply: r.sellerReply,
        createdAt: r.createdAt,
      })),
      pending,
    };
  }

  async submitBuyerReview(userId: string, dto: SubmitEngineeringReviewDto) {
    const tx = await this.prisma.commerceTransaction.findFirst({
      where: { id: dto.transactionId },
      select: {
        id: true,
        buyerUserId: true,
        sectionSlug: true,
        currentStatus: true,
        completedAt: true,
        listingId: true,
      },
    });

    if (!tx) {
      throw new NotFoundException('Transaction not found');
    }

    if (tx.buyerUserId !== userId) {
      throw new ForbiddenException(
        'Only the buyer who owns this transaction can submit a review',
      );
    }

    if (!this.isEngineeringSlug(tx.sectionSlug)) {
      throw new BadRequestException(
        'Transaction does not belong to Engineering Services',
      );
    }

    const isCompleted =
      tx.completedAt !== null ||
      ['COMPLETED', 'CLOSED', 'DONE'].includes(
        (tx.currentStatus ?? '').toUpperCase(),
      );

    if (!isCompleted) {
      throw new BadRequestException(
        'Reviews can only be submitted after the transaction is completed',
      );
    }

    if (!tx.listingId) {
      throw new BadRequestException(
        'Transaction is not linked to a reviewable engineering service listing',
      );
    }

    const existing = await this.prisma.listingReview.findUnique({
      where: {
        uq_listing_reviews_listing_reviewer: {
          listingId: tx.listingId,
          reviewerUserId: userId,
        },
      },
    });

    if (existing) {
      throw new ConflictException(
        'You have already submitted a review for this engineering service',
      );
    }

    return this.prisma.listingReview.create({
      data: {
        listingId: tx.listingId,
        reviewerUserId: userId,
        eligibilitySource: 'commerce_transaction',
        rating: dto.rating,
        comment: dto.comment?.trim() || null,
      },
    });
  }
}
