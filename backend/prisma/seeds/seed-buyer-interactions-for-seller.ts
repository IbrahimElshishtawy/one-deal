import { PrismaClient, PurchaseRequestStatus } from '@prisma/client';

const prisma = new PrismaClient();

const CHAT_THREADS = [
  [
    { fromBuyer: true, text: 'السلام عليكم، هل الفيلا ما زالت متاحة للمعاينة اليوم؟' },
    { fromBuyer: false, text: 'وعليكم السلام، أيوه متاحة وفيه معاينة مفتوحة النهاردة الساعة 7:30 مساءً.' },
    { fromBuyer: true, text: 'ممتاز، حجزت مقعد في المعاينة وهكون موجود في الموعد إن شاء الله.' },
  ],
  [
    { fromBuyer: true, text: 'مساء الخير، هل السعر قابل للتفاوض في حالة الكاش؟' },
    { fromBuyer: false, text: 'مساء النور، فيه مرونة بسيطة للجادين بعد المعاينة مباشرة.' },
    { fromBuyer: true, text: 'تمام، هل متاح معاينة فيديو النهاردة الساعة 8؟' },
  ],
  [
    { fromBuyer: true, text: 'أهلاً، هل الشقة المفروشة تشمل التكييفات والمطبخ بالكامل؟' },
    { fromBuyer: false, text: 'أهلاً بك، نعم مفروشة بالكامل بأجهزة حديثة والتسليم فوري.' },
    { fromBuyer: true, text: 'ممكن نعاين بكرة الساعة 2 ظهراً ونخلص العقد؟' },
  ],
  [
    { fromBuyer: true, text: 'هل يوجد جراج خاص وحصة في الأرض لشقة روكسي؟' },
    { fromBuyer: false, text: 'نعم، حصة مسجلة في الأرض وباكية جراج خاصة.' },
    { fromBuyer: true, text: 'رائع جداً، هحضر الجولة الافتراضية وبعتلك طلب حجز مبدئي.' },
  ],
  [
    { fromBuyer: true, text: 'السلام عليكم، بخصوص المقر الإداري بالدقي هل الرخصة إداري كاملة؟' },
    { fromBuyer: false, text: 'وعليكم السلام، مرخص إداري بالكامل وجاهز لاستخراج السجل التجاري.' },
    { fromBuyer: true, text: 'تمام جداً، سنتقابل في المعاينة لمراجعة الأوراق.' },
  ],
  [
    { fromBuyer: true, text: 'لو سمحت هل شقة المنشية ترى البحر مباشرة من الريسبشن؟' },
    { fromBuyer: false, text: 'نعم إطلالة مفتوحة مباشرة على الكورنيش، وهتشوفها في البث المباشر.' },
  ],
];

async function main() {
  const seller = await prisma.user.findFirst({
    where: { phone: { contains: '1223070571' } },
    include: { ownedAccounts: true },
  });
  if (!seller || seller.ownedAccounts.length === 0) {
    throw new Error('Seller 01223070571 not found');
  }
  const account = seller.ownedAccounts[0];

  const listings = await prisma.listing.findMany({
    where: { accountId: account.id, deletedAt: null },
    orderBy: { createdAt: 'desc' },
    take: 8,
  });

  const viewings = await prisma.propertyViewing.findMany({
    where: { sellerAccountId: account.id, status: 'SCHEDULED' },
    orderBy: { startsAt: 'asc' },
    take: 8,
  });

  const buyers = await prisma.user.findMany({
    where: {
      phone: { not: { contains: '1223070571' } },
      isActive: true,
      deletedAt: null,
    },
    take: 8,
  });

  if (listings.length === 0 || buyers.length === 0) {
    throw new Error('Missing listings or buyer accounts');
  }

  let viewingBookingsCreated = 0;
  let conversationsCreated = 0;
  let messagesCreated = 0;
  let purchaseRequestsCreated = 0;
  let dealsCreated = 0;
  let favoritesCreated = 0;

  // 1. Book seats in the seller's live property viewings (2 buyers per viewing on first 6 viewings)
  for (let i = 0; i < Math.min(viewings.length, 6); i++) {
    const viewing = viewings[i];
    const assignedBuyers = [buyers[i % buyers.length], buyers[(i + 1) % buyers.length]];

    for (const buyer of assignedBuyers) {
      const existing = await prisma.propertyViewingBooking.findUnique({
        where: {
          uq_property_viewing_booking_user: {
            viewingId: viewing.id,
            userId: buyer.id,
          },
        },
      });
      if (!existing && viewing.availableSlots > 0) {
        await prisma.propertyViewingBooking.create({
          data: {
            viewingId: viewing.id,
            userId: buyer.id,
            status: 'CONFIRMED',
            notes: `مهتم جداً بالعقار وسأحضر المعاينة في الموعد (${buyer.phone})`,
          },
        });
        await prisma.propertyViewing.update({
          where: { id: viewing.id },
          data: { availableSlots: { decrement: 1 } },
        });
        viewing.availableSlots -= 1;
        viewingBookingsCreated++;
      }
    }
  }

  // 2. Create real buyer <-> seller conversations & messages on 6 properties
  const createdConversations: Array<{ id: string; listing: typeof listings[0]; buyer: typeof buyers[0] }> = [];
  for (let i = 0; i < Math.min(listings.length, CHAT_THREADS.length); i++) {
    const listing = listings[i];
    const buyer = buyers[i % buyers.length];
    const thread = CHAT_THREADS[i];

    let conv = await prisma.conversation.findUnique({
      where: {
        uq_conversation_pair: {
          listingId: listing.id,
          buyerUserId: buyer.id,
        },
      },
    });

    if (!conv) {
      const lastMsg = thread[thread.length - 1];
      conv = await prisma.conversation.create({
        data: {
          listingId: listing.id,
          buyerUserId: buyer.id,
          sellerAccountId: account.id,
          status: 'open',
          lastMessageText: lastMsg.text,
          lastMessageAt: new Date(Date.now() - (i * 15 + 3) * 60_000),
        },
      });
      conversationsCreated++;

      for (let m = 0; m < thread.length; m++) {
        const msg = thread[m];
        await prisma.message.create({
          data: {
            conversationId: conv.id,
            senderUserId: msg.fromBuyer ? buyer.id : seller.id,
            body: msg.text,
            status: m === thread.length - 1 && msg.fromBuyer ? 'delivered' : 'read',
            sentAt: new Date(Date.now() - ((i * 15) + (thread.length - m) * 4) * 60_000),
          },
        });
        messagesCreated++;
      }
    }
    createdConversations.push({ id: conv.id, listing, buyer });
  }

  // 3. Create ongoing Purchase Requests (PENDING_SELLER & CONFIRMED)
  const prStatuses: PurchaseRequestStatus[] = [
    PurchaseRequestStatus.PENDING_SELLER,
    PurchaseRequestStatus.PENDING_SELLER,
    PurchaseRequestStatus.CONFIRMED,
    PurchaseRequestStatus.PENDING_SELLER,
  ];
  for (let i = 0; i < Math.min(listings.length, 4); i++) {
    const listing = listings[i];
    const buyer = buyers[(i + 2) % buyers.length];
    const idempotencyKey = `seed-pr-${listing.id.slice(0, 8)}-${buyer.id.slice(0, 8)}`;

    const existingPr = await prisma.purchaseRequest.findUnique({
      where: {
        uq_purchase_request_buyer_idempotency: {
          buyerUserId: buyer.id,
          idempotencyKey,
        },
      },
    });
    if (!existingPr) {
      await prisma.purchaseRequest.create({
        data: {
          reference: `PR-20261208-${String(1001 + i)}`,
          listingId: listing.id,
          buyerUserId: buyer.id,
          sellerAccountId: account.id,
          quantity: 1,
          unitPrice: listing.price,
          totalAmount: listing.price,
          currency: listing.currency,
          status: prStatuses[i],
          idempotencyKey,
          buyerNotes: 'جاهز لإتمام الحجز والمعاينة الرسمية هذا الأسبوع.',
          confirmedAt: prStatuses[i] === PurchaseRequestStatus.CONFIRMED ? new Date() : null,
        },
      });
      purchaseRequestsCreated++;
    }
  }

  // 4. Create ongoing Seller CRM Deals
  const dealStatuses = ['NEGOTIATING', 'CONTACTED', 'AGREED', 'NEW_INQUIRY', 'NEGOTIATING'];
  for (let i = 0; i < Math.min(createdConversations.length, 5); i++) {
    const { id: conversationId, listing, buyer } = createdConversations[i];
    const existingDeal = await prisma.sellerDeal.findFirst({
      where: { sellerAccountId: account.id, listingId: listing.id, customerUserId: buyer.id },
    });
    if (!existingDeal) {
      await prisma.sellerDeal.create({
        data: {
          sellerAccountId: account.id,
          createdByUserId: seller.id,
          listingId: listing.id,
          customerUserId: buyer.id,
          customerName: buyer.fullName,
          customerReference: buyer.phone,
          conversationId,
          initialPrice: listing.price,
          agreedPrice: dealStatuses[i] === 'AGREED' ? Number(listing.price) * 0.97 : null,
          currency: listing.currency,
          status: dealStatuses[i],
          notes: 'متابعة جارية مع العميل بعد الاستفسار وحجز المعاينة.',
        },
      });
      dealsCreated++;
    }
  }

  // 5. Add Favorites & bump realistic views/favorites counts
  for (let i = 0; i < listings.length; i++) {
    const listing = listings[i];
    for (let b = 0; b < 3; b++) {
      const buyer = buyers[(i + b) % buyers.length];
      const existingFav = await prisma.favorite.findUnique({
        where: {
          uq_user_favorite: { userId: buyer.id, listingId: listing.id },
        },
      });
      if (!existingFav) {
        await prisma.favorite.create({
          data: { userId: buyer.id, listingId: listing.id },
        });
        favoritesCreated++;
      }
    }
    await prisma.listing.update({
      where: { id: listing.id },
      data: {
        viewsCount: { increment: 45 + i * 12 },
      },
    });
  }

  // 6. Create unread notifications for seller 01223070571
  const existingNotifs = await prisma.notification.count({
    where: { userId: seller.id, type: 'VIEWING_NEW_BOOKING' },
  });
  if (existingNotifs === 0 && viewings.length > 0) {
    await prisma.notification.createMany({
      data: [
        {
          userId: seller.id,
          type: 'VIEWING_NEW_BOOKING',
          title: 'حجوزات جديدة على معايناتك الحية',
          body: `قام ${viewingBookingsCreated} مشترين بحجز مقاعد في معايناتك القادمة.`,
          payload: { viewingId: viewings[0].id, targetRoute: `/real-estate/live-viewings/${viewings[0].id}` },
          isRead: false,
        },
        {
          userId: seller.id,
          type: 'PURCHASE_REQUEST_NEW',
          title: 'طلبات شراء وحجز جديدة',
          body: `لديك ${purchaseRequestsCreated} طلبات شراء وحجز جارية على عقاراتك.`,
          payload: { targetRoute: '/seller-center' },
          isRead: false,
        },
      ],
    });
  }

  console.log(
    JSON.stringify({
      sellerPhone: seller.phone,
      buyersActivated: buyers.map((b) => b.phone),
      viewingBookingsCreated,
      conversationsCreated,
      messagesCreated,
      purchaseRequestsCreated,
      dealsCreated,
      favoritesCreated,
    }, null, 2),
  );
}

main()
  .catch((err) => {
    console.error(err);
    process.exit(1);
  })
  .finally(() => prisma.$disconnect());
