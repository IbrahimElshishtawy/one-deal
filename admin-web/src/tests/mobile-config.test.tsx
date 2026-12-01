import React from 'react';
import { describe, expect, it, vi, beforeEach } from 'vitest';
import { render, screen, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { MemoryRouter } from 'react-router-dom';
import { I18nProvider } from '../core/i18n/I18nContext';
import { MobileAppControlPage } from '../features/mobile-config/MobileAppControlPage';
import { NavigationManagementPage } from '../features/mobile-config/NavigationManagementPage';

vi.mock('../core/auth/AuthContext', () => ({
  useAuth: () => ({
    hasPermission: (p: string) =>
      ['mobile_config.read', 'mobile_config.update', 'mobile_config.publish', 'mobile_config.rollback'].includes(p),
  }),
}));

vi.mock('../core/api/client', () => ({
  apiClient: {
    get: vi.fn().mockResolvedValue({
      environment: 'production',
      published: {
        id: 'pub-1',
        version: 1,
        status: 'PUBLISHED',
        minAppVersion: '1.0.0',
        maxAppVersion: null,
        changeNote: 'Initial live config',
        publishedAt: '2026-12-01T12:00:00Z',
        createdAt: '2026-12-01T12:00:00Z',
        resolvedPayload: {
          navigationConfig: {
            buyerTabs: [
              { id: 'home', labelAr: 'الرئيسية', labelEn: 'Home', icon: 'home', route: '/', order: 0, visible: true, enabled: true, audience: 'all' },
              { id: 'fav', labelAr: 'المفضلة', labelEn: 'Favorites', icon: 'favorite', route: '/favorites', order: 1, visible: true, enabled: true, audience: 'all' },
            ],
            sellerTabs: [],
            sectionNavs: {},
          },
          screenLayouts: {
            headerIcons: [
              { key: 'notifications_bell', labelAr: 'الإشعارات', labelEn: 'Notifications', icon: 'notifications', order: 0, visible: true, enabled: true, audience: 'all' },
            ],
          },
          pagesConfig: [],
          themeTokens: { primaryColor: '#1E40AF' },
          textsConfig: { homeGreetingEn: 'Welcome' },
          mediaLimits: { maxImagesPerListing: 10 },
          emergencySwitches: { maintenanceMode: false },
        },
      },
      draft: null,
      defaults: {},
      history: [
        {
          id: 'pub-1',
          version: 1,
          status: 'PUBLISHED',
          minAppVersion: '1.0.0',
          maxAppVersion: null,
          changeNote: 'Initial live config',
          publishedAt: '2026-12-01T12:00:00Z',
          createdAt: '2026-12-01T12:00:00Z',
        },
      ],
    }),
    post: vi.fn().mockResolvedValue({ id: 'draft-2', version: 2 }),
  },
}));

function renderWithProviders(ui: React.ReactElement) {
  const qc = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return render(
    <QueryClientProvider client={qc}>
      <I18nProvider>
        <MemoryRouter>{ui}</MemoryRouter>
      </I18nProvider>
    </QueryClientProvider>,
  );
}

describe('Mobile App & Navigation Management Pages', () => {
  beforeEach(() => {
    localStorage.setItem('dealone_admin_locale', 'en');
  });

  it('renders MobileAppControlPage with live version badge and layout controls', async () => {
    renderWithProviders(<MobileAppControlPage />);
    await waitFor(() => {
      expect(screen.getByText('Mobile App Management')).toBeInTheDocument();
      expect(screen.getByText('Live v1')).toBeInTheDocument();
      expect(screen.getByText('notifications_bell')).toBeInTheDocument();
    });
  });

  it('renders NavigationManagementPage with live mobile preview', async () => {
    renderWithProviders(<NavigationManagementPage />);
    await waitFor(() => {
      expect(screen.getByText('Navigation Bar Management')).toBeInTheDocument();
      expect(screen.getByText('Live Mobile Preview')).toBeInTheDocument();
      expect(screen.getByText('Home')).toBeInTheDocument();
    });
  });
});
