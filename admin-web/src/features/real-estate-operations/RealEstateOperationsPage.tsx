import React, { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  Building2,
  CalendarClock,
  CheckCircle2,
  FileText,
  Handshake,
  Home,
  Search,
  XCircle,
} from 'lucide-react';
import { apiClient } from '../../core/api/client';
import { StatCard, StatusBadge, Button, Select } from '../../components/ui';
import { RealEstateOffersAdminPanel } from './RealEstateOffersAdminPanel';

interface WorkflowStats {
  totalViewings: number;
  pendingViewings: number;
  confirmedViewings: number;
  completedViewings: number;
  activeNegotiations: number;
  pendingOffers: number;
  rentalRequests: number;
  projectInquiries: number;
  unitReservations: number;
  cancelledOrExpired: number;
}

interface WorkflowItem {
  id: string;
  reference: string;
  listingId: string;
  initiatorUserId: string;
  ownerAccountId: string;
  workflowType: string;
  currentStatus: string;
  createdAt: string;
  updatedAt: string;
  offers?: Array<{
    id: string;
    proposedPrice: string;
    paymentMethod: string;
    status: string;
    offeredByRole: string;
  }>;
  rentalRequest?: {
    moveInDate: string;
    leaseDurationMonths: number;
    rentalAmount?: string | null;
    securityDeposit?: string | null;
  } | null;
  projectInquiry?: {
    inquiryType: string;
    unitCode?: string | null;
    preferredPlan?: string | null;
  } | null;
}

interface WorkflowListResponse {
  items: WorkflowItem[];
  total: number;
  page: number;
  limit: number;
}

const TYPE_LABELS: Record<string, string> = {
  VIEWING: 'معاينة',
  NEGOTIATION: 'تفاوض',
  RENTAL: 'إيجار',
  PAYMENT_PLAN_INQUIRY: 'خطة سداد',
  UNIT_RESERVATION: 'حجز وحدة',
};

export const RealEstateOperationsPage: React.FC = () => {
  const queryClient = useQueryClient();
  const [workflowType, setWorkflowType] = useState('');
  const [status, setStatus] = useState('');
  const [search, setSearch] = useState('');
  const [page, setPage] = useState(1);

  const statsQuery = useQuery<WorkflowStats>({
    queryKey: ['admin-re-workflow-stats'],
    queryFn: async () =>
      apiClient.get<WorkflowStats>('/admin/real-estate/workflows/stats'),
  });

  const listQuery = useQuery<WorkflowListResponse>({
    queryKey: ['admin-re-workflows', workflowType, status, search, page],
    queryFn: async () => {
      const params: Record<string, string | number | undefined> = { page, limit: 20 };
      if (workflowType) params.workflowType = workflowType;
      if (status) params.status = status;
      if (search.trim()) params.search = search.trim();
      return apiClient.get<WorkflowListResponse>('/admin/real-estate/workflows', params);
    },
  });

  const transitionMutation = useMutation({
    mutationFn: async ({
      id,
      toStatus,
      reason,
    }: {
      id: string;
      toStatus: string;
      reason: string;
    }) =>
      apiClient.post(`/admin/real-estate/workflows/${id}/transition`, {
        toStatus,
        reason,
      }),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['admin-re-workflow-stats'] });
      queryClient.invalidateQueries({ queryKey: ['admin-re-workflows'] });
    },
  });

  const stats = statsQuery.data;
  const items = listQuery.data?.items ?? [];
  const total = listQuery.data?.total ?? 0;

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-bold text-slate-900 dark:text-white">
          عمليات العقارات (Real Estate Operations)
        </h1>
        <p className="text-sm text-slate-500 mt-1">
          متابعة المعاينات والمفاوضات وطلبات الإيجار واستفسارات المشروعات وحجوزات الوحدات
        </p>
      </div>

      {/* KPI Summary Cards */}
      <div className="grid grid-cols-2 md:grid-cols-5 gap-4">
        <StatCard
          title="إجمالي المعاينات"
          value={stats?.totalViewings ?? 0}
          icon={<CalendarClock className="w-5 h-5" />}
        />
        <StatCard
          title="المفاوضات النشطة"
          value={stats?.activeNegotiations ?? 0}
          icon={<Handshake className="w-5 h-5" />}
        />
        <StatCard
          title="طلبات الإيجار"
          value={stats?.rentalRequests ?? 0}
          icon={<Home className="w-5 h-5" />}
        />
        <StatCard
          title="استفسارات المشروعات"
          value={stats?.projectInquiries ?? 0}
          icon={<Building2 className="w-5 h-5" />}
        />
        <StatCard
          title="حجوزات الوحدات"
          value={stats?.unitReservations ?? 0}
          icon={<FileText className="w-5 h-5" />}
        />
      </div>

      {/* Filters */}
      <div className="flex flex-wrap gap-3 items-center bg-white dark:bg-slate-900 p-4 rounded-xl border border-slate-200 dark:border-slate-800">
        <div className="relative flex-1 min-w-[220px]">
          <Search className="w-4 h-4 absolute left-3 top-1/2 -translate-y-1/2 text-slate-400" />
          <input
            type="text"
            value={search}
            onChange={(e) => {
              setSearch(e.target.value);
              setPage(1);
            }}
            placeholder="ابحث برقم العملية (RE-...)"
            className="w-full pl-9 pr-3 py-2 text-sm rounded-lg border border-slate-300 dark:border-slate-700 bg-transparent"
          />
        </div>

        <Select
          value={workflowType}
          onChange={(e) => {
            setWorkflowType(e.target.value);
            setPage(1);
          }}
        >
          <option value="">كل الأنواع</option>
          <option value="VIEWING">معاينة</option>
          <option value="NEGOTIATION">تفاوض</option>
          <option value="RENTAL">إيجار</option>
          <option value="PAYMENT_PLAN_INQUIRY">خطة سداد</option>
          <option value="UNIT_RESERVATION">حجز وحدة</option>
        </Select>

        <Select
          value={status}
          onChange={(e) => {
            setStatus(e.target.value);
            setPage(1);
          }}
        >
          <option value="">كل الحالات</option>
          <option value="PENDING">PENDING</option>
          <option value="CONFIRMED">CONFIRMED</option>
          <option value="COUNTER_OFFERED">COUNTER_OFFERED</option>
          <option value="UNIT_RESERVED">UNIT_RESERVED</option>
          <option value="APPROVED">APPROVED</option>
          <option value="CANCELLED">CANCELLED</option>
          <option value="REJECTED">REJECTED</option>
        </Select>
      </div>

      {/* Table */}
      <div className="bg-white dark:bg-slate-900 rounded-xl border border-slate-200 dark:border-slate-800 overflow-x-auto">
        <table className="w-full text-sm text-right">
          <thead className="bg-slate-50 dark:bg-slate-800/50 text-slate-600 dark:text-slate-300">
            <tr>
              <th className="p-3">المرجع</th>
              <th className="p-3">النوع</th>
              <th className="p-3">الحالة</th>
              <th className="p-3">التفاصيل</th>
              <th className="p-3">آخر تحديث</th>
              <th className="p-3">إجراءات</th>
            </tr>
          </thead>
          <tbody>
            {listQuery.isLoading ? (
              <tr>
                <td colSpan={6} className="p-6 text-center text-slate-500">
                  جاري التحميل...
                </td>
              </tr>
            ) : items.length === 0 ? (
              <tr>
                <td colSpan={6} className="p-6 text-center text-slate-500">
                  لا توجد عمليات مطابقة للفلتر
                </td>
              </tr>
            ) : (
              items.map((item) => (
                <tr
                  key={item.id}
                  className="border-t border-slate-100 dark:border-slate-800"
                >
                  <td className="p-3 font-mono text-xs">{item.reference}</td>
                  <td className="p-3">{TYPE_LABELS[item.workflowType] ?? item.workflowType}</td>
                  <td className="p-3">
                    <StatusBadge status={item.currentStatus} />
                  </td>
                  <td className="p-3 text-xs text-slate-600 dark:text-slate-300">
                    {item.offers?.[0]
                      ? `${item.offers[0].proposedPrice} (${item.offers[0].paymentMethod})`
                      : item.rentalRequest
                        ? `${item.rentalRequest.leaseDurationMonths} شهر`
                        : item.projectInquiry?.unitCode
                          ? `وحدة ${item.projectInquiry.unitCode}`
                          : '-'}
                  </td>
                  <td className="p-3 text-xs text-slate-500">
                    {new Date(item.updatedAt).toLocaleString('ar-EG')}
                  </td>
                  <td className="p-3">
                    <div className="flex gap-2">
                      {!['CANCELLED', 'REJECTED', 'COMPLETED', 'AGREEMENT_REACHED', 'APPROVED'].includes(
                        item.currentStatus,
                      ) && (
                        <>
                          <Button
                            size="sm"
                            variant="outline"
                            onClick={() =>
                              transitionMutation.mutate({
                                id: item.id,
                                toStatus: 'CANCELLED',
                                reason: 'Cancelled by admin operations',
                              })
                            }
                          >
                            <XCircle className="w-3.5 h-3.5 mr-1" />
                            إلغاء
                          </Button>
                          {item.workflowType === 'PAYMENT_PLAN_INQUIRY' && (
                            <Button
                              size="sm"
                              onClick={() =>
                                transitionMutation.mutate({
                                  id: item.id,
                                  toStatus: 'APPROVED',
                                  reason: 'Approved by admin operations',
                                })
                              }
                            >
                              <CheckCircle2 className="w-3.5 h-3.5 mr-1" />
                              اعتماد
                            </Button>
                          )}
                        </>
                      )}
                    </div>
                  </td>
                </tr>
              ))
            )}
          </tbody>
        </table>
      </div>

      {/* Pagination */}
      <div className="flex justify-between items-center text-sm text-slate-500">
        <span>إجمالي العمليات: {total}</span>
        <div className="flex gap-2">
          <Button
            size="sm"
            variant="outline"
            disabled={page <= 1}
            onClick={() => setPage((p) => Math.max(1, p - 1))}
          >
            السابق
          </Button>
          <span className="px-2 py-1">صفحة {page}</span>
          <Button
            size="sm"
            variant="outline"
            disabled={page * 20 >= total}
            onClick={() => setPage((p) => p + 1)}
          >
            التالي
          </Button>
        </div>
      </div>

      {/* Purchase & Rental Offers Management */}
      <RealEstateOffersAdminPanel />
    </div>
  );
};
