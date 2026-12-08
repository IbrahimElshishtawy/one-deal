import { PrismaClient } from '@prisma/client';
import * as crypto from 'crypto';

const prisma = new PrismaClient();

const SELLER_PHONE = '+201223070571';

function daysAgo(days: number, hoursOffset = 0): Date {
  const d = new Date();
  d.setUTCDate(d.getUTCDate() - days);
  d.setUTCHours(10 + hoursOffset, 15, 0, 0);
  return d;
}

function utcDay(daysBack: number): Date {
  const d = new Date();
  d.setUTCHours(0, 0, 0, 0);
  d.setUTCDate(d.getUTCDate() - daysBack);
  return d;
}

async function main() {
  const seller = await prisma.user.findFirst({
    where: { phone: SELLER_PHONE },
    include: {
      ownedAccounts: {
        where: { isActive: true, deletedAt: null },
      },
    },
  });

  if (!seller || seller.ownedAccounts.length === 0) {
    throw new Error(`Seller ${SELLER_PHONE} or active account not found`);
  }

  const account = seller.ownedAccounts[0];

  // Ensure account is approved and active
  if (account.verificationStatus !== 'approved') {
    await prisma.account.update({
      where: { id: account.id },
      data: { verificationStatus: 'approved', isActive: true },
    });
  }

  const listings = await prisma.listing.findMany({
    where: { accountId: account.id, deletedAt: null },
    orderBy: { createdAt: 'asc' },
  });

  if (listings.length === 0) {
    throw new Error(`No listings found for seller ${SELLER_PHONE}`);
  }

  const buyers = await prisma.user.findMany({
    where: {
      phone: {
        in: [
          '+201042222323',
          '+201026534433',
          '+201052547811',
          '+201043159813',
          '+201077772268',
          '+201051257031',
          '+201036213902',
          '+201077724572',
        ],
      },
    },
    orderBy: { phone: 'asc' },
  });

  if (buyers.length === 0) {
    throw new Error('No buyer accounts found');
  }

  // 1. Update realistic viewsCount & contactRevealsCount on all seller listings
  const metricsByIndex = [
    { views: 1240, contacts: 52 },
    { views: 985, contacts: 41 },
    { views: 860, contacts: 36 },
    { views: 745, contacts: 29 },
    { views: 620, contacts: 24 },
    { views: 510, contacts: 19 },
    { views: 430, contacts: 17 },
    { views: 345, contacts: 14 },
  ];

  for (let i = 0; i < listings.length; i++) {
    const listing = listings[i];
    const target = metricsByIndex[i % metricsByIndex.length];
    await prisma.listing.update({
      where: { id: listing.id },
      data: {
        viewsCount: Math.max(listing.viewsCount, target.views),
        contactRevealsCount: Math.max(listing.contactRevealsCount, target.contacts),
      },
    });
  }

  // 2. Seed deduplicated ListingViewEvent rows over last 14 days for real 7d/30d charts
  let viewEventsCreated = 0;
  for (let i = 0; i < listings.length; i++) {
    const listing = listings[i];
    const baseDaily = Math.max(3, 10 - i);
    for (let dayBack = 0; dayBack < 14; dayBack++) {
      const dayDate = utcDay(dayBack);
      // Higher traffic in last 7 days
      const countForDay =
        dayBack < 7
          ? baseDaily + ((dayBack + i) % 4)
          : Math.max(2, Math.floor(baseDaily / 2));

      for (let v = 0; v < countForDay; v++) {
        const viewerHash = crypto
          .createHash('sha256')
          .update(`seed-viewer-${listing.id}-${dayBack}-${v}`)
          .digest('hex');

        try {
          await prisma.listingViewEvent.upsert({
            where: {
              uq_listing_view_daily_viewer: {
                listingId: listing.id,
                viewerHash,
                viewDay: dayDate,
              },
            },
            update: {},
            create: {
              listingId: listing.id,
              viewerHash,
              viewDay: dayDate,
              viewedAt: daysAgo(dayBack, v % 8),
            },
          });
          viewEventsCreated++;
        } catch {
          // Ignore duplicate constraint race
        }
      }
    }
  }

  // 3. Seed ListingModerationHistory for each listing if missing
  let modHistoryCreated = 0;
  for (let i = 0; i < listings.length; i++) {
    const listing = listings[i];
    const existingCount = await prisma.listingModerationHistory.count({
      where: { listingId: listing.id },
    });
    if (existingCount === 0) {
      await prisma.listingModerationHistory.createMany({
        data: [
          {
            listingId: listing.id,
            decision: 'SUBMITTED',
            previousStatus: 'draft',
            newStatus: 'pending',
            adminNotes: 'تم إرسال الإعلان للمراجعة',
            createdAt: daysAgo(12 - (i % 5), 0),
          },
          {
            listingId: listing.id,
            decision: 'APPROVED',
            previousStatus: 'pending',
            newStatus: 'approved',
            adminNotes: 'إعلان مستوفي الشروط والمستندات والصور بجودة ممتازة',
            createdAt: daysAgo(12 - (i % 5), 2),
          },
        ],
      });
      modHistoryCreated += 2;
    }
  }

  // 4. Seed real Booking records (used by Dashboard pendingInquiries, Interactions, Analytics)
  const bookingSpecs = [
    {
      ref: 'BK-0122-001',
      listingIdx: 0,
      buyerIdx: 0,
      status: 'pending',
      daysBack: 0,
      schedDaysAhead: 2,
      time: '14:00',
      notes: 'طلب معاينة ميدانية للفيلا مع العائلة',
    },
    {
      ref: 'BK-0122-002',
      listingIdx: 1,
      buyerIdx: 1,
      status: 'pending',
      daysBack: 1,
      schedDaysAhead: 3,
      time: '16:30',
      notes: 'مهتم بالتعاقد الفوري بعد المعاينة',
    },
    {
      ref: 'BK-0122-003',
      listingIdx: 2,
      buyerIdx: 2,
      status: 'pending',
      daysBack: 2,
      schedDaysAhead: 1,
      time: '12:00',
      notes: 'استفسار عن تفاصيل التشطيب ومساحة التراس',
    },
    {
      ref: 'BK-0122-004',
      listingIdx: 3,
      buyerIdx: 3,
      status: 'confirmed',
      daysBack: 3,
      schedDaysAhead: 4,
      time: '15:00',
      notes: 'تم تأكيد الموعد مع المشتري',
    },
    {
      ref: 'BK-0122-005',
      listingIdx: 4,
      buyerIdx: 4,
      status: 'confirmed',
      daysBack: 5,
      schedDaysAhead: 2,
      time: '11:30',
      notes: 'معاينة وحدة إدارية للتسليم الفوري',
    },
    {
      ref: 'BK-0122-006',
      listingIdx: 5,
      buyerIdx: 5,
      status: 'completed',
      daysBack: 7,
      schedDaysAhead: -1,
      time: '13:00',
      notes: 'تمت المعاينة بنجاح والمشتري أبدى موافقة مبدئية',
    },
  ];

  let bookingsCreated = 0;
  for (const spec of bookingSpecs) {
    const existing = await prisma.booking.findUnique({
      where: { reference: spec.ref },
    });
    if (!existing) {
      const listing = listings[spec.listingIdx % listings.length];
      const buyer = buyers[spec.buyerIdx % buyers.length];
      const scheduledAt = new Date();
      scheduledAt.setUTCDate(scheduledAt.getUTCDate() + spec.schedDaysAhead);
      scheduledAt.setUTCHours(14, 0, 0, 0);

      await prisma.booking.create({
        data: {
          reference: spec.ref,
          userId: buyer.id,
          listingId: listing.id,
          providerAccountId: account.id,
          categoryId: listing.categoryId,
          bookingType: 'property_viewing',
          scheduledDate: scheduledAt,
          scheduledTime: spec.time,
          scheduledAt,
          governorateName: 'القاهرة',
          cityName: 'القاهرة الجديدة',
          notes: spec.notes,
          status: spec.status,
          confirmedAt:
            spec.status === 'confirmed' || spec.status === 'completed'
              ? daysAgo(spec.daysBack, 1)
              : null,
          completedAt:
            spec.status === 'completed' ? daysAgo(1, 3) : null,
          createdAt: daysAgo(spec.daysBack, 0),
        },
      });
      bookingsCreated++;
    }
  }

  // 5. Add COMPLETED SellerDeals and spread existing SellerDeals across last 10 days
  const completedDealsSpecs = [
    {
      listingIdx: 0,
      buyerIdx: 5,
      agreedMultiplier: 0.96,
      daysBack: 2,
      notes: 'تم توقيع العقد واستلام مقدم التعاقد بالكامل — صفقة مكتملة بنجاح',
    },
    {
      listingIdx: 2,
      buyerIdx: 6,
      agreedMultiplier: 0.98,
      daysBack: 5,
      notes: 'تم إتمام البيع وتسليم المفاتيح والتوكيل الرسمي',
    },
    {
      listingIdx: 4,
      buyerIdx: 7,
      agreedMultiplier: 0.95,
      daysBack: 8,
      notes: 'صفقة كاش مكتملة بعد المعاينة المباشرة',
    },
  ];

  let completedDealsCreated = 0;
  for (const spec of completedDealsSpecs) {
    const listing = listings[spec.listingIdx % listings.length];
    const buyer = buyers[spec.buyerIdx % buyers.length];
    const existing = await prisma.sellerDeal.findFirst({
      where: {
        sellerAccountId: account.id,
        listingId: listing.id,
        customerUserId: buyer.id,
        status: 'COMPLETED',
      },
    });
    if (!existing) {
      const initialPrice = Number(listing.price);
      const agreedPrice = Math.round(initialPrice * spec.agreedMultiplier);
      await prisma.sellerDeal.create({
        data: {
          sellerAccountId: account.id,
          createdByUserId: seller.id,
          listingId: listing.id,
          customerUserId: buyer.id,
          customerName: buyer.fullName || buyer.phone || 'عميل',
          customerReference: buyer.phone,
          initialPrice,
          agreedPrice,
          currency: listing.currency,
          status: 'COMPLETED',
          sellerReportedOnly: true,
          notes: spec.notes,
          completedAt: daysAgo(spec.daysBack, 4),
          createdAt: daysAgo(spec.daysBack, 0),
        },
      });
      completedDealsCreated++;
    }
  }

  // Spread existing non-completed deals across last 6 days for rich Analytics dailySeries
  const allDeals = await prisma.sellerDeal.findMany({
    where: { sellerAccountId: account.id },
    orderBy: { createdAt: 'asc' },
  });
  for (let i = 0; i < allDeals.length; i++) {
    const deal = allDeals[i];
    if (deal.status !== 'COMPLETED') {
      await prisma.sellerDeal.update({
        where: { id: deal.id },
        data: {
          createdAt: daysAgo(i % 6, i % 4),
        },
      });
    }
  }

  // 6. Spread conversations across last 6 days so Analytics dailySeries has multi-day bars
  const conversations = await prisma.conversation.findMany({
    where: { sellerAccountId: account.id },
    orderBy: { createdAt: 'asc' },
  });
  for (let i = 0; i < conversations.length; i++) {
    await prisma.conversation.update({
      where: { id: conversations[i].id },
      data: {
        createdAt: daysAgo(i % 6, i % 3),
      },
    });
  }

  // 7. Compute live summary snapshot identical to SellerCenterService
  const [
    totalViewsAgg,
    favoritesCount,
    totalConversations,
    pendingBookings,
    totalBookings,
    dealsSummary,
  ] = await Promise.all([
    prisma.listing.aggregate({
      where: { accountId: account.id, deletedAt: null },
      _sum: { viewsCount: true, contactRevealsCount: true },
      _count: true,
    }),
    prisma.favorite.count({
      where: { listing: { accountId: account.id, deletedAt: null } },
    }),
    prisma.conversation.count({
      where: { sellerAccountId: account.id },
    }),
    prisma.booking.count({
      where: { providerAccountId: account.id, status: 'pending' },
    }),
    prisma.booking.count({
      where: { providerAccountId: account.id },
    }),
    prisma.sellerDeal.groupBy({
      by: ['status'],
      where: { sellerAccountId: account.id },
      _count: true,
    }),
  ]);

  console.log(
    JSON.stringify(
      {
        sellerPhone: SELLER_PHONE,
        accountId: account.id,
        accountName: account.displayName,
        verificationStatus: 'approved',
        seeded: {
          viewEventsUpserted: viewEventsCreated,
          modHistoryCreated,
          bookingsCreated,
          completedDealsCreated,
        },
        liveDashboardMetrics: {
          totalAds: totalViewsAgg._count,
          totalViews: totalViewsAgg._sum.viewsCount,
          totalContacts: totalViewsAgg._sum.contactRevealsCount,
          totalFavorites: favoritesCount,
          totalConversations,
          totalBookings,
          pendingBookings,
          dealsByStatus: dealsSummary.reduce(
            (acc, row) => ({ ...acc, [row.status]: row._count }),
            {} as Record<string, number>,
          ),
        },
      },
      null,
      2,
    ),
  );
}

main()
  .catch((err) => {
    console.error(err);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
