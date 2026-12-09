export const SUPPORTED_FILTER_OPERATORS = [
  'eq',
  'neq',
  'gt',
  'lt',
  'gte',
  'lte',
  'between',
  'in',
  'not_in',
  'contains',
  'bool',
  'exists',
] as const;

export type FilterOperator = (typeof SUPPORTED_FILTER_OPERATORS)[number];

export const SUPPORTED_CONTROL_TYPES = [
  'text',
  'number',
  'number_range',
  'price_range',
  'slider',
  'boolean',
  'single_select',
  'multi_select',
  'searchable_select',
  'date_range',
  'color_selector',
  'size_selector',
  'location_selector',
  'tags',
  'dependent_select',
] as const;

export type FilterControlType = (typeof SUPPORTED_CONTROL_TYPES)[number];

export const SUPPORTED_DATA_TYPES = [
  'string',
  'number',
  'boolean',
  'date',
  'array',
  'object',
] as const;

export type FilterDataType = (typeof SUPPORTED_DATA_TYPES)[number];

export const FILTER_SECURITY_LIMITS = {
  MAX_CLAUSES: 25,
  MAX_NESTING_DEPTH: 3,
  MAX_IN_VALUES: 30,
  MAX_STRING_VALUE_LENGTH: 120,
  SLOW_QUERY_THRESHOLD_MS: 300,
  KEY_REGEX: /^[a-z][a-z0-9_]{0,63}$/,
} as const;

export interface FilterClause {
  key: string;
  operator?: FilterOperator;
  value?: unknown;
  min?: number | string;
  max?: number | string;
}

export interface FilterGroupClause {
  logic: 'AND' | 'OR';
  clauses: Array<FilterClause | FilterGroupClause>;
}

export interface SortOptionConfig {
  value: string;
  labelAr: string;
  labelEn: string;
  categoryOnly?: boolean;
}

export const UNIVERSAL_SORT_OPTIONS: SortOptionConfig[] = [
  { value: 'recommended', labelAr: 'الأكثر ملاءمة', labelEn: 'Recommended' },
  { value: 'newest', labelAr: 'الأحدث', labelEn: 'Newest' },
  { value: 'oldest', labelAr: 'الأقدم', labelEn: 'Oldest' },
  { value: 'price_asc', labelAr: 'السعر: من الأقل للأعلى', labelEn: 'Price: Low to High' },
  { value: 'price_desc', labelAr: 'السعر: من الأعلى للأقل', labelEn: 'Price: High to Low' },
  { value: 'most_viewed', labelAr: 'الأكثر مشاهدة', labelEn: 'Most Viewed' },
  { value: 'most_favorited', labelAr: 'الأكثر حفظاً', labelEn: 'Most Favorited' },
  { value: 'recently_updated', labelAr: 'تم تحديثه مؤخراً', labelEn: 'Recently Updated' },
];

export const CATEGORY_SORT_OPTIONS: Record<string, SortOptionConfig[]> = {
  'real-estate': [
    {
      value: 'price_per_sqm_asc',
      labelAr: 'أقل سعر للمتر المربع',
      labelEn: 'Lowest Price / m²',
      categoryOnly: true,
    },
  ],
  cars: [
    {
      value: 'year_desc',
      labelAr: 'أحدث سنة موديل',
      labelEn: 'Newest Model Year',
      categoryOnly: true,
    },
    {
      value: 'mileage_asc',
      labelAr: 'أقل كيلومترات',
      labelEn: 'Lowest Mileage',
      categoryOnly: true,
    },
  ],
  'building-materials': [
    {
      value: 'price_asc',
      labelAr: 'أقل سعر للوحدة',
      labelEn: 'Lowest Unit Price',
      categoryOnly: true,
    },
  ],
  services: [
    {
      value: 'experience_desc',
      labelAr: 'الأكثر خبرة',
      labelEn: 'Most Experienced',
      categoryOnly: true,
    },
  ],
};

export function getSortOptionsForRootSlug(rootSlug?: string | null): SortOptionConfig[] {
  const extra = rootSlug ? (CATEGORY_SORT_OPTIONS[rootSlug] ?? []) : [];
  const seen = new Set<string>();
  const merged: SortOptionConfig[] = [];
  for (const item of [...UNIVERSAL_SORT_OPTIONS, ...extra]) {
    if (!seen.has(item.value)) {
      seen.add(item.value);
      merged.push(item);
    }
  }
  return merged;
}

export interface UniversalFilterAvailability {
  price: {
    enabled: boolean;
    supportsNegotiable: boolean;
    supportsFree: boolean;
    currencies: string[];
    unitAware: boolean;
  };
  location: {
    enabled: boolean;
    supportsRadius: boolean;
    requiresGps: false;
  };
  listingKind: {
    enabled: boolean;
    options: Array<{ value: string; labelAr: string; labelEn: string }>;
  };
  condition: {
    enabled: boolean;
    options: Array<{ value: string; labelAr: string; labelEn: string }>;
  };
  seller: {
    verifiedOnly: boolean;
    sellerTypes: Array<{ value: string; labelAr: string; labelEn: string }>;
  };
  details: {
    featured: boolean;
    hasImages: boolean;
    hasVideo: boolean;
    publishedDateRange: boolean;
    updatedDateRange: boolean;
  };
}

export function getUniversalFiltersForCategory(
  rootSlug?: string | null,
  subSlug?: string | null,
): UniversalFilterAvailability {
  const isLand = subSlug === 'lands-for-sale';
  const isServices = rootSlug === 'services';
  const isBuildingMaterials = rootSlug === 'building-materials';
  const isRealEstate = rootSlug === 'real-estate';
  const isCars = rootSlug === 'cars';

  let listingKindOptions: Array<{ value: string; labelAr: string; labelEn: string }> = [
    { value: 'sale', labelAr: 'للبيع', labelEn: 'For Sale' },
    { value: 'rent', labelAr: 'للإيجار', labelEn: 'For Rent' },
    { value: 'product', labelAr: 'منتج', labelEn: 'Product' },
    { value: 'service', labelAr: 'خدمة', labelEn: 'Service' },
  ];

  if (isRealEstate) {
    listingKindOptions = [
      { value: 'sale', labelAr: 'للبيع', labelEn: 'For Sale' },
      { value: 'rent', labelAr: 'للإيجار', labelEn: 'For Rent' },
    ];
  } else if (isCars) {
    listingKindOptions = [
      { value: 'sale', labelAr: 'للبيع', labelEn: 'For Sale' },
      { value: 'rent', labelAr: 'للإيجار', labelEn: 'For Rent' },
      { value: 'product', labelAr: 'قطع غيار', labelEn: 'Parts' },
    ];
  } else if (isServices) {
    listingKindOptions = [{ value: 'service', labelAr: 'خدمة', labelEn: 'Service' }];
  } else if (isBuildingMaterials || rootSlug === 'home-appliances' || rootSlug === 'fashion') {
    listingKindOptions = [
      { value: 'product', labelAr: 'منتج للبيع', labelEn: 'Product' },
      { value: 'sale', labelAr: 'للبيع', labelEn: 'For Sale' },
    ];
  }

  return {
    price: {
      enabled: true,
      supportsNegotiable: true,
      supportsFree: !isRealEstate && !isCars,
      currencies: ['EGP', 'SAR', 'AED', 'USD'],
      unitAware: isBuildingMaterials,
    },
    location: {
      enabled: true,
      supportsRadius: true,
      requiresGps: false,
    },
    listingKind: {
      enabled: listingKindOptions.length > 1,
      options: listingKindOptions,
    },
    condition: {
      enabled: !isServices && !isLand && !isRealEstate,
      options: [
        { value: 'NEW', labelAr: 'جديد', labelEn: 'New' },
        { value: 'USED', labelAr: 'مستعمل', labelEn: 'Used' },
        { value: 'REFURBISHED', labelAr: 'مجدد', labelEn: 'Refurbished' },
      ],
    },
    seller: {
      verifiedOnly: true,
      sellerTypes: [
        { value: 'INDIVIDUAL', labelAr: 'فرد', labelEn: 'Individual' },
        { value: 'BUSINESS', labelAr: 'شركة / معرض', labelEn: 'Business' },
        { value: 'SERVICE_PROVIDER', labelAr: 'مقدم خدمة', labelEn: 'Service Provider' },
      ],
    },
    details: {
      featured: true,
      hasImages: true,
      hasVideo: true,
      publishedDateRange: true,
      updatedDateRange: true,
    },
  };
}
