import { Injectable } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';

@Injectable()
export class RealEstateHubService {
  constructor(private readonly prisma: PrismaService) {}

  async listDevelopers(query: {
    search?: string;
    type?: string;
    verified?: boolean;
    page?: number;
    limit?: number;
  }) {
    const page = Math.max(1, Number(query.page) || 1);
    const limit = Math.min(50, Math.max(1, Number(query.limit) || 20));

    const where: Prisma.AccountWhereInput = {
      isActive: true,
      deletedAt: null,
      ...(query.verified ? { verificationStatus: 'approved' } : {}),
      ...(query.type ? { accountType: query.type } : {}),
      ...(query.search?.trim()
        ? {
            OR: [
              { displayName: { contains: query.search.trim(), mode: 'insensitive' } },
              { bio: { contains: query.search.trim(), mode: 'insensitive' } },
            ],
          }
        : {}),
      listings: {
        some: {
          publicationStatus: 'published',
          deletedAt: null,
        },
      },
    };

    const [accounts, total] = await Promise.all([
      this.prisma.account.findMany({
        where,
        select: {
          id: true,
          ownerUserId: true,
          displayName: true,
          slug: true,
          bio: true,
          logoUrl: true,
          accountType: true,
          sellerType: true,
          verificationStatus: true,
          verificationTier: true,
          _count: {
            select: {
              listings: {
                where: { publicationStatus: 'published', deletedAt: null },
              },
            },
          },
        },
        orderBy: [{ verificationStatus: 'asc' }, { updatedAt: 'desc' }],
        skip: (page - 1) * limit,
        take: limit,
      }),
      this.prisma.account.count({ where }),
    ]);

    const items = accounts.map((a) => ({
      id: a.id,
      sellerId: a.id,
      ownerUserId: a.ownerUserId,
      name: a.displayName,
      slug: a.slug,
      bio: a.bio,
      logoUrl: a.logoUrl,
      accountType: a.accountType,
      isVerified: a.verificationStatus === 'approved',
      verificationTier: a.verificationTier,
      activeListingsCount: a._count.listings,
    }));

    return { items, total, page, limit };
  }

  async listViewedHistory(userId: string, page = 1, limit = 20) {
    const safePage = Math.max(1, Number(page) || 1);
    const safeLimit = Math.min(50, Math.max(1, Number(limit) || 20));

    const favorites = await this.prisma.favorite.findMany({
      where: { userId },
      orderBy: { createdAt: 'desc' },
      skip: (safePage - 1) * safeLimit,
      take: safeLimit,
      include: {
        listing: {
          select: {
            id: true,
            title: true,
            price: true,
            currency: true,
            governorateName: true,
            listingKind: true,
            createdAt: true,
          },
        },
      },
    });

    const items = favorites
      .filter((f) => f.listing != null)
      .map((f) => ({
        id: f.listing!.id,
        listingId: f.listing!.id,
        title: f.listing!.title,
        price: Number(f.listing!.price),
        currency: f.listing!.currency,
        location: f.listing!.governorateName ?? 'مصر',
        listingKind: f.listing!.listingKind,
        viewedAt: f.createdAt.toISOString(),
      }));

    return { items, total: items.length, page: safePage, limit: safeLimit };
  }

  async listMyDocuments(userId: string, category?: string, page = 1, limit = 20) {
    const safePage = Math.max(1, Number(page) || 1);
    const safeLimit = Math.min(50, Math.max(1, Number(limit) || 20));

    const agreements = await this.prisma.transactionAgreement.findMany({
      where: {
        transaction: {
          OR: [{ buyerUserId: userId }],
          sectionSlug: 'real-estate',
        },
      },
      include: {
        transaction: {
          select: {
            id: true,
            listingId: true,
            transactionType: true,
            currentStatus: true,
            createdAt: true,
          },
        },
      },
      orderBy: { updatedAt: 'desc' },
      skip: (safePage - 1) * safeLimit,
      take: safeLimit,
    });

    const items = agreements.map((ag) => ({
      id: ag.id,
      reference: `DOC-${ag.id.slice(0, 6).toUpperCase()}`,
      title: `اتفاقية عقارية (${ag.transaction.transactionType})`,
      category: category || 'contract',
      status: ag.status,
      totalAmount: Number(ag.totalAmount),
      currency: ag.currency,
      transactionId: ag.transactionId,
      listingId: ag.transaction.listingId,
      issuedAt: ag.createdAt.toISOString(),
    }));

    return { items, total: items.length, page: safePage, limit: safeLimit };
  }

  async listMyTransactions(userId: string, status?: string, page = 1, limit = 20) {
    const safePage = Math.max(1, Number(page) || 1);
    const safeLimit = Math.min(50, Math.max(1, Number(limit) || 20));

    const where: Prisma.CommerceTransactionWhereInput = {
      buyerUserId: userId,
      sectionSlug: 'real-estate',
      ...(status ? { currentStatus: status } : {}),
    };

    const [txs, total] = await Promise.all([
      this.prisma.commerceTransaction.findMany({
        where,
        include: {
          agreement: {
            select: { totalAmount: true, currency: true, status: true },
          },
          paymentIntents: {
            orderBy: { createdAt: 'desc' },
            take: 1,
            select: { amount: true, currency: true, status: true },
          },
        },
        orderBy: { updatedAt: 'desc' },
        skip: (safePage - 1) * safeLimit,
        take: safeLimit,
      }),
      this.prisma.commerceTransaction.count({ where }),
    ]);

    let totalPaid = 0;
    let pendingAmount = 0;

    const items = txs.map((t) => {
      const amount = Number(
        t.paymentIntents[0]?.amount ?? t.agreement?.totalAmount ?? 0,
      );
      const currency =
        t.paymentIntents[0]?.currency ?? t.agreement?.currency ?? 'EGP';
      const isCompleted =
        t.currentStatus === 'COMPLETED' || t.completedAt != null;
      if (isCompleted) {
        totalPaid += amount;
      } else if (t.cancelledAt == null) {
        pendingAmount += amount;
      }

      return {
        id: t.id,
        reference: `TRX-${t.id.slice(0, 6).toUpperCase()}`,
        transactionType: t.transactionType,
        status: t.currentStatus,
        amount,
        currency,
        listingId: t.listingId,
        createdAt: t.createdAt.toISOString(),
      };
    });

    return {
      summary: { totalPaid, pendingAmount, currency: 'EGP' },
      items,
      total,
      page: safePage,
      limit: safeLimit,
    };
  }
}
