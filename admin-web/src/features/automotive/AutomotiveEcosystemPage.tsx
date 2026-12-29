import { useState } from 'react';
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
  StatCard,
  StatusBadge,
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

export function AutomotiveEcosystemPage() {
  const { locale } = useI18n();
  const isAr = locale === 'ar';
  const toast = useToast();
  const qc = useQueryClient();
  const [tab, setTab] = useState<EcosystemTab>('overview');
  const [maxComparisonCars, setMaxComparisonCars] = useState('4');
  const [retentionDays, setRetentionDays] = useState('90');
  const [maxDocSizeMb, setMaxDocSizeMb] = useState('15');
  const [configReason, setConfigReason] = useState('');

  const overviewQuery = useQuery({
    queryKey: ['admin-automotive-overview'],
    enabled: tab === 'overview',
    queryFn: () =>
      apiClient.get<Record<string, number>>('/admin/automotive/overview'),
  });

  const listQuery = useQuery({
    queryKey: ['admin-automotive-tab', tab],
    enabled:
      tab !== 'overview' && tab !== 'config' && tab !== 'rbac',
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

  const reviewClaimMutation = useMutation({
    mutationFn: (payload: { id: string; status: string }) =>
      apiClient.patch(`/admin/automotive/warranty-claims/${payload.id}/review`, {
        status: payload.status,
        reviewerNotes: `Admin reviewed as ${payload.status}`,
      }),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-automotive-tab', 'claims'] });
      toast.notify(
        isAr ? 'تم تحديث حالة المطالبة وتسجيلها في سجل التدقيق' : 'Claim updated with audit log',
        'success',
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
            onClick={() => setTab(t.id)}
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
            </div>
          )}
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
        <Card className="p-4 space-y-3">
          {listQuery.isLoading && <LoadingState />}
          {listQuery.isError && <ErrorState onRetry={() => listQuery.refetch()} />}
          {listQuery.data && listQuery.data.items.length === 0 && (
            <EmptyState
              title={isAr ? 'لا توجد سجلات حالياً' : 'No records found'}
            />
          )}
          {listQuery.data && listQuery.data.items.length > 0 && (
            <div className="divide-y divide-slate-200 dark:divide-slate-700">
              {listQuery.data.items.map((item, idx) => (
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
                      {String(item.subject ?? item.issueSummary ?? item.problemType ?? item.providerName ?? '')}
                    </div>
                  </div>
                  <div className="flex items-center gap-2">
                    {Boolean(item.status) && (
                      <StatusBadge status={String(item.status)} />
                    )}
                    {tab === 'claims' && (
                      <PermissionGate permission="automotive.claims.review">
                        <Button
                          size="sm"
                          onClick={() =>
                            reviewClaimMutation.mutate({
                              id: String(item.id),
                              status: 'APPROVED',
                            })
                          }
                        >
                          {isAr ? 'اعتماد' : 'Approve'}
                        </Button>
                        <Button
                          size="sm"
                          variant="secondary"
                          onClick={() =>
                            reviewClaimMutation.mutate({
                              id: String(item.id),
                              status: 'REJECTED',
                            })
                          }
                        >
                          {isAr ? 'رفض' : 'Reject'}
                        </Button>
                      </PermissionGate>
                    )}
                  </div>
                </div>
              ))}
            </div>
          )}
        </Card>
      )}
    </div>
  );
}
