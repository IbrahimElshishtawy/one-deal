import { render, screen, waitFor, fireEvent } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { describe, it, expect, vi, beforeEach } from 'vitest';
import { AutomotiveEcosystemPage } from '../features/automotive/AutomotiveEcosystemPage';
import { apiClient } from '../core/api/client';

vi.mock('../core/api/client', () => ({
  apiClient: {
    get: vi.fn(),
    post: vi.fn(),
    put: vi.fn(),
    patch: vi.fn(),
    delete: vi.fn(),
  },
}));

vi.mock('../core/i18n/I18nContext', () => ({
  useI18n: () => ({
    locale: 'en',
    t: { common: { loading: 'Loading...', retry: 'Retry', noData: 'No data' } },
  }),
}));

vi.mock('../components/ToastContext', () => ({
  useToast: () => ({ notify: vi.fn() }),
}));

vi.mock('../core/auth/AuthContext', () => ({
  useAuth: () => ({
    hasPermission: () => true,
    hasAnyPermission: () => true,
  }),
}));

describe('AutomotiveEcosystemPage', () => {
  beforeEach(() => {
    vi.clearAllMocks();
  });

  it('renders overview KPIs and switches to claims tab with review modal', async () => {
    vi.mocked(apiClient.get).mockImplementation(async (url: string) => {
      if (url === '/admin/automotive/overview') {
        return {
          vehiclesCount: 12,
          inquiriesCount: 7,
          inspectionsCount: 4,
          appointmentsCount: 5,
          maintenanceRequestsCount: 9,
          invoicesCount: 3,
          warrantiesCount: 6,
          openClaimsCount: 2,
        };
      }
      if (url === '/admin/automotive/warranty-claims') {
        return {
          items: [
            {
              id: 'claim-1',
              claimNumber: 'WCLM-100',
              issueSummary: 'Battery replacement under warranty',
              status: 'SUBMITTED',
            },
          ],
          total: 1,
        };
      }
      return { items: [], total: 0 };
    });

    const qc = new QueryClient({ defaultOptions: { queries: { retry: false } } });
    render(
      <QueryClientProvider client={qc}>
        <AutomotiveEcosystemPage />
      </QueryClientProvider>,
    );

    await waitFor(() => {
      expect(screen.getByText('Garage Vehicles')).toBeTruthy();
      expect(screen.getByText('12')).toBeTruthy();
    });

    fireEvent.click(screen.getByText('Claims'));

    await waitFor(() => {
      expect(screen.getByText('WCLM-100')).toBeTruthy();
      expect(screen.getByText('Review Claim')).toBeTruthy();
    });
  });
});
