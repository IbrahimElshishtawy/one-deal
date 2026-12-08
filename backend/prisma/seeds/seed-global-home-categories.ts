import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

interface FieldSpec {
  fieldKey: string;
  labelAr: string;
  labelEn: string;
  fieldType: 'text' | 'number' | 'select' | 'multi_select' | 'boolean';
  isRequired?: boolean;
  isFilterable?: boolean;
  options?: string[];
  sortOrder: number;
}

interface CategorySpec {
  slug: string;
  nameAr: string;
  nameEn: string;
  descriptionAr?: string;
  descriptionEn?: string;
  sortOrder: number;
  isFeatured?: boolean;
  showOnHome?: boolean;
  homeProductsLimit?: number;
  countryCodes?: string[];
  fields?: FieldSpec[];
  children?: CategorySpec[];
}

const ELECTRONICS_FIELDS: FieldSpec[] = [
  {
    fieldKey: 'brand',
    labelAr: 'الماركة',
    labelEn: 'Brand',
    fieldType: 'select',
    isFilterable: true,
    options: ['Samsung', 'LG', 'Toshiba', 'Sharp', 'Tornado', 'Fresh', 'Beko', 'Bosch', 'Unionaire', 'Carrier'],
    sortOrder: 1,
  },
  {
    fieldKey: 'condition',
    labelAr: 'الحالة',
    labelEn: 'Condition',
    fieldType: 'select',
    isFilterable: true,
    options: ['NEW', 'USED'],
    sortOrder: 2,
  },
  {
    fieldKey: 'warranty',
    labelAr: 'الضمان',
    labelEn: 'Warranty',
    fieldType: 'select',
    isFilterable: true,
    options: ['بدون ضمان', 'سنة', 'سنتان', '3 سنوات', '5 سنوات', '10 سنوات'],
    sortOrder: 3,
  },
  {
    fieldKey: 'power_consumption',
    labelAr: 'استهلاك الطاقة',
    labelEn: 'Power Consumption',
    fieldType: 'select',
    isFilterable: true,
    options: ['A+++', 'A++', 'A+', 'A', 'B', 'Inverter'],
    sortOrder: 4,
  },
];

const FURNITURE_FIELDS: FieldSpec[] = [
  {
    fieldKey: 'material',
    labelAr: 'الخامة',
    labelEn: 'Material',
    fieldType: 'select',
    isFilterable: true,
    options: ['خشب زان', 'خشب MDF', 'معدن', 'جلد طبيعي', 'قماش كتان', 'رخام', 'زجاج'],
    sortOrder: 1,
  },
  {
    fieldKey: 'dimensions',
    labelAr: 'الأبعاد (سم)',
    labelEn: 'Dimensions (cm)',
    fieldType: 'text',
    isFilterable: true,
    sortOrder: 2,
  },
  {
    fieldKey: 'color',
    labelAr: 'اللون',
    labelEn: 'Color',
    fieldType: 'select',
    isFilterable: true,
    options: ['أبيض', 'أسود', 'رمادي', 'بيج', 'بني', 'خشبي طبيعي', 'أزرق داكن'],
    sortOrder: 3,
  },
  {
    fieldKey: 'condition',
    labelAr: 'الحالة',
    labelEn: 'Condition',
    fieldType: 'select',
    isFilterable: true,
    options: ['NEW', 'USED'],
    sortOrder: 4,
  },
  {
    fieldKey: 'style',
    labelAr: 'الطراز',
    labelEn: 'Style',
    fieldType: 'select',
    isFilterable: true,
    options: ['مودرن', 'نيو كلاسيك', 'كلاسيك', 'اسكندنافي', 'بوهو', 'صناعي'],
    sortOrder: 5,
  },
];

const DECOR_FIELDS: FieldSpec[] = [
  {
    fieldKey: 'style',
    labelAr: 'الطراز',
    labelEn: 'Style',
    fieldType: 'select',
    isFilterable: true,
    options: ['مودرن', 'نيو كلاسيك', 'كلاسيك', 'بوهو', 'مينيمال', 'شرقي'],
    sortOrder: 1,
  },
  {
    fieldKey: 'color',
    labelAr: 'اللون',
    labelEn: 'Color',
    fieldType: 'select',
    isFilterable: true,
    options: ['ذهبي', 'فضي', 'أبيض', 'أسود', 'بيج', 'أخضر زيتوني', 'متعدد الألوان'],
    sortOrder: 2,
  },
  {
    fieldKey: 'material',
    labelAr: 'الخامة',
    labelEn: 'Material',
    fieldType: 'select',
    isFilterable: true,
    options: ['خشب', 'معدن', 'سيراميك', 'زجاج', 'قماش', 'نحاس', 'أكريليك'],
    sortOrder: 3,
  },
];

const GLOBAL_HOME_TAXONOMY: CategorySpec[] = [
  {
    slug: 'electronics-appliances',
    nameAr: 'الأجهزة الكهربائية والمنزلية',
    nameEn: 'Electronics & Home Appliances',
    descriptionAr: 'ثلاجات، غسالات، تكييفات، شاشات، أفران وأجهزة المطبخ الحديثة',
    descriptionEn: 'Refrigerators, washing machines, ACs, TVs, ovens and modern kitchen appliances',
    sortOrder: 1,
    isFeatured: true,
    showOnHome: true,
    homeProductsLimit: 8,
    countryCodes: ['EG', 'SA', 'AE', 'KW', 'QA', 'JO'],
    fields: ELECTRONICS_FIELDS,
    children: [
      { slug: 'refrigerators-freezers', nameAr: 'ثلاجات وديب فريزر', nameEn: 'Refrigerators & Freezers', sortOrder: 1 },
      { slug: 'washing-machines', nameAr: 'غسالات ومجففات', nameEn: 'Washing Machines', sortOrder: 2 },
      { slug: 'dishwashers', nameAr: 'غسالات أطباق', nameEn: 'Dishwashers', sortOrder: 3 },
      { slug: 'air-conditioners', nameAr: 'تكييفات ومبردات', nameEn: 'Air Conditioners', sortOrder: 4 },
      { slug: 'tvs-audio', nameAr: 'شاشات وأجهزة صوتية', nameEn: 'TVs & Audio', sortOrder: 5 },
      { slug: 'cookers-ovens', nameAr: 'أفران وبوتاجازات', nameEn: 'Ovens & Cookers', sortOrder: 6 },
      { slug: 'microwaves', nameAr: 'ميكروويف', nameEn: 'Microwaves', sortOrder: 7 },
      { slug: 'vacuum-cleaners', nameAr: 'مكانس كهربائية', nameEn: 'Vacuum Cleaners', sortOrder: 8 },
      { slug: 'small-appliances', nameAr: 'أجهزة مطبخ صغيرة', nameEn: 'Small Kitchen Appliances', sortOrder: 9 },
      { slug: 'water-heaters', nameAr: 'سخانات مياه', nameEn: 'Water Heaters', sortOrder: 10 },
    ],
  },
  {
    slug: 'furniture',
    nameAr: 'الأثاث والمفروشات',
    nameEn: 'Furniture',
    descriptionAr: 'غرف معيشة ونوم وكنب وانتريهات وسفرة ومكاتب وكراسي بتصميمات عالمية',
    descriptionEn: 'Living room, bedroom, sofas, beds, wardrobes, dining tables and office furniture',
    sortOrder: 2,
    isFeatured: true,
    showOnHome: true,
    homeProductsLimit: 8,
    countryCodes: ['EG', 'SA', 'AE', 'KW', 'QA', 'JO'],
    fields: FURNITURE_FIELDS,
    children: [
      { slug: 'living-room-furniture', nameAr: 'أثاث غرف المعيشة', nameEn: 'Living Room Furniture', sortOrder: 1 },
      { slug: 'bedroom-furniture', nameAr: 'أثاث غرف النوم', nameEn: 'Bedroom Furniture', sortOrder: 2 },
      { slug: 'sofas', nameAr: 'كنب وانتريهات', nameEn: 'Sofas & Sectionals', sortOrder: 3 },
      { slug: 'beds', nameAr: 'سراير ومراتب', nameEn: 'Beds', sortOrder: 4 },
      { slug: 'wardrobes', nameAr: 'دواليب وخزائن', nameEn: 'Wardrobes', sortOrder: 5 },
      { slug: 'tables', nameAr: 'طاولات وسفرة', nameEn: 'Tables', sortOrder: 6 },
      { slug: 'chairs', nameAr: 'كراسي', nameEn: 'Chairs', sortOrder: 7 },
      { slug: 'office-furniture', nameAr: 'أثاث مكتبي', nameEn: 'Office Furniture', sortOrder: 8 },
      { slug: 'outdoor-furniture', nameAr: 'أثاث حدائق وخارجي', nameEn: 'Outdoor Furniture', sortOrder: 9 },
      { slug: 'childrens-furniture', nameAr: 'أثاث غرف الأطفال', nameEn: "Children's Furniture", sortOrder: 10 },
      { slug: 'furniture-decor', nameAr: 'قطع أثاث مميزة', nameEn: 'Featured Furniture Pieces', sortOrder: 11 },
    ],
  },
  {
    slug: 'home-decor',
    nameAr: 'الديكور المنزلي',
    nameEn: 'Home Decor',
    descriptionAr: 'لوحات فنية، مرايات، سجاد، ستائر، مزهريات وإكسسوارات ديكور',
    descriptionEn: 'Wall art, mirrors, rugs, curtains, vases, clocks and decorative accessories',
    sortOrder: 3,
    isFeatured: true,
    showOnHome: true,
    homeProductsLimit: 8,
    countryCodes: ['EG', 'SA', 'AE', 'KW', 'QA', 'JO'],
    fields: DECOR_FIELDS,
    children: [
      { slug: 'wall-art', nameAr: 'لوحات جدارية', nameEn: 'Wall Art', sortOrder: 1 },
      { slug: 'mirrors', nameAr: 'مرايات ديكور', nameEn: 'Mirrors', sortOrder: 2 },
      { slug: 'rugs-carpets', nameAr: 'سجاد وموكيت', nameEn: 'Rugs & Carpets', sortOrder: 3 },
      { slug: 'curtains', nameAr: 'ستائر', nameEn: 'Curtains', sortOrder: 4 },
      { slug: 'decorative-accessories', nameAr: 'إكسسوارات ديكور', nameEn: 'Decorative Accessories', sortOrder: 5 },
      { slug: 'vases', nameAr: 'مزهريات وفازات', nameEn: 'Vases', sortOrder: 6 },
      { slug: 'clocks', nameAr: 'ساعات حائط', nameEn: 'Clocks', sortOrder: 7 },
      { slug: 'artificial-plants', nameAr: 'نباتات صناعية', nameEn: 'Artificial Plants', sortOrder: 8 },
      { slug: 'wall-decorations', nameAr: 'ديكورات حوائط', nameEn: 'Wall Decorations', sortOrder: 9 },
    ],
  },
  {
    slug: 'lighting',
    nameAr: 'الإضاءة والنجف',
    nameEn: 'Lighting',
    descriptionAr: 'نجف، وحدات إضاءة سقف، أباجورات، إضاءة أرضية وإضاءة LED',
    descriptionEn: 'Chandeliers, ceiling lights, floor lamps, table lamps and LED lighting',
    sortOrder: 4,
    isFeatured: true,
    showOnHome: false,
    homeProductsLimit: 6,
    countryCodes: ['EG', 'SA', 'AE', 'KW', 'QA', 'JO'],
    fields: DECOR_FIELDS,
    children: [
      { slug: 'chandeliers', nameAr: 'نجف وثريات', nameEn: 'Chandeliers', sortOrder: 1 },
      { slug: 'ceiling-lights', nameAr: 'إضاءة سقف', nameEn: 'Ceiling Lights', sortOrder: 2 },
      { slug: 'floor-lamps', nameAr: 'أباجورات أرضية', nameEn: 'Floor Lamps', sortOrder: 3 },
      { slug: 'table-lamps', nameAr: 'أباجورات طاولة', nameEn: 'Table Lamps', sortOrder: 4 },
      { slug: 'led-lighting', nameAr: 'إضاءة LED', nameEn: 'LED Lighting', sortOrder: 5 },
    ],
  },
  {
    slug: 'kitchen-dining',
    nameAr: 'المطبخ والسفرة',
    nameEn: 'Kitchen & Dining',
    descriptionAr: 'أطقم سفرة، وحدات مطبخ، أدوات مائدة، أواني طهي وإكسسوارات المطبخ',
    descriptionEn: 'Dining sets, kitchen cabinets, dinnerware, cookware and kitchen accessories',
    sortOrder: 5,
    isFeatured: false,
    showOnHome: false,
    homeProductsLimit: 6,
    countryCodes: ['EG', 'SA', 'AE', 'KW', 'QA', 'JO'],
    fields: DECOR_FIELDS,
    children: [
      { slug: 'dining-sets', nameAr: 'أطقم سفرة', nameEn: 'Dining Sets', sortOrder: 1 },
      { slug: 'kitchen-cabinets', nameAr: 'وحدات وخزائن مطبخ', nameEn: 'Kitchen Cabinets', sortOrder: 2 },
      { slug: 'dinnerware', nameAr: 'أدوات مائدة', nameEn: 'Dinnerware', sortOrder: 3 },
      { slug: 'cookware', nameAr: 'أواني طهي', nameEn: 'Cookware', sortOrder: 4 },
      { slug: 'kitchen-accessories', nameAr: 'إكسسوارات المطبخ', nameEn: 'Kitchen Accessories', sortOrder: 5 },
    ],
  },
  {
    slug: 'home-organization',
    nameAr: 'تنظيم وتخزين المنزل',
    nameEn: 'Home Organization',
    descriptionAr: 'وحدات تخزين، أرفف، منظمات منزلية وحلول تخزين الغسيل',
    descriptionEn: 'Storage units, shelving, organizers and laundry storage solutions',
    sortOrder: 6,
    isFeatured: false,
    showOnHome: false,
    homeProductsLimit: 6,
    countryCodes: ['EG', 'SA', 'AE', 'KW', 'QA', 'JO'],
    fields: FURNITURE_FIELDS,
    children: [
      { slug: 'storage-units', nameAr: 'وحدات تخزين', nameEn: 'Storage Units', sortOrder: 1 },
      { slug: 'shelving', nameAr: 'أرفف ومكتبات', nameEn: 'Shelving', sortOrder: 2 },
      { slug: 'organizers', nameAr: 'منظمات منزلية', nameEn: 'Organizers', sortOrder: 3 },
      { slug: 'laundry-storage', nameAr: 'تنظيم الغسيل', nameEn: 'Laundry Storage', sortOrder: 4 },
    ],
  },
  {
    slug: 'smart-home',
    nameAr: 'المنزل الذكي',
    nameEn: 'Smart Home',
    descriptionAr: 'إضاءة ذكية، أنظمة أمان، مستشعرات وأجهزة التحكم المنزلي الذكي',
    descriptionEn: 'Smart lighting, smart security, sensors and connected smart home devices',
    sortOrder: 7,
    isFeatured: true,
    showOnHome: false,
    homeProductsLimit: 6,
    countryCodes: ['EG', 'SA', 'AE', 'KW', 'QA', 'JO'],
    fields: ELECTRONICS_FIELDS,
    children: [
      { slug: 'smart-lighting', nameAr: 'إضاءة ذكية', nameEn: 'Smart Lighting', sortOrder: 1 },
      { slug: 'smart-security', nameAr: 'أمان وكاميرات ذكية', nameEn: 'Smart Security', sortOrder: 2 },
      { slug: 'smart-sensors', nameAr: 'مستشعرات ذكية', nameEn: 'Smart Sensors', sortOrder: 3 },
      { slug: 'smart-home-devices', nameAr: 'أجهزة المنزل الذكي', nameEn: 'Smart Home Devices', sortOrder: 4 },
    ],
  },
  {
    slug: 'home-accessories',
    nameAr: 'إكسسوارات المنزل',
    nameEn: 'Home Accessories',
    descriptionAr: 'وسائد، مفارش، شمع معطر وإكسسوارات تكميلية للمنزل العصري',
    descriptionEn: 'Cushions, throws, scented candles and everyday modern home accessories',
    sortOrder: 8,
    isFeatured: false,
    showOnHome: false,
    homeProductsLimit: 6,
    countryCodes: ['EG', 'SA', 'AE', 'KW', 'QA', 'JO'],
    fields: DECOR_FIELDS,
    children: [
      { slug: 'cushions-throws', nameAr: 'وسائد ومفارش', nameEn: 'Cushions & Throws', sortOrder: 1 },
      { slug: 'candles-fragrances', nameAr: 'شموع ومعطرات منزلية', nameEn: 'Candles & Fragrances', sortOrder: 2 },
      { slug: 'tabletop-accents', nameAr: 'تحف وإكسسوارات طاولات', nameEn: 'Tabletop Accents', sortOrder: 3 },
    ],
  },
];

async function upsertCategoryNode(spec: CategorySpec, parentId: string | null) {
  const cat = await prisma.category.upsert({
    where: { slug: spec.slug },
    update: {
      parentId,
      nameAr: spec.nameAr,
      nameEn: spec.nameEn,
      descriptionAr: spec.descriptionAr ?? undefined,
      descriptionEn: spec.descriptionEn ?? undefined,
      sortOrder: spec.sortOrder,
      isActive: true,
      isFeatured: spec.isFeatured ?? false,
      showOnHome: spec.showOnHome ?? false,
      homeProductsLimit: spec.homeProductsLimit ?? 6,
      countryCodes: spec.countryCodes ?? ['EG'],
      archivedAt: null,
    },
    create: {
      parentId,
      slug: spec.slug,
      nameAr: spec.nameAr,
      nameEn: spec.nameEn,
      descriptionAr: spec.descriptionAr ?? null,
      descriptionEn: spec.descriptionEn ?? null,
      sortOrder: spec.sortOrder,
      isActive: true,
      isFeatured: spec.isFeatured ?? false,
      showOnHome: spec.showOnHome ?? false,
      homeProductsLimit: spec.homeProductsLimit ?? 6,
      countryCodes: spec.countryCodes ?? ['EG'],
    },
  });

  if (spec.fields && spec.fields.length > 0) {
    for (const f of spec.fields) {
      await prisma.categoryField.upsert({
        where: {
          uq_cat_field_key: {
            categoryId: cat.id,
            fieldKey: f.fieldKey,
          },
        },
        update: {
          labelAr: f.labelAr,
          labelEn: f.labelEn,
          fieldType: f.fieldType,
          isRequired: f.isRequired ?? false,
          isFilterable: f.isFilterable ?? true,
          validationRules: f.options ? { options: f.options } : {},
          sortOrder: f.sortOrder,
          isActive: true,
        },
        create: {
          categoryId: cat.id,
          fieldKey: f.fieldKey,
          labelAr: f.labelAr,
          labelEn: f.labelEn,
          fieldType: f.fieldType,
          isRequired: f.isRequired ?? false,
          isFilterable: f.isFilterable ?? true,
          validationRules: f.options ? { options: f.options } : {},
          sortOrder: f.sortOrder,
          isActive: true,
        },
      });
    }
  }

  if (spec.children && spec.children.length > 0) {
    for (const child of spec.children) {
      await upsertCategoryNode(child, cat.id);
    }
  }
}

async function main() {
  const root = await prisma.category.upsert({
    where: { slug: 'home-appliances' },
    update: {
      nameAr: 'الأجهزة الكهربائية والأثاث والديكور',
      nameEn: 'Electronics, Furniture & Home Decor',
      descriptionAr: 'تسوق الأجهزة الكهربائية والأثاث والديكور والإضاءة والمنزل الذكي',
      descriptionEn: 'Shop electronics, home appliances, furniture, decor, lighting and smart home',
      isActive: true,
      isFeatured: true,
      countryCodes: ['EG', 'SA', 'AE', 'KW', 'QA', 'JO'],
    },
    create: {
      slug: 'home-appliances',
      nameAr: 'الأجهزة الكهربائية والأثاث والديكور',
      nameEn: 'Electronics, Furniture & Home Decor',
      descriptionAr: 'تسوق الأجهزة الكهربائية والأثاث والديكور والإضاءة والمنزل الذكي',
      descriptionEn: 'Shop electronics, home appliances, furniture, decor, lighting and smart home',
      sortOrder: 4,
      isActive: true,
      isFeatured: true,
      countryCodes: ['EG', 'SA', 'AE', 'KW', 'QA', 'JO'],
    },
  });

  for (const branch of GLOBAL_HOME_TAXONOMY) {
    await upsertCategoryNode(branch, root.id);
  }

  const count = await prisma.category.count({ where: { isActive: true } });
  console.log(`Global Home/Electronics/Furniture/Decor taxonomy synced. Active categories: ${count}`);
}

main()
  .catch((err) => {
    console.error(err);
    process.exit(1);
  })
  .finally(() => prisma.$disconnect());
