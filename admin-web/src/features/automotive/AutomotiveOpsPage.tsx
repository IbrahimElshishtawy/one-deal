import { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { apiClient } from '../../core/api/client';
import { useI18n } from '../../core/i18n/I18nContext';
import { useToast } from '../../components/ToastContext';
import { PermissionGate } from '../../core/auth/PermissionGate';
import { Button, Card, EmptyState, ErrorState, Input, LoadingState, Select, StatusBadge } from '../../components/ui';

type TabKey = 'emergency' | 'featured' | 'maintenance' | 'detailConfig' | 'sellerActivities';

interface EmergencyType {
  id: string;
  slug: string;
  nameAr: string;
  nameEn: string;
  sortOrder: number;
  isActive: boolean;
}

interface EmergencyRequest {
  id: string;
  reference: string;
  status: string;
  problemType: string;
  locationAddress: string | null;
  contactPhone: string | null;
  latitude: number;
  longitude: number;
  createdAt: string;
  serviceType?: { nameAr: string; nameEn: string };
}

interface FeaturedServiceItem {
  id: string;
  listingId: string;
  sectionSlug: string;
  sortOrder: number;
  isActive: boolean;
  startsAt: string | null;
  endsAt: string | null;
  listing?: { id: string; title: string; price: number; account?: { displayName: string } } | null;
}

interface MaintenanceCenter {
  id: string;
  name: string;
  city: string | null;
  district: string | null;
  isFeatured: boolean;
  sortOrder: number;
  servicesCount: number;
}

interface SectionDetailConfig {
  sectionSlug: string;
  fieldsConfig: Array<{ key: string; labelAr: string; labelEn: string; visible: boolean; required: boolean; order: number }>;
  actionsConfig: Array<{ key: string; labelAr: string; labelEn: string; enabled: boolean; order: number }>;
  locationConfig: { showMapPreview?: boolean; allowGoogleMaps?: boolean; maskExactLocation?: boolean };
  isActive: boolean;
}

interface SellerActivityItem {
  id: string;
  status: string;
  createdAt: string;
  user?: { id: string; fullName: string; phone: string };
  section?: { slug: string; nameAr: string };
  activityType?: { slug: string; nameAr: string };
}

export function AutomotiveOpsPage() {
  const { locale } = useI18n();
  const isAr = locale === 'ar';
  const { notify } = useToast();
  const qc = useQueryClient();

  const [tab, setTab] = useState<TabKey>('emergency');
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState('');
  const [newFeaturedListingId, setNewFeaturedListingId] = useState('');

  // ── Queries ────────────────────────────────────────────────────────────────
  const emergencyTypesQuery = useQuery({
    queryKey: ['admin-automotive-emergency-types'],
    queryFn: ({ signal }) => apiClient.get<EmergencyType[]>('/admin/automotive-ops/emergency-types', undefined, { signal }),
    enabled: tab === 'emergency',
  });

  const emergencyRequestsQuery = useQuery({
    queryKey: ['admin-automotive-emergency-requests', search, statusFilter],
    queryFn: ({ signal }) =>
      apiClient.get<{ items: EmergencyRequest[] }>(
        '/admin/automotive-ops/emergency-requests',
        { search: search || undefined, status: statusFilter || undefined, limit: 30 },
        { signal },
      ),
    enabled: tab === 'emergency',
  });

  const featuredServicesQuery = useQuery({
    queryKey: ['admin-featured-services'],
    queryFn: ({ signal }) =>
      apiClient.get<{ items: FeaturedServiceItem[] }>('/admin/automotive-ops/featured-services', { limit: 30 }, { signal }),
    enabled: tab === 'featured',
  });

  const maintenanceQuery = useQuery({
    queryKey: ['admin-maintenance-centers', search],
    queryFn: ({ signal }) =>
      apiClient.get<{ items: MaintenanceCenter[] }>(
        '/admin/automotive-ops/maintenance-centers',
        { search: search || undefined, limit: 30 },
        { signal },
      ),
    enabled: tab === 'maintenance',
  });

  const detailConfigsQuery = useQuery({
    queryKey: ['admin-section-detail-configs'],
    queryFn: ({ signal }) =>
      apiClient.get<SectionDetailConfig[]>('/admin/automotive-ops/section-detail-configs', undefined, { signal }),
    enabled: tab === 'detailConfig',
  });

  const sellerActivitiesQuery = useQuery({
    queryKey: ['admin-seller-activities', search, statusFilter],
    queryFn: ({ signal }) =>
      apiClient.get<{ items: SellerActivityItem[] }>(
        '/admin/automotive-ops/seller-activities',
        { search: search || undefined, status: statusFilter || undefined, limit: 30 },
        { signal },
      ),
    enabled: tab === 'sellerActivities',
  });

  // ── Mutations ──────────────────────────────────────────────────────────────
  const toggleEmergencyTypeMutation = useMutation({
    mutationFn: ({ id, isActive }: { id: string; isActive: boolean }) =>
      apiClient.patch(`/admin/automotive-ops/emergency-types/${id}`, { isActive }),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-automotive-emergency-types'] });
      notify(isAr ? 'تم تحديث خدمة الطوارئ' : 'Emergency service updated', 'success');
    },
    onError: () => notify(isAr ? 'تعذر التحديث' : 'Update failed', 'error'),
  });

  const updateEmergencyStatusMutation = useMutation({
    mutationFn: ({ id, status }: { id: string; status: string }) =>
      apiClient.patch(`/admin/automotive-ops/emergency-requests/${id}`, { status }),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-automotive-emergency-requests'] });
      notify(isAr ? 'تم تحديث حالة الطلب' : 'Request status updated', 'success');
    },
    onError: () => notify(isAr ? 'تعذر تحديث الحالة' : 'Failed to update status', 'error'),
  });

  const addFeaturedServiceMutation = useMutation({
    mutationFn: (listingId: string) =>
      apiClient.post('/admin/automotive-ops/featured-services', { listingId, sectionSlug: 'services', isActive: true }),
    onSuccess: () => {
      setNewFeaturedListingId('');
      qc.invalidateQueries({ queryKey: ['admin-featured-services'] });
      notify(isAr ? 'تمت إضافة الخدمة المميزة' : 'Featured service added', 'success');
    },
    onError: () => notify(isAr ? 'تعذر إضافة الخدمة (تأكد من معرف الإعلان)' : 'Failed to add featured service', 'error'),
  });

  const deleteFeaturedServiceMutation = useMutation({
    mutationFn: (id: string) => apiClient.delete(`/admin/automotive-ops/featured-services/${id}`),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-featured-services'] });
      notify(isAr ? 'تمت إزالة الخدمة المميزة' : 'Featured service removed', 'success');
    },
  });

  const toggleMaintenanceFeaturedMutation = useMutation({
    mutationFn: ({ accountId, isFeatured }: { accountId: string; isFeatured: boolean }) =>
      apiClient.patch(`/admin/automotive-ops/maintenance-centers/${accountId}`, { isFeatured }),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-maintenance-centers'] });
      notify(isAr ? 'تم تحديث مركز الصيانة' : 'Maintenance center updated', 'success');
    },
  });

  const saveDetailConfigMutation = useMutation({
    mutationFn: (cfg: SectionDetailConfig) =>
      apiClient.put(`/admin/automotive-ops/section-detail-configs/${cfg.sectionSlug}`, {
        fieldsConfig: cfg.fieldsConfig,
        actionsConfig: cfg.actionsConfig,
        locationConfig: cfg.locationConfig,
        isActive: cfg.isActive,
      }),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-section-detail-configs'] });
      notify(isAr ? 'تم حفظ إعدادات القسم' : 'Section detail config saved', 'success');
    },
  });

  const updateSellerActivityMutation = useMutation({
    mutationFn: ({ id, status }: { id: string; status: string }) =>
      apiClient.patch(`/admin/automotive-ops/seller-activities/${id}`, { status }),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-seller-activities'] });
      notify(isAr ? 'تم تحديث نشاط البائع' : 'Seller activity updated', 'success');
    },
  });

  const tabs: Array<{ key: TabKey; labelAr: string; labelEn: string }> = [
    { key: 'emergency', labelAr: 'طوارئ الطريق', labelEn: 'Roadside Emergency' },
    { key: 'featured', labelAr: 'الخدمات المميزة', labelEn: 'Featured Services' },
    { key: 'maintenance', labelAr: 'مراكز الصيانة', labelEn: 'Maintenance Centers' },
    { key: 'detailConfig', labelAr: 'إعدادات تفاصيل الإعلانات', labelEn: 'Listing Details Config' },
    { key: 'sellerActivities', labelAr: 'أنشطة البائعين', labelEn: 'Seller Activities' },
  ];

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-bold text-slate-900 dark:text-white">
            {isAr ? 'عمليات السيارات والخدمات وإعدادات الإعلانات' : 'Automotive, Services & Listing Config'}
          </h1>
          <p className="text-sm text-slate-500 dark:text-slate-400">
            {isAr
              ? 'إدارة طوارئ الطريق، الخدمات المميزة، مراكز الصيانة، إعدادات الأقسام الستة، وأنشطة البائعين'
              : 'Manage roadside emergency, featured services, maintenance centers, 6-section detail configs, and seller activities'}
          </p>
        </div>
      </div>

      <div className="flex flex-wrap gap-2 border-b border-slate-200 pb-3 dark:border-slate-700">
        {tabs.map((t) => (
          <Button
            key={t.key}
            variant={tab === t.key ? 'primary' : 'secondary'}
            onClick={() => {
              setTab(t.key);
              setSearch('');
              setStatusFilter('');
            }}
          >
            {isAr ? t.labelAr : t.labelEn}
          </Button>
        ))}
      </div>

      {/* TAB 1: ROADSIDE EMERGENCY */}
      {tab === 'emergency' && (
        <div className="space-y-4">
          <Card className="p-4">
            <h2 className="mb-3 text-base font-bold">{isAr ? 'أنواع خدمات طوارئ الطريق' : 'Emergency Service Types'}</h2>
            {emergencyTypesQuery.isLoading ? (
              <LoadingState />
            ) : emergencyTypesQuery.error ? (
              <ErrorState onRetry={() => emergencyTypesQuery.refetch()} />
            ) : (
              <div className="grid gap-3 md:grid-cols-3">
                {(emergencyTypesQuery.data ?? []).map((t) => (
                  <div key={t.id} className="flex items-center justify-between rounded-lg border p-3 dark:border-slate-700">
                    <div>
                      <div className="font-semibold">{isAr ? t.nameAr : t.nameEn}</div>
                      <div className="text-xs text-slate-500">{t.slug}</div>
                    </div>
                    <PermissionGate permission="automotive.emergency.manage">
                      <Button
                        size="sm"
                        variant={t.isActive ? 'secondary' : 'primary'}
                        onClick={() => toggleEmergencyTypeMutation.mutate({ id: t.id, isActive: !t.isActive })}
                      >
                        {t.isActive ? (isAr ? 'إيقاف' : 'Disable') : isAr ? 'تفعيل' : 'Enable'}
                      </Button>
                    </PermissionGate>
                  </div>
                ))}
              </div>
            )}
          </Card>

          <Card className="p-4">
            <h2 className="mb-3 text-base font-bold">{isAr ? 'طلبات طوارئ الطريق الواردة' : 'Incoming Emergency Requests'}</h2>
            <div className="mb-4 flex flex-wrap gap-2">
              <Input
                value={search}
                onChange={(e) => setSearch(e.target.value)}
                placeholder={isAr ? 'بحث برقم الطلب أو الهاتف...' : 'Search by reference or phone...'}
              />
              <Select value={statusFilter} onChange={(e) => setStatusFilter(e.target.value)}>
                <option value="">{isAr ? 'كل الحالات' : 'All Statuses'}</option>
                <option value="PENDING">PENDING</option>
                <option value="ACCEPTED">ACCEPTED</option>
                <option value="PROVIDER_ASSIGNED">PROVIDER_ASSIGNED</option>
                <option value="IN_PROGRESS">IN_PROGRESS</option>
                <option value="COMPLETED">COMPLETED</option>
                <option value="CANCELLED">CANCELLED</option>
              </Select>
            </div>
            {emergencyRequestsQuery.isLoading ? (
              <LoadingState />
            ) : !emergencyRequestsQuery.data?.items?.length ? (
              <EmptyState title={isAr ? 'لا توجد طلبات طوارئ حالياً' : 'No emergency requests found'} />
            ) : (
              <div className="space-y-2">
                {emergencyRequestsQuery.data.items.map((req) => (
                  <div key={req.id} className="flex flex-wrap items-center justify-between gap-2 rounded-lg border p-3 dark:border-slate-700">
                    <div>
                      <div className="font-semibold">
                        {req.reference} — {req.serviceType?.nameAr ?? req.problemType}
                      </div>
                      <div className="text-xs text-slate-500">
                        {req.problemType} • {req.locationAddress || `${req.latitude.toFixed(4)}, ${req.longitude.toFixed(4)}`}
                      </div>
                    </div>
                    <div className="flex items-center gap-2">
                      <StatusBadge status={req.status} />
                      <PermissionGate permission="automotive.emergency.manage">
                        <Select
                          value={req.status}
                          onChange={(e) => updateEmergencyStatusMutation.mutate({ id: req.id, status: e.target.value })}
                        >
                          <option value="PENDING">PENDING</option>
                          <option value="ACCEPTED">ACCEPTED</option>
                          <option value="PROVIDER_ASSIGNED">PROVIDER_ASSIGNED</option>
                          <option value="IN_PROGRESS">IN_PROGRESS</option>
                          <option value="COMPLETED">COMPLETED</option>
                          <option value="CANCELLED">CANCELLED</option>
                        </Select>
                      </PermissionGate>
                    </div>
                  </div>
                ))}
              </div>
            )}
          </Card>
        </div>
      )}

      {/* TAB 2: FEATURED SERVICES */}
      {tab === 'featured' && (
        <Card className="p-4">
          <h2 className="mb-3 text-base font-bold">{isAr ? 'الخدمات المميزة (منفصلة عن الأكثر طلباً)' : 'Featured Services'}</h2>
          <PermissionGate permission="services.featured.manage">
            <div className="mb-4 flex gap-2">
              <Input
                value={newFeaturedListingId}
                onChange={(e) => setNewFeaturedListingId(e.target.value)}
                placeholder={isAr ? 'معرف إعلان الخدمة (UUID)...' : 'Service Listing UUID...'}
              />
              <Button
                onClick={() => newFeaturedListingId.trim() && addFeaturedServiceMutation.mutate(newFeaturedListingId.trim())}
                disabled={!newFeaturedListingId.trim() || addFeaturedServiceMutation.isPending}
              >
                {isAr ? 'إضافة للمميز' : 'Add Featured'}
              </Button>
            </div>
          </PermissionGate>
          {featuredServicesQuery.isLoading ? (
            <LoadingState />
          ) : !featuredServicesQuery.data?.items?.length ? (
            <EmptyState title={isAr ? 'لا توجد خدمات مميزة حالياً' : 'No featured services'} />
          ) : (
            <div className="space-y-2">
              {featuredServicesQuery.data.items.map((item) => (
                <div key={item.id} className="flex items-center justify-between rounded-lg border p-3 dark:border-slate-700">
                  <div>
                    <div className="font-semibold">{item.listing?.title ?? item.listingId}</div>
                    <div className="text-xs text-slate-500">
                      {item.listing?.account?.displayName ?? ''} • {isAr ? 'الترتيب:' : 'Order:'} {item.sortOrder}
                    </div>
                  </div>
                  <PermissionGate permission="services.featured.manage">
                    <Button size="sm" variant="destructive" onClick={() => deleteFeaturedServiceMutation.mutate(item.id)}>
                      {isAr ? 'إزالة' : 'Remove'}
                    </Button>
                  </PermissionGate>
                </div>
              ))}
            </div>
          )}
        </Card>
      )}

      {/* TAB 3: MAINTENANCE CENTERS */}
      {tab === 'maintenance' && (
        <Card className="p-4">
          <h2 className="mb-3 text-base font-bold">{isAr ? 'مراكز وخدمات الصيانة' : 'Maintenance Centers'}</h2>
          <div className="mb-4">
            <Input value={search} onChange={(e) => setSearch(e.target.value)} placeholder={isAr ? 'بحث باسم المركز...' : 'Search center...'} />
          </div>
          {maintenanceQuery.isLoading ? (
            <LoadingState />
          ) : !maintenanceQuery.data?.items?.length ? (
            <EmptyState title={isAr ? 'لا توجد مراكز صيانة' : 'No maintenance centers'} />
          ) : (
            <div className="space-y-2">
              {maintenanceQuery.data.items.map((c) => (
                <div key={c.id} className="flex items-center justify-between rounded-lg border p-3 dark:border-slate-700">
                  <div>
                    <div className="font-semibold">{c.name}</div>
                    <div className="text-xs text-slate-500">
                      {[c.city, c.district].filter(Boolean).join('، ')} • {c.servicesCount} {isAr ? 'خدمات' : 'services'}
                    </div>
                  </div>
                  <PermissionGate permission="automotive.maintenance.manage">
                    <Button
                      size="sm"
                      variant={c.isFeatured ? 'primary' : 'secondary'}
                      onClick={() => toggleMaintenanceFeaturedMutation.mutate({ accountId: c.id, isFeatured: !c.isFeatured })}
                    >
                      {c.isFeatured ? (isAr ? 'مميز ✓' : 'Featured ✓') : isAr ? 'تمييز' : 'Feature'}
                    </Button>
                  </PermissionGate>
                </div>
              ))}
            </div>
          )}
        </Card>
      )}

      {/* TAB 4: SECTION DETAIL CONFIGS */}
      {tab === 'detailConfig' && (
        <div className="grid gap-4 md:grid-cols-2">
          {detailConfigsQuery.isLoading ? (
            <LoadingState />
          ) : (
            (detailConfigsQuery.data ?? []).map((cfg) => (
              <Card key={cfg.sectionSlug} className="p-4">
                <h2 className="mb-3 text-base font-bold">{cfg.sectionSlug}</h2>
                <div className="space-y-2 text-sm">
                  <div>
                    <strong>{isAr ? 'الحقول الظاهرة:' : 'Visible Fields:'}</strong>{' '}
                    {cfg.fieldsConfig.filter((f) => f.visible).map((f) => (isAr ? f.labelAr : f.labelEn)).join('، ')}
                  </div>
                  <div>
                    <strong>{isAr ? 'الإجراءات المفعلة:' : 'Enabled Actions:'}</strong>{' '}
                    {cfg.actionsConfig.filter((a) => a.enabled).map((a) => (isAr ? a.labelAr : a.labelEn)).join('، ')}
                  </div>
                  <PermissionGate permission="listings.details_config.manage">
                    <div className="pt-2">
                      <Button
                        size="sm"
                        onClick={() =>
                          saveDetailConfigMutation.mutate({
                            ...cfg,
                            locationConfig: {
                              ...cfg.locationConfig,
                              allowGoogleMaps: !cfg.locationConfig?.allowGoogleMaps,
                            },
                          })
                        }
                      >
                        {cfg.locationConfig?.allowGoogleMaps
                          ? isAr ? 'خرائط جوجل: مفعلة' : 'Google Maps: ON'
                          : isAr ? 'خرائط جوجل: متوقفة' : 'Google Maps: OFF'}
                      </Button>
                    </div>
                  </PermissionGate>
                </div>
              </Card>
            ))
          )}
        </div>
      )}

      {/* TAB 5: SELLER ACTIVITIES */}
      {tab === 'sellerActivities' && (
        <Card className="p-4">
          <h2 className="mb-3 text-base font-bold">{isAr ? 'أنشطة البائعين حسب الأقسام' : 'Seller Business Activities'}</h2>
          {sellerActivitiesQuery.isLoading ? (
            <LoadingState />
          ) : !sellerActivitiesQuery.data?.items?.length ? (
            <EmptyState title={isAr ? 'لا توجد أنشطة بائعين مسجلة' : 'No seller activities found'} />
          ) : (
            <div className="space-y-2">
              {sellerActivitiesQuery.data.items.map((item) => (
                <div key={item.id} className="flex flex-wrap items-center justify-between gap-2 rounded-lg border p-3 dark:border-slate-700">
                  <div>
                    <div className="font-semibold">
                      {item.user?.fullName ?? '-'} ({item.user?.phone ?? ''})
                    </div>
                    <div className="text-xs text-slate-500">
                      {item.section?.nameAr} — {item.activityType?.nameAr}
                    </div>
                  </div>
                  <div className="flex items-center gap-2">
                    <StatusBadge status={item.status} />
                    <PermissionGate permission="automotive.sellers.manage">
                      <Select
                        value={item.status}
                        onChange={(e) => updateSellerActivityMutation.mutate({ id: item.id, status: e.target.value })}
                      >
                        <option value="ACTIVE">ACTIVE</option>
                        <option value="SUSPENDED">SUSPENDED</option>
                        <option value="PENDING">PENDING</option>
                      </Select>
                    </PermissionGate>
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
