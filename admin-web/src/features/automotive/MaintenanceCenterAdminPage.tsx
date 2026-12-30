import { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { apiClient } from '../../core/api/client';
import { useI18n } from '../../core/i18n/I18nContext';
import { useToast } from '../../components/ToastContext';
import {
  Button,
  Card,
  EmptyState,
  ErrorState,
  Input,
  LoadingState,
  Select,
  StatCard,
  StatusBadge,
} from '../../components/ui';

type MaintAdminTab =
  | 'overview'
  | 'requests'
  | 'centers'
  | 'operations'
  | 'inventory'
  | 'finance'
  | 'settings';

const TABS: { id: MaintAdminTab; ar: string; en: string }[] = [
  { id: 'overview', ar: 'نظرة عامة', en: 'Overview' },
  { id: 'requests', ar: 'إدارة الطلبات', en: 'Requests' },
  { id: 'centers', ar: 'مراكز الصيانة', en: 'Centers' },
  { id: 'operations', ar: 'التشغيل والفنيون', en: 'Operations & Staff' },
  { id: 'inventory', ar: 'المخزون وقطع الغيار', en: 'Inventory' },
  { id: 'finance', ar: 'المالية والفواتير', en: 'Finance' },
  { id: 'settings', ar: 'الإعدادات والتصنيفات', en: 'Settings & Categories' },
];

const WORKFLOW_STAGES = [
  'DRAFT',
  'SUBMITTED',
  'RECEIVED',
  'UNDER_REVIEW',
  'INSPECTION_REQUIRED',
  'INSPECTION_SCHEDULED',
  'INSPECTION_IN_PROGRESS',
  'ESTIMATE_PREPARED',
  'AWAITING_CUSTOMER_APPROVAL',
  'APPROVED',
  'APPOINTMENT_CONFIRMED',
  'VEHICLE_RECEIVED',
  'IN_SERVICE',
  'WAITING_FOR_PARTS',
  'QUALITY_INSPECTION',
  'READY_FOR_DELIVERY',
  'DELIVERED',
  'COMPLETED',
  'CANCELLED',
  'REJECTED',
  'DISPUTED',
];

export function MaintenanceCenterAdminPage() {
  const { locale } = useI18n();
  const isAr = locale === 'ar';
  const toast = useToast();
  const qc = useQueryClient();

  const [tab, setTab] = useState<MaintAdminTab>('overview');
  const [selectedRequestId, setSelectedRequestId] = useState('');
  const [targetStage, setTargetStage] = useState('RECEIVED');
  const [transitionReason, setTransitionReason] = useState('');

  // Technician form
  const [techProviderId, setTechProviderId] = useState('');
  const [techName, setTechName] = useState('');
  const [techPhone, setTechPhone] = useState('');
  const [techRole, setTechRole] = useState('TECHNICIAN');

  // Spare part form
  const [partProviderId, setPartProviderId] = useState('');
  const [partSku, setPartSku] = useState('');
  const [partNameAr, setPartNameAr] = useState('');
  const [partQty, setPartQty] = useState('10');
  const [partCost, setPartCost] = useState('100');
  const [partPrice, setPartPrice] = useState('150');

  // Settings form
  const [hotline, setHotline] = useState('01223070571');
  const [centerNameAr, setCenterNameAr] = useState('');
  const [workingHoursText, setWorkingHoursText] = useState('');
  const [warrantyPolicy, setWarrantyPolicy] = useState('');
  const [taxRatePercent, setTaxRatePercent] = useState('14');

  const overviewQuery = useQuery({
    queryKey: ['admin-maint-overview'],
    enabled: tab === 'overview' || tab === 'finance',
    queryFn: () =>
      apiClient.get<Record<string, number>>('/admin/automotive/maintenance/overview'),
  });

  const requestsQuery = useQuery({
    queryKey: ['admin-maint-requests'],
    enabled: tab === 'requests',
    queryFn: () =>
      apiClient.get<{ items: Record<string, unknown>[] }>(
        '/admin/automotive/maintenance-requests?page=1&limit=30',
      ),
  });

  const centersQuery = useQuery({
    queryKey: ['admin-maint-centers'],
    enabled: tab === 'centers',
    queryFn: () =>
      apiClient.get<{ items: Record<string, unknown>[] }>(
        '/admin/automotive-ops/maintenance-centers?page=1&limit=30',
      ),
  });

  const techniciansQuery = useQuery({
    queryKey: ['admin-maint-technicians'],
    enabled: tab === 'operations',
    queryFn: () =>
      apiClient.get<Record<string, unknown>[]>('/admin/automotive/maintenance/technicians'),
  });

  const workOrdersQuery = useQuery({
    queryKey: ['admin-maint-work-orders'],
    enabled: tab === 'operations',
    queryFn: () =>
      apiClient.get<{ items: Record<string, unknown>[] }>(
        '/admin/automotive/maintenance/work-orders?page=1&limit=30',
      ),
  });

  const partsQuery = useQuery({
    queryKey: ['admin-maint-parts'],
    enabled: tab === 'inventory',
    queryFn: () =>
      apiClient.get<Record<string, unknown>[]>('/admin/automotive/maintenance/spare-parts'),
  });

  const invoicesQuery = useQuery({
    queryKey: ['admin-maint-invoices'],
    enabled: tab === 'finance',
    queryFn: () =>
      apiClient.get<{ items: Record<string, unknown>[] }>(
        '/admin/automotive/invoices?page=1&limit=30',
      ),
  });

  const paymentsQuery = useQuery({
    queryKey: ['admin-maint-payments'],
    enabled: tab === 'finance',
    queryFn: () =>
      apiClient.get<{ items: Record<string, unknown>[] }>(
        '/admin/automotive/maintenance/payments?page=1&limit=30',
      ),
  });

  const settingsQuery = useQuery({
    queryKey: ['admin-maint-settings'],
    enabled: tab === 'settings',
    queryFn: () =>
      apiClient.get<Record<string, unknown>>('/admin/automotive/maintenance/settings'),
  });

  const categoriesQuery = useQuery({
    queryKey: ['admin-maint-categories'],
    enabled: tab === 'settings',
    queryFn: () =>
      apiClient.get<Record<string, unknown>[]>('/admin/automotive/maintenance/categories'),
  });

  useEffect(() => {
    if (settingsQuery.data) {
      setHotline(String(settingsQuery.data.maintenanceHotline ?? '01223070571'));
      setCenterNameAr(String(settingsQuery.data.centerNameAr ?? ''));
      setWorkingHoursText(String(settingsQuery.data.workingHoursText ?? ''));
      setWarrantyPolicy(String(settingsQuery.data.warrantyPolicy ?? ''));
      setTaxRatePercent(String(settingsQuery.data.taxRatePercent ?? '14'));
    }
  }, [settingsQuery.data]);

  const transitionMutation = useMutation({
    mutationFn: () =>
      apiClient.post(`/admin/automotive/maintenance/requests/${selectedRequestId}/transition`, {
        toStage: targetStage,
        reason: transitionReason || 'Admin workflow update',
      }),
    onSuccess: () => {
      toast.notify(isAr ? 'تم تحديث مرحلة الطلب' : 'Workflow stage updated', 'success');
      qc.invalidateQueries({ queryKey: ['admin-maint-requests'] });
      setTransitionReason('');
    },
    onError: (e: Error) => toast.notify(e.message, 'error'),
  });

  const addTechMutation = useMutation({
    mutationFn: () =>
      apiClient.post('/admin/automotive/maintenance/technicians', {
        providerAccountId: techProviderId,
        name: techName,
        phone: techPhone || undefined,
        role: techRole,
      }),
    onSuccess: () => {
      toast.notify(isAr ? 'تمت إضافة الفني' : 'Technician added', 'success');
      qc.invalidateQueries({ queryKey: ['admin-maint-technicians'] });
      setTechName('');
      setTechPhone('');
    },
    onError: (e: Error) => toast.notify(e.message, 'error'),
  });

  const addPartMutation = useMutation({
    mutationFn: () =>
      apiClient.post('/admin/automotive/maintenance/spare-parts', {
        providerAccountId: partProviderId,
        sku: partSku,
        nameAr: partNameAr,
        quantityAvailable: Number(partQty) || 0,
        purchaseCost: Number(partCost) || 0,
        salePrice: Number(partPrice) || 0,
      }),
    onSuccess: () => {
      toast.notify(isAr ? 'تمت إضافة قطعة الغيار' : 'Spare part added', 'success');
      qc.invalidateQueries({ queryKey: ['admin-maint-parts'] });
      setPartSku('');
      setPartNameAr('');
    },
    onError: (e: Error) => toast.notify(e.message, 'error'),
  });

  const saveSettingsMutation = useMutation({
    mutationFn: () =>
      apiClient.put('/admin/automotive/maintenance/settings', {
        maintenanceHotline: hotline,
        centerNameAr,
        workingHoursText,
        warrantyPolicy,
        taxRatePercent: Number(taxRatePercent) || 14,
      }),
    onSuccess: () => {
      toast.notify(isAr ? 'تم حفظ إعدادات الصيانة' : 'Settings saved', 'success');
      qc.invalidateQueries({ queryKey: ['admin-maint-settings'] });
    },
    onError: (e: Error) => toast.notify(e.message, 'error'),
  });

  const toggleCenterFeatureMutation = useMutation({
    mutationFn: (vars: { accountId: string; isFeatured: boolean }) =>
      apiClient.patch(`/admin/automotive-ops/maintenance-centers/${vars.accountId}`, {
        isFeatured: vars.isFeatured,
      }),
    onSuccess: () => {
      toast.notify(isAr ? 'تم تحديث حالة المركز' : 'Center updated', 'success');
      qc.invalidateQueries({ queryKey: ['admin-maint-centers'] });
    },
    onError: (e: Error) => toast.notify(e.message, 'error'),
  });

  const toggleCategoryMutation = useMutation({
    mutationFn: (cat: Record<string, unknown>) =>
      apiClient.post('/admin/automotive/maintenance/categories', {
        slug: String(cat.slug),
        nameAr: String(cat.nameAr),
        nameEn: String(cat.nameEn),
        iconKey: String(cat.iconKey ?? 'build'),
        group: String(cat.group ?? 'CORE'),
        sortOrder: Number(cat.sortOrder ?? 0),
        isActive: !cat.isActive,
      }),
    onSuccess: () => {
      toast.notify(isAr ? 'تم تحديث التصنيف' : 'Category updated', 'success');
      qc.invalidateQueries({ queryKey: ['admin-maint-categories'] });
    },
    onError: (e: Error) => toast.notify(e.message, 'error'),
  });

  const reconcileExpiredMutation = useMutation({
    mutationFn: () =>
      apiClient.post<{ reconciledCount: number }>(
        '/admin/automotive/maintenance/payments/reconcile-expired',
        {},
      ),
    onSuccess: (res) => {
      toast.notify(
        isAr
          ? `تمت تسوية ${res.reconciledCount ?? 0} مدفوعات منتهية`
          : `Reconciled ${res.reconciledCount ?? 0} expired payments`,
        'success',
      );
      qc.invalidateQueries({ queryKey: ['admin-maint-payments'] });
      qc.invalidateQueries({ queryKey: ['admin-maint-invoices'] });
    },
    onError: (e: Error) => toast.notify(e.message, 'error'),
  });

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-bold text-slate-900 dark:text-white">
          {isAr ? 'إدارة مركز الصيانة المتكامل' : 'Automotive Maintenance Center'}
        </h1>
        <p className="text-sm text-slate-500 dark:text-slate-400">
          {isAr
            ? 'إدارة الطلبات، المراكز، الفنيين، المخزون، الفواتير، وإعدادات الخط الساخن'
            : 'Manage requests, centers, technicians, inventory, finance, and hotline settings'}
        </p>
      </div>

      <div className="flex flex-wrap gap-2">
        {TABS.map((t) => (
          <Button
            key={t.id}
            variant={tab === t.id ? 'primary' : 'secondary'}
            onClick={() => setTab(t.id)}
          >
            {isAr ? t.ar : t.en}
          </Button>
        ))}
      </div>

      {tab === 'overview' && (
        <div className="grid grid-cols-1 gap-4 md:grid-cols-3 lg:grid-cols-4">
          {overviewQuery.isLoading ? (
            <LoadingState />
          ) : overviewQuery.isError ? (
            <ErrorState onRetry={() => overviewQuery.refetch()} />
          ) : (
            <>
              <StatCard title={isAr ? 'إجمالي الطلبات' : 'Total Requests'} value={overviewQuery.data?.totalRequests ?? 0} />
              <StatCard title={isAr ? 'الطلبات الجديدة' : 'New Requests'} value={overviewQuery.data?.newRequests ?? 0} />
              <StatCard title={isAr ? 'قيد التنفيذ' : 'In Progress'} value={overviewQuery.data?.inProgressRequests ?? 0} />
              <StatCard title={isAr ? 'السيارات المستلمة' : 'Vehicles Received'} value={overviewQuery.data?.vehiclesReceived ?? 0} />
              <StatCard title={isAr ? 'جاهزة للتسليم' : 'Ready for Delivery'} value={overviewQuery.data?.readyForDelivery ?? 0} />
              <StatCard title={isAr ? 'المكتملة' : 'Completed'} value={overviewQuery.data?.completedRequests ?? 0} />
              <StatCard title={isAr ? 'الفنيون النشطون' : 'Active Technicians'} value={overviewQuery.data?.totalTechnicians ?? 0} />
              <StatCard title={isAr ? 'قطع منخفضة المخزون' : 'Low Stock Parts'} value={overviewQuery.data?.lowStockParts ?? 0} />
              <StatCard title={isAr ? 'الإيرادات المسجلة (ج.م)' : 'Recorded Revenue'} value={overviewQuery.data?.recordedRevenue ?? 0} />
            </>
          )}
        </div>
      )}

      {tab === 'requests' && (
        <div className="space-y-4">
          <Card className="p-4 space-y-3">
            <h2 className="font-semibold">
              {isAr ? 'تحديث مرحلة الطلب (21-Stage Workflow)' : 'Transition Request Stage'}
            </h2>
            <div className="grid grid-cols-1 gap-3 md:grid-cols-4">
              <Input
                placeholder="Request ID (UUID)"
                value={selectedRequestId}
                onChange={(e) => setSelectedRequestId(e.target.value)}
              />
              <Select value={targetStage} onChange={(e) => setTargetStage(e.target.value)}>
                {WORKFLOW_STAGES.map((s) => (
                  <option key={s} value={s}>
                    {s}
                  </option>
                ))}
              </Select>
              <Input
                placeholder={isAr ? 'سبب التحديث' : 'Reason'}
                value={transitionReason}
                onChange={(e) => setTransitionReason(e.target.value)}
              />
              <Button
                disabled={!selectedRequestId || transitionMutation.isPending}
                onClick={() => transitionMutation.mutate()}
              >
                {isAr ? 'تحديث المرحلة' : 'Update Stage'}
              </Button>
            </div>
          </Card>

          <Card className="p-4">
            {requestsQuery.isLoading ? (
              <LoadingState />
            ) : !requestsQuery.data?.items?.length ? (
              <EmptyState title={isAr ? 'لا توجد طلبات صيانة' : 'No requests'} />
            ) : (
              <div className="space-y-2">
                {requestsQuery.data.items.map((r) => (
                  <div
                    key={String(r.id)}
                    className="flex items-center justify-between border-b border-slate-200 py-2 dark:border-slate-700"
                  >
                    <div>
                      <div className="font-medium">
                        {String(r.reference ?? r.id)} — {String(r.problemType ?? '')}
                      </div>
                      <div className="text-xs text-slate-500">ID: {String(r.id)}</div>
                    </div>
                    <div className="flex items-center gap-2">
                      <StatusBadge status={String(r.workflowStage ?? r.status ?? 'OPEN')} />
                      <Button
                        size="sm"
                        variant="secondary"
                        onClick={() => setSelectedRequestId(String(r.id))}
                      >
                        {isAr ? 'تحديد' : 'Select'}
                      </Button>
                    </div>
                  </div>
                ))}
              </div>
            )}
          </Card>
        </div>
      )}

      {tab === 'centers' && (
        <Card className="p-4">
          {centersQuery.isLoading ? (
            <LoadingState />
          ) : !centersQuery.data?.items?.length ? (
            <EmptyState title={isAr ? 'لا توجد مراكز مسجلة' : 'No centers'} />
          ) : (
            <div className="space-y-2">
              {centersQuery.data.items.map((c) => (
                <div
                  key={String(c.accountId ?? c.id)}
                  className="flex items-center justify-between border-b border-slate-200 py-2 dark:border-slate-700"
                >
                  <div>
                    <div className="font-medium">{String(c.name ?? 'مركز صيانة')}</div>
                    <div className="text-xs text-slate-500">
                      {String(c.city ?? '')} • Account: {String(c.accountId ?? c.id)}
                    </div>
                  </div>
                  <div className="flex items-center gap-2">
                    <StatusBadge status={c.isFeatured ? 'FEATURED' : 'ACTIVE'} />
                    <Button
                      size="sm"
                      variant="secondary"
                      disabled={toggleCenterFeatureMutation.isPending}
                      onClick={() =>
                        toggleCenterFeatureMutation.mutate({
                          accountId: String(c.accountId ?? c.id),
                          isFeatured: !c.isFeatured,
                        })
                      }
                    >
                      {c.isFeatured
                        ? isAr
                          ? 'إلغاء التمييز'
                          : 'Unfeature'
                        : isAr
                          ? 'تمييز المركز'
                          : 'Feature'}
                    </Button>
                  </div>
                </div>
              ))}
            </div>
          )}
        </Card>
      )}

      {tab === 'operations' && (
        <div className="space-y-4">
          <Card className="p-4 space-y-3">
            <h2 className="font-semibold">{isAr ? 'إضافة فني / مشرف' : 'Add Technician / Supervisor'}</h2>
            <div className="grid grid-cols-1 gap-3 md:grid-cols-5">
              <Input
                placeholder="Provider Account UUID"
                value={techProviderId}
                onChange={(e) => setTechProviderId(e.target.value)}
              />
              <Input
                placeholder={isAr ? 'الاسم' : 'Name'}
                value={techName}
                onChange={(e) => setTechName(e.target.value)}
              />
              <Input
                placeholder={isAr ? 'الهاتف' : 'Phone'}
                value={techPhone}
                onChange={(e) => setTechPhone(e.target.value)}
              />
              <Select value={techRole} onChange={(e) => setTechRole(e.target.value)}>
                <option value="TECHNICIAN">TECHNICIAN</option>
                <option value="SUPERVISOR">SUPERVISOR</option>
              </Select>
              <Button
                disabled={!techProviderId || !techName || addTechMutation.isPending}
                onClick={() => addTechMutation.mutate()}
              >
                {isAr ? 'إضافة' : 'Add'}
              </Button>
            </div>
          </Card>

          <Card className="p-4">
            {techniciansQuery.isLoading ? (
              <LoadingState />
            ) : !techniciansQuery.data?.length ? (
              <EmptyState title={isAr ? 'لا يوجد فنيون مسجلون' : 'No technicians'} />
            ) : (
              <div className="space-y-2">
                {techniciansQuery.data.map((t) => (
                  <div
                    key={String(t.id)}
                    className="flex items-center justify-between border-b border-slate-200 py-2 dark:border-slate-700"
                  >
                    <div>
                      <div className="font-medium">{String(t.name)}</div>
                      <div className="text-xs text-slate-500">
                        {String(t.role)} • {String(t.phone ?? '')}
                      </div>
                    </div>
                    <StatusBadge status={t.isAvailable ? 'AVAILABLE' : 'BUSY'} />
                  </div>
                ))}
              </div>
            )}
          </Card>

          <Card className="p-4">
            <h2 className="font-semibold mb-3">{isAr ? 'أوامر العمل (Work Orders)' : 'Work Orders'}</h2>
            {workOrdersQuery.isLoading ? (
              <LoadingState />
            ) : !workOrdersQuery.data?.items?.length ? (
              <EmptyState title={isAr ? 'لا توجد أوامر عمل' : 'No work orders'} />
            ) : (
              <div className="space-y-2">
                {workOrdersQuery.data.items.map((wo) => (
                  <div
                    key={String(wo.id)}
                    className="flex items-center justify-between border-b border-slate-200 py-2 dark:border-slate-700"
                  >
                    <div>
                      <div className="font-medium">{String(wo.workOrderNumber)}</div>
                      <div className="text-xs text-slate-500">
                        {isAr ? 'المبلغ المعتمد' : 'Authorized'}: {String(wo.authorizedAmount)} {String(wo.currency ?? 'EGP')}
                      </div>
                    </div>
                    <StatusBadge status={String(wo.status)} />
                  </div>
                ))}
              </div>
            )}
          </Card>
        </div>
      )}

      {tab === 'inventory' && (
        <div className="space-y-4">
          <Card className="p-4 space-y-3">
            <h2 className="font-semibold">{isAr ? 'إضافة قطعة غيار' : 'Add Spare Part'}</h2>
            <div className="grid grid-cols-1 gap-3 md:grid-cols-6">
              <Input
                placeholder="Provider Account UUID"
                value={partProviderId}
                onChange={(e) => setPartProviderId(e.target.value)}
              />
              <Input
                placeholder="SKU"
                value={partSku}
                onChange={(e) => setPartSku(e.target.value)}
              />
              <Input
                placeholder={isAr ? 'اسم القطعة' : 'Part Name'}
                value={partNameAr}
                onChange={(e) => setPartNameAr(e.target.value)}
              />
              <Input
                placeholder={isAr ? 'الكمية' : 'Qty'}
                value={partQty}
                onChange={(e) => setPartQty(e.target.value)}
              />
              <Input
                placeholder={isAr ? 'سعر البيع' : 'Sale Price'}
                value={partPrice}
                onChange={(e) => setPartPrice(e.target.value)}
              />
              <Button
                disabled={!partProviderId || !partSku || !partNameAr || addPartMutation.isPending}
                onClick={() => addPartMutation.mutate()}
              >
                {isAr ? 'إضافة' : 'Add'}
              </Button>
            </div>
          </Card>

          <Card className="p-4">
            {partsQuery.isLoading ? (
              <LoadingState />
            ) : !partsQuery.data?.length ? (
              <EmptyState title={isAr ? 'لا توجد قطع غيار' : 'No spare parts'} />
            ) : (
              <div className="space-y-2">
                {partsQuery.data.map((p) => (
                  <div
                    key={String(p.id)}
                    className="flex items-center justify-between border-b border-slate-200 py-2 dark:border-slate-700"
                  >
                    <div>
                      <div className="font-medium">
                        {String(p.nameAr)} ({String(p.sku)})
                      </div>
                      <div className="text-xs text-slate-500">
                        {isAr ? 'المتاح' : 'Available'}: {String(p.quantityAvailable)} •{' '}
                        {isAr ? 'المحجوز' : 'Reserved'}: {String(p.quantityReserved)} •{' '}
                        {String(p.salePrice)} EGP
                      </div>
                    </div>
                    <StatusBadge status={p.lowStock ? 'LOW_STOCK' : 'IN_STOCK'} />
                  </div>
                ))}
              </div>
            )}
          </Card>
        </div>
      )}

      {tab === 'finance' && (
        <div className="space-y-4">
          <div className="grid grid-cols-1 gap-4 md:grid-cols-3">
            <StatCard
              title={isAr ? 'إجمالي الإيرادات المسجلة' : 'Recorded Revenue'}
              value={overviewQuery.data?.recordedRevenue ?? 0}
            />
          </div>
          <Card className="p-4 space-y-3">
            <div className="flex items-center justify-between">
              <h2 className="font-semibold">
                {isAr ? 'مراقبة محاولات الدفع (Payment Attempts)' : 'Payment Attempts Monitoring'}
              </h2>
              <Button
                size="sm"
                variant="secondary"
                disabled={reconcileExpiredMutation.isPending}
                onClick={() => reconcileExpiredMutation.mutate()}
              >
                {isAr ? 'تسوية المدفوعات المنتهية' : 'Reconcile Expired'}
              </Button>
            </div>
            {paymentsQuery.isLoading ? (
              <LoadingState />
            ) : !paymentsQuery.data?.items?.length ? (
              <EmptyState title={isAr ? 'لا توجد محاولات دفع مسجلة' : 'No payment attempts'} />
            ) : (
              <div className="space-y-2">
                {paymentsQuery.data.items.map((p) => (
                  <div
                    key={String(p.id)}
                    className="flex items-center justify-between border-b border-slate-200 py-2 dark:border-slate-700"
                  >
                    <div>
                      <div className="font-medium">
                        {String(p.providerReference)} ({String(p.provider)})
                      </div>
                      <div className="text-xs text-slate-500">
                        {String(p.amount)} {String(p.currency ?? 'EGP')}
                      </div>
                    </div>
                    <StatusBadge status={String(p.status)} />
                  </div>
                ))}
              </div>
            )}
          </Card>
          <Card className="p-4">
            {invoicesQuery.isLoading ? (
              <LoadingState />
            ) : !invoicesQuery.data?.items?.length ? (
              <EmptyState title={isAr ? 'لا توجد فواتير صيانة' : 'No invoices'} />
            ) : (
              <div className="space-y-2">
                {invoicesQuery.data.items.map((inv) => (
                  <div
                    key={String(inv.id)}
                    className="flex items-center justify-between border-b border-slate-200 py-2 dark:border-slate-700"
                  >
                    <div>
                      <div className="font-medium">{String(inv.invoiceNumber)}</div>
                      <div className="text-xs text-slate-500">
                        {String(inv.totalAmount)} {String(inv.currency ?? 'EGP')}
                      </div>
                    </div>
                    <StatusBadge status={String(inv.status ?? 'ISSUED')} />
                  </div>
                ))}
              </div>
            )}
          </Card>
        </div>
      )}

      {tab === 'settings' && (
        <div className="space-y-4">
          <Card className="p-4 space-y-4">
            <h2 className="font-semibold">
              {isAr ? 'إعدادات مركز الصيانة والخط الساخن' : 'Maintenance Center Settings'}
            </h2>
            <div className="grid grid-cols-1 gap-3 md:grid-cols-2">
              <div className="space-y-1">
                <label className="text-xs font-medium text-slate-600 dark:text-slate-300">
                  {isAr ? 'رقم التواصل المخصص للصيانة' : 'Maintenance Hotline'}
                </label>
                <Input
                  placeholder="01223070571"
                  value={hotline}
                  onChange={(e) => setHotline(e.target.value)}
                />
              </div>
              <div className="space-y-1">
                <label className="text-xs font-medium text-slate-600 dark:text-slate-300">
                  {isAr ? 'اسم المركز' : 'Center Name'}
                </label>
                <Input
                  placeholder={isAr ? 'اسم المركز' : 'Center Name'}
                  value={centerNameAr}
                  onChange={(e) => setCenterNameAr(e.target.value)}
                />
              </div>
              <div className="space-y-1">
                <label className="text-xs font-medium text-slate-600 dark:text-slate-300">
                  {isAr ? 'ساعات العمل' : 'Working Hours'}
                </label>
                <Input
                  placeholder={isAr ? 'ساعات العمل' : 'Working Hours'}
                  value={workingHoursText}
                  onChange={(e) => setWorkingHoursText(e.target.value)}
                />
              </div>
              <div className="space-y-1">
                <label className="text-xs font-medium text-slate-600 dark:text-slate-300">
                  {isAr ? 'نسبة الضريبة (%)' : 'Tax Rate (%)'}
                </label>
                <Input
                  placeholder="14"
                  value={taxRatePercent}
                  onChange={(e) => setTaxRatePercent(e.target.value)}
                />
              </div>
            </div>
            <div className="space-y-1">
              <label className="text-xs font-medium text-slate-600 dark:text-slate-300">
                {isAr ? 'سياسة الضمان' : 'Warranty Policy'}
              </label>
              <Input
                placeholder={isAr ? 'سياسة الضمان' : 'Warranty Policy'}
                value={warrantyPolicy}
                onChange={(e) => setWarrantyPolicy(e.target.value)}
              />
            </div>
            <Button
              disabled={saveSettingsMutation.isPending}
              onClick={() => saveSettingsMutation.mutate()}
            >
              {isAr ? 'حفظ الإعدادات' : 'Save Settings'}
            </Button>
          </Card>

          <Card className="p-4">
            <h2 className="font-semibold mb-3">
              {isAr ? 'تصنيفات خدمات الصيانة (17 تصنيف)' : 'Maintenance Categories'}
            </h2>
            {categoriesQuery.isLoading ? (
              <LoadingState />
            ) : (
              <div className="grid grid-cols-1 gap-2 md:grid-cols-3">
                {(categoriesQuery.data ?? []).map((cat) => (
                  <div
                    key={String(cat.id)}
                    className="flex items-center justify-between rounded border border-slate-200 p-2 dark:border-slate-700"
                  >
                    <span>{String(cat.nameAr)}</span>
                    <div className="flex items-center gap-2">
                      <StatusBadge status={cat.isActive ? 'ACTIVE' : 'INACTIVE'} />
                      <Button
                        size="sm"
                        variant="secondary"
                        disabled={toggleCategoryMutation.isPending}
                        onClick={() => toggleCategoryMutation.mutate(cat)}
                      >
                        {cat.isActive ? (isAr ? 'تعطيل' : 'Disable') : (isAr ? 'تفعيل' : 'Enable')}
                      </Button>
                    </div>
                  </div>
                ))}
              </div>
            )}
          </Card>
        </div>
      )}
    </div>
  );
}
