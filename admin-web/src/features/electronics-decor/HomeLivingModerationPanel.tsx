import { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { apiClient } from '../../core/api/client';
import { PermissionGate } from '../../core/auth/PermissionGate';

interface HomeLivingBusinessRow {
  businessId: string;
  accountId: string;
  businessName: string;
  businessType: string;
  city: string | null;
  verificationStatus: string;
  isVerified: boolean;
  isActive: boolean;
  branchesCount: number;
  listingsCount: number;
}

interface HomeLivingProductRow {
  id: string;
  title: string;
  price: string | number;
  currency: string;
  condition: 'new' | 'used';
  moderationStatus: string;
  publicationStatus: string;
  isAdminSuspended: boolean;
  businessId: string | null;
  businessName: string;
}

export function HomeLivingModerationPanel() {
  const queryClient = useQueryClient();
  const [subTab, setSubTab] = useState<'businesses' | 'products'>('businesses');
  const [productStatus, setProductStatus] = useState<string>('');
  const [reasonById, setReasonById] = useState<Record<string, string>>({});

  const businessesQuery = useQuery({
    queryKey: ['admin-home-living-businesses'],
    queryFn: async () => {
      const res = await apiClient.get<{
        data?: { items?: HomeLivingBusinessRow[] };
        items?: HomeLivingBusinessRow[];
      }>('/admin/marketplace/electronics-decor/businesses');
      return res?.data?.items ?? res?.items ?? [];
    },
    enabled: subTab === 'businesses',
  });

  const productsQuery = useQuery({
    queryKey: ['admin-home-living-products', productStatus],
    queryFn: async () => {
      const res = await apiClient.get<{
        data?: { items?: HomeLivingProductRow[] };
        items?: HomeLivingProductRow[];
      }>(
        '/admin/marketplace/electronics-decor/products',
        productStatus ? { status: productStatus } : undefined,
      );
      return res?.data?.items ?? res?.items ?? [];
    },
    enabled: subTab === 'products',
  });

  const businessStatusMutation = useMutation({
    mutationFn: async (payload: {
      businessId: string;
      action: 'verify' | 'unverify' | 'suspend' | 'restore';
      reason?: string;
    }) => {
      await apiClient.patch(
        `/admin/marketplace/electronics-decor/businesses/${payload.businessId}/status`,
        { action: payload.action, reason: payload.reason },
      );
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['admin-home-living-businesses'] });
    },
  });

  const productModerationMutation = useMutation({
    mutationFn: async (payload: {
      id: string;
      action: 'approve' | 'reject' | 'suspend' | 'restore';
      reason?: string;
    }) => {
      await apiClient.patch(
        `/admin/marketplace/electronics-decor/products/${payload.id}/moderate`,
        { action: payload.action, reason: payload.reason },
      );
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['admin-home-living-products'] });
    },
  });

  return (
    <section className="rounded-xl border border-slate-200 bg-white p-5 shadow-sm">
      <div className="mb-4 flex flex-wrap items-center justify-between gap-3">
        <div>
          <h2 className="text-lg font-semibold text-slate-900">
            Home &amp; Living Moderation &amp; Businesses
          </h2>
          <p className="text-xs text-slate-500">
            Granular RBAC-protected business verification and product moderation with immutable audit logs.
          </p>
        </div>
        <div className="flex gap-2">
          <button
            type="button"
            onClick={() => setSubTab('businesses')}
            className={`rounded-lg px-3 py-1.5 text-sm font-medium ${
              subTab === 'businesses'
                ? 'bg-slate-900 text-white'
                : 'bg-slate-100 text-slate-700 hover:bg-slate-200'
            }`}
          >
            Businesses
          </button>
          <button
            type="button"
            onClick={() => setSubTab('products')}
            className={`rounded-lg px-3 py-1.5 text-sm font-medium ${
              subTab === 'products'
                ? 'bg-slate-900 text-white'
                : 'bg-slate-100 text-slate-700 hover:bg-slate-200'
            }`}
          >
            Products
          </button>
        </div>
      </div>

      {subTab === 'businesses' && (
        <div className="overflow-x-auto">
          {businessesQuery.isLoading ? (
            <p className="py-6 text-center text-sm text-slate-500">Loading businesses...</p>
          ) : businessesQuery.isError ? (
            <p className="py-6 text-center text-sm text-rose-600">
              Failed to load businesses (check home_living.read permission).
            </p>
          ) : (businessesQuery.data?.length ?? 0) === 0 ? (
            <p className="py-6 text-center text-sm text-slate-500">No Home &amp; Living businesses found.</p>
          ) : (
            <table className="w-full text-left text-sm">
              <thead className="border-b border-slate-200 text-xs uppercase text-slate-500">
                <tr>
                  <th className="py-2 pr-3">Business</th>
                  <th className="py-2 pr-3">City</th>
                  <th className="py-2 pr-3">Branches / Products</th>
                  <th className="py-2 pr-3">Status</th>
                  <th className="py-2 text-right">Actions</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100">
                {businessesQuery.data!.map((biz) => (
                  <tr key={biz.businessId}>
                    <td className="py-2.5 pr-3 font-medium text-slate-900">{biz.businessName}</td>
                    <td className="py-2.5 pr-3 text-slate-600">{biz.city ?? '—'}</td>
                    <td className="py-2.5 pr-3 text-slate-600">
                      {biz.branchesCount} / {biz.listingsCount}
                    </td>
                    <td className="py-2.5 pr-3">
                      <span
                        className={`inline-flex rounded-full px-2 py-0.5 text-xs font-medium ${
                          !biz.isActive
                            ? 'bg-rose-100 text-rose-700'
                            : biz.isVerified
                              ? 'bg-emerald-100 text-emerald-700'
                              : 'bg-amber-100 text-amber-700'
                        }`}
                      >
                        {!biz.isActive ? 'Suspended' : biz.isVerified ? 'Verified' : 'Pending'}
                      </span>
                    </td>
                    <td className="py-2.5 text-right">
                      <PermissionGate permission="home_living.businesses.manage">
                        <div className="inline-flex gap-1.5">
                          {!biz.isVerified && biz.isActive && (
                            <button
                              type="button"
                              onClick={() =>
                                businessStatusMutation.mutate({
                                  businessId: biz.businessId,
                                  action: 'verify',
                                })
                              }
                              className="rounded bg-emerald-600 px-2.5 py-1 text-xs font-medium text-white hover:bg-emerald-700"
                            >
                              Verify
                            </button>
                          )}
                          {biz.isActive ? (
                            <button
                              type="button"
                              onClick={() =>
                                businessStatusMutation.mutate({
                                  businessId: biz.businessId,
                                  action: 'suspend',
                                  reason: 'Admin suspension',
                                })
                              }
                              className="rounded bg-rose-600 px-2.5 py-1 text-xs font-medium text-white hover:bg-rose-700"
                            >
                              Suspend
                            </button>
                          ) : (
                            <button
                              type="button"
                              onClick={() =>
                                businessStatusMutation.mutate({
                                  businessId: biz.businessId,
                                  action: 'restore',
                                })
                              }
                              className="rounded bg-slate-800 px-2.5 py-1 text-xs font-medium text-white hover:bg-slate-900"
                            >
                              Restore
                            </button>
                          )}
                        </div>
                      </PermissionGate>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
        </div>
      )}

      {subTab === 'products' && (
        <div>
          <div className="mb-3 flex items-center gap-2">
            <select
              value={productStatus}
              onChange={(e) => setProductStatus(e.target.value)}
              className="rounded-lg border border-slate-300 px-2.5 py-1.5 text-sm"
            >
              <option value="">All Statuses</option>
              <option value="pending">Pending</option>
              <option value="approved">Approved</option>
              <option value="rejected">Rejected</option>
              <option value="suspended">Suspended</option>
            </select>
          </div>

          {productsQuery.isLoading ? (
            <p className="py-6 text-center text-sm text-slate-500">Loading products...</p>
          ) : productsQuery.isError ? (
            <p className="py-6 text-center text-sm text-rose-600">
              Failed to load products (check home_living.products.read permission).
            </p>
          ) : (productsQuery.data?.length ?? 0) === 0 ? (
            <p className="py-6 text-center text-sm text-slate-500">No products matched.</p>
          ) : (
            <div className="overflow-x-auto">
              <table className="w-full text-left text-sm">
                <thead className="border-b border-slate-200 text-xs uppercase text-slate-500">
                  <tr>
                    <th className="py-2 pr-3">Product</th>
                    <th className="py-2 pr-3">Business</th>
                    <th className="py-2 pr-3">Condition</th>
                    <th className="py-2 pr-3">Status</th>
                    <th className="py-2 text-right">Moderation</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-slate-100">
                  {productsQuery.data!.map((prod) => (
                    <tr key={prod.id}>
                      <td className="py-2.5 pr-3 font-medium text-slate-900">{prod.title}</td>
                      <td className="py-2.5 pr-3 text-slate-600">{prod.businessName}</td>
                      <td className="py-2.5 pr-3 uppercase text-xs text-slate-600">
                        {prod.condition}
                      </td>
                      <td className="py-2.5 pr-3 text-xs font-medium text-slate-700">
                        {prod.isAdminSuspended ? 'suspended' : prod.moderationStatus}
                      </td>
                      <td className="py-2.5 text-right">
                        <PermissionGate permission="home_living.products.moderate">
                          <div className="inline-flex items-center gap-1.5">
                            <input
                              type="text"
                              placeholder="Reason (for reject/suspend)"
                              value={reasonById[prod.id] ?? ''}
                              onChange={(e) =>
                                setReasonById((prev) => ({ ...prev, [prod.id]: e.target.value }))
                              }
                              className="w-40 rounded border border-slate-300 px-2 py-1 text-xs"
                            />
                            <button
                              type="button"
                              onClick={() =>
                                productModerationMutation.mutate({
                                  id: prod.id,
                                  action: 'approve',
                                })
                              }
                              className="rounded bg-emerald-600 px-2 py-1 text-xs text-white hover:bg-emerald-700"
                            >
                              Approve
                            </button>
                            <button
                              type="button"
                              onClick={() =>
                                productModerationMutation.mutate({
                                  id: prod.id,
                                  action: 'reject',
                                  reason: reasonById[prod.id] || 'Policy violation',
                                })
                              }
                              className="rounded bg-rose-600 px-2 py-1 text-xs text-white hover:bg-rose-700"
                            >
                              Reject
                            </button>
                          </div>
                        </PermissionGate>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </div>
      )}
    </section>
  );
}
