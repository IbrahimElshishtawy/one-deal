import 'dotenv/config';
import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

const ROOMS = [
  {
    slug: 'living-room',
    nameAr: 'غرفة المعيشة',
    nameEn: 'Living Room',
    descriptionAr: 'ركنات، شاشات سمارت، نجف وإضاءة، وديكورات عصرية لغرفة المعيشة',
    coverImageUrl:
      'https://images.unsplash.com/photo-1555041469-a586c61ea9bc?auto=format&fit=crop&w=800&q=80',
    sortOrder: 1,
  },
  {
    slug: 'bedroom',
    nameAr: 'غرفة النوم',
    nameEn: 'Bedroom',
    descriptionAr: 'مرايا ديكورية، وحدات إضاءة هادئة، وأثاث عصري لغرفة النوم',
    coverImageUrl:
      'https://images.unsplash.com/photo-1616594039964-ae9021a400a0?auto=format&fit=crop&w=800&q=80',
    sortOrder: 2,
  },
  {
    slug: 'kitchen',
    nameAr: 'المطبخ',
    nameEn: 'Kitchen',
    descriptionAr: 'ثلاجات إنفرتر، أجهزة كهربائية أساسية، ومستلزمات المطبخ الحديث',
    coverImageUrl:
      'https://images.unsplash.com/photo-1556911220-bff31c812dba?auto=format&fit=crop&w=800&q=80',
    sortOrder: 3,
  },
  {
    slug: 'bathroom',
    nameAr: 'الحمام',
    nameEn: 'Bathroom',
    descriptionAr: 'مرايا، وحدات تنظيم، وإكسسوارات حمام عصرية',
    coverImageUrl:
      'https://images.unsplash.com/photo-1552321554-5fefe8c9ef14?auto=format&fit=crop&w=800&q=80',
    sortOrder: 4,
  },
  {
    slug: 'home-office',
    nameAr: 'المكتب',
    nameEn: 'Home Office',
    descriptionAr: 'إضاءة مكتبية، شاشات، وتجهيزات مريحة للعمل من المنزل',
    coverImageUrl:
      'https://images.unsplash.com/photo-1518455027359-f3f8164ba6bd?auto=format&fit=crop&w=800&q=80',
    sortOrder: 5,
  },
  {
    slug: 'kids-room',
    nameAr: 'غرفة الأطفال',
    nameEn: 'Kids Room',
    descriptionAr: 'إضاءة آمنة، ديكورات مبهجة، وحلول تنظيم عملية لغرف الأطفال',
    coverImageUrl:
      'https://images.unsplash.com/photo-1519710164239-da123dc03ef4?auto=format&fit=crop&w=800&q=80',
    sortOrder: 6,
  },
];

async function main() {
  const dbUrl = new URL(process.env.DATABASE_URL || '');
  if (dbUrl.hostname !== 'localhost' && dbUrl.hostname !== '127.0.0.1') {
    throw new Error(`Refusing to seed non-local DB host "${dbUrl.hostname}".`);
  }

  const account = await prisma.account.findFirst({
    where: {
      owner: { phone: { in: ['+201223070571', '01223070571'] } },
      deletedAt: null,
    },
    select: { id: true },
  });
  if (!account) {
    throw new Error('Seller account for 01223070571 not found.');
  }

  const listings = await prisma.listing.findMany({
    where: {
      accountId: account.id,
      deletedAt: null,
      category: {
        OR: [
          { slug: 'home-appliances' },
          { parent: { slug: 'home-appliances' } },
        ],
      },
    },
    select: { id: true, title: true, price: true, attributes: true },
  });

  if (listings.length === 0) {
    throw new Error('No home-appliances listings found for seller.');
  }

  // 1. Upsert 6 Room Categories + link relevant listings
  const roomMap = new Map<string, string>();
  for (const r of ROOMS) {
    const room = await prisma.roomCategory.upsert({
      where: { slug: r.slug },
      update: {
        nameAr: r.nameAr,
        nameEn: r.nameEn,
        descriptionAr: r.descriptionAr,
        coverImageUrl: r.coverImageUrl,
        isActive: true,
        sortOrder: r.sortOrder,
      },
      create: {
        sectionSlug: 'home-appliances',
        slug: r.slug,
        nameAr: r.nameAr,
        nameEn: r.nameEn,
        descriptionAr: r.descriptionAr,
        coverImageUrl: r.coverImageUrl,
        isActive: true,
        sortOrder: r.sortOrder,
      },
    });
    roomMap.set(r.slug, room.id);
  }

  // Link listings to living-room and kitchen
  const livingRoomId = roomMap.get('living-room')!;
  const kitchenId = roomMap.get('kitchen')!;
  let order = 1;
  for (const l of listings) {
    const targetRoomId = l.title.includes('ثلاجة') ? kitchenId : livingRoomId;
    const existingRl = await prisma.roomListing.findFirst({
      where: { roomId: targetRoomId, listingId: l.id },
      select: { id: true },
    });
    if (!existingRl) {
      await prisma.roomListing.create({
        data: {
          roomId: targetRoomId,
          listingId: l.id,
          sortOrder: order,
        },
      });
    }
    order++;
  }

  // 2. Upsert Shop the Look design with real hotspots
  const livingItems = listings.filter((l) => !l.title.includes('ثلاجة')).slice(0, 3);
  if (livingItems.length >= 2) {
    const look = await prisma.lookDesign.upsert({
      where: { slug: 'modern-living-room-setup' },
      update: { status: 'PUBLISHED' },
      create: {
        sectionSlug: 'home-appliances',
        sellerAccountId: account.id,
        slug: 'modern-living-room-setup',
        titleAr: 'تصميم غرفة معيشة مودرن متكاملة',
        titleEn: 'Modern Living Room Setup',
        descriptionAr: 'تجهيز عصري لغرفة المعيشة يجمع بين الركنة الكتان والإضاءة المودرن والشاشة السمارت.',
        roomSlug: 'living-room',
        imageUrl:
          'https://images.unsplash.com/photo-1618221195710-dd6b41faaea6?auto=format&fit=crop&w=1200&q=80',
        status: 'PUBLISHED',
        sortOrder: 1,
      },
    });

    const existingHotspots = await prisma.lookHotspot.count({
      where: { lookDesignId: look.id },
    });
    if (existingHotspots === 0) {
      const coords = [
        { x: 0.32, y: 0.65 },
        { x: 0.55, y: 0.25 },
        { x: 0.72, y: 0.52 },
      ];
      for (let i = 0; i < livingItems.length; i++) {
        await prisma.lookHotspot.create({
          data: {
            lookDesignId: look.id,
            listingId: livingItems[i].id,
            xPercent: coords[i].x,
            yPercent: coords[i].y,
            labelAr: livingItems[i].title,
            sortOrder: i + 1,
          },
        });
      }
    }
  }

  // 3. Upsert Smart Bundle with real calculated pricing
  const bundleListings = listings.slice(0, 3);
  if (bundleListings.length >= 2) {
    const originalTotal = bundleListings.reduce(
      (sum, l) => sum + Number(l.price),
      0,
    );
    const bundlePrice = Math.round(originalTotal * 0.92); // 8% real bundle discount
    const bundle = await prisma.bundleDefinition.upsert({
      where: { slug: 'living-essentials-bundle' },
      update: { status: 'PUBLISHED' },
      create: {
        sectionSlug: 'home-appliances',
        sellerAccountId: account.id,
        slug: 'living-essentials-bundle',
        titleAr: 'باقة تجهيز غرفة المعيشة الأساسية',
        titleEn: 'Living Room Essentials Bundle',
        descriptionAr: 'باقة متكاملة لتجهيز غرفة المعيشة بخصم خاص عند شراء المنتجات معاً.',
        roomSlug: 'living-room',
        coverImageUrl:
          'https://images.unsplash.com/photo-1555041469-a586c61ea9bc?auto=format&fit=crop&w=800&q=80',
        originalTotalPrice: originalTotal,
        bundlePrice,
        status: 'PUBLISHED',
        sortOrder: 1,
      },
    });

    for (let i = 0; i < bundleListings.length; i++) {
      const existingBi = await prisma.bundleItem.findFirst({
        where: { bundleId: bundle.id, listingId: bundleListings[i].id },
        select: { id: true },
      });
      if (!existingBi) {
        await prisma.bundleItem.create({
          data: {
            bundleId: bundle.id,
            listingId: bundleListings[i].id,
            quantity: 1,
            sortOrder: i + 1,
          },
        });
      }
    }
  }

  // 4. Upsert Pre-Owned info for the existing used 55" Smart TV
  const usedTv = listings.find((l) => l.title.includes('مستعملة'));
  if (usedTv) {
    await prisma.preOwnedProductInfo.upsert({
      where: { listingId: usedTv.id },
      update: { conditionGrade: 'EXCELLENT' },
      create: {
        listingId: usedTv.id,
        conditionGrade: 'EXCELLENT',
        defectsSummary: 'استعمال منزلي خفيف لمدة سنة بدون أي خدوش أو عيوب في البانل.',
        verificationStatus: 'NONE',
      },
    });
  }

  console.log('[seed-appliances-home-discovery] Done successfully:', {
    rooms: ROOMS.length,
    linkedListings: listings.length,
    hasUsedTvPreOwned: Boolean(usedTv),
  });
}

main()
  .catch((e) => {
    console.error(e);
    process.exitCode = 1;
  })
  .finally(() => prisma.$disconnect());
