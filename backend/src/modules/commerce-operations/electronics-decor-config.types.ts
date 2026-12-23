export interface QuickCategoryConfig {
  id: string;
  slug: string;
  titleAr: string;
  titleEn: string;
  icon: string;
  enabled: boolean;
  sortOrder: number;
}

export type HomeSectionType =
  | 'banners'
  | 'shop_by_room'
  | 'shop_the_look'
  | 'smart_bundles'
  | 'verified_pre_owned'
  | 'brands_and_stores'
  | 'todays_deals'
  | 'verified_stores'
  | 'latest_products';

export interface HomeSectionConfig {
  id: string;
  type: HomeSectionType;
  titleAr: string;
  titleEn: string;
  enabled: boolean;
  sortOrder: number;
  maxItems: number;
}

export interface ProductPoliciesConfig {
  allowUsedItems: boolean;
  requireWarrantyForNew: boolean;
  requireWarrantyForUsed: boolean;
  maxImages: number;
  minImages: number;
  requireBrandAndModel: boolean;
  autoApproveVerifiedSellers: boolean;
  requiredFieldsByCategory: Record<string, string[]>;
}

export interface CommercialSettingsConfig {
  maxDiscountPercent: number;
  defaultShippingFeeEgp: number;
  freeShippingThresholdEgp: number;
  returnWindowDays: number;
  lowStockThreshold: number;
  commissionPercent: number;
  allowCod: boolean;
  allowBankTransfer: boolean;
}

export interface ElectronicsDecorFeatureFlags {
  enableUsedMarketplace: boolean;
  enableFlashDeals: boolean;
  enableSellerChat: boolean;
  enableReturns: boolean;
  enableProductComparison: boolean;
  enableVerifiedStoresStrip: boolean;
}

export interface HeroBannerConfig {
  enabled: boolean;
  imageUrl: string;
  badgeAr: string;
  badgeEn: string;
  titleAr: string;
  titleEn: string;
  subtitleAr: string;
  subtitleEn: string;
}

export interface StoreStoriesConfig {
  enabled: boolean;
  titleAr: string;
  titleEn: string;
  pinnedStoreIds: string[];
  hiddenStoreIds: string[];
  maxItems: number;
}

export interface ElectronicsDecorConfig {
  version: number;
  sectionSlug: string;
  defaultCategorySlug: string;
  heroBanner: HeroBannerConfig;
  storeStories: StoreStoriesConfig;
  quickCategories: QuickCategoryConfig[];
  homeSections: HomeSectionConfig[];
  productPolicies: ProductPoliciesConfig;
  commercialSettings: CommercialSettingsConfig;
  featureFlags: ElectronicsDecorFeatureFlags;
  updatedAt?: string;
}

export const ELECTRONICS_DECOR_SETTING_KEY =
  'marketplace.electronics_decor.config';

export const DEFAULT_ELECTRONICS_DECOR_CONFIG: ElectronicsDecorConfig = {
  version: 1,
  sectionSlug: 'home-appliances',
  defaultCategorySlug: 'home-appliances',
  heroBanner: {
    enabled: true,
    imageUrl: '',
    badgeAr: 'تجربة تسوق متكاملة للمنزل',
    badgeEn: 'Curated Home & Decor',
    titleAr: 'جدّد بيتك بأحدث الأجهزة والديكور',
    titleEn: 'Elevate Your Home & Living',
    subtitleAr: 'تشكيلة مختارة من المعارض الموثقة بأفضل العروض اليومية',
    subtitleEn: 'Handpicked appliances & decor from verified showrooms',
  },
  storeStories: {
    enabled: true,
    titleAr: 'اكتشف المتاجر',
    titleEn: 'Discover Stores',
    pinnedStoreIds: [],
    hiddenStoreIds: [],
    maxItems: 12,
  },
  quickCategories: [
    {
      id: 'all',
      slug: 'home-appliances',
      titleAr: 'الكل',
      titleEn: 'All',
      icon: 'apps',
      enabled: true,
      sortOrder: 0,
    },
    {
      id: 'large-appliances',
      slug: 'large-appliances',
      titleAr: 'أجهزة كبيرة',
      titleEn: 'Large Appliances',
      icon: 'kitchen',
      enabled: true,
      sortOrder: 1,
    },
    {
      id: 'screens',
      slug: 'tvs-screens',
      titleAr: 'شاشات',
      titleEn: 'Screens & TVs',
      icon: 'tv',
      enabled: true,
      sortOrder: 2,
    },
    {
      id: 'furniture',
      slug: 'furniture',
      titleAr: 'أثاث',
      titleEn: 'Furniture',
      icon: 'chair',
      enabled: true,
      sortOrder: 3,
    },
    {
      id: 'decor-lighting',
      slug: 'decor-lighting',
      titleAr: 'ديكور وإضاءة',
      titleEn: 'Decor & Lighting',
      icon: 'lightbulb',
      enabled: true,
      sortOrder: 4,
    },
    {
      id: 'used',
      slug: 'used-appliances',
      titleAr: 'مستعمل',
      titleEn: 'Used',
      icon: 'recycling',
      enabled: true,
      sortOrder: 5,
    },
  ],
  homeSections: [
    {
      id: 'banners',
      type: 'banners',
      titleAr: 'العروض المميزة',
      titleEn: 'Featured Banners',
      enabled: true,
      sortOrder: 0,
      maxItems: 5,
    },
    {
      id: 'todays_deals',
      type: 'todays_deals',
      titleAr: 'عروض اليوم',
      titleEn: "Today's Deals",
      enabled: true,
      sortOrder: 1,
      maxItems: 10,
    },
    {
      id: 'verified_stores',
      type: 'verified_stores',
      titleAr: 'معارض ومتاجر موثقة',
      titleEn: 'Verified Stores & Showrooms',
      enabled: true,
      sortOrder: 2,
      maxItems: 10,
    },
    {
      id: 'latest_products',
      type: 'latest_products',
      titleAr: 'أحدث المنتجات',
      titleEn: 'Latest Products',
      enabled: true,
      sortOrder: 3,
      maxItems: 20,
    },
  ],
  productPolicies: {
    allowUsedItems: true,
    requireWarrantyForNew: true,
    requireWarrantyForUsed: false,
    maxImages: 10,
    minImages: 1,
    requireBrandAndModel: true,
    autoApproveVerifiedSellers: false,
    requiredFieldsByCategory: {
      'large-appliances': ['brand', 'model', 'warrantyMonths'],
      'tvs-screens': ['brand', 'model', 'screenSize', 'warrantyMonths'],
      furniture: ['material', 'dimensions'],
      'decor-lighting': ['material'],
    },
  },
  commercialSettings: {
    maxDiscountPercent: 70,
    defaultShippingFeeEgp: 75,
    freeShippingThresholdEgp: 3000,
    returnWindowDays: 14,
    lowStockThreshold: 5,
    commissionPercent: 5,
    allowCod: true,
    allowBankTransfer: true,
  },
  featureFlags: {
    enableUsedMarketplace: true,
    enableFlashDeals: true,
    enableSellerChat: true,
    enableReturns: true,
    enableProductComparison: true,
    enableVerifiedStoresStrip: true,
  },
};
