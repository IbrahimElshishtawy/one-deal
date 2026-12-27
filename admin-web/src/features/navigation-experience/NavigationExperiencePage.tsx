import React, { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  Activity,
  AlertTriangle,
  ArrowDown,
  ArrowUp,
  CheckCircle2,
  Compass,
  Eye,
  EyeOff,
  History,
  Layers,
  Plus,
  RefreshCw,
  RotateCcw,
  Save,
  Send,
  ShieldAlert,
  Trash2,
  Wrench,
} from 'lucide-react';
import { apiClient } from '../../core/api/client';
import { useAuth } from '../../core/auth/AuthContext';
import { useI18n } from '../../core/i18n/I18nContext';
import {
  Button,
  Card,
  ConfirmDialog,
  ErrorState,
  Input,
  LoadingState,
  Select,
  StatusBadge,
} from '../../components/ui';

type TabKey =
  | 'overview'
  | 'global'
  | 'sections'
  | 'maintenance'
  | 'diagnostics'
  | 'history'
  | 'health';

type NavRole = 'buyer' | 'seller';

interface NavDestination {
  id: string;
  labelAr: string;
  labelEn: string;
  iconKey: string;
  route: string;
  order: number;
  visible: boolean;
  enabled: boolean;
  badgeKey?: string | null;
  requiresAuth?: boolean;
  requiresSellerCapability?: boolean;
}

interface MaintenanceRule {
  id: string;
  scope: 'global' | 'section' | 'feature' | 'screen' | 'navigation';
  targetKey?: string | null;
  active: boolean;
  messageAr: string;
  messageEn: string;
  startsAt?: string | null;
  endsAt?: string | null;
  affectedRoles?: string[];
}

const SECTIONS = [
  { slug: 'real-estate', labelAr: 'العقارات والأراضي', labelEn: 'Real Estate' },
  { slug: 'home-appliances', labelAr: 'الأجهزة والديكور', labelEn: 'Home & Living' },
  { slug: 'cars', labelAr: 'السيارات والصيانة', labelEn: 'Cars' },
  { slug: 'home-services', labelAr: 'الخدمات والهندسة', labelEn: 'Services' },
  { slug: 'building-materials', labelAr: 'مواد البناء والكهرباء', labelEn: 'Building Materials' },
  { slug: 'fashion', labelAr: 'الأزياء والإكسسوارات', labelEn: 'Fashion' },
];

export function NavigationExperiencePage() {
  const { locale } = useI18n();
  const { hasPermission } = useAuth();
  const qc = useQueryClient();
  const isAr = locale === 'ar';

  const canManage = hasPermission('navigation.manage');
  const canPublish = hasPermission('navigation.publish');
  const canMaintenance = hasPermission('navigation.maintenance');
  const canDiagnostics = hasPermission('navigation.diagnostics');
  const canHistory = hasPermission('navigation.history');

  const [activeTab, setActiveTab] = useState<TabKey>('overview');
  const [selectedSection, setSelectedSection] = useState('real-estate');
  const [selectedRole, setSelectedRole] = useState<NavRole>('buyer');
  const [sectionSurface, setSectionSurface] = useState<'bottomNav' | 'drawer'>('bottomNav');

  const [globalItems, setGlobalItems] = useState<NavDestination[]>([]);
  const [sectionDrawers, setSectionDrawers] = useState<Record<string, Record<NavRole, NavDestination[]>>>({});
  const [sectionBottomNavs, setSectionBottomNavs] = useState<Record<string, Record<NavRole, NavDestination[]>>>({});
  const [maintenanceRules, setMaintenanceRules] = useState<MaintenanceRule[]>([]);
  const [diagSearch, setDiagSearch] = useState('');
  const [feedback, setFeedback] = useState<string | null>(null);
  const [publishConfirm, setPublishConfirm] = useState(false);
  const [rollbackTarget, setRollbackTarget] = useState<number | null>(null);

  const overviewQuery = useQuery({
    queryKey: ['nav-experience-overview'],
    queryFn: ({ signal }) =>
      apiClient.get<any>('/admin/navigation-experience/overview', undefined, { signal }),
  });

  const diagnosticsQuery = useQuery({
    queryKey: ['nav-experience-diagnostics', diagSearch],
    enabled: activeTab === 'diagnostics' && canDiagnostics,
    queryFn: ({ signal }) =>
      apiClient.get<any>(
        `/admin/navigation-experience/diagnostics${diagSearch ? `?search=${encodeURIComponent(diagSearch)}` : ''}`,
        undefined,
        { signal },
      ),
  });

  const historyQuery = useQuery({
    queryKey: ['nav-experience-history'],
    enabled: activeTab === 'history' && canHistory,
    queryFn: ({ signal }) =>
      apiClient.get<any>('/admin/navigation-experience/history', undefined, { signal }),
  });

  const healthQuery = useQuery({
    queryKey: ['nav-experience-health'],
    enabled: activeTab === 'health' || activeTab === 'overview',
    queryFn: ({ signal }) =>
      apiClient.get<any>('/admin/navigation-experience/health', undefined, { signal }),
  });

  useEffect(() => {
    const payload = overviewQuery.data?.payload;
    if (!payload) return;
    setGlobalItems(payload.globalDrawerItems ?? []);
    setSectionDrawers(payload.sectionDrawers ?? {});
    setSectionBottomNavs(payload.sectionBottomNavs ?? {});
    setMaintenanceRules(payload.maintenanceRules ?? []);
  }, [overviewQuery.data]);

  const saveGlobalMutation = useMutation({
    mutationFn: () =>
      apiClient.put('/admin/navigation-experience/global', { items: globalItems }),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['nav-experience-overview'] });
      setFeedback(isAr ? 'تم حفظ القائمة العامة كمسودة.' : 'Global drawer saved as draft.');
    },
  });

  const saveSectionMutation = useMutation({
    mutationFn: () =>
      apiClient.put(
        `/admin/navigation-experience/sections/${selectedSection}/${selectedRole}`,
        {
          drawerItems: sectionDrawers[selectedSection]?.[selectedRole] ?? [],
          bottomNavItems: sectionBottomNavs[selectedSection]?.[selectedRole] ?? [],
        },
      ),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['nav-experience-overview'] });
      setFeedback(isAr ? 'تم حفظ إعدادات القسم كمسودة.' : 'Section navigation saved as draft.');
    },
  });

  const saveMaintenanceMutation = useMutation({
    mutationFn: () =>
      apiClient.put('/admin/navigation-experience/maintenance', {
        rules: maintenanceRules,
      }),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['nav-experience-overview'] });
      setFeedback(isAr ? 'تم حفظ قواعد الصيانة كمسودة.' : 'Maintenance rules saved as draft.');
    },
  });

  const publishMutation = useMutation({
    mutationFn: () => apiClient.post('/admin/navigation-experience/publish', {}),
    onSuccess: () => {
      setPublishConfirm(false);
      qc.invalidateQueries({ queryKey: ['nav-experience-overview'] });
      qc.invalidateQueries({ queryKey: ['nav-experience-history'] });
      setFeedback(isAr ? 'تم نشر الإعدادات وتحديث الكاش بنجاح.' : 'Configuration published and cache invalidated.');
    },
  });

  const rollbackMutation = useMutation({
    mutationFn: (version: number) =>
      apiClient.post(`/admin/navigation-experience/rollback/${version}`, {}),
    onSuccess: () => {
      setRollbackTarget(null);
      qc.invalidateQueries({ queryKey: ['nav-experience-overview'] });
      qc.invalidateQueries({ queryKey: ['nav-experience-history'] });
      setFeedback(isAr ? 'تم استرجاع النسخة السابقة بنجاح.' : 'Rolled back to selected version.');
    },
  });

  if (overviewQuery.isLoading) return <LoadingState />;
  if (overviewQuery.isError) {
    return (
      <ErrorState
        message={isAr ? 'تعذر تحميل نظام التنقل.' : 'Failed to load Navigation & Experience system.'}
        onRetry={() => overviewQuery.refetch()}
      />
    );
  }

  const overview = overviewQuery.data;
  const activeSectionItems =
    sectionSurface === 'bottomNav'
      ? (sectionBottomNavs[selectedSection]?.[selectedRole] ?? [])
      : (sectionDrawers[selectedSection]?.[selectedRole] ?? []);

  const updateActiveSectionItems = (next: NavDestination[]) => {
    const normalized = next.map((item, idx) => ({ ...item, order: idx }));
    if (sectionSurface === 'bottomNav') {
      setSectionBottomNavs((prev) => ({
        ...prev,
        [selectedSection]: {
          ...(prev[selectedSection] ?? { buyer: [], seller: [] }),
          [selectedRole]: normalized,
        },
      }));
    } else {
      setSectionDrawers((prev) => ({
        ...prev,
        [selectedSection]: {
          ...(prev[selectedSection] ?? { buyer: [], seller: [] }),
          [selectedRole]: normalized,
        },
      }));
    }
  };

  const moveItem = (
    list: NavDestination[],
    index: number,
    delta: number,
    setter: (next: NavDestination[]) => void,
  ) => {
    const target = index + delta;
    if (target < 0 || target >= list.length) return;
    const copy = [...list];
    const [moved] = copy.splice(index, 1);
    copy.splice(target, 0, moved);
    setter(copy.map((item, idx) => ({ ...item, order: idx })));
  };

  const tabs: Array<{ key: TabKey; labelAr: string; labelEn: string; icon: React.ReactNode }> = [
    { key: 'overview', labelAr: 'نظرة عامة', labelEn: 'Overview', icon: <Compass className="h-4 w-4" /> },
    { key: 'global', labelAr: 'القائمة العامة', labelEn: 'Global Navigation', icon: <Layers className="h-4 w-4" /> },
    { key: 'sections', labelAr: 'تنقل الأقسام (6×2)', labelEn: 'Section Navigation', icon: <Layers className="h-4 w-4" /> },
    { key: 'maintenance', labelAr: 'مركز الصيانة', labelEn: 'Maintenance Center', icon: <Wrench className="h-4 w-4" /> },
    { key: 'diagnostics', labelAr: 'الأخطاء والتشخيص', labelEn: 'Diagnostics', icon: <ShieldAlert className="h-4 w-4" /> },
    { key: 'history', labelAr: 'سجل التعديلات', labelEn: 'History', icon: <History className="h-4 w-4" /> },
    { key: 'health', labelAr: 'حالة النظام', labelEn: 'Health Status', icon: <Activity className="h-4 w-4" /> },
  ];

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold">
            {isAr ? 'إدارة التنقل وتجربة التطبيق' : 'Navigation & App Experience Management'}
          </h1>
          <p className="text-sm text-muted-foreground">
            {isAr
              ? `الإصدار المنشور: v${overview?.publishedVersion ?? 0} • 6 أقسام × 2 أدوار (12 تكويناً)`
              : `Published: v${overview?.publishedVersion ?? 0} • 6 Sections × 2 Roles (12 Configurations)`}
          </p>
        </div>
        <div className="flex items-center gap-2">
          {overview?.hasDraft && (
            <StatusBadge status="DRAFT" />
          )}
          {canPublish && (
            <Button
              onClick={() => setPublishConfirm(true)}
              disabled={!overview?.hasDraft || publishMutation.isPending}
            >
              <Send className="h-4 w-4" />
              {isAr ? 'نشر الإعدادات' : 'Publish Changes'}
            </Button>
          )}
        </div>
      </div>

      {feedback && (
        <div className="flex items-center justify-between rounded-lg border border-emerald-500/30 bg-emerald-500/10 px-4 py-2 text-sm text-emerald-400">
          <span className="flex items-center gap-2">
            <CheckCircle2 className="h-4 w-4" />
            {feedback}
          </span>
          <button onClick={() => setFeedback(null)} className="text-xs underline">
            {isAr ? 'إغلاق' : 'Dismiss'}
          </button>
        </div>
      )}

      {/* Navigation Tabs */}
      <div className="flex flex-wrap gap-2 border-b pb-2">
        {tabs.map((t) => (
          <Button
            key={t.key}
            variant={activeTab === t.key ? 'primary' : 'ghost'}
            size="sm"
            onClick={() => setActiveTab(t.key)}
          >
            {t.icon}
            {isAr ? t.labelAr : t.labelEn}
          </Button>
        ))}
      </div>

      {/* 1. OVERVIEW */}
      {activeTab === 'overview' && (
        <div className="space-y-4">
          <div className="grid gap-4 md:grid-cols-4">
            <Card className="p-4">
              <div className="text-xs text-muted-foreground">{isAr ? 'الإصدار المنشور' : 'Published Version'}</div>
              <div className="mt-1 text-2xl font-bold">v{overview?.publishedVersion ?? 0}</div>
            </Card>
            <Card className="p-4">
              <div className="text-xs text-muted-foreground">{isAr ? 'قواعد الصيانة النشطة' : 'Active Maintenance'}</div>
              <div className="mt-1 text-2xl font-bold">{overview?.activeMaintenanceCount ?? 0}</div>
            </Card>
            <Card className="p-4">
              <div className="text-xs text-muted-foreground">{isAr ? 'الأخطاء المسجلة' : 'Recorded Diagnostics'}</div>
              <div className="mt-1 text-2xl font-bold">{overview?.recentDiagnosticsCount ?? 0}</div>
            </Card>
            <Card className="p-4">
              <div className="text-xs text-muted-foreground">{isAr ? 'الاتصال بالـ Backend' : 'Backend Connectivity'}</div>
              <div className="mt-1 text-lg font-semibold text-emerald-400">
                {overview?.health?.backendConnectivity?.status ?? 'healthy'} ({overview?.health?.backendConnectivity?.latencyMs ?? 0}ms)
              </div>
            </Card>
          </div>

          <Card className="p-4">
            <h2 className="mb-3 text-base font-semibold">
              {isAr ? 'حالة الأقسام الستة (Buyer / Seller)' : 'Six Sections Status (Buyer / Seller)'}
            </h2>
            <div className="grid gap-3 md:grid-cols-3">
              {(overview?.sectionsStatus ?? []).map((sec: any) => {
                const meta = SECTIONS.find((s) => s.slug === sec.slug);
                return (
                  <div key={sec.slug} className="rounded-lg border p-3">
                    <div className="flex items-center justify-between">
                      <span className="font-medium">{isAr ? meta?.labelAr : meta?.labelEn}</span>
                      <StatusBadge
                        status={sec.status === 'active' ? 'ACTIVE' : 'MAINTENANCE'}
                      />
                    </div>
                    <div className="mt-2 text-xs text-muted-foreground">
                      Buyer: {sec.buyerBottomNavCount} tabs / {sec.buyerDrawerCount} drawer • Seller: {sec.sellerBottomNavCount} tabs / {sec.sellerDrawerCount} drawer
                    </div>
                  </div>
                );
              })}
            </div>
          </Card>
        </div>
      )}

      {/* 2. GLOBAL NAVIGATION MANAGEMENT */}
      {activeTab === 'global' && (
        <Card className="space-y-4 p-4">
          <div className="flex items-center justify-between">
            <h2 className="text-base font-semibold">
              {isAr ? 'عناصر القائمة العامة (Global Drawer)' : 'Global Drawer Items'}
            </h2>
            {canManage && (
              <Button onClick={() => saveGlobalMutation.mutate()} disabled={saveGlobalMutation.isPending}>
                <Save className="h-4 w-4" />
                {isAr ? 'حفظ المسودة' : 'Save Draft'}
              </Button>
            )}
          </div>
          <div className="space-y-2">
            {globalItems.map((item, idx) => (
              <div key={item.id} className="grid grid-cols-12 items-center gap-2 rounded-lg border p-2">
                <div className="col-span-3">
                  <Input
                    value={item.labelAr}
                    disabled={!canManage}
                    onChange={(e) => {
                      const next = [...globalItems];
                      next[idx] = { ...item, labelAr: e.target.value };
                      setGlobalItems(next);
                    }}
                  />
                </div>
                <div className="col-span-3">
                  <Input
                    value={item.labelEn}
                    disabled={!canManage}
                    onChange={(e) => {
                      const next = [...globalItems];
                      next[idx] = { ...item, labelEn: e.target.value };
                      setGlobalItems(next);
                    }}
                  />
                </div>
                <div className="col-span-3">
                  <Input
                    value={item.route}
                    disabled={!canManage}
                    onChange={(e) => {
                      const next = [...globalItems];
                      next[idx] = { ...item, route: e.target.value };
                      setGlobalItems(next);
                    }}
                  />
                </div>
                <div className="col-span-3 flex items-center justify-end gap-1">
                  <Button
                    size="sm"
                    variant="ghost"
                    disabled={!canManage}
                    onClick={() => {
                      const next = [...globalItems];
                      next[idx] = { ...item, visible: !item.visible };
                      setGlobalItems(next);
                    }}
                  >
                    {item.visible ? <Eye className="h-4 w-4" /> : <EyeOff className="h-4 w-4" />}
                  </Button>
                  <Button size="sm" variant="ghost" disabled={!canManage || idx === 0} onClick={() => moveItem(globalItems, idx, -1, setGlobalItems)}>
                    <ArrowUp className="h-4 w-4" />
                  </Button>
                  <Button size="sm" variant="ghost" disabled={!canManage || idx === globalItems.length - 1} onClick={() => moveItem(globalItems, idx, 1, setGlobalItems)}>
                    <ArrowDown className="h-4 w-4" />
                  </Button>
                </div>
              </div>
            ))}
          </div>
        </Card>
      )}

      {/* 3. SECTION NAVIGATION MANAGEMENT (6 x 2) */}
      {activeTab === 'sections' && (
        <Card className="space-y-4 p-4">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div className="flex flex-wrap items-center gap-2">
              <Select
                value={selectedSection}
                onChange={(e) => setSelectedSection(e.target.value)}
              >
                {SECTIONS.map((s) => (
                  <option key={s.slug} value={s.slug}>
                    {isAr ? s.labelAr : s.labelEn}
                  </option>
                ))}
              </Select>
              <Select
                value={selectedRole}
                onChange={(e) => setSelectedRole(e.target.value as NavRole)}
              >
                <option value="buyer">{isAr ? 'مشتري (Buyer)' : 'Buyer'}</option>
                <option value="seller">{isAr ? 'بائع (Seller)' : 'Seller'}</option>
              </Select>
              <Select
                value={sectionSurface}
                onChange={(e) => setSectionSurface(e.target.value as 'bottomNav' | 'drawer')}
              >
                <option value="bottomNav">{isAr ? 'الشريط السفلي (5 وجهات)' : 'Bottom Navigation (5 tabs)'}</option>
                <option value="drawer">{isAr ? 'قائمة القسم (Section Drawer)' : 'Section Drawer'}</option>
              </Select>
            </div>
            {canManage && (
              <Button onClick={() => saveSectionMutation.mutate()} disabled={saveSectionMutation.isPending}>
                <Save className="h-4 w-4" />
                {isAr ? 'حفظ إعدادات القسم' : 'Save Section Draft'}
              </Button>
            )}
          </div>

          <div className="space-y-2">
            {activeSectionItems.map((item, idx) => (
              <div key={item.id} className="grid grid-cols-12 items-center gap-2 rounded-lg border p-2">
                <div className="col-span-3">
                  <Input
                    value={item.labelAr}
                    disabled={!canManage}
                    onChange={(e) => {
                      const next = [...activeSectionItems];
                      next[idx] = { ...item, labelAr: e.target.value };
                      updateActiveSectionItems(next);
                    }}
                  />
                </div>
                <div className="col-span-3">
                  <Input
                    value={item.labelEn}
                    disabled={!canManage}
                    onChange={(e) => {
                      const next = [...activeSectionItems];
                      next[idx] = { ...item, labelEn: e.target.value };
                      updateActiveSectionItems(next);
                    }}
                  />
                </div>
                <div className="col-span-3">
                  <Input
                    value={item.route}
                    disabled={!canManage}
                    onChange={(e) => {
                      const next = [...activeSectionItems];
                      next[idx] = { ...item, route: e.target.value };
                      updateActiveSectionItems(next);
                    }}
                  />
                </div>
                <div className="col-span-3 flex items-center justify-end gap-1">
                  <Button
                    size="sm"
                    variant="ghost"
                    disabled={!canManage}
                    onClick={() => {
                      const next = [...activeSectionItems];
                      next[idx] = { ...item, visible: !item.visible };
                      updateActiveSectionItems(next);
                    }}
                  >
                    {item.visible ? <Eye className="h-4 w-4" /> : <EyeOff className="h-4 w-4" />}
                  </Button>
                  <Button size="sm" variant="ghost" disabled={!canManage || idx === 0} onClick={() => moveItem(activeSectionItems, idx, -1, updateActiveSectionItems)}>
                    <ArrowUp className="h-4 w-4" />
                  </Button>
                  <Button size="sm" variant="ghost" disabled={!canManage || idx === activeSectionItems.length - 1} onClick={() => moveItem(activeSectionItems, idx, 1, updateActiveSectionItems)}>
                    <ArrowDown className="h-4 w-4" />
                  </Button>
                </div>
              </div>
            ))}
          </div>
        </Card>
      )}

      {/* 4. MAINTENANCE CENTER */}
      {activeTab === 'maintenance' && (
        <Card className="space-y-4 p-4">
          <div className="flex items-center justify-between">
            <h2 className="text-base font-semibold">
              {isAr ? 'مركز الصيانة (تطبيق / قسم / ميزة / شاشة)' : 'Maintenance Center'}
            </h2>
            {canMaintenance && (
              <div className="flex gap-2">
                <Button
                  variant="secondary"
                  onClick={() =>
                    setMaintenanceRules((prev) => [
                      ...prev,
                      {
                        id: `maint_${Date.now()}`,
                        scope: 'section',
                        targetKey: 'real-estate',
                        active: false,
                        messageAr: 'هذا القسم تحت الصيانة مؤقتاً.',
                        messageEn: 'This section is temporarily under maintenance.',
                        affectedRoles: ['all'],
                      },
                    ])
                  }
                >
                  <Plus className="h-4 w-4" />
                  {isAr ? 'إضافة قاعدة صيانة' : 'Add Rule'}
                </Button>
                <Button onClick={() => saveMaintenanceMutation.mutate()} disabled={saveMaintenanceMutation.isPending}>
                  <Save className="h-4 w-4" />
                  {isAr ? 'حفظ قواعد الصيانة' : 'Save Maintenance'}
                </Button>
              </div>
            )}
          </div>

          {maintenanceRules.length === 0 ? (
            <p className="text-sm text-muted-foreground">
              {isAr ? 'لا توجد قواعد صيانة حالياً.' : 'No maintenance rules configured.'}
            </p>
          ) : (
            <div className="space-y-3">
              {maintenanceRules.map((rule, idx) => (
                <div key={rule.id} className="space-y-2 rounded-lg border p-3">
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <div className="flex items-center gap-2">
                      <Select
                        value={rule.scope}
                        disabled={!canMaintenance}
                        onChange={(e) => {
                          const next = [...maintenanceRules];
                          next[idx] = { ...rule, scope: e.target.value as any };
                          setMaintenanceRules(next);
                        }}
                      >
                        <option value="global">Global App</option>
                        <option value="section">Section</option>
                        <option value="feature">Feature</option>
                        <option value="screen">Screen</option>
                        <option value="navigation">Navigation</option>
                      </Select>
                      <Input
                        placeholder={isAr ? 'الهدف (مثل real-estate)' : 'Target (e.g. real-estate)'}
                        value={rule.targetKey ?? ''}
                        disabled={!canMaintenance || rule.scope === 'global'}
                        onChange={(e) => {
                          const next = [...maintenanceRules];
                          next[idx] = { ...rule, targetKey: e.target.value };
                          setMaintenanceRules(next);
                        }}
                      />
                    </div>
                    <div className="flex items-center gap-2">
                      <Button
                        size="sm"
                        variant={rule.active ? 'primary' : 'secondary'}
                        disabled={!canMaintenance}
                        onClick={() => {
                          const next = [...maintenanceRules];
                          next[idx] = { ...rule, active: !rule.active };
                          setMaintenanceRules(next);
                        }}
                      >
                        {rule.active ? (isAr ? 'مفعل' : 'Active') : (isAr ? 'متوقف' : 'Inactive')}
                      </Button>
                      {canMaintenance && (
                        <Button
                          size="sm"
                          variant="ghost"
                          onClick={() =>
                            setMaintenanceRules((prev) => prev.filter((_, i) => i !== idx))
                          }
                        >
                          <Trash2 className="h-4 w-4 text-rose-500" />
                        </Button>
                      )}
                    </div>
                  </div>
                  <div className="grid gap-2 md:grid-cols-2">
                    <Input
                      value={rule.messageAr}
                      disabled={!canMaintenance}
                      onChange={(e) => {
                        const next = [...maintenanceRules];
                        next[idx] = { ...rule, messageAr: e.target.value };
                        setMaintenanceRules(next);
                      }}
                    />
                    <Input
                      value={rule.messageEn}
                      disabled={!canMaintenance}
                      onChange={(e) => {
                        const next = [...maintenanceRules];
                        next[idx] = { ...rule, messageEn: e.target.value };
                        setMaintenanceRules(next);
                      }}
                    />
                  </div>
                </div>
              ))}
            </div>
          )}
        </Card>
      )}

      {/* 5. ERROR & DIAGNOSTICS CENTER */}
      {activeTab === 'diagnostics' && (
        <Card className="space-y-4 p-4">
          <div className="flex items-center justify-between gap-2">
            <Input
              placeholder={isAr ? 'بحث في الأخطاء والتشخيص...' : 'Search diagnostics...'}
              value={diagSearch}
              onChange={(e) => setDiagSearch(e.target.value)}
            />
            <Button variant="secondary" onClick={() => diagnosticsQuery.refetch()}>
              <RefreshCw className="h-4 w-4" />
            </Button>
          </div>
          {!canDiagnostics ? (
            <p className="text-sm text-muted-foreground">
              {isAr ? 'ليس لديك صلاحية navigation.diagnostics.' : 'Missing navigation.diagnostics permission.'}
            </p>
          ) : (diagnosticsQuery.data?.items ?? []).length === 0 ? (
            <p className="text-sm text-muted-foreground">
              {isAr ? 'لا توجد أخطاء مسجلة حالياً.' : 'No diagnostic events recorded.'}
            </p>
          ) : (
            <div className="space-y-2">
              {(diagnosticsQuery.data?.items ?? []).map((ev: any) => (
                <div key={ev.id} className="rounded-lg border p-3 text-sm">
                  <div className="flex items-center justify-between">
                    <span className="font-mono font-semibold text-amber-400">{ev.code}</span>
                    <span className="text-xs text-muted-foreground">{ev.timestamp}</span>
                  </div>
                  <p className="mt-1">{ev.message}</p>
                  <div className="mt-1 text-xs text-muted-foreground">
                    Section: {ev.sectionSlug ?? '-'} • Route: {ev.route ?? '-'}
                  </div>
                </div>
              ))}
            </div>
          )}
        </Card>
      )}

      {/* 6. CONFIGURATION HISTORY */}
      {activeTab === 'history' && (
        <Card className="space-y-3 p-4">
          <h2 className="text-base font-semibold">
            {isAr ? 'سجل التعديلات والاسترجاع' : 'Configuration History & Rollback'}
          </h2>
          {!canHistory ? (
            <p className="text-sm text-muted-foreground">
              {isAr ? 'ليس لديك صلاحية navigation.history.' : 'Missing navigation.history permission.'}
            </p>
          ) : (
            <div className="space-y-2">
              {(historyQuery.data?.items ?? []).map((snap: any) => (
                <div key={snap.id} className="flex flex-wrap items-center justify-between gap-2 rounded-lg border p-3">
                  <div>
                    <div className="flex items-center gap-2">
                      <span className="font-semibold">v{snap.version}</span>
                      <StatusBadge status={snap.status} />
                    </div>
                    <div className="text-xs text-muted-foreground">
                      {snap.changeNote || '-'} • {snap.updatedAt}
                    </div>
                  </div>
                  {snap.status !== 'PUBLISHED' && (
                    <Button size="sm" variant="secondary" onClick={() => setRollbackTarget(snap.version)}>
                      <RotateCcw className="h-4 w-4" />
                      {isAr ? 'استرجاع' : 'Rollback'}
                    </Button>
                  )}
                </div>
              ))}
            </div>
          )}
        </Card>
      )}

      {/* 7. REAL HEALTH STATUS */}
      {activeTab === 'health' && (
        <Card className="space-y-4 p-4">
          <div className="flex items-center justify-between">
            <h2 className="text-base font-semibold">
              {isAr ? 'مؤشرات صحة النظام الحقيقية' : 'Real System Health Indicators'}
            </h2>
            <Button size="sm" variant="secondary" onClick={() => healthQuery.refetch()}>
              <RefreshCw className="h-4 w-4" />
              {isAr ? 'فحص الآن' : 'Re-check'}
            </Button>
          </div>
          {healthQuery.data && (
            <div className="grid gap-3 md:grid-cols-2">
              <div className="rounded-lg border p-3">
                <div className="text-xs text-muted-foreground">Backend & Database</div>
                <div className="mt-1 font-semibold">
                  {healthQuery.data.backendConnectivity.status} ({healthQuery.data.backendConnectivity.latencyMs}ms)
                </div>
              </div>
              <div className="rounded-lg border p-3">
                <div className="text-xs text-muted-foreground">Redis Cache</div>
                <div className="mt-1 font-semibold">
                  {healthQuery.data.cache.status} ({healthQuery.data.cache.latencyMs}ms)
                </div>
              </div>
              <div className="rounded-lg border p-3">
                <div className="text-xs text-muted-foreground">Navigation Configuration</div>
                <div className="mt-1 font-semibold">
                  {healthQuery.data.navigationConfiguration.status} (v{healthQuery.data.navigationConfiguration.version})
                </div>
              </div>
              <div className="rounded-lg border p-3">
                <div className="text-xs text-muted-foreground">Section Availability</div>
                <div className="mt-1 font-semibold">
                  {healthQuery.data.sectionAvailability.totalSections} sections • {healthQuery.data.sectionAvailability.totalConfigurations} configs
                </div>
              </div>
            </div>
          )}
        </Card>
      )}

      <ConfirmDialog
        open={publishConfirm}
        title={isAr ? 'تأكيد نشر إعدادات التنقل' : 'Publish Navigation Configuration'}
        description={
          isAr
            ? 'سيتم تفعيل المسودة الحالية لجميع المستخدمين وتحديث الكاش فوراً.'
            : 'This will publish the current draft to all users and invalidate Redis cache.'
        }
        onClose={() => setPublishConfirm(false)}
        onConfirm={() => publishMutation.mutate()}
      />

      <ConfirmDialog
        open={rollbackTarget !== null}
        title={isAr ? 'تأكيد استرجاع النسخة' : 'Confirm Rollback'}
        description={
          isAr
            ? `هل تريد استرجاع الإصدار v${rollbackTarget} ونشره فوراً؟`
            : `Restore and publish version v${rollbackTarget}?`
        }
        onClose={() => setRollbackTarget(null)}
        onConfirm={() => {
          if (rollbackTarget !== null) rollbackMutation.mutate(rollbackTarget);
        }}
      />
    </div>
  );
}
