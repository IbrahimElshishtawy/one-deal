import React, { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { apiClient } from '../../core/api/client';
import { PermissionGate } from '../../core/auth/PermissionGate';
import { useI18n } from '../../core/i18n/I18nContext';

interface AdminOrderItem {
  id: string;
  orderNumber: string;
  status: string;
  paymentStatus: string;
  paymentMethod: string;
  totalAmount: string;
  currency: string;
  isHeld: boolean;
  createdAt: string;
}

interface AdminOrdersResponse {
  items: AdminOrderItem[];
  meta: {
    page: number;
    limit: number;
    total: number;
    totalPages: number;
  };
}

export function OrdersPage() {
  const { locale } = useI18n();
  const isAr = locale === 'ar';
  const queryClient = useQueryClient();

  const [departmentFilter, setDepartmentFilter] = useState<string>('');
  const [searchQuery, setSearchQuery] = useState<string>('');
  const [statusFilter, setStatusFilter] = useState<string>('');
  const [paymentStatusFilter, setPaymentStatusFilter] = useState<string>('');
  const [page, setPage] = useState<number>(1);
  const [actionError, setActionError] = useState<string | null>(null);

  const { data, isLoading, isError, refetch } = useQuery<AdminOrdersResponse>({
    queryKey: [
      'admin-orders',
      departmentFilter,
      searchQuery,
      statusFilter,
      paymentStatusFilter,
      page,
    ],
    queryFn: () =>
      apiClient.get<AdminOrdersResponse>('/admin/orders', {
        categorySlug: departmentFilter || undefined,
        q: searchQuery.trim() || undefined,
        status: statusFilter || undefined,
        paymentStatus: paymentStatusFilter || undefined,
        page,
        limit: 20,
      }),
  });

  const holdMutation = useMutation({
    mutationFn: ({ id, isHeld }: { id: string; isHeld: boolean }) =>
      apiClient.post(`/admin/orders/${id}/hold`, {
        isHeld,
        reason: isHeld ? 'Operational hold by admin' : 'Hold lifted by admin',
      }),
    onSuccess: () => {
      setActionError(null);
      queryClient.invalidateQueries({ queryKey: ['admin-orders'] });
    },
    onError: (err: any) => setActionError(err?.message || 'Action failed'),
  });

  const reviewPaymentMutation = useMutation({
    mutationFn: ({
      id,
      decision,
    }: {
      id: string;
      decision: 'APPROVE' | 'REJECT';
    }) =>
      apiClient.post(`/admin/orders/${id}/payment/review`, {
        decision,
        note: `Admin ${decision.toLowerCase()}d transfer proof`,
      }),
    onSuccess: () => {
      setActionError(null);
      queryClient.invalidateQueries({ queryKey: ['admin-orders'] });
    },
    onError: (err: any) => setActionError(err?.message || 'Review failed'),
  });

  const cancelMutation = useMutation({
    mutationFn: ({ id, reason }: { id: string; reason: string }) =>
      apiClient.post(`/admin/orders/${id}/cancel`, { reason }),
    onSuccess: () => {
      setActionError(null);
      queryClient.invalidateQueries({ queryKey: ['admin-orders'] });
    },
    onError: (err: any) => setActionError(err?.message || 'Cancellation failed'),
  });

  const codCollectMutation = useMutation({
    mutationFn: ({ id }: { id: string }) =>
      apiClient.post(`/admin/orders/${id}/payment/cod-collect`, {
        note: 'COD cash collection confirmed by Finance/Admin',
      }),
    onSuccess: () => {
      setActionError(null);
      queryClient.invalidateQueries({ queryKey: ['admin-orders'] });
    },
    onError: (err: any) =>
      setActionError(err?.message || 'COD collection confirmation failed'),
  });

  const refundMutation = useMutation({
    mutationFn: ({
      id,
      amount,
      currency,
    }: {
      id: string;
      amount: number;
      currency: string;
    }) =>
      apiClient.post(`/admin/orders/${id}/payment/refund`, {
        amount,
        currency,
        reason: 'Admin initiated full refund',
        idempotencyKey:
          typeof crypto !== 'undefined' && crypto.randomUUID
            ? `admin-refund-${crypto.randomUUID()}`
            : `admin-refund-${id}-${Date.now()}`,
      }),
    onSuccess: () => {
      setActionError(null);
      queryClient.invalidateQueries({ queryKey: ['admin-orders'] });
    },
    onError: (err: any) => setActionError(err?.message || 'Refund failed'),
  });

  const orders = data?.items ?? [];
  const meta = data?.meta;

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold text-slate-900 dark:text-white">
            {isAr ? 'إدارة الطلبات ومراجعة المدفوعات' : 'Orders & Payment Reviews'}
          </h1>
          <p className="text-sm text-slate-500 dark:text-slate-400">
            {isAr
              ? 'متابعة طلبات المتجر، إيقاف الطلبات، ومراجعة إثباتات التحويل البنكي'
              : 'Monitor marketplace orders, operational holds, and manual transfer reviews'}
          </p>
        </div>

        <div className="flex flex-wrap items-center gap-3">
          <input
            type="search"
            aria-label="Search Order Number"
            value={searchQuery}
            onChange={(e) => {
              setSearchQuery(e.target.value);
              setPage(1);
            }}
            placeholder={isAr ? 'بحث برقم الطلب...' : 'Search order #...'}
            className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm dark:border-slate-700 dark:bg-slate-900"
          />

          <select
            aria-label="Department Filter"
            value={departmentFilter}
            onChange={(e) => {
              setDepartmentFilter(e.target.value);
              setPage(1);
            }}
            className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm dark:border-slate-700 dark:bg-slate-900"
          >
            <option value="">{isAr ? 'كل الأقسام' : 'All Departments'}</option>
            <option value="home-appliances">
              {isAr ? 'الأجهزة الكهربائية والديكور' : 'Home Appliances & Decor'}
            </option>
            <option value="fashion">{isAr ? 'الموضة والأزياء' : 'Fashion'}</option>
            <option value="building-materials">
              {isAr ? 'مواد البناء' : 'Building Materials'}
            </option>
            <option value="cars">{isAr ? 'السيارات' : 'Cars'}</option>
            <option value="services">{isAr ? 'الخدمات' : 'Services'}</option>
            <option value="real-estate">{isAr ? 'العقارات' : 'Real Estate'}</option>
          </select>

          <select
            aria-label="Order Status Filter"
            value={statusFilter}
            onChange={(e) => {
              setStatusFilter(e.target.value);
              setPage(1);
            }}
            className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm dark:border-slate-700 dark:bg-slate-900"
          >
            <option value="">{isAr ? 'كل حالات الطلب' : 'All Order Statuses'}</option>
            <option value="PENDING_SELLER">PENDING_SELLER</option>
            <option value="CONFIRMED">CONFIRMED</option>
            <option value="PROCESSING">PROCESSING</option>
            <option value="READY_FOR_SHIPMENT">READY_FOR_SHIPMENT</option>
            <option value="SHIPPED">SHIPPED</option>
            <option value="DELIVERED">DELIVERED</option>
            <option value="DISPUTED">DISPUTED</option>
            <option value="COMPLETED">COMPLETED</option>
            <option value="CANCELLED">CANCELLED</option>
          </select>

          <select
            aria-label="Payment Status Filter"
            value={paymentStatusFilter}
            onChange={(e) => {
              setPaymentStatusFilter(e.target.value);
              setPage(1);
            }}
            className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm dark:border-slate-700 dark:bg-slate-900"
          >
            <option value="">{isAr ? 'كل حالات الدفع' : 'All Payment Statuses'}</option>
            <option value="PENDING">PENDING</option>
            <option value="AWAITING_VERIFICATION">AWAITING_VERIFICATION</option>
            <option value="PAID">PAID</option>
            <option value="FAILED">FAILED</option>
            <option value="REFUND_PENDING">REFUND_PENDING</option>
            <option value="REFUNDED">REFUNDED</option>
          </select>
        </div>
      </div>

      {actionError && (
        <div className="rounded-lg border border-red-300 bg-red-50 p-3 text-sm text-red-700 dark:border-red-800 dark:bg-red-950 dark:text-red-300">
          {actionError}
        </div>
      )}

      {isLoading ? (
        <div className="rounded-xl border border-slate-200 p-8 text-center text-sm text-slate-500 dark:border-slate-800">
          {isAr ? 'جاري تحميل الطلبات...' : 'Loading orders...'}
        </div>
      ) : isError ? (
        <div className="rounded-xl border border-red-200 bg-red-50 p-6 text-center dark:border-red-900 dark:bg-red-950">
          <p className="mb-3 text-sm text-red-700 dark:text-red-300">
            {isAr ? 'تعذر تحميل الطلبات.' : 'Failed to load orders.'}
          </p>
          <button
            type="button"
            onClick={() => refetch()}
            className="rounded-lg bg-slate-900 px-4 py-2 text-xs font-medium text-white"
          >
            {isAr ? 'إعادة المحاولة' : 'Retry'}
          </button>
        </div>
      ) : orders.length === 0 ? (
        <div className="rounded-xl border border-slate-200 p-8 text-center text-sm text-slate-500 dark:border-slate-800">
          {isAr ? 'لا توجد طلبات مطابقة حالياً.' : 'No matching orders found.'}
        </div>
      ) : (
        <div className="overflow-x-auto rounded-xl border border-slate-200 bg-white dark:border-slate-800 dark:bg-slate-900">
          <table className="min-w-full divide-y divide-slate-200 text-sm dark:divide-slate-800">
            <thead className="bg-slate-50 dark:bg-slate-800/50">
              <tr>
                <th className="px-4 py-3 text-start font-semibold">
                  {isAr ? 'رقم الطلب' : 'Order #'}
                </th>
                <th className="px-4 py-3 text-start font-semibold">
                  {isAr ? 'الحالة' : 'Status'}
                </th>
                <th className="px-4 py-3 text-start font-semibold">
                  {isAr ? 'حالة الدفع' : 'Payment'}
                </th>
                <th className="px-4 py-3 text-start font-semibold">
                  {isAr ? 'الإجمالي' : 'Total'}
                </th>
                <th className="px-4 py-3 text-start font-semibold">
                  {isAr ? 'الإجراءات' : 'Actions'}
                </th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-200 dark:divide-slate-800">
              {orders.map((order) => (
                <tr key={order.id}>
                  <td className="px-4 py-3 font-mono text-xs">{order.orderNumber}</td>
                  <td className="px-4 py-3">
                    <span className="rounded-full bg-slate-100 px-2.5 py-1 text-xs font-medium dark:bg-slate-800">
                      {order.status}
                    </span>
                    {order.isHeld && (
                      <span className="ms-2 rounded-full bg-amber-100 px-2 py-0.5 text-xs font-semibold text-amber-800">
                        HELD
                      </span>
                    )}
                  </td>
                  <td className="px-4 py-3 text-xs">
                    {order.paymentMethod} · <strong>{order.paymentStatus}</strong>
                  </td>
                  <td className="px-4 py-3 font-semibold">
                    {order.totalAmount} {order.currency}
                  </td>
                  <td className="px-4 py-3">
                    <div className="flex flex-wrap gap-2">
                      <PermissionGate permission="orders.hold">
                        <button
                          type="button"
                          onClick={() =>
                            holdMutation.mutate({
                              id: order.id,
                              isHeld: !order.isHeld,
                            })
                          }
                          className="rounded bg-amber-600 px-2.5 py-1 text-xs font-medium text-white hover:bg-amber-700"
                        >
                          {order.isHeld
                            ? isAr
                              ? 'رفع الإيقاف'
                              : 'Unhold'
                            : isAr
                              ? 'إيقاف'
                              : 'Hold'}
                        </button>
                      </PermissionGate>

                      {order.paymentStatus === 'AWAITING_VERIFICATION' && (
                        <PermissionGate permission="payments.review">
                          <button
                            type="button"
                            onClick={() =>
                              reviewPaymentMutation.mutate({
                                id: order.id,
                                decision: 'APPROVE',
                              })
                            }
                            className="rounded bg-emerald-600 px-2.5 py-1 text-xs font-medium text-white hover:bg-emerald-700"
                          >
                            {isAr ? 'اعتماد الدفع' : 'Approve Payment'}
                          </button>
                          <button
                            type="button"
                            onClick={() =>
                              reviewPaymentMutation.mutate({
                                id: order.id,
                                decision: 'REJECT',
                              })
                            }
                            className="rounded bg-rose-600 px-2.5 py-1 text-xs font-medium text-white hover:bg-rose-700"
                          >
                            {isAr ? 'رفض الدفع' : 'Reject Payment'}
                          </button>
                        </PermissionGate>
                      )}

                      {order.paymentMethod === 'CASH_ON_DELIVERY' &&
                        order.paymentStatus === 'PENDING' && (
                          <PermissionGate permission="payments.review">
                            <button
                              type="button"
                              onClick={() =>
                                codCollectMutation.mutate({ id: order.id })
                              }
                              className="rounded bg-teal-600 px-2.5 py-1 text-xs font-medium text-white hover:bg-teal-700"
                            >
                              {isAr ? 'تأكيد تحصيل COD' : 'Confirm COD'}
                            </button>
                          </PermissionGate>
                        )}

                      {(order.paymentStatus === 'PAID' ||
                        order.paymentStatus === 'PARTIALLY_REFUNDED') && (
                        <PermissionGate permission="payments.refund">
                          <button
                            type="button"
                            onClick={() =>
                              refundMutation.mutate({
                                id: order.id,
                                amount: Number(order.totalAmount),
                                currency: order.currency,
                              })
                            }
                            className="rounded bg-indigo-600 px-2.5 py-1 text-xs font-medium text-white hover:bg-indigo-700"
                          >
                            {isAr ? 'استرداد' : 'Refund'}
                          </button>
                        </PermissionGate>
                      )}

                      {['PENDING_SELLER', 'CONFIRMED', 'PROCESSING', 'READY_FOR_SHIPMENT'].includes(
                        order.status,
                      ) && (
                        <PermissionGate permission="orders.cancel">
                          <button
                            type="button"
                            onClick={() =>
                              cancelMutation.mutate({
                                id: order.id,
                                reason: 'Administrative cancellation',
                              })
                            }
                            className="rounded bg-slate-700 px-2.5 py-1 text-xs font-medium text-white hover:bg-slate-800"
                          >
                            {isAr ? 'إلغاء إداري' : 'Cancel'}
                          </button>
                        </PermissionGate>
                      )}
                    </div>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}

      {meta && meta.totalPages > 1 && (
        <div className="flex items-center justify-between text-xs text-slate-500">
          <span>
            {isAr
              ? `صفحة ${meta.page} من ${meta.totalPages} (${meta.total} طلب)`
              : `Page ${meta.page} of ${meta.totalPages} (${meta.total} orders)`}
          </span>
          <div className="flex gap-2">
            <button
              type="button"
              disabled={page <= 1}
              onClick={() => setPage((p) => Math.max(1, p - 1))}
              className="rounded border px-3 py-1 disabled:opacity-50"
            >
              {isAr ? 'السابق' : 'Previous'}
            </button>
            <button
              type="button"
              disabled={page >= meta.totalPages}
              onClick={() => setPage((p) => p + 1)}
              className="rounded border px-3 py-1 disabled:opacity-50"
            >
              {isAr ? 'التالي' : 'Next'}
            </button>
          </div>
        </div>
      )}
    </div>
  );
}
