import React, { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { apiClient } from '../../core/api/client';
import { PermissionGate } from '../../core/auth/PermissionGate';
import { Button, Select, StatusBadge } from '../../components/ui';

interface OfferPolicy {
  defaultExpiryHours: number;
  minExpiryHours: number;
  maxExpiryHours: number;
  maxCounterRounds: number;
  maxActiveOffersPerListing: number;
  allowSimultaneousOffers: boolean;
}

interface AdminOfferWorkflow {
  id: string;
  reference: string;
  listingId: string;
  initiatorUserId: string;
  offerType: 'PURCHASE' | 'RENTAL';
  currentStatus: string;
  commerceTransactionId?: string | null;
  expiresAt?: string | null;
  updatedAt: string;
  purchaseOffers?: Array<{
    versionNumber: number;
    proposedPrice: string;
    paymentMethod: string;
    currency: string;
    status: string;
  }>;
  rentalOffers?: Array<{
    versionNumber: number;
    proposedRent: string;
    rentalPeriodType: string;
    leaseDurationMonths: number;
    currency: string;
    status: string;
  }>;
}

export const RealEstateOffersAdminPanel: React.FC = () => {
  const queryClient = useQueryClient();
  const [offerType, setOfferType] = useState('');
  const [status, setStatus] = useState('');
  const [search, setSearch] = useState('');
  const [expiredOnly, setExpiredOnly] = useState(false);

  const offersQuery = useQuery<{ items: AdminOfferWorkflow[]; total: number }>({
    queryKey: ['admin-re-offers', offerType, status, search, expiredOnly],
    queryFn: async () =>
      apiClient.get('/admin/real-estate/offers', {
        offerType: offerType || undefined,
        status: status || undefined,
        search: search.trim() || undefined,
        expiredOnly: expiredOnly || undefined,
        limit: 25,
      }),
  });

  const policyQuery = useQuery<OfferPolicy>({
    queryKey: ['admin-re-offers-policy'],
    queryFn: async () => apiClient.get<OfferPolicy>('/admin/real-estate/offers/policy'),
  });

  const updatePolicyMutation = useMutation({
    mutationFn: async (patch: Partial<OfferPolicy>) =>
      apiClient.put('/admin/real-estate/offers/policy', patch),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['admin-re-offers-policy'] });
    },
  });

  const items = offersQuery.data?.items ?? [];
  const policy = policyQuery.data;

  return (
    <div className="space-y-6">
      <div className="rounded-xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900 p-4">
        <div className="flex flex-wrap items-center justify-between gap-3 mb-4">
          <h2 className="text-lg font-bold">إدارة عروض الشراء والإيجار</h2>
          <div className="flex flex-wrap items-center gap-2">
            <input
              type="text"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder="بحث بالمرجع..."
              className="px-3 py-1.5 rounded-lg border border-slate-300 dark:border-slate-700 bg-transparent text-sm"
            />
            <Select
              value={offerType}
              onChange={(e) => setOfferType(e.target.value)}
              options={[
                { value: '', label: 'كل الأنواع' },
                { value: 'PURCHASE', label: 'عروض شراء' },
                { value: 'RENTAL', label: 'عروض إيجار' },
              ]}
            />
            <Select
              value={status}
              onChange={(e) => setStatus(e.target.value)}
              options={[
                { value: '', label: 'كل الحالات' },
                { value: 'PENDING', label: 'قيد الانتظار' },
                { value: 'COUNTER_OFFERED', label: 'عرض مقابل' },
                { value: 'ACCEPTED', label: 'مقبول جزئياً' },
                { value: 'AGREEMENT_REACHED', label: 'تم الاتفاق' },
                { value: 'EXPIRED', label: 'منتهي الصلاحية' },
                { value: 'REJECTED', label: 'مرفوض' },
              ]}
            />
            <label className="flex items-center gap-1.5 text-sm">
              <input
                type="checkbox"
                checked={expiredOnly}
                onChange={(e) => setExpiredOnly(e.target.checked)}
              />
              المنتهية فقط
            </label>
          </div>
        </div>

        <div className="overflow-x-auto">
          <table className="w-full text-sm text-right">
            <thead>
              <tr className="border-b border-slate-200 dark:border-slate-800 text-slate-500">
                <th className="py-2 px-3">المرجع</th>
                <th className="py-2 px-3">النوع</th>
                <th className="py-2 px-3">القيمة المقترحة</th>
                <th className="py-2 px-3">الجولات</th>
                <th className="py-2 px-3">الحالة</th>
                <th className="py-2 px-3">المعاملة</th>
              </tr>
            </thead>
            <tbody>
              {items.map((item) => {
                const latestPurchase = item.purchaseOffers?.[0];
                const latestRental = item.rentalOffers?.[0];
                const valueText = latestPurchase
                  ? `${latestPurchase.proposedPrice} ${latestPurchase.currency} (${latestPurchase.paymentMethod})`
                  : latestRental
                    ? `${latestRental.proposedRent} ${latestRental.currency} / ${latestRental.leaseDurationMonths}m`
                    : '-';
                const rounds =
                  latestPurchase?.versionNumber ?? latestRental?.versionNumber ?? 1;

                return (
                  <tr
                    key={item.id}
                    className="border-b border-slate-100 dark:border-slate-800/60"
                  >
                    <td className="py-2.5 px-3 font-mono text-xs">{item.reference}</td>
                    <td className="py-2.5 px-3">
                      {item.offerType === 'PURCHASE' ? 'شراء' : 'إيجار'}
                    </td>
                    <td className="py-2.5 px-3">{valueText}</td>
                    <td className="py-2.5 px-3">v{rounds}</td>
                    <td className="py-2.5 px-3">
                      <StatusBadge status={item.currentStatus} />
                    </td>
                    <td className="py-2.5 px-3 font-mono text-xs">
                      {item.commerceTransactionId ? item.commerceTransactionId.slice(0, 8) : '—'}
                    </td>
                  </tr>
                );
              })}
              {items.length === 0 && (
                <tr>
                  <td colSpan={6} className="py-6 text-center text-slate-400">
                    لا توجد عروض مطابقة للبحث
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </div>

      {policy && (
        <PermissionGate permission="orders.hold">
          <div className="rounded-xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900 p-4">
            <h3 className="font-bold mb-3">سياسات صلاحية العروض والحدود المسموحة</h3>
            <div className="grid grid-cols-2 md:grid-cols-4 gap-3 text-sm">
              <div>الصلاحية الافتراضية: {policy.defaultExpiryHours} ساعة</div>
              <div>الحد الأقصى للصلاحية: {policy.maxExpiryHours} ساعة</div>
              <div>أقصى جولات تفاوض: {policy.maxCounterRounds}</div>
              <div>أقصى عروض نشطة للعقار: {policy.maxActiveOffersPerListing}</div>
            </div>
            <div className="mt-3">
              <Button
                size="sm"
                onClick={() =>
                  updatePolicyMutation.mutate({
                    defaultExpiryHours: policy.defaultExpiryHours,
                  })
                }
                disabled={updatePolicyMutation.isPending}
              >
                تحديث السياسة (مع تسجيل Audit Log)
              </Button>
            </div>
          </div>
        </PermissionGate>
      )}
    </div>
  );
};
