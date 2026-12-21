import { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { apiClient } from '../../core/api/client';
import { PermissionGate } from '../../core/auth/PermissionGate';

interface PropertyBiData {
  activePropertiesCount: number;
  totalViews: number;
  avgViewsPerProperty: number;
  totalInquiries: number;
  totalBookings: number;
  completedDeals: number;
  viewToInquiryRate: number;
  inquiryToViewingRate: number;
  dealClosureRate: number;
  propertiesWithUnansweredInquiries: number;
  topEngagingProperties: Array<{
    id: string;
    title: string;
    cityName: string | null;
    viewsCount: number;
    favoritesCount: number;
    inquiriesCount: number;
    bookingsCount: number;
  }>;
}

interface PropertyListItem {
  id: string;
  title: string;
  price: number;
  currency: string;
  listingKind: string;
  cityName: string | null;
  districtName: string | null;
  moderationStatus: string;
  publicationStatus: string;
  availabilityStatus: string;
  isAdminSuspended: boolean;
  viewsCount: number;
  contactRevealsCount: number;
  favoritesCount: number;
  inquiriesCount: number;
  bookingsCount: number;
  dealsCount: number;
  seller: { accountId: string; displayName: string };
  createdAt: string;
  expiresAt: string;
}

interface PropertyListResponse {
  items: PropertyListItem[];
  pagination: { page: number; limit: number; total: number; totalPages: number };
}

interface PropertyDetailResponse {
  listing: {
    id: string;
    title: string;
    description: string;
    price: number;
    currency: string;
    listingKind: string;
    moderationStatus: string;
    publicationStatus: string;
    availabilityStatus: string;
    isAdminSuspended: boolean;
    adminSuspensionReason: string | null;
    cityName: string | null;
    districtName: string | null;
    createdAt: string;
    expiresAt: string;
  };
  seller: { accountId: string; displayName: string; accountType: string | null };
  metrics: {
    viewsCount: number;
    contactRevealsCount: number;
    favoritesCount: number;
    inquiriesCount: number;
    unansweredInquiriesCount: number;
    individualBookingsCount: number;
    openHouseBookingsCount: number;
    reportsCount: number;
  };
  deals: Array<{
    id: string;
    status: string;
    agreedPrice: number;
    currency: string;
    notes: string | null;
    createdAt: string;
  }>;
}

interface TimelineResponse {
  listingId: string;
  events: Array<{
    id: string;
    type: string;
    title: string;
    details?: string | null;
    timestamp: string;
  }>;
}

export function PropertyOperationsPage() {
  const queryClient = useQueryClient();
  const [search, setSearch] = useState('');
  const [listingIdFilter, setListingIdFilter] = useState('');
  const [status, setStatus] = useState('');
  const [listingKind, setListingKind] = useState('');
  const [city, setCity] = useState('');
  const [page, setPage] = useState(1);
  const [selectedId, setSelectedId] = useState<string | null>(null);
  const [moderationReason, setModerationReason] = useState('');

  const biQuery = useQuery<PropertyBiData>({
    queryKey: ['admin-property-ops-bi'],
    queryFn: () => apiClient.get<PropertyBiData>('/admin/property-operations/bi'),
  });

  const listQuery = useQuery<PropertyListResponse>({
    queryKey: [
      'admin-property-ops-list',
      { search, listingIdFilter, status, listingKind, city, page },
    ],
    queryFn: () =>
      apiClient.get<PropertyListResponse>('/admin/property-operations/listings', {
        search: search || undefined,
        listingId: listingIdFilter || undefined,
        status: status || undefined,
        listingKind: listingKind || undefined,
        city: city || undefined,
        page,
        limit: 20,
      }),
  });

  const detailQuery = useQuery<PropertyDetailResponse>({
    queryKey: ['admin-property-ops-detail', selectedId],
    enabled: Boolean(selectedId),
    queryFn: () =>
      apiClient.get<PropertyDetailResponse>(
        `/admin/property-operations/listings/${selectedId}`,
      ),
  });

  const timelineQuery = useQuery<TimelineResponse>({
    queryKey: ['admin-property-ops-timeline', selectedId],
    enabled: Boolean(selectedId),
    queryFn: () =>
      apiClient.get<TimelineResponse>(
        `/admin/property-operations/listings/${selectedId}/timeline`,
      ),
  });

  const suspendMutation = useMutation({
    mutationFn: async (vars: { id: string; suspend: boolean; reason: string }) => {
      const endpoint = vars.suspend
        ? `/admin/property-operations/listings/${vars.id}/suspend`
        : `/admin/property-operations/listings/${vars.id}/unsuspend`;
      return apiClient.post(endpoint, { reason: vars.reason });
    },
    onSuccess: () => {
      setModerationReason('');
      queryClient.invalidateQueries({ queryKey: ['admin-property-ops-list'] });
      queryClient.invalidateQueries({ queryKey: ['admin-property-ops-detail', selectedId] });
      queryClient.invalidateQueries({ queryKey: ['admin-property-ops-timeline', selectedId] });
      queryClient.invalidateQueries({ queryKey: ['admin-property-ops-bi'] });
    },
  });

  const bi = biQuery.data;
  const listData = listQuery.data;

  return (
    <div className="space-y-6 p-6">
      <div>
        <h1 className="text-2xl font-bold text-slate-900 dark:text-white">
          Property Operations
        </h1>
        <p className="text-sm text-slate-500">
          Live property monitoring, activity timeline, RBAC moderation, and conversion BI.
        </p>
      </div>

      {/* Live BI Strip */}
      <div className="grid grid-cols-2 gap-4 md:grid-cols-4 lg:grid-cols-6">
        <div className="rounded-xl border border-slate-200 bg-white p-4 dark:border-slate-800 dark:bg-slate-900">
          <div className="text-xs text-slate-500">Active Properties</div>
          <div className="mt-1 text-xl font-bold">{bi?.activePropertiesCount ?? '—'}</div>
        </div>
        <div className="rounded-xl border border-slate-200 bg-white p-4 dark:border-slate-800 dark:bg-slate-900">
          <div className="text-xs text-slate-500">Avg Views</div>
          <div className="mt-1 text-xl font-bold">{bi?.avgViewsPerProperty ?? '—'}</div>
        </div>
        <div className="rounded-xl border border-slate-200 bg-white p-4 dark:border-slate-800 dark:bg-slate-900">
          <div className="text-xs text-slate-500">View → Inquiry</div>
          <div className="mt-1 text-xl font-bold">
            {bi != null ? `${bi.viewToInquiryRate}%` : '—'}
          </div>
        </div>
        <div className="rounded-xl border border-slate-200 bg-white p-4 dark:border-slate-800 dark:bg-slate-900">
          <div className="text-xs text-slate-500">Inquiry → Viewing</div>
          <div className="mt-1 text-xl font-bold">
            {bi != null ? `${bi.inquiryToViewingRate}%` : '—'}
          </div>
        </div>
        <div className="rounded-xl border border-slate-200 bg-white p-4 dark:border-slate-800 dark:bg-slate-900">
          <div className="text-xs text-slate-500">Deal Closure Rate</div>
          <div className="mt-1 text-xl font-bold">
            {bi != null ? `${bi.dealClosureRate}%` : '—'}
          </div>
        </div>
        <div className="rounded-xl border border-slate-200 bg-white p-4 dark:border-slate-800 dark:bg-slate-900">
          <div className="text-xs text-slate-500">Unanswered Properties</div>
          <div className="mt-1 text-xl font-bold text-amber-600">
            {bi?.propertiesWithUnansweredInquiries ?? '—'}
          </div>
        </div>
      </div>

      {/* Filters */}
      <div className="grid grid-cols-1 gap-3 rounded-xl border border-slate-200 bg-white p-4 md:grid-cols-5 dark:border-slate-800 dark:bg-slate-900">
        <input
          value={search}
          onChange={(e) => {
            setSearch(e.target.value);
            setPage(1);
          }}
          placeholder="Search title, seller, city..."
          className="rounded-lg border border-slate-300 px-3 py-2 text-sm dark:border-slate-700 dark:bg-slate-800"
        />
        <input
          value={listingIdFilter}
          onChange={(e) => {
            setListingIdFilter(e.target.value);
            setPage(1);
          }}
          placeholder="Property UUID..."
          className="rounded-lg border border-slate-300 px-3 py-2 text-sm dark:border-slate-700 dark:bg-slate-800"
        />
        <select
          value={status}
          onChange={(e) => {
            setStatus(e.target.value);
            setPage(1);
          }}
          className="rounded-lg border border-slate-300 px-3 py-2 text-sm dark:border-slate-700 dark:bg-slate-800"
        >
          <option value="">All Statuses</option>
          <option value="published">Published</option>
          <option value="hidden">Paused / Hidden</option>
          <option value="expired">Expired</option>
          <option value="sold">Sold</option>
          <option value="rented">Rented</option>
          <option value="suspended">Admin Suspended</option>
        </select>
        <select
          value={listingKind}
          onChange={(e) => {
            setListingKind(e.target.value);
            setPage(1);
          }}
          className="rounded-lg border border-slate-300 px-3 py-2 text-sm dark:border-slate-700 dark:bg-slate-800"
        >
          <option value="">All Kinds</option>
          <option value="sale">Sale</option>
          <option value="rent">Rent</option>
        </select>
        <input
          value={city}
          onChange={(e) => {
            setCity(e.target.value);
            setPage(1);
          }}
          placeholder="City..."
          className="rounded-lg border border-slate-300 px-3 py-2 text-sm dark:border-slate-700 dark:bg-slate-800"
        />
      </div>

      {/* Table */}
      <div className="overflow-x-auto rounded-xl border border-slate-200 bg-white dark:border-slate-800 dark:bg-slate-900">
        {listQuery.isLoading ? (
          <div className="p-8 text-center text-sm text-slate-500">Loading properties...</div>
        ) : listQuery.isError ? (
          <div className="p-8 text-center text-sm text-red-500">
            Failed to load properties.
          </div>
        ) : (listData?.items.length ?? 0) === 0 ? (
          <div className="p-8 text-center text-sm text-slate-500">No properties found.</div>
        ) : (
          <table className="w-full text-left text-sm">
            <thead className="border-b border-slate-200 bg-slate-50 text-xs uppercase text-slate-500 dark:border-slate-800 dark:bg-slate-800/50">
              <tr>
                <th className="px-4 py-3">Property</th>
                <th className="px-4 py-3">Seller</th>
                <th className="px-4 py-3">Price</th>
                <th className="px-4 py-3">Status</th>
                <th className="px-4 py-3">Engagement</th>
                <th className="px-4 py-3">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-200 dark:divide-slate-800">
              {listData!.items.map((item) => (
                <tr key={item.id} className="hover:bg-slate-50 dark:hover:bg-slate-800/40">
                  <td className="px-4 py-3">
                    <div className="font-semibold">{item.title}</div>
                    <div className="text-xs text-slate-500">
                      {item.cityName ?? '—'} • {item.listingKind} • {item.id.slice(0, 8)}
                    </div>
                  </td>
                  <td className="px-4 py-3">{item.seller.displayName}</td>
                  <td className="px-4 py-3 font-medium">
                    {item.price.toLocaleString()} {item.currency}
                  </td>
                  <td className="px-4 py-3">
                    <span
                      className={`inline-flex rounded-full px-2 py-0.5 text-xs font-semibold ${
                        item.isAdminSuspended
                          ? 'bg-red-100 text-red-700'
                          : item.publicationStatus === 'published'
                            ? 'bg-emerald-100 text-emerald-700'
                            : 'bg-amber-100 text-amber-700'
                      }`}
                    >
                      {item.isAdminSuspended
                        ? 'Suspended'
                        : `${item.publicationStatus} / ${item.availabilityStatus}`}
                    </span>
                  </td>
                  <td className="px-4 py-3 text-xs text-slate-600 dark:text-slate-300">
                    👁 {item.viewsCount} • ♥ {item.favoritesCount} • 💬 {item.inquiriesCount} • 📅{' '}
                    {item.bookingsCount}
                  </td>
                  <td className="px-4 py-3">
                    <button
                      onClick={() => setSelectedId(item.id)}
                      className="rounded-lg bg-slate-900 px-3 py-1.5 text-xs font-medium text-white hover:bg-slate-700 dark:bg-amber-500 dark:text-slate-950"
                    >
                      Inspect
                    </button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        )}

        {listData && listData.pagination.totalPages > 1 && (
          <div className="flex items-center justify-between border-t border-slate-200 px-4 py-3 text-xs dark:border-slate-800">
            <span>
              Page {listData.pagination.page} of {listData.pagination.totalPages} (
              {listData.pagination.total} total)
            </span>
            <div className="space-x-2">
              <button
                disabled={page <= 1}
                onClick={() => setPage((p) => Math.max(1, p - 1))}
                className="rounded border px-2 py-1 disabled:opacity-40"
              >
                Prev
              </button>
              <button
                disabled={page >= listData.pagination.totalPages}
                onClick={() => setPage((p) => p + 1)}
                className="rounded border px-2 py-1 disabled:opacity-40"
              >
                Next
              </button>
            </div>
          </div>
        )}
      </div>

      {/* Details & Timeline Modal */}
      {selectedId && (
        <div className="fixed inset-0 z-50 flex items-center justify-end bg-black/50">
          <div className="h-full w-full max-w-2xl overflow-y-auto bg-white p-6 shadow-xl dark:bg-slate-900">
            <div className="flex items-center justify-between border-b pb-3 dark:border-slate-800">
              <h2 className="text-lg font-bold">Property Details & Activity Timeline</h2>
              <button
                onClick={() => setSelectedId(null)}
                className="rounded-lg border px-3 py-1 text-xs"
              >
                Close
              </button>
            </div>

            {detailQuery.isLoading ? (
              <div className="py-8 text-center text-sm text-slate-500">Loading details...</div>
            ) : detailQuery.data ? (
              <div className="mt-4 space-y-5">
                <div>
                  <h3 className="text-base font-bold">{detailQuery.data.listing.title}</h3>
                  <p className="text-xs text-slate-500">
                    Seller: {detailQuery.data.seller.displayName} •{' '}
                    {detailQuery.data.listing.price.toLocaleString()}{' '}
                    {detailQuery.data.listing.currency}
                  </p>
                </div>

                <div className="grid grid-cols-4 gap-2 text-center text-xs">
                  <div className="rounded-lg border p-2 dark:border-slate-800">
                    <div className="font-bold">{detailQuery.data.metrics.viewsCount}</div>
                    <div className="text-slate-500">Views</div>
                  </div>
                  <div className="rounded-lg border p-2 dark:border-slate-800">
                    <div className="font-bold">{detailQuery.data.metrics.favoritesCount}</div>
                    <div className="text-slate-500">Favorites</div>
                  </div>
                  <div className="rounded-lg border p-2 dark:border-slate-800">
                    <div className="font-bold">{detailQuery.data.metrics.inquiriesCount}</div>
                    <div className="text-slate-500">Inquiries</div>
                  </div>
                  <div className="rounded-lg border p-2 dark:border-slate-800">
                    <div className="font-bold">
                      {detailQuery.data.metrics.individualBookingsCount +
                        detailQuery.data.metrics.openHouseBookingsCount}
                    </div>
                    <div className="text-slate-500">Viewings</div>
                  </div>
                </div>

                {/* RBAC Moderation */}
                <PermissionGate permission="listings.moderate">
                  <div className="rounded-xl border border-amber-300/60 bg-amber-50/40 p-4 dark:border-amber-500/30 dark:bg-amber-950/20">
                    <div className="text-xs font-bold uppercase text-amber-700 dark:text-amber-400">
                      Admin Moderation (Audit Logged)
                    </div>
                    <input
                      value={moderationReason}
                      onChange={(e) => setModerationReason(e.target.value)}
                      placeholder="Mandatory reason for suspension / unsuspension (min 5 chars)..."
                      className="mt-2 w-full rounded-lg border px-3 py-2 text-xs dark:border-slate-700 dark:bg-slate-800"
                    />
                    <div className="mt-2 flex gap-2">
                      <button
                        disabled={
                          moderationReason.trim().length < 5 || suspendMutation.isPending
                        }
                        onClick={() =>
                          suspendMutation.mutate({
                            id: selectedId,
                            suspend: !detailQuery.data!.listing.isAdminSuspended,
                            reason: moderationReason.trim(),
                          })
                        }
                        className="rounded-lg bg-red-600 px-3 py-1.5 text-xs font-semibold text-white disabled:opacity-40"
                      >
                        {detailQuery.data.listing.isAdminSuspended
                          ? 'Unsuspend Property'
                          : 'Suspend Property'}
                      </button>
                    </div>
                  </div>
                </PermissionGate>

                {/* Timeline */}
                <div>
                  <h4 className="mb-2 text-sm font-bold">Chronological Activity Timeline</h4>
                  {timelineQuery.isLoading ? (
                    <div className="text-xs text-slate-500">Loading timeline...</div>
                  ) : (
                    <div className="space-y-2 border-l-2 border-slate-200 pl-4 dark:border-slate-700">
                      {(timelineQuery.data?.events ?? []).map((ev) => (
                        <div key={ev.id} className="text-xs">
                          <div className="font-semibold">{ev.title}</div>
                          {ev.details && (
                            <div className="text-slate-500">{ev.details}</div>
                          )}
                          <div className="text-[11px] text-slate-400">
                            {new Date(ev.timestamp).toLocaleString()}
                          </div>
                        </div>
                      ))}
                    </div>
                  )}
                </div>
              </div>
            ) : null}
          </div>
        </div>
      )}
    </div>
  );
}
