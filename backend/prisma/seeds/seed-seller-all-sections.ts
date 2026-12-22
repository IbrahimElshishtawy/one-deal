import 'dotenv/config';
import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

const TARGET_PHONE_RAW = '01223070571';
const TARGET_PHONE_E164 = '+201223070571';

interface SeedListingSpec {
  sectionSlug: string;
  categorySlug: string;
  title: string;
  description: string;
  price: number;
  listingKind: 'sale' | 'rent' | 'service';
  availableQuantity?: number;
  attributes: Record<string, unknown>;
  imageUrl: string;
}

const SEED_LISTINGS: SeedListingSpec[] = [
  // ── 1. Home Appliances & Decor (home-appliances) ──────────────────────────
  {
    sectionSlug: 'home-appliances',
    categorySlug: 'electronics-appliances',
    title: 'ثلاجة شارب إنفرتر 450 لتر ديجيتال نوفروست — جديدة',
    description:
      'ثلاجة شارب ديجيتال إنفرتر موفرة للطاقة سعة 450 لتر، لون سيلفر، جديدة بالكرتونة مع جميع الأرفف والملحقات الأصلية.',
    price: 34500,
    listingKind: 'sale',
    availableQuantity: 4,
    attributes: {
      condition: 'new',
      brand: 'Sharp',
      capacityLiters: 450,
      color: 'فضي',
      inverter: true,
    },
    imageUrl:
      'https://images.unsplash.com/photo-1584568694244-14fbdf83bd30?auto=format&fit=crop&w=800&q=80',
  },
  {
    sectionSlug: 'home-appliances',
    categorySlug: 'electronics-appliances',
    title: 'شاشة سمارت 55 بوصة 4K UHD — مستعملة بحالة ممتازة',
    description:
      'شاشة سمارت 55 بوصة بدقة 4K UHD، استعمال منزلي خفيف لمدة سنة، بدون أي خدوش أو عيوب في البانل، بالريموت الأصلي.',
    price: 14800,
    listingKind: 'sale',
    availableQuantity: 1,
    attributes: {
      condition: 'used',
      usageDuration: '1 year',
      screenSizeInches: 55,
      resolution: '4K UHD',
      smartTv: true,
    },
    imageUrl:
      'https://images.unsplash.com/photo-1593359677879-a4bb92f829d1?auto=format&fit=crop&w=800&q=80',
  },
  {
    sectionSlug: 'home-appliances',
    categorySlug: 'furniture',
    title: 'ركنة مودرن قماش كتان 3×2.5 متر — رمادي فاتح',
    description:
      'ركنة حرف L بتصميم عصري، خشب زان أحمر وإسفنج عالي الكثافة، تنجيد قماش كتان سهل التنظيف بلون رمادي فاتح.',
    price: 22500,
    listingKind: 'sale',
    availableQuantity: 3,
    attributes: {
      condition: 'new',
      material: 'خشب زان + قماش كتان',
      dimensions: '300x250 cm',
      color: 'رمادي فاتح',
    },
    imageUrl:
      'https://images.unsplash.com/photo-1555041469-a586c61ea9bc?auto=format&fit=crop&w=800&q=80',
  },
  {
    sectionSlug: 'home-appliances',
    categorySlug: 'home-decor',
    title: 'مرآة حائط ديكورية بإطار معدني ذهبي 90×180 سم',
    description:
      'مرآة ديكورية طويلة بإطار معدني مطلي باللون الذهبي المطفي، مناسبة لغرف المعيشة والمداخل وغرف الملابس.',
    price: 3200,
    listingKind: 'sale',
    availableQuantity: 8,
    attributes: {
      condition: 'new',
      dimensions: '90x180 cm',
      frameMaterial: 'معدن مطلي',
      color: 'ذهبي مطفي',
    },
    imageUrl:
      'https://images.unsplash.com/photo-1618220179428-22790b461013?auto=format&fit=crop&w=800&q=80',
  },
  {
    sectionSlug: 'home-appliances',
    categorySlug: 'lighting',
    title: 'نجفة مودرن LED ثلاثية الإضاءة للريسبشن',
    description:
      'نجفة سقف مودرن بإضاءة LED ثلاثية الألوان (أبيض، وورم، كول) مع إمكانية التحكم في شدة الإضاءة، تصميم حلقي أنيق.',
    price: 4100,
    listingKind: 'sale',
    availableQuantity: 6,
    attributes: {
      condition: 'new',
      lightType: 'LED 3-Tone',
      powerWatts: 72,
      color: 'أسود × ذهبي',
    },
    imageUrl:
      'https://images.unsplash.com/photo-1513506003901-1e6a229e2d15?auto=format&fit=crop&w=800&q=80',
  },

  // ── 2. Services (services) ────────────────────────────────────────────────
  {
    sectionSlug: 'services',
    categorySlug: 'ac-maintenance',
    title: 'صيانة وتنظيف وشحن فريون تكييفات سبليت ومركزي',
    description:
      'خدمة صيانة دورية وتنظيف شامل للوحدة الداخلية والخارجية وشحن فريون لجميع ماركات التكييف السبليت والمركزي داخل القاهرة والجيزة.',
    price: 650,
    listingKind: 'service',
    attributes: {
      serviceType: 'maintenance',
      pricingModel: 'per_visit',
      coverageAreas: ['القاهرة', 'الجيزة'],
      responseTime: 'نفس اليوم',
    },
    imageUrl:
      'https://images.unsplash.com/photo-1581092160607-ee22621dd758?auto=format&fit=crop&w=800&q=80',
  },
  {
    sectionSlug: 'services',
    categorySlug: 'electrical-services',
    title: 'تأسيس وصيانة كهرباء الشقق والفلل ولوحات التوزيع',
    description:
      'تنفيذ أعمال تأسيس الكهرباء، تركيب لوحات التوزيع الأوتوماتيك، صيانة الأعطال المنزلية، وتركيب وحدات الإضاءة والسبوتات.',
    price: 450,
    listingKind: 'service',
    attributes: {
      serviceType: 'installation_and_repair',
      pricingModel: 'inspection_and_quote',
      coverageAreas: ['القاهرة', 'الجيزة'],
    },
    imageUrl:
      'https://images.unsplash.com/photo-1621905251189-08b45d6a269e?auto=format&fit=crop&w=800&q=80',
  },
  {
    sectionSlug: 'services',
    categorySlug: 'plumbing-services',
    title: 'كشف تسربات المياه وتأسيس وصيانة السباكة المنزلية',
    description:
      'فحص وكشف تسربات المياه بدون تكسير، تركيب خلاطات وسخانات وفلاتر، وصيانة خطوط الصرف والتغذية.',
    price: 500,
    listingKind: 'service',
    attributes: {
      serviceType: 'home_maintenance',
      pricingModel: 'per_visit',
      coverageAreas: ['القاهرة', 'الجيزة'],
    },
    imageUrl:
      'https://images.unsplash.com/photo-1585704032915-c3400ca199e7?auto=format&fit=crop&w=800&q=80',
  },
  {
    sectionSlug: 'services',
    categorySlug: 'interior-design-finishing',
    title: 'تشطيب شقق متكامل — محارة ودهانات وجبس بورد وسيراميك',
    description:
      'تنفيذ أعمال التشطيب الكامل للشقق والوحدات الإدارية بإشراف هندسي وجدول زمني واضح حسب المقايسة.',
    price: 3800,
    listingKind: 'service',
    attributes: {
      serviceType: 'finishing_turnkey',
      pricingModel: 'per_sqm',
      coverageAreas: ['القاهرة الجديدة', 'الشيخ زايد', '6 أكتوبر', 'المعادي'],
    },
    imageUrl:
      'https://images.unsplash.com/photo-1503387762-592deb58ef4e?auto=format&fit=crop&w=800&q=80',
  },

  // ── 3. Building Materials (building-materials) ────────────────────────────
  {
    sectionSlug: 'building-materials',
    categorySlug: 'paints-coatings',
    title: 'دهان بلاستيك مط قابل للغسيل — جردل 10 لتر أبيض',
    description:
      'دهان بلاستيك داخلي عالي التغطية قابل للغسيل، مناسب للحوائط والأسقف، سريع الجفاف وبدون رائحة نفاذة.',
    price: 1150,
    listingKind: 'sale',
    availableQuantity: 45,
    attributes: {
      unit: 'bucket_10L',
      finish: 'matte',
      color: 'أبيض',
      application: 'interior',
    },
    imageUrl:
      'https://images.unsplash.com/photo-1562259949-e8e7689d7828?auto=format&fit=crop&w=800&q=80',
  },
  {
    sectionSlug: 'building-materials',
    categorySlug: 'electrical-supplies',
    title: 'سلك كهرباء نحاس نقي 3 مم — لفة 100 متر',
    description:
      'لفة سلك كهرباء نحاس نقي معزول PVC مقاوم للحرارة بسمك 3 مم، طول 100 متر لتأسيس دوائر البرايز والتكييف.',
    price: 2350,
    listingKind: 'sale',
    availableQuantity: 30,
    attributes: {
      unit: 'roll_100m',
      gaugeMm: 3,
      conductor: 'copper',
      insulation: 'PVC',
    },
    imageUrl:
      'https://images.unsplash.com/photo-1558618666-fcd25c85cd64?auto=format&fit=crop&w=800&q=80',
  },
  {
    sectionSlug: 'building-materials',
    categorySlug: 'plumbing-pipes',
    title: 'مواسير بولي بروبلين 3/4 بوصة للمياه الساخنة والباردة — عود 4 متر',
    description:
      'مواسير تغذية مياه بولي بروبلين تتحمل الضغط العالي ودرجات الحرارة، قطر 3/4 بوصة بطول 4 متر للعود.',
    price: 290,
    listingKind: 'sale',
    availableQuantity: 120,
    attributes: {
      unit: 'pipe_4m',
      diameter: '3/4 inch',
      material: 'PPR',
      usage: 'hot_and_cold_water',
    },
    imageUrl:
      'https://images.unsplash.com/photo-1504328345606-18bbc8c9d7d1?auto=format&fit=crop&w=800&q=80',
  },
  {
    sectionSlug: 'building-materials',
    categorySlug: 'cement-gypsum',
    title: 'أسمنت بورتلاندي عادي — توريد بالطن (20 شيكارة × 50 كجم)',
    description:
      'أسمنت بورتلاندي عادي رتبة 42.5N لأعمال الخرسانة والمباني والمحارة، متاح التوريد للمواقع داخل القاهرة والجيزة.',
    price: 3400,
    listingKind: 'sale',
    availableQuantity: 25,
    attributes: {
      unit: 'ton',
      grade: '42.5N',
      bagWeightKg: 50,
      bagsPerTon: 20,
    },
    imageUrl:
      'https://images.unsplash.com/photo-1590650153855-d9e808231d41?auto=format&fit=crop&w=800&q=80',
  },

  // ── 4. Cars (cars) ────────────────────────────────────────────────────────
  {
    sectionSlug: 'cars',
    categorySlug: 'cars-for-sale',
    title: 'هيونداي توسان 2022 أوتوماتيك فئة ثالثة — 48,000 كم',
    description:
      'هيونداي توسان موديل 2022، موتور 1600 سي سي تيربو، فتحة سقف بانوراما، كاميرا خلفية وحساسات ركن، صيانات منتظمة.',
    price: 1680000,
    listingKind: 'sale',
    availableQuantity: 1,
    attributes: {
      make: 'Hyundai',
      model: 'Tucson',
      year: 2022,
      mileageKm: 48000,
      condition: 'used',
      transmission: 'automatic',
      fuelType: 'petrol',
      engineCc: 1600,
      color: 'رمادي ميتاليك',
    },
    imageUrl:
      'https://images.unsplash.com/photo-1549317661-bd32c8ce0db2?auto=format&fit=crop&w=800&q=80',
  },
  {
    sectionSlug: 'cars',
    categorySlug: 'cars-for-sale',
    title: 'تويوتا كورولا 2021 أوتوماتيك — 62,000 كم بحالة ممتازة',
    description:
      'تويوتا كورولا 2021 أوتوماتيك، تكييف ثلاجة، مثبت سرعة، شاشة تاتش، عداد 62,000 كم، استعمال شخصي.',
    price: 1240000,
    listingKind: 'sale',
    availableQuantity: 1,
    attributes: {
      make: 'Toyota',
      model: 'Corolla',
      year: 2021,
      mileageKm: 62000,
      condition: 'used',
      transmission: 'automatic',
      fuelType: 'petrol',
      engineCc: 1600,
      color: 'أبيض لؤلؤي',
    },
    imageUrl:
      'https://images.unsplash.com/photo-1621007947382-bb3c3994e3fb?auto=format&fit=crop&w=800&q=80',
  },
  {
    sectionSlug: 'cars',
    categorySlug: 'cars-for-sale',
    title: 'كيا سيراتو 2020 أوتوماتيك — 75,000 كم',
    description:
      'كيا سيراتو موديل 2020 أوتوماتيك، جنوط سبور، طارة مالتي، حساسات خلفية، عداد 75,000 كم، حالة الموتور والفتيس ممتازة.',
    price: 985000,
    listingKind: 'sale',
    availableQuantity: 1,
    attributes: {
      make: 'Kia',
      model: 'Cerato',
      year: 2020,
      mileageKm: 75000,
      condition: 'used',
      transmission: 'automatic',
      fuelType: 'petrol',
      engineCc: 1600,
      color: 'أسود',
    },
    imageUrl:
      'https://images.unsplash.com/photo-1552519507-da3b142c6e3d?auto=format&fit=crop&w=800&q=80',
  },
  {
    sectionSlug: 'cars',
    categorySlug: 'cars-for-rent',
    title: 'نيسان صني 2023 أوتوماتيك للإيجار اليومي أو الشهري',
    description:
      'نيسان صني موديل 2023 أوتوماتيك مكيفة وموفرة للبنزين، متاحة للإيجار اليومي والأسبوعي والشهري داخل القاهرة الكبرى.',
    price: 1100,
    listingKind: 'rent',
    availableQuantity: 2,
    attributes: {
      make: 'Nissan',
      model: 'Sunny',
      year: 2023,
      mileageKm: 31000,
      condition: 'used',
      transmission: 'automatic',
      fuelType: 'petrol',
      rentalPeriod: 'daily',
      color: 'فضي',
    },
    imageUrl:
      'https://images.unsplash.com/photo-1502877338535-766e1452684a?auto=format&fit=crop&w=800&q=80',
  },

  // ── 5. Fashion (fashion) ──────────────────────────────────────────────────
  {
    sectionSlug: 'fashion',
    categorySlug: 'mens-clothing',
    title: 'قميص كتان رجالي سليم فيت — مقاسات M إلى XXL',
    description:
      'قميص رجالي من الكتان الطبيعي الخفيف، قصة سليم فيت مريحة مناسبة للصيف واللبس الكاجوال والسمارت كاجوال.',
    price: 680,
    listingKind: 'sale',
    availableQuantity: 24,
    attributes: {
      gender: 'men',
      material: 'كتان طبيعي',
      sizes: ['M', 'L', 'XL', 'XXL'],
      colors: ['أبيض', 'بيج', 'كحلي'],
      stockBySize: { M: 6, L: 8, XL: 6, XXL: 4 },
      condition: 'new',
    },
    imageUrl:
      'https://images.unsplash.com/photo-1596755094514-f87e34085b2c?auto=format&fit=crop&w=800&q=80',
  },
  {
    sectionSlug: 'fashion',
    categorySlug: 'womens-clothing',
    title: 'عباية كاجوال قطن مصري مطرزة — ألوان متعددة',
    description:
      'عباية نسائية كاجوال خامة قطن مصري بارد بتطريز هادئ على الأكمام، قصة واسعة ومريحة للاستخدام اليومي.',
    price: 950,
    listingKind: 'sale',
    availableQuantity: 18,
    attributes: {
      gender: 'women',
      material: 'قطن مصري 100%',
      sizes: ['M', 'L', 'XL', 'XXL'],
      colors: ['أسود', 'زيتي', 'بيج'],
      stockBySize: { M: 4, L: 6, XL: 5, XXL: 3 },
      condition: 'new',
    },
    imageUrl:
      'https://images.unsplash.com/photo-1490481651871-ab68de25d43d?auto=format&fit=crop&w=800&q=80',
  },
  {
    sectionSlug: 'fashion',
    categorySlug: 'shoes-footwear',
    title: 'حذاء رياضي خفيف للجري والاستخدام اليومي — مقاسات 40 إلى 45',
    description:
      'سنيكرز رياضي بنعل طبي مرن وخامة شبكية مسامية للتهوية، مناسب للمشي والجري والاستخدام اليومي.',
    price: 1250,
    listingKind: 'sale',
    availableQuantity: 20,
    attributes: {
      gender: 'unisex',
      material: 'شبك مسامي + نعل EVA',
      sizes: ['40', '41', '42', '43', '44', '45'],
      colors: ['أبيض', 'أسود', 'رمادي'],
      stockBySize: { '40': 2, '41': 3, '42': 5, '43': 5, '44': 3, '45': 2 },
      condition: 'new',
    },
    imageUrl:
      'https://images.unsplash.com/photo-1542291026-7eec264c27ff?auto=format&fit=crop&w=800&q=80',
  },
  {
    sectionSlug: 'fashion',
    categorySlug: 'watches-accessories',
    title: 'حقيبة يد جلد طبيعي عملية مع حزام كتف قابل للتعديل',
    description:
      'شنطة يد نسائية من الجلد الطبيعي بتقسيم داخلي منظم وجيب بسوستة، تأتي مع حزام كتف طويل قابل للفك والتعديل.',
    price: 1450,
    listingKind: 'sale',
    availableQuantity: 12,
    attributes: {
      gender: 'women',
      material: 'جلد طبيعي',
      colors: ['جملي', 'أسود', 'نبيتي'],
      dimensions: '30x22x12 cm',
      condition: 'new',
    },
    imageUrl:
      'https://images.unsplash.com/photo-1584917865442-de89df76afd3?auto=format&fit=crop&w=800&q=80',
  },
];

async function main() {
  const isDryRun = process.argv.includes('--dry-run');

  // Safety guard: refuse non-local DB unless ALLOW_NON_LOCAL_SEED=true
  const dbUrl = new URL(process.env.DATABASE_URL || '');
  const isLocal =
    dbUrl.hostname === 'localhost' || dbUrl.hostname === '127.0.0.1';
  if (!isLocal && process.env.ALLOW_NON_LOCAL_SEED !== 'true') {
    throw new Error(
      `Refusing to seed non-local database host "${dbUrl.hostname}". Set ALLOW_NON_LOCAL_SEED=true only if intentional.`,
    );
  }

  console.log(
    `[seed-seller-all-sections] Mode: ${isDryRun ? 'DRY RUN' : 'EXECUTE'} | DB: ${dbUrl.hostname}:${dbUrl.port}${dbUrl.pathname}`,
  );

  // 1. Locate existing user by normalized phone
  const user = await prisma.user.findFirst({
    where: {
      phone: { in: [TARGET_PHONE_E164, TARGET_PHONE_RAW] },
      deletedAt: null,
    },
    include: {
      ownedAccounts: {
        where: { deletedAt: null },
        include: { categoryPermissions: true },
      },
    },
  });

  if (!user) {
    throw new Error(
      `Existing user with phone ${TARGET_PHONE_RAW} / ${TARGET_PHONE_E164} not found. Aborting (will not create a new user).`,
    );
  }
  if (user.ownedAccounts.length === 0) {
    throw new Error(
      `User ${user.id} has no existing seller account. Aborting (will not create a new seller profile).`,
    );
  }

  const account = user.ownedAccounts[0];
  console.log(
    `[Account] User=${user.id} (${user.fullName}, ${user.phone}) | Account=${account.id} (${account.displayName}, status=${account.verificationStatus})`,
  );

  const approvedSections = new Set(
    account.categoryPermissions
      .filter((p) => p.status === 'APPROVED')
      .map((p) => p.categorySlug),
  );
  console.log(
    `[Permissions] Approved sections (${approvedSections.size}): ${[...approvedSections].sort().join(', ')}`,
  );

  // 2. Resolve default area from existing seller listings (or fallback to first active area)
  const existingListing = await prisma.listing.findFirst({
    where: { accountId: account.id, deletedAt: null },
    select: { areaId: true },
  });
  let areaId = existingListing?.areaId;
  if (!areaId) {
    const firstArea = await prisma.area.findFirst({
      where: { isActive: true },
      select: { id: true },
    });
    if (!firstArea) throw new Error('No active Area found in database.');
    areaId = firstArea.id;
  }

  // 3. Load category slug -> id map
  const categories = await prisma.category.findMany({
    where: { isActive: true },
    select: { id: true, slug: true },
  });
  const categoryBySlug = new Map(categories.map((c) => [c.slug, c.id]));

  // 4. Idempotent seeding per listing
  const stats = {
    created: 0,
    skipped: 0,
    bySectionCreated: {} as Record<string, number>,
    bySectionSkipped: {} as Record<string, number>,
  };

  const now = new Date();
  const expiresAt = new Date(now.getTime() + 90 * 24 * 60 * 60 * 1000);

  for (const spec of SEED_LISTINGS) {
    if (!approvedSections.has(spec.sectionSlug)) {
      throw new Error(
        `Account ${account.id} does not have APPROVED permission for section "${spec.sectionSlug}". Aborting without modifying permissions.`,
      );
    }

    const categoryId = categoryBySlug.get(spec.categorySlug);
    if (!categoryId) {
      throw new Error(
        `Active category "${spec.categorySlug}" not found in database.`,
      );
    }

    const existing = await prisma.listing.findFirst({
      where: {
        accountId: account.id,
        categoryId,
        title: spec.title,
        deletedAt: null,
      },
      select: { id: true },
    });

    if (existing) {
      stats.skipped++;
      stats.bySectionSkipped[spec.sectionSlug] =
        (stats.bySectionSkipped[spec.sectionSlug] || 0) + 1;
      console.log(`[SKIP] (${spec.sectionSlug}/${spec.categorySlug}) "${spec.title}" already exists (${existing.id})`);
      continue;
    }

    if (isDryRun) {
      stats.created++;
      stats.bySectionCreated[spec.sectionSlug] =
        (stats.bySectionCreated[spec.sectionSlug] || 0) + 1;
      console.log(`[DRY-RUN CREATE] (${spec.sectionSlug}/${spec.categorySlug}) "${spec.title}"`);
      continue;
    }

    const created = await prisma.$transaction(async (tx) => {
      const listing = await tx.listing.create({
        data: {
          accountId: account.id,
          categoryId,
          areaId: areaId!,
          title: spec.title,
          description: spec.description,
          price: spec.price,
          currency: 'EGP',
          listingKind: spec.listingKind,
          contactChannel: 'in_app',
          publicationStatus: 'published',
          moderationStatus: 'approved',
          availabilityStatus: 'available',
          ...(spec.availableQuantity !== undefined
            ? { availableQuantity: spec.availableQuantity }
            : {}),
          country: 'Egypt',
          attributes: spec.attributes as any,
          approvedAt: now,
          refreshedAt: now,
          expiresAt,
          isDemo: false,
        },
        select: { id: true },
      });

      await tx.listingMedia.create({
        data: {
          listingId: listing.id,
          mediaType: 'image',
          storageKey: `seed/seller-all-sections/${spec.sectionSlug}/${listing.id}.jpg`,
          publicUrl: spec.imageUrl,
          sortOrder: 0,
          isPrimary: true,
          processingStatus: 'ready',
        },
      });

      return listing;
    });

    stats.created++;
    stats.bySectionCreated[spec.sectionSlug] =
      (stats.bySectionCreated[spec.sectionSlug] || 0) + 1;
    console.log(`[CREATED] (${spec.sectionSlug}/${spec.categorySlug}) "${spec.title}" -> ${created.id}`);
  }

  console.log('\n[Summary]', JSON.stringify(stats, null, 2));
}

main()
  .catch((err) => {
    console.error('[seed-seller-all-sections] ERROR:', err);
    process.exitCode = 1;
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
