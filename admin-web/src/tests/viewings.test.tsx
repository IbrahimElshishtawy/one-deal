import React from 'react';
import { describe, it, expect, vi, beforeEach } from 'vitest';
import { render, screen, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { MemoryRouter } from 'react-router-dom';
import { I18nProvider } from '../core/i18n/I18nContext';
import { apiClient } from '../core/api/client';
import { ViewingsPage } from '../features/viewings/ViewingsPage';

const mockPermissions = new Set(['viewings.read', 'viewings.manage', 'listings.read']);

vi.mock('../core/auth/AuthContext', () => ({
  useAuth: () => ({
    admin: { id: 'staff-1', email: 'admin@dealone.eg', role: { name: 'super_admin' } },
    isAuthenticated: true,
    isLoading: false,
    hasPermission: (p: string) => mockPermissions.has(p),
    hasAnyPermission: (perms: string[]) => perms.some((p) => mockPermissions.has(p)),
  }),
}));

describe('Admin ViewingsPage', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
  });

  it('renders live property viewings stats and rows from backend API', async () => {
    vi.spyOn(apiClient, 'get').mockImplementation(async (path: string) => {
      if (path === '/admin/viewings/stats') {
        return {
          totalViewings: 12,
          upcomingViewings: 5,
          liveViewings: 1,
          completedViewings: 4,
          cancelledViewings: 1,
          suspendedViewings: 1,
          totalConfirmedBookings: 34,
          openReports: 2,
          occupancyRate: 68,
        };
      }
      if (path === '/admin/viewings') {
        return {
          items: [
            {
              id: 'v-1',
              propertyId: 'p-1',
              title: 'معاينة مفتوحة لفيلا بالشيخ زايد',
              viewingType: 'PHYSICAL',
              scheduledDate: '2027-06-15',
              startTime: '14:00',
              endTime: '15:30',
              location: 'الشيخ زايد',
              capacity: 10,
              availableSlots: 4,
              bookedCount: 6,
              openReportsCount: 0,
              status: 'SCHEDULED',
              property: {
                id: 'p-1',
                title: 'فيلا مستقلة 400م',
                price: 12000000,
                currency: 'EGP',
                publicationStatus: 'published',
                availabilityStatus: 'available',
              },
              seller: {
                id: 'u-1',
                fullName: 'محمد العقاري',
                phone: '+201000000001',
                accountName: 'دار العمران العقارية',
              },
            },
          ],
          pagination: { total: 1, page: 1, limit: 20, totalPages: 1 },
        };
      }
      return { items: [], pagination: { total: 0, page: 1, limit: 20, totalPages: 1 } };
    });

    const qc = new QueryClient({ defaultOptions: { queries: { retry: false } } });
    render(
      <QueryClientProvider client={qc}>
        <I18nProvider>
          <MemoryRouter>
            <ViewingsPage />
          </MemoryRouter>
        </I18nProvider>
      </QueryClientProvider>,
    );

    await waitFor(() => {
      expect(screen.getByText('معاينة مفتوحة لفيلا بالشيخ زايد')).toBeInTheDocument();
    });
    expect(screen.getByText('فيلا مستقلة 400م')).toBeInTheDocument();
    expect(screen.getByText('6 / 10')).toBeInTheDocument();
  });
});
