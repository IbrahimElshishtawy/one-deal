import React from 'react';
import { describe, expect, it, vi } from 'vitest';
import { render, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { I18nProvider } from '../core/i18n/I18nContext';
import { ThemeProvider } from '../core/theme/ThemeContext';
import { ToastProvider } from '../components/ToastContext';
import { SIDEBAR_NAVIGATION } from '../core/navigation/navigationConfig';
import { MarketOverviewPage } from '../features/intelligence/pages/MarketOverviewPage';
import { ProductIntelligencePage } from '../features/intelligence/pages/ProductIntelligencePage';
import { AudienceInsightsPage } from '../features/intelligence/pages/AudienceInsightsPage';
import { CommercialOperationsPage } from '../features/intelligence/pages/CommercialOperationsPage';
import { MARKETPLACE_CATEGORIES_INTEL } from '../features/intelligence/data/intelligenceMockData';

// Recharts ResponsiveContainer relies on ResizeObserver in jsdom
class ResizeObserverMock {
  observe() {}
  unobserve() {}
  disconnect() {}
}
globalThis.ResizeObserver = ResizeObserverMock as unknown as typeof ResizeObserver;

function renderWithProviders(ui: React.ReactElement, initialRoute = '/intelligence') {
  return render(
    <ThemeProvider>
      <I18nProvider>
        <ToastProvider>
          <MemoryRouter initialEntries={[initialRoute]}>{ui}</MemoryRouter>
        </ToastProvider>
      </I18nProvider>
    </ThemeProvider>,
  );
}

describe('Deal One Intelligence Admin Dashboard', () => {
  it('registers Deal One Intelligence sidebar group with analytics.read permission', () => {
    const group = SIDEBAR_NAVIGATION.find((g) => g.id === 'intelligence');
    expect(group).toBeDefined();
    expect(group?.items).toHaveLength(4);
    for (const item of group?.items ?? []) {
      expect(item.permission).toBe('analytics.read');
    }
  });

  it('includes all 6 canonical marketplace categories in synthetic mock data', () => {
    expect(MARKETPLACE_CATEGORIES_INTEL).toHaveLength(6);
  });

  it('renders Market Overview with demo banner and zero API calls', () => {
    const fetchSpy = vi.spyOn(globalThis, 'fetch');
    renderWithProviders(<MarketOverviewPage />, '/intelligence');
    expect(screen.getByTestId('intelligence-market-overview')).toBeInTheDocument();
    expect(screen.getByTestId('intelligence-demo-banner')).toBeInTheDocument();
    expect(fetchSpy).not.toHaveBeenCalled();
    fetchSpy.mockRestore();
  });

  it('renders Product Intelligence with Egyptian listing analytics', () => {
    renderWithProviders(<ProductIntelligencePage />, '/intelligence/products');
    expect(screen.getByTestId('intelligence-product-page')).toBeInTheDocument();
    expect(screen.getByTestId('intelligence-demo-banner')).toBeInTheDocument();
  });

  it('renders Audience Insights with privacy safeguards', () => {
    renderWithProviders(<AudienceInsightsPage />, '/intelligence/audience');
    expect(screen.getByTestId('intelligence-audience-page')).toBeInTheDocument();
    expect(screen.getByTestId('intelligence-demo-banner')).toBeInTheDocument();
  });

  it('renders Commercial Operations marked as demo-only', () => {
    renderWithProviders(<CommercialOperationsPage />, '/intelligence/commercial');
    expect(screen.getByTestId('intelligence-commercial-page')).toBeInTheDocument();
    expect(screen.getByTestId('intelligence-demo-banner')).toBeInTheDocument();
  });
});
