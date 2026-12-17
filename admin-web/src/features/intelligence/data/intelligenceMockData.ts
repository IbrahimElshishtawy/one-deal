/**
 * Dedicated synthetic mock data layer for Deal One Intelligence (Admin Dashboard).
 *
 * Strictly demonstrative — zero API calls, zero production telemetry,
 * zero personally identifiable buyer records, and zero inferred demographics.
 */

export type IntelligenceTimeframe = '7d' | '30d' | '90d';

export interface MarketplaceCategoryIntel {
  slug: string;
  nameAr: string;
  nameEn: string;
  color: string;
  favorites: number;
  uniqueViewers: number;
  contactConversionPct: number;
  activeListings: number;
  growthPct: number;
}

export interface RegionalDemandPoint {
  governorateAr: string;
  governorateEn: string;
  cityHighlightAr: string;
  favorites: number;
  uniqueViewers: number;
  sharePct: number;
  conversionPct: number;
}

export interface TimeActivityPoint {
  labelAr: string;
  labelEn: string;
  favorites: number;
  uniqueViewers: number;
  contacts: number;
  comparisons: number;
}

export interface ProductIntelRecord {
  id: string;
  titleAr: string;
  titleEn: string;
  categorySlug: string;
  categoryNameAr: string;
  categoryNameEn: string;
  priceEgp: number;
  priceUnitAr?: string;
  cityAr: string;
  governorateAr: string;
  sellerNameAr: string;
  isVerifiedSeller: boolean;
  views: number;
  uniqueViewers: number;
  favoritesCount: number;
  comparisonsCount: number;
  contactConversionPct: number;
  categoryRank: number;
  trendDeltaPct: number;
  regionalDemand: { governorateAr: string; governorateEn: string; sharePct: number }[];
  history: { periodAr: string; periodEn: string; views: number; favorites: number; contacts: number }[];
}

export interface OptionalAgeGroupBand {
  band: string;
  labelAr: string;
  labelEn: string;
  sharePct: number;
  engagementIndex: number;
}

export interface DemoFeaturedListing {
  id: string;
  titleAr: string;
  categoryNameAr: string;
  governorateAr: string;
  priceEgp: number;
  slotLabelAr: string;
  isFeatured: boolean;
  demoCtrPct: number;
}

export interface DemoCampaignItem {
  id: string;
  nameAr: string;
  nameEn: string;
  scopeType: 'category' | 'regional' | 'sponsored';
  targetAr: string;
  status: 'active' | 'draft' | 'paused';
  estimatedReach: number;
  demoConversionPct: number;
}

export interface DemoSellerOpportunity {
  id: string;
  sellerNameAr: string;
  categoryNameAr: string;
  governorateAr: string;
  highIntentFavorites: number;
  recommendedActionAr: string;
  estimatedLiftPct: number;
}

export function formatEgp(amount: number, locale: 'ar' | 'en'): string {
  const formatted = new Intl.NumberFormat('en-US', {
    maximumFractionDigits: 0,
  }).format(amount);
  return locale === 'ar' ? `${formatted} ج.م` : `EGP ${formatted}`;
}

export function formatNumber(value: number, locale?: 'ar' | 'en'): string {
  return new Intl.NumberFormat(locale === 'ar' ? 'ar-EG' : 'en-US').format(value);
}

/** Canonical 6 Deal One marketplace categories with synchronized synthetic metrics. */
export const MARKETPLACE_CATEGORIES_INTEL: MarketplaceCategoryIntel[] = [
  {
    slug: 'real-estate',
    nameAr: 'عقارات وأراضٍ',
    nameEn: 'Real Estate & Lands',
    color: '#3B82F6',
    favorites: 18420,
    uniqueViewers: 64200,
    contactConversionPct: 14.8,
    activeListings: 3420,
    growthPct: 18.4,
  },
  {
    slug: 'cars',
    nameAr: 'سيارات وصيانة',
    nameEn: 'Cars & Maintenance',
    color: '#60A5FA',
    favorites: 15980,
    uniqueViewers: 58900,
    contactConversionPct: 16.2,
    activeListings: 2890,
    growthPct: 14.1,
  },
  {
    slug: 'home-appliances',
    nameAr: 'أجهزة وديكور',
    nameEn: 'Appliances & Decor',
    color: '#818CF8',
    favorites: 11240,
    uniqueViewers: 41600,
    contactConversionPct: 12.6,
    activeListings: 4150,
    growthPct: 11.2,
  },
  {
    slug: 'building-materials',
    nameAr: 'مواد بناء وكهرباء',
    nameEn: 'Building Materials & Electricity',
    color: '#F59E0B',
    favorites: 9650,
    uniqueViewers: 33400,
    contactConversionPct: 19.4,
    activeListings: 1960,
    growthPct: 9.7,
  },
  {
    slug: 'services',
    nameAr: 'خدمات وهندسة',
    nameEn: 'Services & Engineering',
    color: '#14B8A6',
    favorites: 8190,
    uniqueViewers: 29800,
    contactConversionPct: 21.1,
    activeListings: 1640,
    growthPct: 16.5,
  },
  {
    slug: 'fashion',
    nameAr: 'أزياء وإكسسوارات',
    nameEn: 'Fashion & Accessories',
    color: '#F472B6',
    favorites: 7420,
    uniqueViewers: 31500,
    contactConversionPct: 10.9,
    activeListings: 3780,
    growthPct: 8.3,
  },
];

export const REGIONAL_INTEREST_DATA: RegionalDemandPoint[] = [
  {
    governorateAr: 'القاهرة',
    governorateEn: 'Cairo',
    cityHighlightAr: 'التجمع الخامس • مدينة نصر • المعادي',
    favorites: 24850,
    uniqueViewers: 91200,
    sharePct: 35,
    conversionPct: 16.4,
  },
  {
    governorateAr: 'الجيزة',
    governorateEn: 'Giza',
    cityHighlightAr: 'الشيخ زايد • ٦ أكتوبر • المهندسين',
    favorites: 15620,
    uniqueViewers: 58400,
    sharePct: 22,
    conversionPct: 15.8,
  },
  {
    governorateAr: 'الإسكندرية',
    governorateEn: 'Alexandria',
    cityHighlightAr: 'سموحة • سان ستيفانو • ميامي',
    favorites: 11340,
    uniqueViewers: 43100,
    sharePct: 16,
    conversionPct: 14.2,
  },
  {
    governorateAr: 'الدقهلية',
    governorateEn: 'Dakahlia',
    cityHighlightAr: 'المنصورة • طلخا',
    favorites: 6380,
    uniqueViewers: 24900,
    sharePct: 9,
    conversionPct: 13.7,
  },
  {
    governorateAr: 'الشرقية',
    governorateEn: 'Sharqia',
    cityHighlightAr: 'العاشر من رمضان • الزقازيق',
    favorites: 5670,
    uniqueViewers: 21800,
    sharePct: 8,
    conversionPct: 15.1,
  },
  {
    governorateAr: 'دمياط والغربية ومدن القناة',
    governorateEn: 'Damietta, Gharbia & Canal',
    cityHighlightAr: 'دمياط الجديدة • طنطا • الإسماعيلية',
    favorites: 7040,
    uniqueViewers: 20000,
    sharePct: 10,
    conversionPct: 12.9,
  },
];

export const TIME_ACTIVITY_BY_RANGE: Record<IntelligenceTimeframe, TimeActivityPoint[]> = {
  '7d': [
    { labelAr: 'السبت', labelEn: 'Sat', favorites: 2140, uniqueViewers: 7900, contacts: 340, comparisons: 610 },
    { labelAr: 'الأحد', labelEn: 'Sun', favorites: 2380, uniqueViewers: 8420, contacts: 382, comparisons: 685 },
    { labelAr: 'الإثنين', labelEn: 'Mon', favorites: 2510, uniqueViewers: 8950, contacts: 410, comparisons: 720 },
    { labelAr: 'الثلاثاء', labelEn: 'Tue', favorites: 2690, uniqueViewers: 9310, contacts: 445, comparisons: 790 },
    { labelAr: 'الأربعاء', labelEn: 'Wed', favorites: 2840, uniqueViewers: 9780, contacts: 472, comparisons: 840 },
    { labelAr: 'الخميس', labelEn: 'Thu', favorites: 3120, uniqueViewers: 10640, contacts: 518, comparisons: 925 },
    { labelAr: 'الجمعة', labelEn: 'Fri', favorites: 2960, uniqueViewers: 10120, contacts: 490, comparisons: 880 },
  ],
  '30d': [
    { labelAr: 'الأسبوع ١', labelEn: 'Week 1', favorites: 15800, uniqueViewers: 58200, contacts: 2420, comparisons: 4610 },
    { labelAr: 'الأسبوع ٢', labelEn: 'Week 2', favorites: 17120, uniqueViewers: 62900, contacts: 2690, comparisons: 5080 },
    { labelAr: 'الأسبوع ٣', labelEn: 'Week 3', favorites: 18450, uniqueViewers: 66800, contacts: 2940, comparisons: 5520 },
    { labelAr: 'الأسبوع ٤', labelEn: 'Week 4', favorites: 19530, uniqueViewers: 71500, contacts: 3210, comparisons: 5990 },
  ],
  '90d': [
    { labelAr: 'أكتوبر', labelEn: 'Oct', favorites: 61400, uniqueViewers: 224000, contacts: 9350, comparisons: 17800 },
    { labelAr: 'نوفمبر', labelEn: 'Nov', favorites: 66800, uniqueViewers: 243000, contacts: 10420, comparisons: 19600 },
    { labelAr: 'ديسمبر', labelEn: 'Dec', favorites: 70900, uniqueViewers: 259400, contacts: 11260, comparisons: 21200 },
  ],
};

export const PRODUCT_INTELLIGENCE_LISTINGS: ProductIntelRecord[] = [
  {
    id: 'intel-101',
    titleAr: 'شقة ١٨٥م بالتجمع الخامس — كمبوند ماونتن فيو آي سيتي',
    titleEn: '185m² Apartment in Fifth Settlement — Mountain View iCity',
    categorySlug: 'real-estate',
    categoryNameAr: 'عقارات وأراضٍ',
    categoryNameEn: 'Real Estate & Lands',
    priceEgp: 6850000,
    cityAr: 'التجمع الخامس',
    governorateAr: 'القاهرة',
    sellerNameAr: 'مجموعة المعادي للاستثمار العقاري',
    isVerifiedSeller: true,
    views: 8420,
    uniqueViewers: 6190,
    favoritesCount: 742,
    comparisonsCount: 318,
    contactConversionPct: 18.6,
    categoryRank: 1,
    trendDeltaPct: 24.5,
    regionalDemand: [
      { governorateAr: 'القاهرة', governorateEn: 'Cairo', sharePct: 54 },
      { governorateAr: 'الجيزة', governorateEn: 'Giza', sharePct: 24 },
      { governorateAr: 'الإسكندرية', governorateEn: 'Alexandria', sharePct: 11 },
      { governorateAr: 'الشرقية', governorateEn: 'Sharqia', sharePct: 6 },
      { governorateAr: 'محافظات أخرى', governorateEn: 'Other', sharePct: 5 },
    ],
    history: [
      { periodAr: 'أسبوع ١', periodEn: 'W1', views: 1640, favorites: 142, contacts: 24 },
      { periodAr: 'أسبوع ٢', periodEn: 'W2', views: 1980, favorites: 176, contacts: 31 },
      { periodAr: 'أسبوع ٣', periodEn: 'W3', views: 2290, favorites: 201, contacts: 39 },
      { periodAr: 'أسبوع ٤', periodEn: 'W4', views: 2510, favorites: 223, contacts: 44 },
    ],
  },
  {
    id: 'intel-102',
    titleAr: 'هيونداي توسان 2024 فئة Shadow — عداد ٨٬٠٠٠ كم',
    titleEn: 'Hyundai Tucson 2024 Shadow — 8,000 km',
    categorySlug: 'cars',
    categoryNameAr: 'سيارات وصيانة',
    categoryNameEn: 'Cars & Maintenance',
    priceEgp: 1920000,
    cityAr: 'مدينة نصر',
    governorateAr: 'القاهرة',
    sellerNameAr: 'معرض النيل أوتو المعتمد',
    isVerifiedSeller: true,
    views: 11250,
    uniqueViewers: 8430,
    favoritesCount: 918,
    comparisonsCount: 465,
    contactConversionPct: 21.4,
    categoryRank: 1,
    trendDeltaPct: 31.2,
    regionalDemand: [
      { governorateAr: 'القاهرة', governorateEn: 'Cairo', sharePct: 46 },
      { governorateAr: 'الجيزة', governorateEn: 'Giza', sharePct: 22 },
      { governorateAr: 'الإسكندرية', governorateEn: 'Alexandria', sharePct: 16 },
      { governorateAr: 'الدقهلية', governorateEn: 'Dakahlia', sharePct: 9 },
      { governorateAr: 'محافظات أخرى', governorateEn: 'Other', sharePct: 7 },
    ],
    history: [
      { periodAr: 'أسبوع ١', periodEn: 'W1', views: 2180, favorites: 185, contacts: 38 },
      { periodAr: 'أسبوع ٢', periodEn: 'W2', views: 2640, favorites: 219, contacts: 46 },
      { periodAr: 'أسبوع ٣', periodEn: 'W3', views: 3010, favorites: 248, contacts: 53 },
      { periodAr: 'أسبوع ٤', periodEn: 'W4', views: 3420, favorites: 266, contacts: 60 },
    ],
  },
  {
    id: 'intel-103',
    titleAr: 'طن حديد عز أطوال ١٠ و ١٢ مم — تسليم أرض المخزن',
    titleEn: 'Ezz Steel Rebar (10/12mm) — Direct Warehouse Delivery',
    categorySlug: 'building-materials',
    categoryNameAr: 'مواد بناء وكهرباء',
    categoryNameEn: 'Building Materials & Electricity',
    priceEgp: 39800,
    priceUnitAr: '/ طن',
    cityAr: 'العاشر من رمضان',
    governorateAr: 'الشرقية',
    sellerNameAr: 'الدلتا لتجارة حديد التسليح',
    isVerifiedSeller: true,
    views: 6890,
    uniqueViewers: 4920,
    favoritesCount: 534,
    comparisonsCount: 289,
    contactConversionPct: 24.8,
    categoryRank: 1,
    trendDeltaPct: 16.8,
    regionalDemand: [
      { governorateAr: 'الشرقية', governorateEn: 'Sharqia', sharePct: 31 },
      { governorateAr: 'القاهرة', governorateEn: 'Cairo', sharePct: 29 },
      { governorateAr: 'الجيزة', governorateEn: 'Giza', sharePct: 18 },
      { governorateAr: 'الدقهلية', governorateEn: 'Dakahlia', sharePct: 13 },
      { governorateAr: 'محافظات أخرى', governorateEn: 'Other', sharePct: 9 },
    ],
    history: [
      { periodAr: 'أسبوع ١', periodEn: 'W1', views: 1490, favorites: 112, contacts: 28 },
      { periodAr: 'أسبوع ٢', periodEn: 'W2', views: 1680, favorites: 131, contacts: 33 },
      { periodAr: 'أسبوع ٣', periodEn: 'W3', views: 1790, favorites: 141, contacts: 35 },
      { periodAr: 'أسبوع ٤', periodEn: 'W4', views: 1930, favorites: 150, contacts: 37 },
    ],
  },
  {
    id: 'intel-104',
    titleAr: 'باقة تشطيب شقة الترا سوبر لوكس + تصميم 3D كامل',
    titleEn: 'Ultra Super Lux Apartment Finishing + 3D Design',
    categorySlug: 'services',
    categoryNameAr: 'خدمات وهندسة',
    categoryNameEn: 'Services & Engineering',
    priceEgp: 4200,
    priceUnitAr: '/ م²',
    cityAr: 'القاهرة الجديدة',
    governorateAr: 'القاهرة',
    sellerNameAr: 'مكتب أركيتكتس للتصميم والتشطيب',
    isVerifiedSeller: true,
    views: 5410,
    uniqueViewers: 4120,
    favoritesCount: 486,
    comparisonsCount: 241,
    contactConversionPct: 23.1,
    categoryRank: 2,
    trendDeltaPct: 19.3,
    regionalDemand: [
      { governorateAr: 'القاهرة', governorateEn: 'Cairo', sharePct: 52 },
      { governorateAr: 'الجيزة', governorateEn: 'Giza', sharePct: 29 },
      { governorateAr: 'الإسكندرية', governorateEn: 'Alexandria', sharePct: 12 },
      { governorateAr: 'محافظات أخرى', governorateEn: 'Other', sharePct: 7 },
    ],
    history: [
      { periodAr: 'أسبوع ١', periodEn: 'W1', views: 1120, favorites: 98, contacts: 21 },
      { periodAr: 'أسبوع ٢', periodEn: 'W2', views: 1310, favorites: 118, contacts: 27 },
      { periodAr: 'أسبوع ٣', periodEn: 'W3', views: 1440, favorites: 131, contacts: 31 },
      { periodAr: 'أسبوع ٤', periodEn: 'W4', views: 1540, favorites: 139, contacts: 33 },
    ],
  },
  {
    id: 'intel-105',
    titleAr: 'غرفة نوم مودرن خشب زان أحمر كامل — دمياط الجديدة',
    titleEn: 'Modern Solid Beechwood Bedroom Set — New Damietta',
    categorySlug: 'home-appliances',
    categoryNameAr: 'أجهزة وديكور',
    categoryNameEn: 'Appliances & Decor',
    priceEgp: 68500,
    cityAr: 'دمياط الجديدة',
    governorateAr: 'دمياط',
    sellerNameAr: 'أثاث الشريف للأخشاب',
    isVerifiedSeller: true,
    views: 4980,
    uniqueViewers: 3860,
    favoritesCount: 429,
    comparisonsCount: 196,
    contactConversionPct: 15.4,
    categoryRank: 2,
    trendDeltaPct: 12.1,
    regionalDemand: [
      { governorateAr: 'القاهرة', governorateEn: 'Cairo', sharePct: 38 },
      { governorateAr: 'دمياط', governorateEn: 'Damietta', sharePct: 21 },
      { governorateAr: 'الإسكندرية', governorateEn: 'Alexandria', sharePct: 17 },
      { governorateAr: 'الدقهلية', governorateEn: 'Dakahlia', sharePct: 14 },
      { governorateAr: 'محافظات أخرى', governorateEn: 'Other', sharePct: 10 },
    ],
    history: [
      { periodAr: 'أسبوع ١', periodEn: 'W1', views: 1080, favorites: 92, contacts: 14 },
      { periodAr: 'أسبوع ٢', periodEn: 'W2', views: 1210, favorites: 104, contacts: 16 },
      { periodAr: 'أسبوع ٣', periodEn: 'W3', views: 1320, favorites: 115, contacts: 18 },
      { periodAr: 'أسبوع ٤', periodEn: 'W4', views: 1370, favorites: 118, contacts: 18 },
    ],
  },
  {
    id: 'intel-106',
    titleAr: 'ساعة تيسو PRX باورماتيك 80 أصلية بالعلبة والضمان',
    titleEn: 'Tissot PRX Powermatic 80 Automatic Watch',
    categorySlug: 'fashion',
    categoryNameAr: 'أزياء وإكسسوارات',
    categoryNameEn: 'Fashion & Accessories',
    priceEgp: 24500,
    cityAr: 'الزمالك',
    governorateAr: 'القاهرة',
    sellerNameAr: 'بوتيك تايم زون للساعات',
    isVerifiedSeller: true,
    views: 3760,
    uniqueViewers: 2940,
    favoritesCount: 368,
    comparisonsCount: 144,
    contactConversionPct: 13.8,
    categoryRank: 1,
    trendDeltaPct: 14.9,
    regionalDemand: [
      { governorateAr: 'القاهرة', governorateEn: 'Cairo', sharePct: 49 },
      { governorateAr: 'الجيزة', governorateEn: 'Giza', sharePct: 25 },
      { governorateAr: 'الإسكندرية', governorateEn: 'Alexandria', sharePct: 18 },
      { governorateAr: 'محافظات أخرى', governorateEn: 'Other', sharePct: 8 },
    ],
    history: [
      { periodAr: 'أسبوع ١', periodEn: 'W1', views: 810, favorites: 76, contacts: 10 },
      { periodAr: 'أسبوع ٢', periodEn: 'W2', views: 920, favorites: 88, contacts: 12 },
      { periodAr: 'أسبوع ٣', periodEn: 'W3', views: 980, favorites: 97, contacts: 14 },
      { periodAr: 'أسبوع ٤', periodEn: 'W4', views: 1050, favorites: 107, contacts: 15 },
    ],
  },
];

/**
 * Optional, self-reported synthetic age-group bands.
 * Never inferred from behavior, clicks, or imagery.
 */
export const OPTIONAL_AGE_GROUPS_SYNTHETIC: OptionalAgeGroupBand[] = [
  { band: '18-24', labelAr: '١٨ – ٢٤ سنة (اختياري)', labelEn: '18–24 (Opt-in)', sharePct: 14, engagementIndex: 72 },
  { band: '25-34', labelAr: '٢٥ – ٣٤ سنة (اختياري)', labelEn: '25–34 (Opt-in)', sharePct: 38, engagementIndex: 94 },
  { band: '35-44', labelAr: '٣٥ – ٤٤ سنة (اختياري)', labelEn: '35–44 (Opt-in)', sharePct: 29, engagementIndex: 89 },
  { band: '45-54', labelAr: '٤٥ – ٥٤ سنة (اختياري)', labelEn: '45–54 (Opt-in)', sharePct: 13, engagementIndex: 81 },
  { band: '55+', labelAr: '+٥٥ سنة (اختياري)', labelEn: '55+ (Opt-in)', sharePct: 6, engagementIndex: 68 },
];

export const INITIAL_DEMO_FEATURED_LISTINGS: DemoFeaturedListing[] = [
  {
    id: 'df-1',
    titleAr: 'شقة ١٨٥م بالتجمع الخامس — ماونتن فيو آي سيتي',
    categoryNameAr: 'عقارات وأراضٍ',
    governorateAr: 'القاهرة',
    priceEgp: 6850000,
    slotLabelAr: 'الواجهة الرئيسية — موضع #١',
    isFeatured: true,
    demoCtrPct: 6.8,
  },
  {
    id: 'df-2',
    titleAr: 'هيونداي توسان 2024 فئة Shadow — عداد ٨٬٠٠٠ كم',
    categoryNameAr: 'سيارات وصيانة',
    governorateAr: 'القاهرة',
    priceEgp: 1920000,
    slotLabelAr: 'بوابة السيارات — موضع مميز',
    isFeatured: true,
    demoCtrPct: 7.4,
  },
  {
    id: 'df-3',
    titleAr: 'طن حديد عز أطوال ١٠ و ١٢ مم — العاشر من رمضان',
    categoryNameAr: 'مواد بناء وكهرباء',
    governorateAr: 'الشرقية',
    priceEgp: 39800,
    slotLabelAr: 'مواد البناء — أعلى القائمة',
    isFeatured: false,
    demoCtrPct: 5.2,
  },
  {
    id: 'df-4',
    titleAr: 'غرفة نوم مودرن خشب زان أحمر كامل — دمياط الجديدة',
    categoryNameAr: 'أجهزة وديكور',
    governorateAr: 'دمياط',
    priceEgp: 68500,
    slotLabelAr: 'الأجهزة والديكور — ترشيح مختار',
    isFeatured: false,
    demoCtrPct: 4.9,
  },
];

export const INITIAL_DEMO_CAMPAIGNS: DemoCampaignItem[] = [
  {
    id: 'cmp-1',
    nameAr: 'حملة عقارات القاهرة الجديدة والشيخ زايد',
    nameEn: 'New Cairo & Sheikh Zayed Real Estate Spotlight',
    scopeType: 'regional',
    targetAr: 'القاهرة والجيزة',
    status: 'active',
    estimatedReach: 48200,
    demoConversionPct: 16.4,
  },
  {
    id: 'cmp-2',
    nameAr: 'موسم تجهيز وتشطيب الشقق — مواد بناء وخدمات',
    nameEn: 'Home Finishing Season — Materials & Engineering',
    scopeType: 'category',
    targetAr: 'مواد بناء وكهرباء • خدمات وهندسة',
    status: 'active',
    estimatedReach: 34900,
    demoConversionPct: 19.2,
  },
  {
    id: 'cmp-3',
    nameAr: 'موضع رعاية معرض السيارات المعتمدة — الإسكندرية',
    nameEn: 'Verified Auto Showrooms Sponsored Slot — Alexandria',
    scopeType: 'sponsored',
    targetAr: 'سيارات وصيانة • الإسكندرية',
    status: 'paused',
    estimatedReach: 27400,
    demoConversionPct: 14.7,
  },
  {
    id: 'cmp-4',
    nameAr: 'عروض الأجهزة المنزلية والديكور — الدلتا',
    nameEn: 'Appliances & Decor Campaign — Nile Delta',
    scopeType: 'regional',
    targetAr: 'الدقهلية • دمياط • الغربية',
    status: 'draft',
    estimatedReach: 19800,
    demoConversionPct: 12.1,
  },
];

export const DEMO_SELLER_OPPORTUNITIES: DemoSellerOpportunity[] = [
  {
    id: 'opp-1',
    sellerNameAr: 'مجموعة المعادي للاستثمار العقاري',
    categoryNameAr: 'عقارات وأراضٍ',
    governorateAr: 'القاهرة',
    highIntentFavorites: 742,
    recommendedActionAr: 'ترقية إلى باقة الظهور المميز الأسبوعية (معاينة تجريبية)',
    estimatedLiftPct: 28,
  },
  {
    id: 'opp-2',
    sellerNameAr: 'معرض النيل أوتو المعتمد',
    categoryNameAr: 'سيارات وصيانة',
    governorateAr: 'القاهرة',
    highIntentFavorites: 918,
    recommendedActionAr: 'إبراز ضمن مقارنات سيارات 2024 الأعلى طلباً (معاينة تجريبية)',
    estimatedLiftPct: 34,
  },
  {
    id: 'opp-3',
    sellerNameAr: 'الدلتا لتجارة حديد التسليح',
    categoryNameAr: 'مواد بناء وكهرباء',
    governorateAr: 'الشرقية',
    highIntentFavorites: 534,
    recommendedActionAr: 'حملة إقليمية لمقاولي العاشر من رمضان والدلتا (معاينة تجريبية)',
    estimatedLiftPct: 22,
  },
];

export const DEMO_COMMERCIAL_REPORT_SERIES = [
  { monthAr: 'أغسطس', monthEn: 'Aug', featuredClicks: 4200, campaignLeads: 680, sponsoredViews: 19400 },
  { monthAr: 'سبتمبر', monthEn: 'Sep', featuredClicks: 4950, campaignLeads: 790, sponsoredViews: 22800 },
  { monthAr: 'أكتوبر', monthEn: 'Oct', featuredClicks: 5640, campaignLeads: 910, sponsoredViews: 26100 },
  { monthAr: 'نوفمبر', monthEn: 'Nov', featuredClicks: 6320, campaignLeads: 1040, sponsoredViews: 29400 },
  { monthAr: 'ديسمبر', monthEn: 'Dec', featuredClicks: 7180, campaignLeads: 1190, sponsoredViews: 33200 },
];
