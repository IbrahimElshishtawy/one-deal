import { useMemo, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { apiClient } from '../../core/api/client';
import { PermissionGate } from '../../core/auth/PermissionGate';
import { useI18n } from '../../core/i18n/I18nContext';
import { useToast } from '../../components/ToastContext';
import {
  Button,
  Card,
  EmptyState,
  ErrorState,
  Input,
  LoadingState,
  Modal,
  Select,
  StatCard,
  StatusBadge,
  Textarea,
} from '../../components/ui';

type EcosystemTab =
  | 'overview'
  | 'vehicles'
  | 'inquiries'
  | 'inspections'
  | 'appointments'
  | 'maintenance'
  | 'invoices'
  | 'warranties'
  | 'claims'
  | 'config'
  | 'rbac';

const TABS: { id: EcosystemTab; ar: string; en: string }[] = [
  { id: 'overview', ar: 'نظرة عامة', en: 'Overview' },
  { id: 'vehicles', ar: 'السيارات', en: 'Vehicles' },
  { id: 'inquiries', ar: 'الاستفسارات', en: 'Inquiries' },
  { id: 'inspections', ar: 'الفحص والتقارير', en: 'Inspections' },
  { id: 'appointments', ar: 'المعاينات', en: 'Appointments' },
  { id: 'maintenance', ar: 'طلبات الصيانة', en: 'Maintenance' },
  { id: 'invoices', ar: 'الفواتير والمدفوعات', en: 'Invoices' },
  { id: 'warranties', ar: 'الضمانات', en: 'Warranties' },
  { id: 'claims', ar: 'مطالبات الضمان', en: 'Claims' },
  { id: 'config', ar: 'الإعدادات', en: 'Configuration' },
  { id: 'rbac', ar: 'الصلاحيات (RBAC)', en: 'RBAC' },
];

const PAGE_LIMIT = 20;

export function AutomotiveEcosystemPage() {
  const { locale } = useI18n();
  const isAr = locale === 'ar';
  const toast = useToast();
  const qc = useQueryClient();

  const [tab, setTab] = useState<EcosystemTab>('overview');
  const [page, setPage] = useState(1);
  const [search, setSearch] = useState('');

  // Config state
  const [maxComparisonCars, setMaxComparisonCars] = useState('4');
  const [retentionDays, setRetentionDays] = useState('90');
  const [maxDocSizeMb, setMaxDocSizeMb] = useState('15');
  const [configReason, setConfigReason] = useState('');

  // Details modal
  const [selectedItem, setSelectedItem] = useState<Record<string, unknown> | null>(null);

  // Inspection report modal
  const [reportTargetId, setReportTargetId] = useState<string | null>(null);
  const [issuerCenterName, setIssuerCenterName] = useState('');
  const [overallScore, setOverallScore] = useState('85');
  const [overallSummary, setOverallSummary] = useState('');
  const [estimatedRepairCost, setEstimatedRepairCost] = useState('0');
  const [auditReason, setAuditReason] = useState('');

  // Warranty claim review modal
  const [claimTargetId, setClaimTargetId] = useState<string | null>(null);
  const [claimDecision, setClaimDecision] = useState('APPROVED');
  const [approvedAmount, setApprovedAmount] = useState('');
  const [reviewerNotes, setReviewerNotes] = useState('');

  const overviewQuery = useQuery({
    queryKey: ['admin-automotive-overview'],
    enabled: tab === 'overview',
    queryFn: () =>
      apiClient.get<Record<string, number>>('/admin/automotive/overview'),
  });

  const analyticsQuery = useQuery({
    queryKey: ['admin-automotive-analytics'],
    enabled: tab === 'overview',
    queryFn: () =>
      apiClient.get<{
        totalCarListings: number;
        activeCarListings: number;
        totalViews: number;
        totalInquiries: number;
        convertedInquiries: number;
        conversionRatePercent: number;
        totalViewingAppointments: number;
        completedViewings: number;
        topSellers: { accountId: string; displayName: string; activeListings: number }[];
      }>('/admin/automotive/analytics'),
  });

  const listQuery = useQuery({
    queryKey: ['admin-automotive-tab', tab, page],
    enabled: tab !== 'overview' && tab !== 'config' && tab !== 'rbac',
    queryFn: () => {
      const pathMap: Record<string, string> = {
        vehicles: '/admin/automotive/vehicles',
        inquiries: '/admin/automotive/inquiries',
        inspections: '/admin/automotive/inspections',
        appointments: '/admin/automotive/appointments',
        maintenance: '/admin/automotive/maintenance-requests',
        invoices: '/admin/automotive/invoices',
        warranties: '/admin/automotive/warranties',
        claims: '/admin/automotive/warranty-claims',
      };
      return apiClient.get<{ items: Record<string, unknown>[]; total: number }>(
        pathMap[tab],
        { page, limit: PAGE_LIMIT },
      );
    },
  });

  const configQuery = useQuery({
    queryKey: ['admin-automotive-config'],
    enabled: tab === 'config',
    queryFn: () =>
      apiClient.get<Record<string, unknown>>('/admin/automotive/config'),
  });

  const rbacQuery = useQuery({
    queryKey: ['admin-automotive-rbac'],
    enabled: tab === 'rbac',
    queryFn: () =>
      apiClient.get<{ permissions: string[] }>('/admin/automotive/rbac-permissions'),
  });

  const filteredItems = useMemo(() => {
    const raw = listQuery.data?.items ?? [];
    const q = search.trim().toLowerCase();
    if (!q) return raw;
    return raw.filter((item) => JSON.stringify(item).toLowerCase().includes(q));
  }, [listQuery.data, search]);

  const totalPages = Math.max(1, Math.ceil((listQuery.data?.total ?? 0) / PAGE_LIMIT));

  const updateConfigMutation = useMutation({
    mutationFn: () =>
      apiClient.put('/admin/automotive/config', {
        config: {
          maxComparisonCars: Number(maxComparisonCars) || 4,
          searchHistoryRetentionDays: Number(retentionDays) || 90,
          maxDocumentSizeMb: Number(maxDocSizeMb) || 15,
        },
        reason: configReason || 'Admin updated automotive configuration',
      }),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-automotive-config'] });
      toast.notify(
        isAr ? 'تم حفظ إعدادات قسم السيارات بنجاح' : 'Automotive config saved',
        'success',
      );
    },
    onError: () => {
      toast.notify(
        isAr ? 'فشل حفظ الإعدادات' : 'Failed to save configuration',
        'error',
      );
    },
  });

  const submitReportMutation = useMutation({
    mutationFn: () =>
      apiClient.post(`/admin/automotive/inspections/${reportTargetId}/report`, {
        issuerCenterName: issuerCenterName.trim(),
        overallScore: Number(overallScore) || 0,
        overallSummary: overallSummary.trim() || undefined,
        estimatedRepairCost: Number(estimatedRepairCost) || 0,
        auditReason: auditReason.trim(),
      }),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-automotive-tab', 'inspections'] });
      setReportTargetId(null);
      setAuditReason('');
      toast.notify(
        isAr ? 'تم إصدار تقرير الفحص وتسجيله في سجل التدقيق' : 'Inspection report issued with audit log',
        'success',
      );
    },
    onError: () => {
      toast.notify(
        isAr ? 'تعذر إصدار التقرير (تأكد من إدخال سبب التدقيق)' : 'Failed to submit report',
        'error',
      );
    },
  });

  const reviewClaimMutation = useMutation({
    mutationFn: () =>
      apiClient.patch(`/admin/automotive/warranty-claims/${claimTargetId}/review`, {
        status: claimDecision,
        ...(approvedAmount ? { approvedAmount: Number(approvedAmount) } : {}),
        reviewerNotes: reviewerNotes.trim(),
      }),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-automotive-tab', 'claims'] });
      setClaimTargetId(null);
      setReviewerNotes('');
      toast.notify(
        isAr ? 'تم تحديث حالة المطالبة وتسجيلها في سجل التدقيق' : 'Claim updated with audit log',
        'success',
      );
    },
    onError: () => {
      toast.notify(
        isAr ? 'تعذر تحديث المطالبة (ملاحظات المراجع مطلوبة)' : 'Failed to review claim',
        'error',
      );
    },
  });

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-bold text-slate-900 dark:text-white">
          {isAr ? 'منظومة السيارات والصيانة' : 'Automotive & Maintenance Ecosystem'}
        </h1>
        <p className="text-sm text-slate-500">
          {isAr
            ? 'إدارة السيارات، الاستفسارات، تقارير الفحص، المعاينات، الصيانة، الفواتير، الضمانات، والإعدادات.'
            : 'Manage vehicles, inquiries, inspections, appointments, maintenance, invoices, warranties, and configuration.'}
        </p>
      </div>

      <div className="flex flex-wrap gap-2">
        {TABS.map((t) => (
          <Button
            key={t.id}
            variant={tab === t.id ? 'primary' : 'secondary'}
            onClick={() => {
              setTab(t.id);
              setPage(1);
              setSearch('');
            }}
          >
            {isAr ? t.ar : t.en}
          </Button>
        ))}
      </div>

      {tab === 'overview' && (
        <div>
          {overviewQuery.isLoading && <LoadingState />}
          {overviewQuery.isError && <ErrorState onRetry={() => overviewQuery.refetch()} />}
          {overviewQuery.data && (
            <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
              <StatCard
                title={isAr ? 'السيارات المسجلة' : 'Garage Vehicles'}
                value={overviewQuery.data.vehiclesCount ?? 0}
              />
              <StatCard
                title={isAr ? 'استفسارات السيارات' : 'Car Inquiries'}
                value={overviewQuery.data.inquiriesCount ?? 0}
              />
              <StatCard
                title={isAr ? 'طلبات الفحص' : 'Inspections'}
                value={overviewQuery.data.inspectionsCount ?? 0}
              />
              <StatCard
                title={isAr ? 'مواعيد المعاينة' : 'Viewing Appointments'}
                value={overviewQuery.data.appointmentsCount ?? 0}
              />
              <StatCard
                title={isAr ? 'طلبات الصيانة' : 'Maintenance Requests'}
                value={overviewQuery.data.maintenanceRequestsCount ?? 0}
              />
              <StatCard
                title={isAr ? 'الفواتير' : 'Invoices'}
                value={overviewQuery.data.invoicesCount ?? 0}
              />
              <StatCard
                title={isAr ? 'الضمانات النشطة' : 'Active Warranties'}
                value={overviewQuery.data.warrantiesCount ?? 0}
              />
              <StatCard
                title={isAr ? 'مطالبات الضمان المفتوحة' : 'Open Warranty Claims'}
                value={overviewQuery.data.openClaimsCount ?? 0}
              />
              <StatCard
                title={isAr ? 'السيارات النشطة' : 'Active Car Listings'}
                value={analyticsQuery.data?.activeCarListings ?? 0}
              />
              <StatCard
                title={isAr ? 'مشاهدات السيارات' : 'Total Car Views'}
                value={analyticsQuery.data?.totalViews ?? 0}
              />
              <StatCard
                title={isAr ? 'معدل التحويل (%)' : 'Conversion Rate (%)'}
                value={`${analyticsQuery.data?.conversionRatePercent ?? 0}%`}
              />
              <StatCard
                title={isAr ? 'المعاينات المكتملة' : 'Completed Viewings'}
                value={analyticsQuery.data?.completedViewings ?? 0}
              />
            </div>
          )}
          {analyticsQuery.data?.topSellers?.length ? (
            <Card className="mt-4 p-4">
              <h3 className="font-semibold mb-2">
                {isAr ? 'أبرز البائعين والمعارض' : 'Top Car Sellers & Showrooms'}
              </h3>
              <div className="space-y-2">
                {analyticsQuery.data.topSellers.map((s) => (
                  <div
                    key={s.accountId}
                    className="flex items-center justify-between border-b border-slate-200 py-1.5 text-sm dark:border-slate-700"
                  >
                    <span>{s.displayName}</span>
                    <span className="font-semibold">{s.activeListings}</span>
                  </div>
                ))}
              </div>
            </Card>
          ) : null}
        </div>
      )}

      {tab === 'config' && (
        <Card className="p-6 space-y-4">
          <h2 className="text-lg font-semibold">
            {isAr ? 'إعدادات قسم السيارات والصيانة' : 'Automotive Configuration'}
          </h2>
          {configQuery.isLoading && <LoadingState />}
          <div className="grid grid-cols-1 gap-4 md:grid-cols-3">
            <Input
              placeholder={isAr ? 'الحد الأقصى للسيارات في المقارنة' : 'Max Comparison Cars'}
              value={maxComparisonCars}
              onChange={(e) => setMaxComparisonCars(e.target.value)}
            />
            <Input
              placeholder={isAr ? 'مدة الاحتفاظ بسجل البحث (أيام)' : 'Search Retention (Days)'}
              value={retentionDays}
              onChange={(e) => setRetentionDays(e.target.value)}
            />
            <Input
              placeholder={isAr ? 'الحد الأقصى لحجم المستند (MB)' : 'Max Document Size (MB)'}
              value={maxDocSizeMb}
              onChange={(e) => setMaxDocSizeMb(e.target.value)}
            />
          </div>
          <Input
            placeholder={isAr ? 'سبب التعديل (لسجل التدقيق)' : 'Audit Reason'}
            value={configReason}
            onChange={(e) => setConfigReason(e.target.value)}
          />
          <PermissionGate permission="automotive.settings.manage">
            <Button
              onClick={() => updateConfigMutation.mutate()}
              disabled={updateConfigMutation.isPending}
            >
              {isAr ? 'حفظ الإعدادات' : 'Save Configuration'}
            </Button>
          </PermissionGate>
        </Card>
      )}

      {tab === 'rbac' && (
        <Card className="p-6 space-y-3">
          <h2 className="text-lg font-semibold">
            {isAr ? 'صلاحيات قسم السيارات والصيانة (RBAC)' : 'Automotive RBAC Permissions'}
          </h2>
          {rbacQuery.isLoading && <LoadingState />}
          <div className="flex flex-wrap gap-2">
            {(rbacQuery.data?.permissions ?? []).map((perm) => (
              <StatusBadge key={perm} status={perm} />
            ))}
          </div>
        </Card>
      )}

      {tab !== 'overview' && tab !== 'config' && tab !== 'rbac' && (
        <Card className="p-4 space-y-4">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div className="w-full max-w-sm">
              <Input
                placeholder={isAr ? 'بحث في السجلات...' : 'Search records...'}
                value={search}
                onChange={(e) => setSearch(e.target.value)}
              />
            </div>
            <div className="text-xs text-slate-500">
              {isAr
                ? `صفحة ${page} من ${totalPages} (إجمالي ${listQuery.data?.total ?? 0})`
                : `Page ${page} of ${totalPages} (Total ${listQuery.data?.total ?? 0})`}
            </div>
          </div>

          {listQuery.isLoading && <LoadingState />}
          {listQuery.isError && <ErrorState onRetry={() => listQuery.refetch()} />}
          {listQuery.data && filteredItems.length === 0 && (
            <EmptyState
              title={isAr ? 'لا توجد سجلات حالياً' : 'No records found'}
            />
          )}
          {listQuery.data && filteredItems.length > 0 && (
            <div className="divide-y divide-slate-200 dark:divide-slate-700">
              {filteredItems.map((item, idx) => (
                <div
                  key={String(item.id ?? idx)}
                  className="py-3 flex flex-wrap items-center justify-between gap-2"
                >
                  <div>
                    <div className="font-medium text-slate-900 dark:text-white">
                      {String(
                        item.reference ??
                          item.invoiceNumber ??
                          item.claimNumber ??
                          item.title ??
                          `${item.make ?? ''} ${item.model ?? ''}`.trim() ??
                          item.id,
                      )}
                    </div>
                    <div className="text-xs text-slate-500">
                      {String(
                        item.subject ??
                          item.issueSummary ??
                          item.problemType ??
                          item.providerName ??
                          item.centerName ??
                          '',
                      )}
                    </div>
                  </div>
                  <div className="flex flex-wrap items-center gap-2">
                    {Boolean(item.status) && (
                      <StatusBadge status={String(item.status)} />
                    )}
                    <Button
                      size="sm"
                      variant="secondary"
                      onClick={() => setSelectedItem(item)}
                    >
                      {isAr ? 'التفاصيل' : 'Details'}
                    </Button>
                    {tab === 'inspections' && (
                      <PermissionGate permission="automotive.inspections.review">
                        <Button
                          size="sm"
                          onClick={() => {
                            setReportTargetId(String(item.id));
                            setIssuerCenterName(String(item.centerName ?? 'Deal One Inspection Center'));
                          }}
                        >
                          {isAr ? 'إصدار تقرير' : 'Submit Report'}
                        </Button>
                      </PermissionGate>
                    )}
                    {tab === 'claims' && (
                      <PermissionGate permission="automotive.claims.review">
                        <Button
                          size="sm"
                          onClick={() => {
                            setClaimTargetId(String(item.id));
                            setClaimDecision('APPROVED');
                          }}
                        >
                          {isAr ? 'مراجعة المطالبة' : 'Review Claim'}
                        </Button>
                      </PermissionGate>
                    )}
                  </div>
                </div>
              ))}
            </div>
          )}

          {totalPages > 1 && (
            <div className="flex items-center justify-end gap-2 pt-2">
              <Button
                size="sm"
                variant="secondary"
                disabled={page <= 1}
                onClick={() => setPage((p) => Math.max(1, p - 1))}
              >
                {isAr ? 'السابق' : 'Previous'}
              </Button>
              <Button
                size="sm"
                variant="secondary"
                disabled={page >= totalPages}
                onClick={() => setPage((p) => Math.min(totalPages, p + 1))}
              >
                {isAr ? 'التالي' : 'Next'}
              </Button>
            </div>
          )}
        </Card>
      )}

      {/* Details Modal */}
      <Modal
        open={Boolean(selectedItem)}
        onClose={() => setSelectedItem(null)}
        title={isAr ? 'تفاصيل السجل' : 'Record Details'}
      >
        <pre className="max-h-96 overflow-auto rounded bg-slate-900 p-3 text-xs text-slate-100">
          {JSON.stringify(selectedItem, null, 2)}
        </pre>
      </Modal>

      {/* Inspection Report Submission Modal */}
      <Modal
        open={Boolean(reportTargetId)}
        onClose={() => setReportTargetId(null)}
        title={isAr ? 'إصدار / تعديل تقرير فحص (مع سجل تدقيق)' : 'Submit Inspection Report (Audited)'}
      >
        <div className="space-y-3">
          <Input
            placeholder={isAr ? 'اسم مركز الفحص' : 'Inspection Center Name'}
            value={issuerCenterName}
            onChange={(e) => setIssuerCenterName(e.target.value)}
          />
          <Input
            placeholder={isAr ? 'التقييم العام (0-100)' : 'Overall Score (0-100)'}
            value={overallScore}
            onChange={(e) => setOverallScore(e.target.value)}
          />
          <Input
            placeholder={isAr ? 'تكلفة الإصلاح التقديرية' : 'Estimated Repair Cost'}
            value={estimatedRepairCost}
            onChange={(e) => setEstimatedRepairCost(e.target.value)}
          />
          <Textarea
            placeholder={isAr ? 'ملخص الفحص الفني' : 'Technical Summary'}
            value={overallSummary}
            onChange={(e) => setOverallSummary(e.target.value)}
          />
          <Textarea
            placeholder={isAr ? 'سبب الإجراء الإداري (إلزامي لسجل التدقيق)' : 'Audit Reason (Required)'}
            value={auditReason}
            onChange={(e) => setAuditReason(e.target.value)}
          />
          <div className="flex justify-end gap-2">
            <Button variant="secondary" onClick={() => setReportTargetId(null)}>
              {isAr ? 'إلغاء' : 'Cancel'}
            </Button>
            <Button
              disabled={!issuerCenterName.trim() || !auditReason.trim() || submitReportMutation.isPending}
              onClick={() => submitReportMutation.mutate()}
            >
              {isAr ? 'اعتماد التقرير' : 'Submit Report'}
            </Button>
          </div>
        </div>
      </Modal>

      {/* Warranty Claim Review Modal */}
      <Modal
        open={Boolean(claimTargetId)}
        onClose={() => setClaimTargetId(null)}
        title={isAr ? 'مراجعة مطالبة ضمان (مع سجل تدقيق)' : 'Review Warranty Claim (Audited)'}
      >
        <div className="space-y-3">
          <Select
            value={claimDecision}
            onChange={(e) => setClaimDecision(e.target.value)}
          >
            <option value="UNDER_REVIEW">{isAr ? 'قيد المراجعة' : 'Under Review'}</option>
            <option value="APPROVED">{isAr ? 'مقبولة' : 'Approved'}</option>
            <option value="REJECTED">{isAr ? 'مرفوضة' : 'Rejected'}</option>
            <option value="COMPLETED">{isAr ? 'مكتملة' : 'Completed'}</option>
          </Select>
          <Input
            placeholder={isAr ? 'المبلغ المعتمد (اختياري)' : 'Approved Amount (Optional)'}
            value={approvedAmount}
            onChange={(e) => setApprovedAmount(e.target.value)}
          />
          <Textarea
            placeholder={isAr ? 'ملاحظات المراجع وسبب القرار (إلزامي)' : 'Reviewer Notes (Required)'}
            value={reviewerNotes}
            onChange={(e) => setReviewerNotes(e.target.value)}
          />
          <div className="flex justify-end gap-2">
            <Button variant="secondary" onClick={() => setClaimTargetId(null)}>
              {isAr ? 'إلغاء' : 'Cancel'}
            </Button>
            <Button
              disabled={!reviewerNotes.trim() || reviewClaimMutation.isPending}
              onClick={() => reviewClaimMutation.mutate()}
            >
              {isAr ? 'حفظ القرار' : 'Save Decision'}
            </Button>
          </div>
        </div>
      </Modal>
    </div>
  );
}
