import React, { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  Ban,
  CalendarClock,
  CheckCircle2,
  Eye,
  Flag,
  Users,
  Video,
} from 'lucide-react';
import { apiClient } from '../../core/api/client';
import { PermissionGate } from '../../core/auth/PermissionGate';
import { useI18n } from '../../core/i18n/I18nContext';
import { DataTable, PaginationMeta } from '../../components/DataTable';
import {
  Button,
  ConfirmDialog,
  Modal,
  Select,
  StatCard,
  StatusBadge,
} from '../../components/ui';

interface AdminViewingItem {
  id: string;
  propertyId: string;
  title: string;
  viewingType: string;
  scheduledDate: string;
  startTime: string;
  endTime: string;
  location: string;
  capacity: number;
  availableSlots: number;
  bookedCount: number;
  openReportsCount: number;
  status: string;
  suspensionReason?: string | null;
  property: {
    id: string;
    title: string;
    price: number;
    currency: string;
    publicationStatus: string;
    availabilityStatus: string;
  };
  seller: {
    id: string;
    fullName: string;
    phone: string;
    accountName: string;
  };
}

interface AdminViewingDetail extends AdminViewingItem {
  description?: string | null;
  meetingUrl?: string | null;
  meetingInstructions?: string | null;
  bookings: Array<{
    id: string;
    status: string;
    notes?: string | null;
    bookedAt: string;
    buyer: { id: string; fullName: string; phone: string };
  }>;
  reports: Array<{
    id: string;
    reason: string;
    details?: string | null;
    status: string;
    createdAt: string;
    reporter: { id: string; fullName: string; phone: string };
  }>;
}

interface AdminViewingReportItem {
  id: string;
  viewingId: string;
  reason: string;
  details?: string | null;
  status: string;
  resolutionNotes?: string | null;
  createdAt: string;
  reporter: { id: string; fullName: string; phone: string };
  viewing: {
    id: string;
    title: string;
    status: string;
    propertyId: string;
    propertyTitle: string;
  };
}

interface AdminViewingStats {
  totalViewings: number;
  upcomingViewings: number;
  liveViewings: number;
  completedViewings: number;
  cancelledViewings: number;
  suspendedViewings: number;
  totalConfirmedBookings: number;
  openReports: number;
  occupancyRate: number;
}

export function ViewingsPage() {
  const { locale } = useI18n();
  const isAr = locale === 'ar';
  const qc = useQueryClient();

  const [activeTab, setActiveTab] = useState<'viewings' | 'reports'>('viewings');
  const [page, setPage] = useState(1);
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState('');
  const [typeFilter, setTypeFilter] = useState('');
  const [reportStatus, setReportStatus] = useState('OPEN');
  const [selectedId, setSelectedId] = useState<string | null>(null);
  const [suspendTarget, setSuspendTarget] = useState<AdminViewingItem | null>(
    null,
  );
  const [resolveTarget, setResolveTarget] = useState<{
    report: AdminViewingReportItem;
    decision: 'RESOLVED' | 'DISMISSED';
    suspendViewing: boolean;
  } | null>(null);

  const statsQuery = useQuery({
    queryKey: ['admin-viewings-stats'],
    queryFn: ({ signal }) =>
      apiClient.get<AdminViewingStats>('/admin/viewings/stats', undefined, {
        signal,
      }),
  });

  const viewingsQuery = useQuery({
    queryKey: ['admin-viewings', page, search, statusFilter, typeFilter],
    enabled: activeTab === 'viewings',
    queryFn: ({ signal }) =>
      apiClient.get<{
        items: AdminViewingItem[];
        pagination: PaginationMeta;
      }>(
        '/admin/viewings',
        {
          page,
          limit: 20,
          q: search || undefined,
          status: statusFilter || undefined,
          viewingType: typeFilter || undefined,
        },
        { signal },
      ),
  });

  const reportsQuery = useQuery({
    queryKey: ['admin-viewing-reports', page, reportStatus],
    enabled: activeTab === 'reports',
    queryFn: ({ signal }) =>
      apiClient.get<{
        items: AdminViewingReportItem[];
        pagination: PaginationMeta;
      }>(
        '/admin/viewings/reports',
        {
          page,
          limit: 20,
          status: reportStatus || undefined,
        },
        { signal },
      ),
  });

  const detailQuery = useQuery({
    queryKey: ['admin-viewing-detail', selectedId],
    enabled: Boolean(selectedId),
    queryFn: ({ signal }) =>
      apiClient.get<AdminViewingDetail>(
        `/admin/viewings/${selectedId}`,
        undefined,
        { signal },
      ),
  });

  const suspendMutation = useMutation({
    mutationFn: ({ id, reason }: { id: string; reason: string }) =>
      apiClient.patch(`/admin/viewings/${id}/suspend`, { reason }),
    onSuccess: () => {
      setSuspendTarget(null);
      qc.invalidateQueries({ queryKey: ['admin-viewings'] });
      qc.invalidateQueries({ queryKey: ['admin-viewings-stats'] });
      qc.invalidateQueries({ queryKey: ['admin-viewing-detail'] });
    },
  });

  const resolveReportMutation = useMutation({
    mutationFn: ({
      reportId,
      decision,
      resolutionNotes,
      suspendViewing,
    }: {
      reportId: string;
      decision: 'RESOLVED' | 'DISMISSED';
      resolutionNotes?: string;
      suspendViewing: boolean;
    }) =>
      apiClient.patch(`/admin/viewings/reports/${reportId}/resolve`, {
        decision,
        resolutionNotes,
        suspendViewing,
      }),
    onSuccess: () => {
      setResolveTarget(null);
      qc.invalidateQueries({ queryKey: ['admin-viewing-reports'] });
      qc.invalidateQueries({ queryKey: ['admin-viewings'] });
      qc.invalidateQueries({ queryKey: ['admin-viewings-stats'] });
    },
  });

  const stats = statsQuery.data;

  return (
    <div className="space-y-4">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h2 className="text-2xl font-bold">
            {isAr ? 'إدارة المعاينات الحية للعقارات' : 'Live Property Viewings'}
          </h2>
          <p className="text-sm text-muted-foreground">
            {isAr
              ? 'مراقبة المعاينات والحجوزات وإيقاف المعاينات المخالفة ومراجعة البلاغات'
              : 'Monitor scheduled viewings, bookings, suspend violations, and review reports'}
          </p>
        </div>

        <div className="inline-flex rounded-lg border bg-card p-1">
          <button
            type="button"
            onClick={() => {
              setActiveTab('viewings');
              setPage(1);
            }}
            className={`rounded-md px-3 py-1.5 text-sm font-medium transition ${
              activeTab === 'viewings'
                ? 'bg-primary text-primary-foreground'
                : 'text-muted-foreground hover:text-foreground'
            }`}
          >
            {isAr ? 'جميع المعاينات' : 'All Viewings'}
          </button>
          <button
            type="button"
            onClick={() => {
              setActiveTab('reports');
              setPage(1);
            }}
            className={`rounded-md px-3 py-1.5 text-sm font-medium transition ${
              activeTab === 'reports'
                ? 'bg-primary text-primary-foreground'
                : 'text-muted-foreground hover:text-foreground'
            }`}
          >
            {isAr ? 'البلاغات' : 'Reports'}{' '}
            {stats?.openReports ? `(${stats.openReports})` : ''}
          </button>
        </div>
      </div>

      {/* Stats Grid */}
      <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
        <StatCard
          title={isAr ? 'إجمالي المعاينات' : 'Total Viewings'}
          value={stats?.totalViewings ?? 0}
          subtitle={
            isAr
              ? `قادمة: ${stats?.upcomingViewings ?? 0}`
              : `Upcoming: ${stats?.upcomingViewings ?? 0}`
          }
          icon={<Video className="h-5 w-5" />}
        />
        <StatCard
          title={isAr ? 'الحجوزات المؤكدة' : 'Confirmed Bookings'}
          value={stats?.totalConfirmedBookings ?? 0}
          subtitle={
            isAr
              ? `نسبة الإشغال: ${stats?.occupancyRate ?? 0}%`
              : `Occupancy: ${stats?.occupancyRate ?? 0}%`
          }
          icon={<Users className="h-5 w-5" />}
        />
        <StatCard
          title={isAr ? 'المعاينات الموقوفة' : 'Suspended Viewings'}
          value={stats?.suspendedViewings ?? 0}
          subtitle={
            isAr
              ? `ملغاة: ${stats?.cancelledViewings ?? 0}`
              : `Cancelled: ${stats?.cancelledViewings ?? 0}`
          }
          icon={<CalendarClock className="h-5 w-5" />}
        />
        <StatCard
          title={isAr ? 'البلاغات المفتوحة' : 'Open Reports'}
          value={stats?.openReports ?? 0}
          subtitle={isAr ? 'تحتاج مراجعة الإدارة' : 'Pending admin review'}
          icon={<Flag className="h-5 w-5" />}
        />
      </div>

      {activeTab === 'viewings' ? (
        <DataTable<AdminViewingItem>
          data={viewingsQuery.data?.items ?? []}
          rowKey={(row) => row.id}
          isLoading={viewingsQuery.isLoading}
          error={viewingsQuery.error ? (viewingsQuery.error as Error).message : null}
          onRetry={() => viewingsQuery.refetch()}
          meta={viewingsQuery.data?.pagination}
          onPageChange={setPage}
          search={search}
          onSearchChange={(val) => {
            setSearch(val);
            setPage(1);
          }}
          searchPlaceholder={
            isAr
              ? 'ابحث بعنوان المعاينة أو العقار أو البائع...'
              : 'Search viewing, property, or seller...'
          }
          filters={
            <div className="flex flex-wrap gap-2">
              <Select
                value={statusFilter}
                onChange={(e) => {
                  setStatusFilter(e.target.value);
                  setPage(1);
                }}
                aria-label="status filter"
              >
                <option value="">{isAr ? 'كل الحالات' : 'All Statuses'}</option>
                <option value="SCHEDULED">{isAr ? 'قادمة' : 'Scheduled'}</option>
                <option value="LIVE">{isAr ? 'مباشر' : 'Live'}</option>
                <option value="COMPLETED">{isAr ? 'منتهية' : 'Completed'}</option>
                <option value="CANCELLED">{isAr ? 'ملغاة' : 'Cancelled'}</option>
                <option value="SUSPENDED">{isAr ? 'موقوفة' : 'Suspended'}</option>
              </Select>
              <Select
                value={typeFilter}
                onChange={(e) => {
                  setTypeFilter(e.target.value);
                  setPage(1);
                }}
                aria-label="type filter"
              >
                <option value="">{isAr ? 'كل الأنواع' : 'All Types'}</option>
                <option value="PHYSICAL">{isAr ? 'فعلية' : 'Physical'}</option>
                <option value="LIVE_VIDEO">{isAr ? 'فيديو مباشر' : 'Live Video'}</option>
                <option value="VIRTUAL_TOUR">{isAr ? 'جولة افتراضية' : 'Virtual Tour'}</option>
              </Select>
            </div>
          }
          columns={[
            {
              key: 'title',
              header: isAr ? 'المعاينة والعقار' : 'Viewing & Property',
              render: (row) => (
                <div>
                  <div className="font-medium">{row.title}</div>
                  <div className="text-xs text-muted-foreground">
                    {row.property.title}
                  </div>
                </div>
              ),
            },
            {
              key: 'seller',
              header: isAr ? 'البائع' : 'Seller',
              render: (row) => (
                <div>
                  <div className="text-sm">{row.seller.accountName}</div>
                  <div className="text-xs text-muted-foreground">
                    {row.seller.fullName}
                  </div>
                </div>
              ),
            },
            {
              key: 'schedule',
              header: isAr ? 'الموعد' : 'Schedule',
              render: (row) => (
                <div className="text-xs">
                  <div className="font-medium">{row.scheduledDate}</div>
                  <div className="text-muted-foreground">
                    {row.startTime} - {row.endTime}
                  </div>
                </div>
              ),
            },
            {
              key: 'slots',
              header: isAr ? 'الحجوزات / السعة' : 'Booked / Capacity',
              render: (row) => (
                <span className="text-sm font-medium">
                  {row.bookedCount} / {row.capacity}
                </span>
              ),
            },
            {
              key: 'status',
              header: isAr ? 'الحالة' : 'Status',
              render: (row) => <StatusBadge status={row.status} />,
            },
            {
              key: 'actions',
              header: isAr ? 'الإجراءات' : 'Actions',
              render: (row) => (
                <div className="flex items-center gap-1">
                  <Button
                    size="sm"
                    variant="ghost"
                    onClick={() => setSelectedId(row.id)}
                    title={isAr ? 'عرض التفاصيل والحجوزات' : 'Inspect'}
                  >
                    <Eye className="h-4 w-4" />
                  </Button>
                  <PermissionGate anyOf={['viewings.manage', 'listings.hide']}>
                    {row.status !== 'SUSPENDED' && (
                      <Button
                        size="sm"
                        variant="ghost"
                        className="text-destructive"
                        onClick={() => setSuspendTarget(row)}
                        title={isAr ? 'إيقاف المعاينة' : 'Suspend Viewing'}
                      >
                        <Ban className="h-4 w-4" />
                      </Button>
                    )}
                  </PermissionGate>
                </div>
              ),
            },
          ]}
        />
      ) : (
        <DataTable<AdminViewingReportItem>
          data={reportsQuery.data?.items ?? []}
          rowKey={(row) => row.id}
          isLoading={reportsQuery.isLoading}
          error={reportsQuery.error ? (reportsQuery.error as Error).message : null}
          onRetry={() => reportsQuery.refetch()}
          meta={reportsQuery.data?.pagination}
          onPageChange={setPage}
          filters={
            <Select
              value={reportStatus}
              onChange={(e) => {
                setReportStatus(e.target.value);
                setPage(1);
              }}
              aria-label="report status"
            >
              <option value="">{isAr ? 'كل الحالات' : 'All'}</option>
              <option value="OPEN">{isAr ? 'مفتوح' : 'Open'}</option>
              <option value="RESOLVED">{isAr ? 'تم الحل' : 'Resolved'}</option>
              <option value="DISMISSED">{isAr ? 'مرفوض' : 'Dismissed'}</option>
            </Select>
          }
          columns={[
            {
              key: 'viewing',
              header: isAr ? 'المعاينة المبلغ عنها' : 'Reported Viewing',
              render: (row) => (
                <div>
                  <div className="font-medium">{row.viewing.title}</div>
                  <div className="text-xs text-muted-foreground">
                    {row.viewing.propertyTitle}
                  </div>
                </div>
              ),
            },
            {
              key: 'reason',
              header: isAr ? 'السبب' : 'Reason',
              render: (row) => (
                <div>
                  <div className="font-medium">{row.reason}</div>
                  {row.details && (
                    <div className="text-xs text-muted-foreground">
                      {row.details}
                    </div>
                  )}
                </div>
              ),
            },
            {
              key: 'reporter',
              header: isAr ? 'المُبلّغ' : 'Reporter',
              render: (row) => row.reporter.fullName,
            },
            {
              key: 'status',
              header: isAr ? 'الحالة' : 'Status',
              render: (row) => <StatusBadge status={row.status} />,
            },
            {
              key: 'actions',
              header: isAr ? 'الإجراءات' : 'Actions',
              render: (row) =>
                row.status === 'OPEN' ? (
                  <PermissionGate
                    anyOf={['viewings.manage', 'reports.resolve', 'listings.hide']}
                  >
                    <div className="flex gap-1">
                      <Button
                        size="sm"
                        variant="destructive"
                        onClick={() =>
                          setResolveTarget({
                            report: row,
                            decision: 'RESOLVED',
                            suspendViewing: true,
                          })
                        }
                      >
                        {isAr ? 'إيقاف وحسم' : 'Suspend & Resolve'}
                      </Button>
                      <Button
                        size="sm"
                        variant="outline"
                        onClick={() =>
                          setResolveTarget({
                            report: row,
                            decision: 'DISMISSED',
                            suspendViewing: false,
                          })
                        }
                      >
                        <CheckCircle2 className="h-3.5 w-3.5" />
                      </Button>
                    </div>
                  </PermissionGate>
                ) : (
                  <span className="text-xs text-muted-foreground">—</span>
                ),
            },
          ]}
        />
      )}

      {/* Viewing Detail + Bookings Modal */}
      <Modal
        open={Boolean(selectedId)}
        onClose={() => setSelectedId(null)}
        title={isAr ? 'تفاصيل المعاينة والحجوزات' : 'Viewing Details & Bookings'}
        maxWidth="max-w-3xl"
      >
        {detailQuery.isLoading ? (
          <div className="py-8 text-center text-sm text-muted-foreground">
            {isAr ? 'جاري التحميل...' : 'Loading...'}
          </div>
        ) : detailQuery.data ? (
          <div className="space-y-4">
            <div className="grid grid-cols-1 gap-3 rounded-lg border p-3 sm:grid-cols-2">
              <div>
                <div className="text-xs text-muted-foreground">
                  {isAr ? 'العنوان' : 'Title'}
                </div>
                <div className="font-semibold">{detailQuery.data.title}</div>
              </div>
              <div>
                <div className="text-xs text-muted-foreground">
                  {isAr ? 'العقار' : 'Property'}
                </div>
                <div className="font-semibold">
                  {detailQuery.data.property.title}
                </div>
              </div>
              <div>
                <div className="text-xs text-muted-foreground">
                  {isAr ? 'الموعد' : 'Schedule'}
                </div>
                <div>
                  {detailQuery.data.scheduledDate} ({detailQuery.data.startTime} -{' '}
                  {detailQuery.data.endTime})
                </div>
              </div>
              <div>
                <div className="text-xs text-muted-foreground">
                  {isAr ? 'الموقع' : 'Location'}
                </div>
                <div>{detailQuery.data.location}</div>
              </div>
            </div>

            <div>
              <h4 className="mb-2 text-sm font-semibold">
                {isAr
                  ? `الحجوزات (${detailQuery.data.bookings.length})`
                  : `Bookings (${detailQuery.data.bookings.length})`}
              </h4>
              {detailQuery.data.bookings.length === 0 ? (
                <p className="text-xs text-muted-foreground">
                  {isAr ? 'لا توجد حجوزات' : 'No bookings recorded'}
                </p>
              ) : (
                <div className="max-h-52 space-y-2 overflow-y-auto">
                  {detailQuery.data.bookings.map((b) => (
                    <div
                      key={b.id}
                      className="flex items-center justify-between rounded-md border p-2 text-xs"
                    >
                      <div>
                        <div className="font-medium">{b.buyer.fullName}</div>
                        <div className="text-muted-foreground">
                          {b.buyer.phone}
                        </div>
                      </div>
                      <StatusBadge status={b.status} />
                    </div>
                  ))}
                </div>
              )}
            </div>
          </div>
        ) : null}
      </Modal>

      {/* Suspend Confirmation */}
      <ConfirmDialog
        open={Boolean(suspendTarget)}
        onClose={() => setSuspendTarget(null)}
        title={isAr ? 'إيقاف المعاينة المخالفة' : 'Suspend Property Viewing'}
        description={
          isAr
            ? `هل أنت متأكد من إيقاف معاينة "${suspendTarget?.title}"؟ سيتم إشعار البائع وجميع الحاجزين.`
            : `Suspend viewing "${suspendTarget?.title}"? Seller and confirmed attendees will be notified.`
        }
        requireReason
        destructive
        loading={suspendMutation.isPending}
        onConfirm={(reason) => {
          if (suspendTarget && reason) {
            suspendMutation.mutate({ id: suspendTarget.id, reason });
          }
        }}
      />

      {/* Resolve Report Confirmation */}
      <ConfirmDialog
        open={Boolean(resolveTarget)}
        onClose={() => setResolveTarget(null)}
        title={
          resolveTarget?.decision === 'RESOLVED'
            ? isAr
              ? 'حسم البلاغ وإيقاف المعاينة'
              : 'Resolve Report & Suspend Viewing'
            : isAr
              ? 'رفض البلاغ'
              : 'Dismiss Report'
        }
        description={
          isAr
            ? 'أضف ملاحظة إدارية لتوثيق قرار المراجعة.'
            : 'Add resolution notes for the audit trail.'
        }
        requireReason
        destructive={resolveTarget?.decision === 'RESOLVED'}
        loading={resolveReportMutation.isPending}
        onConfirm={(reason) => {
          if (resolveTarget) {
            resolveReportMutation.mutate({
              reportId: resolveTarget.report.id,
              decision: resolveTarget.decision,
              resolutionNotes: reason,
              suspendViewing: resolveTarget.suspendViewing,
            });
          }
        }}
      />
    </div>
  );
}
