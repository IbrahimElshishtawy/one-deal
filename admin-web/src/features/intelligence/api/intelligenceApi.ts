import { useQuery } from '@tanstack/react-query';
import { apiClient } from '../../../core/api/client';

export type IntelligenceTimeframe = '7d' | '30d' | '90d';
export type ProductIntelSort = 'score' | 'views' | 'favorites' | 'contacts' | 'comparisons';

export interface UnavailableMetricMeta {
  available: false;
  reason: string;
}

export interface InterestConversionBreakdown {
  totalFavorites: number;
  classifiedCount: number;
  unclassifiedCount: number;
  classificationCoveragePct: number | null;
  stages: {
    INTERESTED: number;
    REVIEWING: number;
    CONTACTED: number;
    SHORTLISTED: number;
    PURCHASED: number;
    NOT_INTERESTED: number;
  };
  rates: {
    interestContactRatePct: number | null;
    purchaseIntentRatePct: number | null;
    purchasedStatusRatePct: number | null;
  };
  disclaimers: {
    purchasedStatus: string;
  };
}

export interface MarketOverviewResponse {
  timeframe: IntelligenceTimeframe;
  window: { from: string; to: string; days: number };
  kpis: {
    totalFavorites: number;
    totalViews: number;
    listingViewerReach: number;
    comparisonEvents: number;
    contacts: {
      totalPhoneReveals: number;
      uniquePhoneRevealPairs: number;
      conversationsStarted: number;
      conversationsWithFirstMessage: number;
      uniqueContactPairs: number;
      perListingContactRatePct: number | null;
    };
  };
  interestConversion: InterestConversionBreakdown;
  popularCategories: Array<{
    categoryId: string;
    slug: string;
    nameAr: string;
    nameEn: string;
    activeListings: number;
    favorites: number;
    views: number;
    listingViewerReach: number;
    uniqueContacts: number;
  }>;
  trendingListings: Array<{
    listingId: string;
    title: string;
    price: number;
    currency: string;
    categorySlug: string;
    categoryNameAr: string;
    categoryNameEn: string;
    governorateAr: string;
    governorateEn: string;
    views: number;
    uniqueViewers: number;
    favorites: number;
    comparisons: number;
    uniqueContacts: number;
    score: number;
  }>;
  regionalDemand: Array<{
    governorateId: number;
    nameAr: string;
    nameEn: string;
    activeListings: number;
    favorites: number;
    views: number;
    uniqueContacts: number;
  }>;
  historicalActivity: Array<{
    day: string;
    views: number;
    favorites: number;
    comparisons: number;
    contacts: number;
  }>;
  metricAvailability: {
    crossListingUniqueViewers: UnavailableMetricMeta;
    listingViewerReachNote: string;
    purchasedStatusNote: string;
    regionalDemandNote: string;
  };
}

export interface ProductIntelligenceItem {
  listingId: string;
  title: string;
  price: number;
  currency: string;
  availabilityStatus: string;
  categorySlug: string;
  categoryNameAr: string;
  categoryNameEn: string;
  governorateAr: string;
  governorateEn: string;
  cityAr: string;
  cityEn: string;
  sellerName: string;
  views: number;
  uniqueViewers: number;
  favorites: number;
  comparisons: number;
  uniqueContacts: number;
  contactRatePct: number | null;
  score: number;
}

export interface ProductIntelligenceListResponse {
  timeframe: IntelligenceTimeframe;
  window: { from: string; to: string; days: number };
  data: ProductIntelligenceItem[];
  meta: {
    total: number;
    page: number;
    limit: number;
    totalPages: number;
  };
}

export interface ProductDetailIntelligenceResponse {
  timeframe: IntelligenceTimeframe;
  window: { from: string; to: string; days: number };
  listing: {
    id: string;
    title: string;
    price: number;
    currency: string;
    availabilityStatus: string;
    category: { id: string; slug: string; nameAr: string; nameEn: string };
    governorateAr: string;
    governorateEn: string;
    cityAr: string;
    cityEn: string;
    sellerName: string;
    createdAt: string;
  };
  metrics: {
    views: number;
    uniqueViewers: number;
    favorites: number;
    comparisons: number;
    uniqueComparisonSets: number;
    contacts: {
      totalPhoneReveals: number;
      uniquePhoneRevealPairs: number;
      conversationsStarted: number;
      conversationsWithFirstMessage: number;
      uniqueContactPairs: number;
      contactRatePct: number | null;
    };
    categoryRank: number | null;
    categoryTotalListings: number;
  };
  interestConversion: InterestConversionBreakdown;
  historicalPerformance: Array<{
    day: string;
    views: number;
    favorites: number;
    comparisons: number;
    contacts: number;
  }>;
  regionalDemand: {
    available: boolean;
    reason: string;
    listingGovernorate: { nameAr: string; nameEn: string };
  };
}

export interface AudienceInsightsResponse {
  timeframe: IntelligenceTimeframe;
  window: { from: string; to: string; days: number };
  kpis: {
    activeSavers: number;
    activeInquirers: number;
    totalActiveUsers: number;
    totalFavorites: number;
  };
  regionalDistribution: Array<{
    governorateId: number;
    nameAr: string;
    nameEn: string;
    favorites: number;
    views: number;
    uniqueContacts: number;
  }>;
  categoryInterests: Array<{
    categoryId: string;
    slug: string;
    nameAr: string;
    nameEn: string;
    favorites: number;
    uniqueSavers: number;
    views: number;
  }>;
  languageDistribution: Array<{ language: string; count: number }>;
  deviceDistribution: {
    available: boolean;
    items: Array<{ platform: string; count: number }>;
    note?: string;
  };
  interestDistribution: InterestConversionBreakdown;
  ageCohorts: UnavailableMetricMeta;
  privacyGuardrails: {
    aggregatedOnly: boolean;
    privateNotesExcluded: boolean;
    crossListingUniqueViewers: UnavailableMetricMeta;
  };
}

export const intelligenceApi = {
  getMarketOverview: (
    params: {
      timeframe: IntelligenceTimeframe;
      categorySlug?: string;
      governorate?: string;
    },
    signal?: AbortSignal,
  ) =>
    apiClient.get<MarketOverviewResponse>(
      '/admin/intelligence/market-overview',
      {
        timeframe: params.timeframe,
        ...(params.categorySlug ? { categorySlug: params.categorySlug } : {}),
        ...(params.governorate ? { governorate: params.governorate } : {}),
      },
      { signal },
    ),

  getProducts: (
    params: {
      timeframe: IntelligenceTimeframe;
      categorySlug?: string;
      search?: string;
      sortBy?: ProductIntelSort;
      page?: number;
      limit?: number;
    },
    signal?: AbortSignal,
  ) =>
    apiClient.get<ProductIntelligenceListResponse>(
      '/admin/intelligence/products',
      {
        timeframe: params.timeframe,
        sortBy: params.sortBy ?? 'score',
        page: params.page ?? 1,
        limit: params.limit ?? 20,
        ...(params.categorySlug ? { categorySlug: params.categorySlug } : {}),
        ...(params.search?.trim() ? { search: params.search.trim() } : {}),
      },
      { signal },
    ),

  getProductDetail: (
    listingId: string,
    timeframe: IntelligenceTimeframe,
    signal?: AbortSignal,
  ) =>
    apiClient.get<ProductDetailIntelligenceResponse>(
      `/admin/intelligence/products/${listingId}`,
      { timeframe },
      { signal },
    ),

  getAudienceInsights: (
    params: { timeframe: IntelligenceTimeframe; categorySlug?: string },
    signal?: AbortSignal,
  ) =>
    apiClient.get<AudienceInsightsResponse>(
      '/admin/intelligence/audience',
      {
        timeframe: params.timeframe,
        ...(params.categorySlug ? { categorySlug: params.categorySlug } : {}),
      },
      { signal },
    ),
};

export function useMarketOverview(params: {
  timeframe: IntelligenceTimeframe;
  categorySlug?: string;
  governorate?: string;
}) {
  return useQuery({
    queryKey: ['admin-intelligence', 'market-overview', params],
    queryFn: ({ signal }) => intelligenceApi.getMarketOverview(params, signal),
    staleTime: 30_000,
  });
}

export function useProductIntelligenceList(params: {
  timeframe: IntelligenceTimeframe;
  categorySlug?: string;
  search?: string;
  sortBy?: ProductIntelSort;
  page?: number;
  limit?: number;
}) {
  return useQuery({
    queryKey: ['admin-intelligence', 'products', params],
    queryFn: ({ signal }) => intelligenceApi.getProducts(params, signal),
    staleTime: 30_000,
  });
}

export function useProductDetailIntelligence(
  listingId: string | null,
  timeframe: IntelligenceTimeframe,
) {
  return useQuery({
    queryKey: ['admin-intelligence', 'product-detail', listingId, timeframe],
    queryFn: ({ signal }) =>
      intelligenceApi.getProductDetail(listingId!, timeframe, signal),
    enabled: Boolean(listingId),
    staleTime: 30_000,
  });
}

export function useAudienceInsights(params: {
  timeframe: IntelligenceTimeframe;
  categorySlug?: string;
}) {
  return useQuery({
    queryKey: ['admin-intelligence', 'audience', params],
    queryFn: ({ signal }) => intelligenceApi.getAudienceInsights(params, signal),
    staleTime: 30_000,
  });
}
