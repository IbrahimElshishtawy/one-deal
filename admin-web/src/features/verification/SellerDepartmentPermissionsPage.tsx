import { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { apiClient } from '../../core/api/client';
import { PermissionGate } from '../../core/auth/PermissionGate';

interface DepartmentPermission {
  categorySlug: string;
  labelAr: string;
  labelEn: string;
  status: 'NOT_REQUESTED' | 'PENDING' | 'APPROVED' | 'REJECTED' | 'SUSPENDED';
  permissionId: string | null;
  reason: string | null;
  notes: string | null;
  reviewedAt: string | null;
}

interface SellerItem {
  accountId: string;
  displayName: string;
  accountType: string;
  sellerType: string;
  verificationStatus: string;
  verificationTier: string;
  isActive: boolean;
  owner: {
    id: string;
    fullName: string;
    phone: string;
    sellerStatus: string;
    isActive: boolean;
  };
  departments: DepartmentPermission[];
}

interface DepartmentOverview {
  categorySlug: string;
  labelAr: string;
  labelEn: string;
  listingsCount: number;
  activeListingsCount: number;
  conversationsCount: number;
  dealsCount: number;
  ordersCount: number;
}

interface PermissionHistoryItem {
  id: string;
  categorySlug: string;
  previousStatus: string | null;
  newStatus: string;
  actorType: string;
  reason: string | null;
  notes: string | null;
  createdAt: string;
}

const STATUS_BADGE: Record<string, string> = {
  APPROVED: 'bg-emerald-100 text-emerald-800 border-emerald-200',
  PENDING: 'bg-amber-100 text-amber-800 border-amber-200',
  SUSPENDED: 'bg-rose-100 text-rose-800 border-rose-200',
  REJECTED: 'bg-red-100 text-red-800 border-red-200',
  NOT_REQUESTED: 'bg-slate-100 text-slate-600 border-slate-200',
};

export function SellerDepartmentPermissionsPage() {
  const queryClient = useQueryClient();
  const [phoneSearch, setPhoneSearch] = useState('');
  const [submittedSearch, setSubmittedSearch] = useState('');
  const [selectedAccountId, setSelectedAccountId] = useState<string | null>(null);
  const [feedback, setFeedback] = useState<string | null>(null);

  const sellersQuery = useQuery({
    queryKey: ['admin-seller-department-permissions', submittedSearch],
    queryFn: async () => {
      return apiClient.get<{ items: SellerItem[]; total: number }>(
        '/admin/seller-category-permissions/sellers',
        submittedSearch ? { phone: submittedSearch } : undefined,
      );
    },
  });

  const overviewQuery = useQuery({
    queryKey: ['admin-seller-departments-overview', selectedAccountId],
    enabled: Boolean(selectedAccountId),
    queryFn: async () => {
      return apiClient.get<{
        accountId: string;
        displayName: string;
        departments: DepartmentOverview[];
      }>(`/admin/seller-category-permissions/${selectedAccountId}/departments-overview`);
    },
  });

  const historyQuery = useQuery({
    queryKey: ['admin-seller-permissions-history', selectedAccountId],
    enabled: Boolean(selectedAccountId),
    queryFn: async () => {
      return apiClient.get<{
        accountId: string;
        items: PermissionHistoryItem[];
      }>(`/admin/seller-category-permissions/${selectedAccountId}/history`);
    },
  });

  const mutatePermission = useMutation({
    mutationFn: async (params: {
      accountId: string;
      categorySlug: string;
      action: 'approve' | 'suspend' | 'reject';
      reason?: string;
      notes?: string;
    }) => {
      const { accountId, categorySlug, action, reason, notes } = params;
      await apiClient.post(
        `/admin/seller-category-permissions/${accountId}/${categorySlug}/${action}`,
        action === 'approve' ? { notes } : { reason, notes },
      );
    },
    onSuccess: () => {
      setFeedback('تم تحديث صلاحية القسم بنجاح وتسجيلها في سجل التدقيق.');
      queryClient.invalidateQueries({ queryKey: ['admin-seller-department-permissions'] });
      queryClient.invalidateQueries({ queryKey: ['admin-seller-permissions-history'] });
    },
  });

  const mutateAccountSuspend = useMutation({
    mutationFn: async (params: {
      accountId: string;
      suspend: boolean;
      reason: string;
    }) => {
      await apiClient.post(
        `/admin/seller-category-permissions/${params.accountId}/suspend-account`,
        { suspend: params.suspend, reason: params.reason },
      );
    },
    onSuccess: () => {
      setFeedback('تم تحديث حالة حساب البائع بالكامل وتسجيلها في Audit Log.');
      queryClient.invalidateQueries({ queryKey: ['admin-seller-department-permissions'] });
    },
  });

  const sellers = sellersQuery.data?.items ?? [];

  return (
    <div className="space-y-6 p-6">
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold text-slate-900">
            إدارة صلاحيات البائعين حسب الأقسام
          </h1>
          <p className="text-sm text-slate-500">
            تحكم مركزي في صلاحيات كل قسم بشكل مستقل مع عزل البيانات وسجل التدقيق (Audit Log).
          </p>
        </div>

        <form
          className="flex items-center gap-2"
          onSubmit={(e) => {
            e.preventDefault();
            setSubmittedSearch(phoneSearch.trim());
          }}
        >
          <input
            type="text"
            value={phoneSearch}
            onChange={(e) => setPhoneSearch(e.target.value)}
            placeholder="ابحث برقم الهاتف (مثل 01223070571) أو الاسم"
            className="w-72 rounded-lg border border-slate-300 px-3 py-2 text-sm focus:border-blue-500 focus:outline-none"
          />
          <button
            type="submit"
            className="rounded-lg bg-slate-900 px-4 py-2 text-sm font-medium text-white hover:bg-slate-800"
          >
            بحث
          </button>
        </form>
      </div>

      {feedback && (
        <div className="rounded-lg border border-emerald-200 bg-emerald-50 px-4 py-3 text-sm text-emerald-800">
          {feedback}
        </div>
      )}

      {sellersQuery.isLoading ? (
        <div className="rounded-xl border border-slate-200 bg-white p-8 text-center text-sm text-slate-500">
          جاري تحميل بيانات البائعين...
        </div>
      ) : sellers.length === 0 ? (
        <div className="rounded-xl border border-slate-200 bg-white p-8 text-center text-sm text-slate-500">
          لا يوجد بائعون مطابقون للبحث.
        </div>
      ) : (
        <div className="space-y-4">
          {sellers.map((seller) => {
            const isSelected = selectedAccountId === seller.accountId;
            return (
              <div
                key={seller.accountId}
                className="rounded-xl border border-slate-200 bg-white p-5 shadow-sm"
              >
                <div className="flex flex-wrap items-center justify-between gap-3 border-b border-slate-100 pb-4">
                  <div>
                    <div className="flex items-center gap-2">
                      <h2 className="text-lg font-semibold text-slate-900">
                        {seller.owner.fullName} — {seller.displayName}
                      </h2>
                      <span
                        className={`rounded-full border px-2.5 py-0.5 text-xs font-medium ${
                          seller.isActive
                            ? 'border-emerald-200 bg-emerald-50 text-emerald-700'
                            : 'border-rose-200 bg-rose-50 text-rose-700'
                        }`}
                      >
                        {seller.isActive ? 'نشط' : 'معلق'}
                      </span>
                    </div>
                    <p className="mt-1 text-xs text-slate-500">
                      الهاتف: <span className="font-mono">{seller.owner.phone}</span> • User ID:{' '}
                      <span className="font-mono">{seller.owner.id}</span>
                    </p>
                  </div>

                  <div className="flex items-center gap-2">
                    <button
                      type="button"
                      onClick={() =>
                        setSelectedAccountId(isSelected ? null : seller.accountId)
                      }
                      className="rounded-lg border border-slate-300 px-3 py-1.5 text-xs font-medium text-slate-700 hover:bg-slate-50"
                    >
                      {isSelected ? 'إخفاء التفاصيل وسجل التدقيق' : 'مراجعة بيانات الأقسام وAudit Log'}
                    </button>

                    <PermissionGate permission="verification.reject">
                      <button
                        type="button"
                        onClick={() => {
                          const reason = window.prompt(
                            seller.isActive
                              ? 'سبب تعليق حساب البائع بالكامل:'
                              : 'سبب إعادة تفعيل حساب البائع:',
                          );
                          if (!reason?.trim()) return;
                          mutateAccountSuspend.mutate({
                            accountId: seller.accountId,
                            suspend: seller.isActive,
                            reason: reason.trim(),
                          });
                        }}
                        className={`rounded-lg px-3 py-1.5 text-xs font-medium text-white ${
                          seller.isActive
                            ? 'bg-rose-600 hover:bg-rose-700'
                            : 'bg-emerald-600 hover:bg-emerald-700'
                        }`}
                      >
                        {seller.isActive ? 'تعليق الحساب بالكامل' : 'إعادة تفعيل الحساب'}
                      </button>
                    </PermissionGate>
                  </div>
                </div>

                <div className="mt-4 grid grid-cols-1 gap-3 md:grid-cols-2 lg:grid-cols-3">
                  {seller.departments.map((dept) => {
                    const isApproved = dept.status === 'APPROVED';
                    return (
                      <div
                        key={dept.categorySlug}
                        className="flex flex-col justify-between rounded-lg border border-slate-200 p-3"
                      >
                        <div className="flex items-start justify-between gap-2">
                          <div>
                            <div className="text-sm font-semibold text-slate-800">
                              {dept.labelAr}
                            </div>
                            <div className="text-xs text-slate-400">
                              {dept.categorySlug}
                            </div>
                          </div>
                          <span
                            className={`rounded-full border px-2 py-0.5 text-[11px] font-medium ${
                              STATUS_BADGE[dept.status] ?? STATUS_BADGE.NOT_REQUESTED
                            }`}
                          >
                            {dept.status}
                          </span>
                        </div>

                        <div className="mt-3 flex items-center gap-2">
                          <PermissionGate permission="verification.approve">
                            {!isApproved && (
                              <button
                                type="button"
                                disabled={mutatePermission.isPending}
                                onClick={() =>
                                  mutatePermission.mutate({
                                    accountId: seller.accountId,
                                    categorySlug: dept.categorySlug,
                                    action: 'approve',
                                    notes: 'Approved via Admin Department Control',
                                  })
                                }
                                className="rounded bg-emerald-600 px-2.5 py-1 text-xs font-medium text-white hover:bg-emerald-700"
                              >
                                تفعيل القسم
                              </button>
                            )}
                          </PermissionGate>

                          <PermissionGate permission="verification.reject">
                            {isApproved && (
                              <button
                                type="button"
                                disabled={mutatePermission.isPending}
                                onClick={() => {
                                  const reason = window.prompt(
                                    `سبب تعطيل صلاحية البيع في قسم ${dept.labelAr}:`,
                                  );
                                  if (!reason?.trim()) return;
                                  mutatePermission.mutate({
                                    accountId: seller.accountId,
                                    categorySlug: dept.categorySlug,
                                    action: 'suspend',
                                    reason: reason.trim(),
                                  });
                                }}
                                className="rounded bg-amber-600 px-2.5 py-1 text-xs font-medium text-white hover:bg-amber-700"
                              >
                                تعطيل القسم
                              </button>
                            )}
                          </PermissionGate>
                        </div>
                      </div>
                    );
                  })}
                </div>

                {isSelected && (
                  <div className="mt-5 grid grid-cols-1 gap-4 border-t border-slate-100 pt-4 lg:grid-cols-2">
                    <div>
                      <h3 className="mb-2 text-sm font-semibold text-slate-800">
                        بيانات البائع المعزولة لكل قسم
                      </h3>
                      <div className="overflow-x-auto rounded-lg border border-slate-200">
                        <table className="min-w-full divide-y divide-slate-200 text-xs">
                          <thead className="bg-slate-50 text-slate-600">
                            <tr>
                              <th className="px-3 py-2 text-right">القسم</th>
                              <th className="px-2 py-2 text-center">الإعلانات</th>
                              <th className="px-2 py-2 text-center">المحادثات</th>
                              <th className="px-2 py-2 text-center">الصفقات</th>
                              <th className="px-2 py-2 text-center">الطلبات</th>
                            </tr>
                          </thead>
                          <tbody className="divide-y divide-slate-100">
                            {(overviewQuery.data?.departments ?? []).map((row) => (
                              <tr key={row.categorySlug}>
                                <td className="px-3 py-2 font-medium text-slate-800">
                                  {row.labelAr}
                                </td>
                                <td className="px-2 py-2 text-center">
                                  {row.listingsCount} ({row.activeListingsCount})
                                </td>
                                <td className="px-2 py-2 text-center">
                                  {row.conversationsCount}
                                </td>
                                <td className="px-2 py-2 text-center">
                                  {row.dealsCount}
                                </td>
                                <td className="px-2 py-2 text-center">
                                  {row.ordersCount}
                                </td>
                              </tr>
                            ))}
                          </tbody>
                        </table>
                      </div>
                    </div>

                    <div>
                      <h3 className="mb-2 text-sm font-semibold text-slate-800">
                        سجل تغييرات الصلاحيات (Audit Log)
                      </h3>
                      <div className="max-h-60 space-y-2 overflow-y-auto rounded-lg border border-slate-200 p-3 text-xs">
                        {(historyQuery.data?.items ?? []).length === 0 ? (
                          <p className="text-slate-400">لا توجد تغييرات مسجلة بعد.</p>
                        ) : (
                          (historyQuery.data?.items ?? []).map((h) => (
                            <div
                              key={h.id}
                              className="rounded border border-slate-100 bg-slate-50 p-2"
                            >
                              <div className="flex items-center justify-between font-medium text-slate-700">
                                <span>{h.categorySlug}</span>
                                <span>
                                  {h.previousStatus ?? 'NONE'} → {h.newStatus}
                                </span>
                              </div>
                              {h.reason && (
                                <p className="mt-1 text-slate-600">السبب: {h.reason}</p>
                              )}
                              <p className="mt-1 text-[11px] text-slate-400">
                                {new Date(h.createdAt).toLocaleString()}
                              </p>
                            </div>
                          ))
                        )}
                      </div>
                    </div>
                  </div>
                )}
              </div>
            );
          })}
        </div>
      )}
    </div>
  );
}
