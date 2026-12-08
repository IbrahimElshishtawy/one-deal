import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

const PROPERTIES = [
  {
    title: 'فيلا مستقلة فاخرة بحديقة خاصة وحمام سباحة — بيفرلي هيلز الشيخ زايد',
    description:
      'فيلا مستقلة تشطيب الترا سوبر لوكس على مساحة 420م، 5 غرف نوم، 4 حمامات، مطبخ أمريكي مجهز، حديقة خاصة وحمام سباحة.',
    price: 18500000,
    listingKind: 'sale',
    categorySlug: 'villas-for-sale',
    areaIndex: 0,
    image:
      'https://images.unsplash.com/photo-1613977257363-707ba9348227?auto=format&fit=crop&w=1000&q=80',
    attributes: {
      rooms: 5,
      baths: 4,
      area_sqm: 420,
      finishing: 'سوبر لوكس',
      furnished: false,
    },
    viewing: {
      title: 'معاينة مفتوحة لفيلا بيفرلي هيلز الفاخرة',
      type: 'PHYSICAL',
      daysOffset: 0,
      startTime: '19:30',
      endTime: '21:00',
      capacity: 12,
      instructions: 'التجمع أمام بوابة بيفرلي هيلز رقم 2 قبل الموعد بـ 10 دقائق.',
    },
  },
  {
    title: 'شقة 210م الترا لوكس فيو مفتوح — مكرم عبيد مدينة نصر',
    description:
      'شقة واسعة بالدور السادس، 3 غرف نوم ماستر، ريسبشن 3 قطع، 2 حمام، تشطيب حديث بالكامل وغاز طبيعي وأسانسير.',
    price: 5400000,
    listingKind: 'sale',
    categorySlug: 'apartments-for-sale',
    areaIndex: 1,
    image:
      'https://images.unsplash.com/photo-1600585154340-be6161a56a0c?auto=format&fit=crop&w=1000&q=80',
    attributes: {
      rooms: 3,
      baths: 2,
      area_sqm: 210,
      finishing: 'سوبر لوكس',
      furnished: false,
    },
    viewing: {
      title: 'معاينة فيديو مباشرة لشقة مكرم عبيد 210م',
      type: 'LIVE_VIDEO',
      daysOffset: 0,
      startTime: '20:00',
      endTime: '21:00',
      capacity: 20,
      meetingUrl: 'https://meet.google.com/dealone-re-nasr',
      instructions: 'سيتم فتح جولة فيديو حية لكل الغرف والشرفات والإجابة على الأسئلة مباشرة.',
    },
  },
  {
    title: 'شقة فندقية مفروشة للإيجار — دجلة المعادي',
    description:
      'شقة مفروشة بالكامل بأثاث مودرن، 2 غرفة نوم، 2 حمام، مكيفة بالكامل، بجوار المدارس الدولية والخدمات.',
    price: 38000,
    listingKind: 'rent',
    categorySlug: 'apartments-for-rent',
    areaIndex: 2,
    image:
      'https://images.unsplash.com/photo-1560448204-e02f11c3d0e2?auto=format&fit=crop&w=1000&q=80',
    attributes: {
      rooms: 2,
      baths: 2,
      area_sqm: 155,
      finishing: 'سوبر لوكس',
      furnished: true,
    },
    viewing: {
      title: 'معاينة فعلية لشقة دجلة المعادي المفروشة',
      type: 'PHYSICAL',
      daysOffset: 1,
      startTime: '14:00',
      endTime: '15:30',
      capacity: 8,
      instructions: 'الدخول من المدخل الرئيسي للبرج مع إحضار بطاقة الهوية.',
    },
  },
  {
    title: 'شقة 185م ناصية بحري — روكسي مصر الجديدة',
    description:
      'شقة مميزة في قلب مصر الجديدة، 3 غرف نوم، 3 حمام، مطبخ خشب أرو، حصة في الأرض وجراج خاص.',
    price: 7200000,
    listingKind: 'sale',
    categorySlug: 'apartments-for-sale',
    areaIndex: 5,
    image:
      'https://images.unsplash.com/photo-1600607687939-ce8a6c25118c?auto=format&fit=crop&w=1000&q=80',
    attributes: {
      rooms: 3,
      baths: 3,
      area_sqm: 185,
      finishing: 'سوبر لوكس',
      furnished: false,
    },
    viewing: {
      title: 'جولة افتراضية لشقة روكسي مصر الجديدة',
      type: 'VIRTUAL_TOUR',
      daysOffset: 1,
      startTime: '17:00',
      endTime: '18:00',
      capacity: 25,
      meetingUrl: 'https://dealone.eg/tours/roxy-185m',
      instructions: 'جولة افتراضية تفاعلية مع شرح تفصيلي للتشطيبات وخطة السداد.',
    },
  },
  {
    title: 'مقر إداري ومكتب تجاري 160م متشطب — ميدان المساحة الدقي',
    description:
      'مقر إداري مرخص جاهز للتسليم الفوري، 4 مكاتب وغرفة اجتماعات، تكييف مركزي وشبكة إنترنت فائقة.',
    price: 9600000,
    listingKind: 'sale',
    categorySlug: 'commercial-units',
    areaIndex: 6,
    image:
      'https://images.unsplash.com/photo-1497366216548-37526070297c?auto=format&fit=crop&w=1000&q=80',
    attributes: {
      rooms: 4,
      baths: 2,
      area_sqm: 160,
      finishing: 'سوبر لوكس',
      furnished: false,
    },
    viewing: {
      title: 'معاينة مقر إداري ميدان المساحة الدقي',
      type: 'PHYSICAL',
      daysOffset: 2,
      startTime: '12:00',
      endTime: '14:00',
      capacity: 10,
      instructions: 'الاستقبال بالدور الثالث — يرجى تأكيد الحجز مسبقاً.',
    },
  },
  {
    title: 'شقة بإطلالة بانورامية على البحر — المنشية الإسكندرية',
    description:
      'شقة 200م ترى البحر مباشرة، 3 غرف نوم، ريسبشن واسع، تشطيب فندقي، مرخصة بالكامل وعدادات كاملة.',
    price: 6800000,
    listingKind: 'sale',
    categorySlug: 'apartments-for-sale',
    areaIndex: 4,
    image:
      'https://images.unsplash.com/photo-1512917774080-9991f1c4c750?auto=format&fit=crop&w=1000&q=80',
    attributes: {
      rooms: 3,
      baths: 2,
      area_sqm: 200,
      finishing: 'سوبر لوكس',
      furnished: true,
    },
    viewing: {
      title: 'معاينة فيديو مباشرة لشقة كورنيش المنشية',
      type: 'LIVE_VIDEO',
      daysOffset: 2,
      startTime: '16:00',
      endTime: '17:00',
      capacity: 15,
      meetingUrl: 'https://meet.google.com/dealone-alex-sea',
      instructions: 'بث مباشر للإطلالة البحرية وقت الغروب مع شرح تفاصيل العقد.',
    },
  },
  {
    title: 'فيلا للإيجار الشهري بكمبوند راقي — بيفرلي هيلز الشيخ زايد',
    description:
      'فيلا 350م مفروشة بالكامل للإيجار، 4 غرف نوم، حديقة أمامية وخلفية، أمن 24 ساعة وجراج لسيارتين.',
    price: 95000,
    listingKind: 'rent',
    categorySlug: 'villas-for-rent',
    areaIndex: 0,
    image:
      'https://images.unsplash.com/photo-1600596542815-ffad4c1539a9?auto=format&fit=crop&w=1000&q=80',
    attributes: {
      rooms: 4,
      baths: 4,
      area_sqm: 350,
      finishing: 'سوبر لوكس',
      furnished: true,
    },
    viewing: {
      title: 'معاينة مفتوحة لفيلا الإيجار بالشيخ زايد',
      type: 'PHYSICAL',
      daysOffset: 3,
      startTime: '15:00',
      endTime: '16:30',
      capacity: 6,
      instructions: 'التواصل عند الوصول للبوابة الرئيسية للكمبوند.',
    },
  },
  {
    title: 'دوبلكس 260م بمدخل خاص وحديقة — الحي السابع مدينة نصر',
    description:
      'دوبلكس أرضي وأول بحديقة 60م ومدخل خاص، 4 غرف نوم، 3 حمامات، ليفنج روم ومطبخ كبير، استلام فوري.',
    price: 7900000,
    listingKind: 'sale',
    categorySlug: 'apartments-for-sale',
    areaIndex: 7,
    image:
      'https://images.unsplash.com/photo-1600566753376-12c8ab7fb75b?auto=format&fit=crop&w=1000&q=80',
    attributes: {
      rooms: 4,
      baths: 3,
      area_sqm: 260,
      finishing: 'سوبر لوكس',
      furnished: false,
    },
    viewing: {
      title: 'معاينة مفتوحة لدوبلكس الحي السابع 260م',
      type: 'PHYSICAL',
      daysOffset: 4,
      startTime: '13:00',
      endTime: '15:00',
      capacity: 10,
      instructions: 'معاينة مباشرة على أرض الواقع مع مهندس الموقع.',
    },
  },
];

async function main() {
  const user = await prisma.user.findFirst({
    where: { phone: { contains: '1223070571' } },
    include: { ownedAccounts: true },
  });
  if (!user || user.ownedAccounts.length === 0) {
    throw new Error('User 01223070571 or approved seller account not found');
  }

  const account = user.ownedAccounts[0];
  const cats = await prisma.category.findMany({
    where: {
      slug: {
        in: [
          'apartments-for-sale',
          'apartments-for-rent',
          'villas-for-sale',
          'villas-for-rent',
          'commercial-units',
        ],
      },
    },
  });
  const catBySlug = new Map(cats.map((c) => [c.slug, c.id]));

  const areas = await prisma.area.findMany({
    take: 8,
    include: { city: { include: { governorate: true } } },
  });

  const now = new Date();
  let createdListings = 0;
  let createdViewings = 0;

  for (const spec of PROPERTIES) {
    const categoryId = catBySlug.get(spec.categorySlug) ?? cats[0].id;
    const area = areas[spec.areaIndex % areas.length];
    const fullAddress = `${area.nameAr}، ${area.city.nameAr}، ${area.city.governorate.nameAr}`;

    let listing = await prisma.listing.findFirst({
      where: { accountId: account.id, title: spec.title, deletedAt: null },
    });

    if (!listing) {
      listing = await prisma.listing.create({
        data: {
          accountId: account.id,
          categoryId,
          areaId: area.id,
          title: spec.title,
          description: spec.description,
          price: spec.price,
          currency: 'EGP',
          listingKind: spec.listingKind,
          moderationStatus: 'approved',
          publicationStatus: 'published',
          availabilityStatus: 'available',
          governorateName: area.city.governorate.nameAr,
          cityName: area.city.nameAr,
          districtName: area.nameAr,
          fullAddress,
          attributes: spec.attributes,
          promotedUntil: new Date(now.getTime() + 14 * 24 * 60 * 60 * 1000),
          expiresAt: new Date(now.getTime() + 60 * 24 * 60 * 60 * 1000),
          media: {
            create: {
              mediaType: 'image',
              storageKey: `seed/re-${Date.now()}-${Math.random().toString(36).slice(2, 8)}.jpg`,
              publicUrl: spec.image,
              thumbnailUrl: spec.image,
              isPrimary: true,
              sortOrder: 0,
              processingStatus: 'ready',
            },
          },
        },
      });
      createdListings++;
    }

    const existingViewing = await prisma.propertyViewing.findFirst({
      where: { propertyId: listing.id, sellerId: user.id },
    });

    if (!existingViewing) {
      const targetDate = new Date(
        Date.UTC(
          now.getUTCFullYear(),
          now.getUTCMonth(),
          now.getUTCDate() + spec.viewing.daysOffset,
          0,
          0,
          0,
        ),
      );
      const [sH, sM] = spec.viewing.startTime.split(':').map(Number);
      const [eH, eM] = spec.viewing.endTime.split(':').map(Number);
      // Cairo UTC+2
      const startsAt = new Date(
        Date.UTC(
          targetDate.getUTCFullYear(),
          targetDate.getUTCMonth(),
          targetDate.getUTCDate(),
          sH - 2,
          sM,
        ),
      );
      const endsAt = new Date(
        Date.UTC(
          targetDate.getUTCFullYear(),
          targetDate.getUTCMonth(),
          targetDate.getUTCDate(),
          eH - 2,
          eM,
        ),
      );

      await prisma.propertyViewing.create({
        data: {
          propertyId: listing.id,
          sellerId: user.id,
          sellerAccountId: account.id,
          title: spec.viewing.title,
          description: spec.description,
          viewingType: spec.viewing.type,
          scheduledDate: targetDate,
          startTime: spec.viewing.startTime,
          endTime: spec.viewing.endTime,
          startsAt,
          endsAt,
          location: fullAddress,
          meetingUrl: spec.viewing.meetingUrl ?? null,
          meetingInstructions: spec.viewing.instructions,
          capacity: spec.viewing.capacity,
          availableSlots: spec.viewing.capacity,
          status: 'SCHEDULED',
        },
      });
      createdViewings++;
    }
  }

  console.log(
    JSON.stringify({
      userPhone: user.phone,
      accountId: account.id,
      createdListings,
      createdViewings,
    }),
  );
}

main()
  .catch((err) => {
    console.error(err);
    process.exit(1);
  })
  .finally(() => prisma.$disconnect());
