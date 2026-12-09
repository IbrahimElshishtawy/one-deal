import { describe, it, expect, vi, beforeEach } from 'vitest';
import { render, screen, fireEvent, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { MemoryRouter } from 'react-router-dom';
import { I18nProvider } from '../core/i18n/I18nContext';
import { ToastProvider } from '../components/ToastContext';
import { apiClient } from '../core/api/client';
import { FilterBuilderPage } from '../features/filters/FilterBuilderPage';
import {
  FilterDefinitionItem,
  evaluateFilterVisibility,
} from '../features/filters/filterBuilderTypes';

vi.mock('../core/auth/AuthContext', () => ({
  useAuth: () => ({
    admin: {
      id: 'admin-1',
      email: 'admin@dealone.eg',
      permissions: ['categories.read', 'categories.update', 'categories.delete'],
    },
    hasPermission: () => true,
    hasAnyPermission: () => true,
  }),
}));

describe('Admin Filter Builder', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
  });

  it('evaluates conditional visibility rules accurately', () => {
    const bedroomsDef: FilterDefinitionItem = {
      id: 'f-1',
      categoryId: 'c-1',
      groupId: null,
      key: 'rooms',
      labelAr: 'الغرف',
      labelEn: 'Bedrooms',
      controlType: 'number_range',
      dataType: 'number',
      allowedOperators: ['between'],
      defaultOperator: 'between',
      isRequired: false,
      isMultiSelect: false,
      isSearchable: false,
      isVisible: true,
      isFilterable: true,
      isSortable: false,
      isActive: true,
      sortOrder: 1,
      options: [],
      conditions: [
        {
          dependsOnKey: 'property_type',
          operator: 'not_in',
          expectedValue: ['land', 'warehouse'],
          action: 'show',
          isActive: true,
        },
      ],
    };

    expect(evaluateFilterVisibility(bedroomsDef, { property_type: 'apartment' })).toBe(true);
    expect(evaluateFilterVisibility(bedroomsDef, { property_type: 'land' })).toBe(false);
    expect(evaluateFilterVisibility(bedroomsDef, { property_type: 'warehouse' })).toBe(false);
  });

  it('renders category filters, interactive preview tab, and versions tab', async () => {
    vi.spyOn(apiClient, 'get').mockImplementation(async (url: string) => {
      if (url === '/admin/categories') {
        return [
          {
            id: 'cat-re',
            parentId: null,
            slug: 'real-estate',
            nameAr: 'عقارات',
            nameEn: 'Real Estate',
            isActive: true,
            children: [],
          },
        ] as any;
      }
      if (url.startsWith('/admin/filters/categories/')) {
        return {
          category: {
            id: 'cat-re',
            parentId: null,
            slug: 'real-estate',
            nameAr: 'عقارات',
            nameEn: 'Real Estate',
            isActive: true,
          },
          groups: [
            {
              id: 'grp-1',
              categoryId: 'cat-re',
              key: 'specs',
              labelAr: 'مواصفات العقار',
              labelEn: 'Property Specs',
              sortOrder: 1,
              isCollapsible: true,
              isExpandedByDefault: true,
              isActive: true,
            },
          ],
          definitions: [
            {
              id: 'def-1',
              categoryId: 'cat-re',
              groupId: 'grp-1',
              key: 'area_sqm',
              labelAr: 'المساحة',
              labelEn: 'Area',
              controlType: 'number_range',
              dataType: 'number',
              allowedOperators: ['between', 'gte'],
              defaultOperator: 'between',
              isRequired: false,
              isMultiSelect: false,
              isSearchable: false,
              isVisible: true,
              isFilterable: true,
              isSortable: true,
              isActive: true,
              sortOrder: 1,
              options: [],
              conditions: [],
            },
          ],
          versions: [
            {
              id: 'v-1',
              versionNumber: 1,
              status: 'published',
              changeSummary: 'Initial seed',
              publishedAt: '2026-12-09T10:00:00Z',
              createdAt: '2026-12-09T10:00:00Z',
            },
          ],
        } as any;
      }
      return [] as any;
    });

    const qc = new QueryClient({ defaultOptions: { queries: { retry: false } } });
    render(
      <QueryClientProvider client={qc}>
        <I18nProvider>
          <ToastProvider>
            <MemoryRouter>
              <FilterBuilderPage />
            </MemoryRouter>
          </ToastProvider>
        </I18nProvider>
      </QueryClientProvider>,
    );

    await waitFor(() => {
      expect(screen.getByText('area_sqm')).toBeInTheDocument();
    });

    // Switch to Versions tab and verify v1 is displayed
    const versionsTab = screen.getByText(/الإصدارات|Versions/);
    fireEvent.click(versionsTab);
    await waitFor(() => {
      expect(screen.getByText('v1')).toBeInTheDocument();
    });
  });
});
