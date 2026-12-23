import 'dotenv/config';
import { PrismaClient } from '@prisma/client';
import { v5 as uuidv5 } from 'uuid';

const prisma = new PrismaClient();
const DECOR_SEED_NAMESPACE = '8b2c4e6f-1a3d-4c5e-9f7a-2b4d6e8f0a1c';

interface DecorDemoProductSpec {
  sku: string;
  categorySlug: string;
  title: string;
  description: string;
  price: number;
  originalPrice?: number;
  availableQuantity: number;
  moderationStatus: 'approved' | 'draft' | 'pending' | 'rejected';
  publicationStatus: 'published' | 'unpublished';
  availabilityStatus: 'available' | 'out_of_stock';
  rejectionReason?: string;
  imageUrl: string;
  attributes: Record<string, unknown>;
}

const DECOR_PRODUCTS: DecorDemoProductSpec[] = [
  {
    sku: 'DECOR-DEMO-001',
    categorySlug: 'decorative-accessories',
    title: 'مرآة حائط دائرية بإطار ذهبي مطفي مقاس 80 سم',
    description: 'مرآة ديكورية أنيقة بإطار معدني ذهبي مطفي مقاوم للصدأ، مناسبة لغرف المعيشة والمداخل العصرية.',
    price: 1850,
    originalPrice: 2200,
    availableQuantity: 14,
    moderationStatus: 'approved',
    publicationStatus: 'published',
    availabilityStatus: 'available',
    imageUrl: 'https://images.unsplash.com/photo-1618220179428-22790b461013?auto=format&fit=crop&w=800&q=80',
    attributes: { material: 'معدن وزجاج مقسى', color: 'ذهبي مطفي', dimensions: '80x80 سم' },
  },
  {
    sku: 'DECOR-DEMO-002',
    categorySlug: 'wall-art',
    title: 'طقم لوحات جدارية كانفاس 3 قطع بتصميم تجريدي هادئ',
    description: 'طقم 3 لوحات مطبوعة بجودة عالية على قماش كانفاس مشدود على إطار خشبي متين بألوان بيج ورمادي.',
    price: 1450,
    originalPrice: 1750,
    availableQuantity: 9,
    moderationStatus: 'approved',
    publicationStatus: 'published',
    availabilityStatus: 'available',
    imageUrl: 'https://images.unsplash.com/photo-1513519245088-0e12902e5a38?auto=format&fit=crop&w=800&q=80',
    attributes: { pieces: 3, material: 'كانفاس وخشب طبيعي', style: 'مودرن' },
  },
  {
    sku: 'DECOR-DEMO-003',
    categorySlug: 'clocks',
    title: 'ساعة حائط خشبية صامتة بتصميم اسكندنافي 50 سم',
    description: 'ساعة حائط بحركة صامتة تماماً بدون صوت تكتكة، مصنوعة من الخشب الطبيعي وعقارب معدنية سوداء.',
    price: 790,
    availableQuantity: 3, // low stock
    moderationStatus: 'approved',
    publicationStatus: 'published',
    availabilityStatus: 'available',
    imageUrl: 'https://images.unsplash.com/photo-1563861826100-9cb868fdbe1c?auto=format&fit=crop&w=800&q=80',
    attributes: { diameterCm: 50, silentMovement: true, material: 'خشب زان' },
  },
  {
    sku: 'DECOR-DEMO-004',
    categorySlug: 'vases',
    title: 'فازة سيراميك يدوية بلون أوف وايت مطفي ارتفاع 35 سم',
    description: 'مزهرية سيراميك فاخرة بتشطيب مطفي، مثالية للورود المجففة أو كقطعة ديكور مستقلة على الطاولة.',
    price: 620,
    availableQuantity: 18,
    moderationStatus: 'approved',
    publicationStatus: 'published',
    availabilityStatus: 'available',
    imageUrl: 'https://images.unsplash.com/photo-1578500494198-246f612d3b3d?auto=format&fit=crop&w=800&q=80',
    attributes: { material: 'سيراميك', heightCm: 35, color: 'أوف وايت' },
  },
  {
    sku: 'DECOR-DEMO-005',
    categorySlug: 'tabletop-accents',
    title: 'طقم تحف ديكورية معدنية للطاولات والرفوف (قطعتان)',
    description: 'تحف منزلية عصرية بتصميم هندسي أنيق باللون البرونزي والأسود لإضفاء لمسة فخامة على المكتبة.',
    price: 950,
    originalPrice: 1150,
    availableQuantity: 2, // low stock
    moderationStatus: 'approved',
    publicationStatus: 'published',
    availabilityStatus: 'available',
    imageUrl: 'https://images.unsplash.com/photo-1586023492125-27b2c045efd7?auto=format&fit=crop&w=800&q=80',
    attributes: { pieces: 2, material: 'معدن مطلي', color: 'برونزي وأسود' },
  },
  {
    sku: 'DECOR-DEMO-006',
    categorySlug: 'floor-lamps',
    title: 'أباجورة أرضية مودرن بقاعدة رخامية وإضاءة دافئة',
    description: 'أباجورة أرضية ارتفاع 165 سم بقاعدة رخام طبيعي ثابتة وغطاء قماشي يوزع الإضاءة بنعومة.',
    price: 2650,
    originalPrice: 3100,
    availableQuantity: 7,
    moderationStatus: 'approved',
    publicationStatus: 'published',
    availabilityStatus: 'available',
    imageUrl: 'https://images.unsplash.com/photo-1513506003901-1e6a229e2d15?auto=format&fit=crop&w=800&q=80',
    attributes: { heightCm: 165, bulbType: 'E27 LED', baseMaterial: 'رخام طبيعي' },
  },
  {
    sku: 'DECOR-DEMO-007',
    categorySlug: 'ceiling-lights',
    title: 'وحدة إضاءة سقف LED دائرية ثلاثية الألوان 48 وات',
    description: 'إضاءة سقف موفرة للطاقة بثلاث درجات إضاءة (دافئ، أبيض، طبيعي) مع تحكم عبر المفتاح العادي.',
    price: 1320,
    availableQuantity: 11,
    moderationStatus: 'approved',
    publicationStatus: 'published',
    availabilityStatus: 'available',
    imageUrl: 'https://images.unsplash.com/photo-1524484485831-a92ffc0de03f?auto=format&fit=crop&w=800&q=80',
    attributes: { powerWatts: 48, lightModes: 3, warrantyMonths: 24 },
  },
  {
    sku: 'DECOR-DEMO-008',
    categorySlug: 'chandeliers',
    title: 'نجفة كريستال مودرن 6 لمبات بتصميم حلقي ذهبي',
    description: 'نجفة فاخرة لغرف السفرة والريسبشن بإطار معدني ذهبي وكريستال شفاف عالي النقاء.',
    price: 4900,
    originalPrice: 5600,
    availableQuantity: 5,
    moderationStatus: 'approved',
    publicationStatus: 'published',
    availabilityStatus: 'available',
    imageUrl: 'https://images.unsplash.com/photo-1540932239986-30128078f3c5?auto=format&fit=crop&w=800&q=80',
    attributes: { lampsCount: 6, material: 'كريستال ومعدن', warrantyMonths: 12 },
  },
  {
    sku: 'DECOR-DEMO-009',
    categorySlug: 'tables',
    title: 'ترابيزة جانبية دائرية بسطح خشب بلوط وأرجل معدنية',
    description: 'طاولة جانبية عملية للقهوة والديكور بقطر 50 سم وارتفاع 55 سم، سهلة التركيب ومتينة.',
    price: 1680,
    availableQuantity: 10,
    moderationStatus: 'approved',
    publicationStatus: 'published',
    availabilityStatus: 'available',
    imageUrl: 'https://images.unsplash.com/photo-1532372320572-cda25653a26d?auto=format&fit=crop&w=800&q=80',
    attributes: { diameterCm: 50, heightCm: 55, material: 'خشب بلوط ومعدن' },
  },
  {
    sku: 'DECOR-DEMO-010',
    categorySlug: 'chairs',
    title: 'كرسي ديكوري مخملي بأرجل ذهبية لغرف المعيشة',
    description: 'كرسي استرخاء أنيق مبطن بإسفنج عالي الكثافة وقماش قطيفة ناعم باللون الزمردي.',
    price: 3450,
    originalPrice: 3900,
    availableQuantity: 0, // out of stock
    moderationStatus: 'approved',
    publicationStatus: 'published',
    availabilityStatus: 'out_of_stock',
    imageUrl: 'https://images.unsplash.com/photo-1567538096630-e0c55bd6374c?auto=format&fit=crop&w=800&q=80',
    attributes: { fabric: 'قطيفة فاخرة', color: 'زمردي', maxWeightKg: 130 },
  },
  {
    sku: 'DECOR-DEMO-011',
    categorySlug: 'curtains',
    title: 'ستارة بلاك أوت عازلة للضوء والحرارة مقاس 260x150 سم',
    description: 'ستارة ثقيلة عالية الجودة بحلقات معدنية جاهزة للتعليق، توفر عزل ممتاز للشمس والخصوصية.',
    price: 1120,
    availableQuantity: 0, // out of stock
    moderationStatus: 'approved',
    publicationStatus: 'published',
    availabilityStatus: 'out_of_stock',
    imageUrl: 'https://images.unsplash.com/photo-1513694203232-719a280e022f?auto=format&fit=crop&w=800&q=80',
    attributes: { blackout: true, dimensions: '260x150 سم', color: 'رمادي فاتح' },
  },
  {
    sku: 'DECOR-DEMO-012',
    categorySlug: 'cushions-throws',
    title: 'طقم وسائد ديكورية 4 قطع بأغطية كتان مطرزة',
    description: 'مجموعة 4 خداديات ديكور للكنب والسرير بألوان ترابية دافئة وأغطية قابلة للفك والغسيل.',
    price: 680,
    availableQuantity: 15,
    moderationStatus: 'draft',
    publicationStatus: 'unpublished',
    availabilityStatus: 'available',
    imageUrl: 'https://images.unsplash.com/photo-1584100936595-c0654b55a2e2?auto=format&fit=crop&w=800&q=80',
    attributes: { pieces: 4, material: 'كتان طبيعي', washable: true },
  },
  {
    sku: 'DECOR-DEMO-013',
    categorySlug: 'wall-decorations',
    title: 'وحدة رفوف حائط سداسية خشبية 3 قطع',
    description: 'أرفف حائط ديكورية لتنظيم الكتب والتحف والنباتات الصغيرة بتركيب مخفي أنيق.',
    price: 890,
    availableQuantity: 8,
    moderationStatus: 'draft',
    publicationStatus: 'unpublished',
    availabilityStatus: 'available',
    imageUrl: 'https://images.unsplash.com/photo-1595428774223-ef52624120d2?auto=format&fit=crop&w=800&q=80',
    attributes: { pieces: 3, material: 'خشب MDF مغلف', color: 'جوزي' },
  },
  {
    sku: 'DECOR-DEMO-014',
    categorySlug: 'candles-fragrances',
    title: 'طقم شموع عطرية طبيعية برائحة الفانيليا والعود (3 قطع)',
    description: 'شموع صويا طبيعية في أوعية زجاجية فاخرة تدوم حتى 40 ساعة اشتعال لكل شمعة.',
    price: 540,
    availableQuantity: 20,
    moderationStatus: 'pending',
    publicationStatus: 'unpublished',
    availabilityStatus: 'available',
    imageUrl: 'https://images.unsplash.com/photo-1602874801007-bd458bb1b8b6?auto=format&fit=crop&w=800&q=80',
    attributes: { pieces: 3, waxType: 'شمع صويا طبيعي', scent: 'فانيليا وعود' },
  },
  {
    sku: 'DECOR-DEMO-015',
    categorySlug: 'artificial-plants',
    title: 'نبتة ديكور صناعية كبيرة (فيكس ليراتا) في أصيص سيراميك 120 سم',
    description: 'نبتة زينة صناعية بمظهر طبيعي واقعي لا تحتاج عناية أو ري، مثالية لزوايا المنزل والمكاتب.',
    price: 1290,
    availableQuantity: 6,
    moderationStatus: 'rejected',
    publicationStatus: 'unpublished',
    availabilityStatus: 'available',
    rejectionReason: 'يرجى إضافة صورة واضحة للأصيص من زاوية أمامية قبل إعادة النشر.',
    imageUrl: 'https://images.unsplash.com/photo-1485955900006-10f4d324d411?auto=format&fit=crop&w=800&q=80',
    attributes: { heightCm: 120, potMaterial: 'سيراميك أبيض' },
  },
];

async function main() {
  const nodeEnv = process.env.NODE_ENV || 'development';
  if (nodeEnv === 'production') {
    throw new Error('Refusing to run demo seed in production environment.');
  }

  // 1. Resolve target approved home-appliances seller account (never modifies permissions)
  const targetEmail = process.env.DECOR_SEED_SELLER_EMAIL?.trim();
  const targetAccountId = process.env.DECOR_SEED_ACCOUNT_ID?.trim();

  let permission = null;
  if (targetAccountId) {
    permission = await prisma.sellerCategoryPermission.findFirst({
      where: { accountId: targetAccountId, categorySlug: 'home-appliances', status: 'APPROVED' },
      include: { account: { include: { owner: { select: { id: true, email: true } } } } },
    });
  } else if (targetEmail) {
    permission = await prisma.sellerCategoryPermission.findFirst({
      where: {
        categorySlug: 'home-appliances',
        status: 'APPROVED',
        account: { owner: { email: targetEmail } },
      },
      include: { account: { include: { owner: { select: { id: true, email: true } } } } },
    });
  } else {
    // Prefer an approved account with an email so the developer can log in, else any approved account
    permission =
      (await prisma.sellerCategoryPermission.findFirst({
        where: {
          categorySlug: 'home-appliances',
          status: 'APPROVED',
          account: { owner: { email: { not: null } } },
        },
        include: { account: { include: { owner: { select: { id: true, email: true } } } } },
      })) ??
      (await prisma.sellerCategoryPermission.findFirst({
        where: { categorySlug: 'home-appliances', status: 'APPROVED' },
        include: { account: { include: { owner: { select: { id: true, email: true } } } } },
      }));
  }

  if (!permission) {
    throw new Error(
      'No approved home-appliances seller account found. Set DECOR_SEED_ACCOUNT_ID or DECOR_SEED_SELLER_EMAIL for an approved seller.',
    );
  }

  const sellerAccount = permission.account;
  console.log(
    `[Decor Seed] Target Seller Account: ${sellerAccount.displayName} (${sellerAccount.id}) | Owner: ${sellerAccount.owner?.email ?? sellerAccount.ownerUserId}`,
  );

  // 2. Load categories map and a valid default area
  const defaultArea = await prisma.area.findFirst({ select: { id: true } });
  if (!defaultArea) {
    throw new Error('No Area found in PostgreSQL.');
  }
  const slugs = Array.from(new Set(DECOR_PRODUCTS.map((p) => p.categorySlug)));
  const categories = await prisma.category.findMany({
    where: { slug: { in: slugs } },
    select: { id: true, slug: true, nameAr: true },
  });
  const categoryBySlug = new Map(categories.map((c) => [c.slug, c]));

  let createdCount = 0;
  let updatedCount = 0;

  // 3. Idempotent upsert per product inside a transaction
  for (const item of DECOR_PRODUCTS) {
    const category = categoryBySlug.get(item.categorySlug);
    if (!category) {
      throw new Error(`Category slug '${item.categorySlug}' not found in PostgreSQL.`);
    }

    const deterministicId = uuidv5(item.sku, DECOR_SEED_NAMESPACE);
    const deterministicMediaId = uuidv5(`${item.sku}:media:0`, DECOR_SEED_NAMESPACE);
    const now = new Date();
    const expiresAt = new Date(now.getTime() + 90 * 24 * 60 * 60 * 1000);

    const listingData = {
      accountId: sellerAccount.id,
      categoryId: category.id,
      areaId: defaultArea.id,
      expiresAt,
      listingKind: 'product',
      title: item.title,
      description: item.description,
      price: item.price,
      currency: 'EGP',
      availableQuantity: item.availableQuantity,
      moderationStatus: item.moderationStatus,
      publicationStatus: item.publicationStatus,
      availabilityStatus: item.availabilityStatus,
      rejectionReason: item.rejectionReason ?? null,
      approvedAt: item.moderationStatus === 'approved' ? now : null,
      isDemo: true,
      attributes: {
        ...item.attributes,
        demoSku: item.sku,
        ...(item.originalPrice ? { originalPrice: item.originalPrice } : {}),
      },
    };

    const existing = await prisma.listing.findUnique({
      where: { id: deterministicId },
      select: { id: true },
    });

    await prisma.$transaction(async (tx) => {
      if (existing) {
        await tx.listing.update({
          where: { id: deterministicId },
          data: listingData,
        });
        updatedCount++;
      } else {
        await tx.listing.create({
          data: {
            id: deterministicId,
            ...listingData,
          },
        });
        createdCount++;
      }

      await tx.listingMedia.upsert({
        where: { id: deterministicMediaId },
        update: {
          publicUrl: item.imageUrl,
          thumbnailUrl: item.imageUrl,
          isPrimary: true,
          sortOrder: 0,
          processingStatus: 'ready',
        },
        create: {
          id: deterministicMediaId,
          listingId: deterministicId,
          mediaType: 'image',
          storageKey: `demo/decor/${item.sku.toLowerCase()}.jpg`,
          publicUrl: item.imageUrl,
          thumbnailUrl: item.imageUrl,
          isPrimary: true,
          sortOrder: 0,
          processingStatus: 'ready',
        },
      });
    });
  }

  console.log(
    `[Decor Seed] Completed idempotently: ${createdCount} created, ${updatedCount} updated (Total: ${DECOR_PRODUCTS.length}).`,
  );
}

main()
  .catch((err) => {
    console.error('[Decor Seed] Failed:', err);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
