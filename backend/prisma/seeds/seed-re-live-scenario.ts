import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

const BUYER_PHONE = '+201012732095';
const SELLER_PHONE = '+201223070571';

async function main() {
  const buyer = await prisma.user.findFirst({ where: { phone: BUYER_PHONE } });
  const seller = await prisma.user.findFirst({ where: { phone: SELLER_PHONE } });

  if (!buyer || !seller) {
    throw new Error('Buyer or Seller account not found in PostgreSQL.');
  }

  const sellerAccount = await prisma.account.findFirst({
    where: { ownerUserId: seller.id },
  });
  if (!sellerAccount) {
    throw new Error('Seller Account not found for user ' + seller.phone);
  }

  const reCategory = await prisma.category.findFirst({
    where: { slug: 'real-estate' },
  });
  if (!reCategory) {
    throw new Error('Category real-estate not found.');
  }

  const area = await prisma.area.findFirst();
  if (!area) {
    throw new Error('No area found in database.');
  }

  const sampleMedia = await prisma.listingMedia.findMany({
    where: { mediaType: 'image', storageKey: { contains: 'apartments' } },
    take: 5,
    select: { storageKey: true, publicUrl: true },
  });
  const mediaItems =
    sampleMedia.length > 0
      ? sampleMedia
      : [
          {
            storageKey: 'demo/images/apartments-for-rent/397e3051_1.jpg',
            publicUrl: '/media/demo/images/apartments-for-rent/397e3051_1.jpg',
          },
        ];

  // Ensure 12 diverse real-estate listings owned by seller (idempotent by title)
  const listingsSpec = [
    {
      title: '[TEST] شقة فاخرة للبيع - الحي السابع مدينة نصر',
      listingKind: 'sale',
      price: 4200000,
      lat: 30.052,
      lng: 31.334,
      attributes: { area_sqm: 185, rooms: 3, bathrooms: 2, type: 'apartment' },
    },
    {
      title: '[TEST] شقة مودرن للإيجار - التجمع الخامس',
      listingKind: 'rent',
      price: 18500,
      lat: 30.012,
      lng: 31.428,
      attributes: { area_sqm: 150, rooms: 2, bathrooms: 2, type: 'apartment' },
    },
    {
      title: '[TEST] فيلا مستقلة للبيع - الشيخ زايد',
      listingKind: 'sale',
      price: 14500000,
      lat: 30.048,
      lng: 30.985,
      attributes: { area_sqm: 420, rooms: 5, bathrooms: 4, type: 'villa' },
    },
    {
      title: '[TEST] محل تجاري للبيع - المعادي دجلة',
      listingKind: 'sale',
      price: 6800000,
      lat: 29.959,
      lng: 31.282,
      attributes: { area_sqm: 95, type: 'commercial' },
    },
  ];

  const createdListings: { id: string; title: string }[] = [];

  for (let i = 0; i < listingsSpec.length; i++) {
    const spec = listingsSpec[i];
    let listing = await prisma.listing.findFirst({
      where: { accountId: sellerAccount.id, title: spec.title },
    });

    if (!listing) {
      listing = await prisma.listing.create({
        data: {
          accountId: sellerAccount.id,
          categoryId: reCategory.id,
          areaId: area.id,
          title: spec.title,
          description: `إعلان اختبار حي متكامل بين المشتري ${BUYER_PHONE} والبائع ${SELLER_PHONE}.`,
          price: spec.price,
          currency: 'EGP',
          listingKind: spec.listingKind,
          moderationStatus: 'approved',
          publicationStatus: 'published',
          availabilityStatus: 'available',
          latitude: spec.lat,
          longitude: spec.lng,
          attributes: spec.attributes,
          isDemo: true,
          approvedAt: new Date(),
          expiresAt: new Date(Date.now() + 90 * 24 * 60 * 60 * 1000),
          media: {
            create: [
              {
                storageKey: mediaItems[i % mediaItems.length].storageKey,
                publicUrl: mediaItems[i % mediaItems.length].publicUrl,
                mediaType: 'image',
                sortOrder: 0,
                processingStatus: 'ready',
              },
            ],
          },
        },
      });

      await prisma.$executeRaw`
        UPDATE listings
        SET physical_location = ST_SetSRID(ST_MakePoint(${spec.lng}, ${spec.lat}), 4326),
            display_location = ST_SetSRID(ST_MakePoint(${spec.lng}, ${spec.lat}), 4326)
        WHERE id = ${listing.id}::uuid
      `;
    }
    createdListings.push({ id: listing.id, title: listing.title });
  }

  // All seller listings (for Phase 2 rich interactions)
  const allSellerListings = await prisma.listing.findMany({
    where: { accountId: sellerAccount.id },
    select: { id: true, title: true, listingKind: true },
    orderBy: { createdAt: 'desc' },
    take: 12,
  });

  // 1. Favorites: up to 10 (idempotent)
  for (const item of allSellerListings.slice(0, 10)) {
    await prisma.favorite.upsert({
      where: { uq_user_favorite: { userId: buyer.id, listingId: item.id } },
      update: {},
      create: { userId: buyer.id, listingId: item.id },
    });
  }

  // 2. View events: 30 spread across listings and dates (idempotent)
  const viewerHash = `buyer-${buyer.id.slice(0, 12)}`;
  let viewsCreated = 0;
  for (let dayOffset = 0; dayOffset < 5; dayOffset++) {
    const viewDay = new Date();
    viewDay.setUTCHours(0, 0, 0, 0);
    viewDay.setUTCDate(viewDay.getUTCDate() - dayOffset);
    for (const item of allSellerListings.slice(0, 6)) {
      await prisma.listingViewEvent.upsert({
        where: {
          uq_listing_view_daily_viewer: {
            listingId: item.id,
            viewerHash,
            viewDay,
          },
        },
        update: {},
        create: {
          listingId: item.id,
          viewerHash,
          viewDay,
        },
      });
      viewsCreated++;
    }
  }

  // 3. Conversations & messages across top 3 listings (idempotent)
  const convIds: string[] = [];
  for (let idx = 0; idx < Math.min(3, allSellerListings.length); idx++) {
    const targetListing = allSellerListings[idx];
    let conv = await prisma.conversation.findFirst({
      where: {
        listingId: targetListing.id,
        buyerUserId: buyer.id,
        sellerAccountId: sellerAccount.id,
      },
    });
    if (!conv) {
      conv = await prisma.conversation.create({
        data: {
          listingId: targetListing.id,
          buyerUserId: buyer.id,
          sellerAccountId: sellerAccount.id,
        },
      });
      await prisma.message.createMany({
        data: [
          {
            conversationId: conv.id,
            senderUserId: buyer.id,
            body: `السلام عليكم، أستفسر عن ${targetListing.title}، هل متاح للمعاينة؟`,
          },
          {
            conversationId: conv.id,
            senderUserId: seller.id,
            body: 'وعليكم السلام، نعم متاح، ما الموعد المناسب لحضرتك؟',
          },
        ],
      });
    }
    convIds.push(conv.id);
  }

  // 4. Viewing bookings with different statuses (idempotent by reference)
  const bookingSpecs = [
    { ref: 'DL-TEST-2001', daysAhead: 2, time: '14:00', status: 'pending' },
    { ref: 'DL-TEST-2002', daysAhead: 3, time: '16:30', status: 'confirmed' },
    { ref: 'DL-TEST-2003', daysAhead: -1, time: '12:00', status: 'completed' },
  ];
  for (let i = 0; i < bookingSpecs.length; i++) {
    const spec = bookingSpecs[i];
    const listing = allSellerListings[i % allSellerListings.length];
    const scheduled = new Date();
    scheduled.setUTCDate(scheduled.getUTCDate() + spec.daysAhead);
    scheduled.setUTCHours(12, 0, 0, 0);
    await prisma.booking.upsert({
      where: { reference: spec.ref },
      update: {},
      create: {
        reference: spec.ref,
        userId: buyer.id,
        listingId: listing.id,
        providerAccountId: sellerAccount.id,
        categoryId: reCategory.id,
        bookingType: 'property_viewing',
        scheduledDate: scheduled,
        scheduledTime: spec.time,
        scheduledAt: scheduled,
        location: listing.title,
        status: spec.status,
      },
    });
  }

  console.log(
    JSON.stringify(
      {
        status: 'OK',
        buyer: { id: buyer.id, phone: buyer.phone },
        seller: { id: seller.id, phone: seller.phone, accountId: sellerAccount.id },
        scenarioListings: createdListings.length,
        totalSellerListings: await prisma.listing.count({
          where: { accountId: sellerAccount.id },
        }),
        favoritesCount: await prisma.favorite.count({
          where: { userId: buyer.id, listing: { accountId: sellerAccount.id } },
        }),
        viewsUpserted: viewsCreated,
        conversations: convIds.length,
        bookingsCount: await prisma.booking.count({
          where: { userId: buyer.id, providerAccountId: sellerAccount.id },
        }),
      },
      null,
      2,
    ),
  );
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(() => prisma.$disconnect());
