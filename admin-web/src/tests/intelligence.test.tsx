import React from 'react';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { render, screen, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { MemoryRouter } from 'react-router-dom';
import { I18nProvider } from '../core/i18n/I18nContext';
import { ThemeProvider } from '../core/theme/ThemeContext';
import { ToastProvider } from '../components/ToastContext';
import { SIDEBAR_NAVIGATION } from '../core/navigation/navigationConfig';
import { apiClient } from '../core/api/client';
import { MarketOverviewPage } from '../features/intelligence/pages/MarketOverviewPage';
import { ProductIntelligencePage } from '../features/intelligence/pages/ProductIntelligencePage';
import { AudienceInsightsPage } from '../features/intelligence/pages/AudienceInsightsPage';
import { CommercialOperationsPage } from '../features/intelligence/pages/CommercialOperationsPage';

class ResizeObserverMock {
  observe() {}
  unobserve() {}
  disconnect() {}
}
globalThis.ResizeObserver = ResizeObserverMock as unknown as typeof ResizeObserver;

function renderWithProviders(ui: React.ReactElement, initialRoute = '/intelligence') {
  const queryClient = new QueryClient({
    defaultOptions: { queries: { retry: false } },
  });
  return render(
    <QueryClientProvider client={queryClient}>
      <ThemeProvider>
        <I18nProvider>
          <ToastProvider>
            <MemoryRouter initialEntries={[initialRoute]}>{ui}</MemoryRouter>
          </ToastProvider>
        </I18nProvider>
      </ThemeProvider>
    </QueryClientProvider>,
  );
}

const SAMPLE_INTEREST = {
  totalFavorites: 10,
  classifiedCount: 6,
  unclassifiedCount: 4,
  classificationCoveragePct: 60,
  stages: {
    INTERESTED: 1,
    REVIEWING: 1,
    CONTACTED: 1,
    SHORTLISTED: 1,
    PURCHASED: 1,
    NOT_INTERESTED: 1,
  },
  rates: {
    interestContactRatePct: 16.67,
    purchaseIntentRatePct: 16.67,
    purchasedStatusRatePct: 16.67,
  },
  disclaimers: {
    purchasedStatus:
      'PURCHASED is a buyer-selected status and does not independently verify a completed marketplace transaction, order, or payment.',
  },
};

afterEach(() => {
  vi.restoreAllMocks();
});

describe('Deal One Intelligence Admin Dashboard (Phase 2 Live Integration)', () => {
  it('registers Deal One Intelligence sidebar group with analytics.read permission', () => {
    const group = SIDEBAR_NAVIGATION.find((g) => g.id === 'intelligence');
    expect(group).toBeDefined();
    expect(group?.items).toHaveLength(4);
    for (const item of group?.items ?? []) {
      expect(item.permission).toBe('analytics.read');
    }
  });

  it('MarketOverviewPage calls live API and displays listingViewerReach, cross-listing unavailable, and PURCHASED disclaimers', async () => {
    const getSpy = vi.spyOn(apiClient, 'get').mockResolvedValueOnce({
      timeframe: '30d',
      window: { from: '2026-11-18T00:00:00Z', to: '2026-12-17T00:00:00Z', days: 30 },
      kpis: {
        totalFavorites: 31,
        totalViews: 635,
        listingViewerReach: 410,
        comparisonEvents: 12,
        contacts: {
          totalPhoneReveals: 19,
          uniquePhoneRevealPairs: 15,
          conversationsStarted: 13,
          conversationsWithFirstMessage: 11,
          uniqueContactPairs: 22,
          perListingContactRatePct: 5.37,
        },
      },
      interestConversion: SAMPLE_INTEREST,
      popularCategories: [],
      trendingListings: [],
      regionalDemand: [],
      historicalActivity: [],
      metricAvailability: {
        crossListingUniqueViewers: {
          available: false,
          reason: 'viewer_hash is listing-scoped',
        },
        listingViewerReachNote:
          'listingViewerReach is the sum of per-listing unique viewer counts, not platform-wide unique users.',
        purchasedStatusNote: SAMPLE_INTEREST.disclaimers.purchasedStatus,
        regionalDemandNote: 'Regional demand reflects listing governorates.',
      },
    } as any);

    renderWithProviders(<MarketOverviewPage />, '/intelligence');
    expect(screen.getByTestId('intelligence-market-overview')).toBeInTheDocument();
    expect(screen.getByTestId('intelligence-live-banner')).toBeInTheDocument();
    expect(screen.queryByTestId('intelligence-demo-banner')).not.toBeInTheDocument();

    await waitFor(() => {
      expect(screen.getByTestId('listing-viewer-reach-disclaimer')).toBeInTheDocument();
    });
    expect(screen.getByTestId('cross-listing-unique-viewers-unavailable')).toBeInTheDocument();
    expect(screen.getByTestId('purchased-status-disclaimer')).toBeInTheDocument();
    expect(getSpy).toHaveBeenCalledWith(
      '/admin/intelligence/market-overview',
      expect.objectContaining({ timeframe: '30d' }),
      expect.anything(),
    );
  });

  it('ProductIntelligencePage loads real products & listing detail from backend', async () => {
    const getSpy = vi.spyOn(apiClient, 'get').mockImplementation(async (path: string) => {
      if (path === '/admin/intelligence/products') {
        return {
          timeframe: '30d',
          window: { from: '', to: '', days: 30 },
          data: [
            {
              listingId: 'listing-uuid-1',
              title: 'شقة التجمع الخامس',
              price: 4500000,
              currency: 'EGP',
              availabilityStatus: 'available',
              categorySlug: 'real-estate',
              categoryNameAr: 'عقارات',
              categoryNameEn: 'Real Estate',
              governorateAr: 'القاهرة',
              governorateEn: 'Cairo',
              cityAr: 'القاهرة الجديدة',
              cityEn: 'New Cairo',
              sellerName: 'شركة النخبة',
              views: 120,
              uniqueViewers: 85,
              favorites: 14,
              comparisons: 5,
              uniqueContacts: 4,
              contactRatePct: 4.71,
              score: 157,
            },
          ],
          meta: { total: 1, page: 1, limit: 20, totalPages: 1 },
        } as any;
      }
      return {
        timeframe: '30d',
        window: { from: '', to: '', days: 30 },
        listing: {
          id: 'listing-uuid-1',
          title: 'شقة التجمع الخامس',
          price: 4500000,
          currency: 'EGP',
          availabilityStatus: 'available',
          category: { id: 'c1', slug: 'real-estate', nameAr: 'عقارات', nameEn: 'Real Estate' },
          governorateAr: 'القاهرة',
          governorateEn: 'Cairo',
          cityAr: 'القاهرة الجديدة',
          cityEn: 'New Cairo',
          sellerName: 'شركة النخبة',
          createdAt: '2026-12-01T00:00:00Z',
        },
        metrics: {
          views: 120,
          uniqueViewers: 85,
          favorites: 14,
          comparisons: 5,
          uniqueComparisonSets: 3,
          contacts: {
            totalPhoneReveals: 3,
            uniquePhoneRevealPairs: 3,
            conversationsStarted: 2,
            conversationsWithFirstMessage: 2,
            uniqueContactPairs: 4,
            contactRatePct: 4.71,
          },
          categoryRank: 1,
          categoryTotalListings: 10,
        },
        interestConversion: SAMPLE_INTEREST,
        historicalPerformance: [],
        regionalDemand: {
          available: false,
          reason: 'Viewer-side geolocation is not tracked.',
          listingGovernorate: { nameAr: 'القاهرة', nameEn: 'Cairo' },
        },
      } as any;
    });

    renderWithProviders(<ProductIntelligencePage />, '/intelligence/products');
    await waitFor(() => {
      expect(screen.getByTestId('product-viewer-geo-unavailable')).toBeInTheDocument();
    });
    expect(getSpy).toHaveBeenCalledWith(
      '/admin/intelligence/products',
      expect.objectContaining({ timeframe: '30d' }),
      expect.anything(),
    );
  });

  it('AudienceInsightsPage explicitly shows Age Cohorts as unavailable', async () => {
    vi.spyOn(apiClient, 'get').mockResolvedValueOnce({
      timeframe: '30d',
      window: { from: '', to: '', days: 30 },
      kpis: { activeSavers: 10, activeInquirers: 4, totalActiveUsers: 45, totalFavorites: 31 },
      regionalDistribution: [],
      categoryInterests: [],
      languageDistribution: [{ language: 'ar', count: 40 }],
      deviceDistribution: { available: false, items: [], note: 'No devices yet' },
      interestDistribution: SAMPLE_INTEREST,
      ageCohorts: {
        available: false,
        reason: 'Age/date-of-birth is not collected and is never inferred.',
      },
      privacyGuardrails: {
        aggregatedOnly: true,
        privateNotesExcluded: true,
        crossListingUniqueViewers: { available: false, reason: 'Listing-scoped hash' },
      },
    } as any);

    renderWithProviders(<AudienceInsightsPage />, '/intelligence/audience');
    await waitFor(() => {
      expect(screen.getByTestId('age-cohorts-unavailable')).toBeInTheDocument();
    });
    expect(screen.getByTestId('intelligence-live-banner')).toBeInTheDocument();
  });

  it('CommercialOperationsPage remains DEMO-ONLY with demo banner and zero API calls', () => {
    const fetchSpy = vi.spyOn(globalThis, 'fetch');
    renderWithProviders(<CommercialOperationsPage />, '/intelligence/commercial');
    expect(screen.getByTestId('intelligence-commercial-page')).toBeInTheDocument();
    expect(screen.getByTestId('intelligence-demo-banner')).toBeInTheDocument();
    expect(fetchSpy).not.toHaveBeenCalled();
  });
});
