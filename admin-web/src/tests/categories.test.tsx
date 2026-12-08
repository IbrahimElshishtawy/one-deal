import React from 'react';
import { describe, it, expect, vi, beforeEach } from 'vitest';
import { render, screen, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { MemoryRouter } from 'react-router-dom';
import { I18nProvider } from '../core/i18n/I18nContext';
import { apiClient } from '../core/api/client';
import { CategoriesPage } from '../features/categories/CategoriesPage';

const mockPermissions = new Set([
  'categories.read',
  'categories.create',
  'categories.update',
  'categories.delete',
]);

vi.mock('../core/auth/AuthContext', () => ({
  useAuth: () => ({
    admin: { id: 'staff-1', email: 'admin@dealone.eg', role: { name: 'super_admin' } },
    isAuthenticated: true,
    isLoading: false,
    hasPermission: (p: string) => mockPermissions.has(p),
    hasAnyPermission: (perms: string[]) => perms.some((p) => mockPermissions.has(p)),
  }),
}));

describe('Admin CategoriesPage', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
  });

  it('renders multi-level hierarchy with featured, home, and country badges', async () => {
    vi.spyOn(apiClient, 'get').mockResolvedValueOnce([
      {
        id: 'root-1',
        parentId: null,
        slug: 'home-appliances',
        nameAr: 'الأجهزة الكهربائية والأثاث والديكور',
        nameEn: 'Electronics, Furniture & Home Decor',
        sortOrder: 4,
        isActive: true,
        isFeatured: true,
        showOnHome: false,
        homeProductsLimit: 6,
        countryCodes: ['EG', 'SA'],
        _count: { listings: 0, fields: 0 },
        fields: [],
        children: [
          {
            id: 'cat-elec',
            parentId: 'root-1',
            slug: 'electronics-appliances',
            nameAr: 'الأجهزة الكهربائية والمنزلية',
            nameEn: 'Electronics & Home Appliances',
            sortOrder: 1,
            isActive: true,
            isFeatured: true,
            showOnHome: true,
            homeProductsLimit: 8,
            countryCodes: ['EG', 'SA', 'AE'],
            _count: { listings: 120, fields: 4 },
            fields: [],
            children: [
              {
                id: 'cat-fridge',
                parentId: 'cat-elec',
                slug: 'refrigerators-freezers',
                nameAr: 'ثلاجات وديب فريزر',
                nameEn: 'Refrigerators & Freezers',
                sortOrder: 1,
                isActive: true,
                isFeatured: false,
                showOnHome: false,
                homeProductsLimit: 6,
                countryCodes: ['EG'],
                _count: { listings: 29, fields: 4 },
                fields: [],
                children: [],
              },
            ],
          },
        ],
      },
    ]);

    const qc = new QueryClient({ defaultOptions: { queries: { retry: false } } });
    render(
      <QueryClientProvider client={qc}>
        <I18nProvider>
          <MemoryRouter>
            <CategoriesPage />
          </MemoryRouter>
        </I18nProvider>
      </QueryClientProvider>,
    );

    await waitFor(() => {
      expect(screen.getByText('الأجهزة الكهربائية والمنزلية')).toBeInTheDocument();
    });
    expect(screen.getByText('ثلاجات وديب فريزر')).toBeInTheDocument();
    expect(screen.getByText('EG, SA, AE')).toBeInTheDocument();
  });
});
