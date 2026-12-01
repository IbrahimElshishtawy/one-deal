import React, { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  CheckCircle2,
  Eye,
  EyeOff,
  GripVertical,
  Navigation,
  Plus,
  Save,
  Send,
  Smartphone,
  Trash2,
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

type Audience = 'all' | 'guest' | 'buyer' | 'seller' | 'verified_seller';

interface NavTabConfig {
  id: string;
  labelAr: string;
  labelEn: string;
  icon: string;
  route: string;
  order: number;
  visible: boolean;
  enabled: boolean;
  audience: Audience;
  badgeKey?: string | null;
}

interface NavigationConfigPayload {
  buyerTabs: NavTabConfig[];
  sellerTabs: NavTabConfig[];
  sectionNavs: Record<string, NavTabConfig[]>;
}

const ICON_OPTIONS = [
  'home',
  'favorite',
  'receipt_long',
  'person',
  'storefront',
  'add_circle',
  'chat_bubble',
  'apartment',
  'map',
  'play_circle',
  'directions_car',
  'search',
  'build',
  'shopping_cart',
  'notifications',
  'support_agent',
];

export function NavigationManagementPage() {
  const { locale } = useI18n();
  const { hasPermission } = useAuth();
  const qc = useQueryClient();
  const isAr = locale === 'ar';

  const canUpdate = hasPermission('mobile_config.update');
  const canPublish = hasPermission('mobile_config.publish');

  const [navConfig, setNavConfig] = useState<NavigationConfigPayload>({
    buyerTabs: [],
    sellerTabs: [],
    sectionNavs: {},
  });
  const [activeTarget, setActiveTarget] = useState<string>('buyerTabs');
  const [dragIndex, setDragIndex] = useState<number | null>(null);
  const [publishConfirm, setPublishConfirm] = useState(false);
  const [feedback, setFeedback] = useState<string | null>(null);

  const overviewQuery = useQuery({
    queryKey: ['admin-mobile-config'],
    queryFn: ({ signal }) =>
      apiClient.get<any>('/admin/mobile-config', undefined, { signal }),
  });

  useEffect(() => {
    if (!overviewQuery.data) return;
    const source = overviewQuery.data.draft ?? overviewQuery.data.published;
    const payload = source?.resolvedPayload ?? overviewQuery.data.defaults;
    setNavConfig(
      payload.navigationConfig ?? {
        buyerTabs: [],
        sellerTabs: [],
        sectionNavs: {},
      },
    );
  }, [overviewQuery.data]);

  const getActiveTabs = (): NavTabConfig[] => {
    if (activeTarget === 'buyerTabs') return navConfig.buyerTabs ?? [];
    if (activeTarget === 'sellerTabs') return navConfig.sellerTabs ?? [];
    return navConfig.sectionNavs?.[activeTarget] ?? [];
  };

  const setActiveTabs = (next: NavTabConfig[]) => {
    const normalized = next.map((tab, idx) => ({ ...tab, order: idx }));
    setNavConfig((prev) => {
      if (activeTarget === 'buyerTabs') return { ...prev, buyerTabs: normalized };
      if (activeTarget === 'sellerTabs') return { ...prev, sellerTabs: normalized };
      return {
        ...prev,
        sectionNavs: { ...prev.sectionNavs, [activeTarget]: normalized },
      };
    });
  };

  const handleDrop = (dropIndex: number) => {
    if (dragIndex === null || dragIndex === dropIndex) return;
    const tabs = [...getActiveTabs()];
    const [moved] = tabs.splice(dragIndex, 1);
    tabs.splice(dropIndex, 0, moved);
    setActiveTabs(tabs);
    setDragIndex(null);
  };

  const addTab = () => {
    const tabs = getActiveTabs();
    setActiveTabs([
      ...tabs,
      {
        id: `tab_${Date.now().toString(36)}`,
        labelAr: 'تبويب جديد',
        labelEn: 'New Tab',
        icon: 'home',
        route: '/',
        order: tabs.length,
        visible: true,
        enabled: true,
        audience: activeTarget === 'sellerTabs' ? 'verified_seller' : 'all',
      },
    ]);
  };

  const saveDraftMut = useMutation({
    mutationFn: () =>
      apiClient.post<{ id: string; version: number }>('/admin/mobile-config/draft', {
        changeNote: `Updated navigation bar (${activeTarget})`,
        navigationConfig: navConfig,
      }),
    onSuccess: (res) => {
      setFeedback(
        isAr
          ? `تم حفظ مسودة شريط التنقل (v${res.version}).`
          : `Navigation draft saved (v${res.version}).`,
      );
      qc.invalidateQueries({ queryKey: ['admin-mobile-config'] });
    },
  });

  const publishMut = useMutation({
    mutationFn: async (reason: string) => {
      const saved = await apiClient.post<{ id: string }>('/admin/mobile-config/draft', {
        changeNote: reason || 'Published navigation bar configuration',
        navigationConfig: navConfig,
      });
      return apiClient.post<{ version: number }>(
        `/admin/mobile-config/${saved.id}/publish`,
        { reason },
      );
    },
    onSuccess: (res) => {
      setPublishConfirm(false);
      setFeedback(
        isAr
          ? `تم نشر شريط التنقل v${res.version} لتطبيق الموبايل.`
          : `Published navigation configuration v${res.version}.`,
      );
      qc.invalidateQueries({ queryKey: ['admin-mobile-config'] });
    },
  });

  if (overviewQuery.isLoading) return <LoadingState />;
  if (overviewQuery.isError)
    return <ErrorState onRetry={() => overviewQuery.refetch()} />;

  const activeTabs = getActiveTabs();
  const previewTabs = activeTabs.filter((t) => t.visible);
  const sectionKeys = Object.keys(navConfig.sectionNavs ?? {});

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-start justify-between gap-4">
        <div>
          <h1 className="flex items-center gap-2 text-2xl font-bold">
            <Navigation className="h-6 w-6 text-primary" />
            {isAr ? 'إدارة شريط التنقل (Navigation Bar)' : 'Navigation Bar Management'}
          </h1>
          <p className="mt-1 text-sm text-muted-foreground">
            {isAr
              ? 'أضف أو أخفِ أو أعد ترتيب الأيقونات بالسحب والإفلات للمشتري والبائع وكل قسم مع معاينة فورية قبل النشر.'
              : 'Add, hide, or drag-and-drop reorder bottom navigation tabs for buyers, sellers, and sections with live mobile preview.'}
          </p>
        </div>

        <div className="flex flex-wrap items-center gap-2">
          {canUpdate && (
            <>
              <Button variant="outline" onClick={addTab}>
                <Plus className="h-4 w-4" />
                {isAr ? 'إضافة تبويب' : 'Add Tab'}
              </Button>
              <Button
                variant="outline"
                onClick={() => saveDraftMut.mutate()}
                disabled={saveDraftMut.isPending}
              >
                <Save className="h-4 w-4" />
                {isAr ? 'حفظ مسودة' : 'Save Draft'}
              </Button>
            </>
          )}
          {canPublish && (
            <Button
              onClick={() => setPublishConfirm(true)}
              disabled={publishMut.isPending}
            >
              <Send className="h-4 w-4" />
              {isAr ? 'نشر التعديلات' : 'Publish Live'}
            </Button>
          )}
        </div>
      </div>

      {feedback && (
        <div className="flex items-center gap-2 rounded-lg border border-emerald-500/30 bg-emerald-500/10 px-4 py-3 text-sm text-emerald-700 dark:text-emerald-300">
          <CheckCircle2 className="h-4 w-4" />
          <span>{feedback}</span>
        </div>
      )}

      {/* Target Bar Selector */}
      <div className="flex flex-wrap gap-2">
        {[
          { key: 'buyerTabs', ar: 'شريط المشتري (Buyer)', en: 'Buyer Navigation Bar' },
          { key: 'sellerTabs', ar: 'شريط البائع (Seller)', en: 'Seller Navigation Bar' },
          ...sectionKeys.map((slug) => ({
            key: slug,
            ar: `قسم: ${slug}`,
            en: `Section: ${slug}`,
          })),
        ].map((item) => (
          <button
            key={item.key}
            type="button"
            onClick={() => setActiveTarget(item.key)}
            className={`rounded-lg border px-3 py-2 text-sm font-medium transition ${
              activeTarget === item.key
                ? 'border-primary bg-primary text-primary-foreground'
                : 'bg-card hover:bg-muted'
            }`}
          >
            {isAr ? item.ar : item.en}
          </button>
        ))}
      </div>

      <div className="grid gap-6 xl:grid-cols-3">
        {/* Editable Drag-and-Drop List */}
        <div className="space-y-3 xl:col-span-2">
          {activeTabs.map((tab, idx) => (
            <div
              key={tab.id}
              draggable={canUpdate}
              onDragStart={() => setDragIndex(idx)}
              onDragOver={(e: React.DragEvent<HTMLDivElement>) => e.preventDefault()}
              onDrop={() => handleDrop(idx)}
            >
              <Card
                className={`p-4 transition ${
                  dragIndex === idx ? 'opacity-50 ring-2 ring-primary' : ''
                }`}
              >
              <div className="grid items-center gap-3 md:grid-cols-12">
                <div className="flex items-center gap-2 md:col-span-1">
                  <GripVertical className="h-5 w-5 cursor-grab text-muted-foreground" />
                  <span className="text-xs font-bold text-muted-foreground">
                    #{idx + 1}
                  </span>
                </div>

                <div className="md:col-span-3">
                  <label className="text-[11px] text-muted-foreground">AR</label>
                  <Input
                    value={tab.labelAr}
                    onChange={(e) => {
                      const next = [...activeTabs];
                      next[idx] = { ...tab, labelAr: e.target.value };
                      setActiveTabs(next);
                    }}
                  />
                </div>

                <div className="md:col-span-3">
                  <label className="text-[11px] text-muted-foreground">EN</label>
                  <Input
                    value={tab.labelEn}
                    onChange={(e) => {
                      const next = [...activeTabs];
                      next[idx] = { ...tab, labelEn: e.target.value };
                      setActiveTabs(next);
                    }}
                  />
                </div>

                <div className="md:col-span-2">
                  <label className="text-[11px] text-muted-foreground">Icon</label>
                  <Select
                    value={tab.icon}
                    onChange={(e) => {
                      const next = [...activeTabs];
                      next[idx] = { ...tab, icon: e.target.value };
                      setActiveTabs(next);
                    }}
                  >
                    {ICON_OPTIONS.map((ic) => (
                      <option key={ic} value={ic}>
                        {ic}
                      </option>
                    ))}
                  </Select>
                </div>

                <div className="md:col-span-3">
                  <label className="text-[11px] text-muted-foreground">Route</label>
                  <Input
                    value={tab.route}
                    onChange={(e) => {
                      const next = [...activeTabs];
                      next[idx] = { ...tab, route: e.target.value };
                      setActiveTabs(next);
                    }}
                    className="font-mono text-xs"
                  />
                </div>

                <div className="flex flex-wrap items-center justify-between gap-2 pt-2 md:col-span-12">
                  <div className="flex items-center gap-2">
                    <Select
                      value={tab.audience}
                      onChange={(e) => {
                        const next = [...activeTabs];
                        next[idx] = { ...tab, audience: e.target.value as Audience };
                        setActiveTabs(next);
                      }}
                      className="w-40"
                    >
                      <option value="all">All Users</option>
                      <option value="guest">Guest</option>
                      <option value="buyer">Buyer</option>
                      <option value="seller">Seller</option>
                      <option value="verified_seller">Verified Seller</option>
                    </Select>
                    <StatusBadge
                      status={tab.visible ? (isAr ? 'ظاهر' : 'Visible') : (isAr ? 'مخفي' : 'Hidden')}
                    />
                  </div>

                  <div className="flex items-center gap-2">
                    <Button
                      size="sm"
                      variant="outline"
                      onClick={() => {
                        const next = [...activeTabs];
                        next[idx] = { ...tab, visible: !tab.visible };
                        setActiveTabs(next);
                      }}
                    >
                      {tab.visible ? <Eye className="h-3.5 w-3.5" /> : <EyeOff className="h-3.5 w-3.5" />}
                    </Button>
                    <Button
                      size="sm"
                      variant={tab.enabled ? 'outline' : 'destructive'}
                      onClick={() => {
                        const next = [...activeTabs];
                        next[idx] = { ...tab, enabled: !tab.enabled };
                        setActiveTabs(next);
                      }}
                    >
                      {tab.enabled ? (isAr ? 'مفعل' : 'Enabled') : (isAr ? 'معطل' : 'Disabled')}
                    </Button>
                    <Button
                      size="sm"
                      variant="destructive"
                      onClick={() =>
                        setActiveTabs(activeTabs.filter((_, i) => i !== idx))
                      }
                    >
                      <Trash2 className="h-3.5 w-3.5" />
                    </Button>
                  </div>
                </div>
              </div>
              </Card>
            </div>
          ))}
        </div>

        {/* Live Mobile Navigation Preview */}
        <Card className="h-fit space-y-4 p-4">
          <div className="flex items-center justify-between">
            <h2 className="flex items-center gap-2 font-bold">
              <Smartphone className="h-4 w-4 text-primary" />
              {isAr ? 'معاينة الموبايل المباشرة' : 'Live Mobile Preview'}
            </h2>
            <span className="text-xs text-muted-foreground">
              {previewTabs.length} {isAr ? 'تبويبات ظاهرة' : 'visible tabs'}
            </span>
          </div>

          <div className="mx-auto flex h-[420px] w-[260px] flex-col justify-between overflow-hidden rounded-[28px] border-4 border-slate-800 bg-slate-50 shadow-xl dark:bg-slate-900">
            <div className="bg-primary px-4 py-3 text-center text-xs font-bold text-primary-foreground">
              Deal One ({activeTarget})
            </div>
            <div className="flex flex-1 flex-col items-center justify-center p-4 text-center text-xs text-muted-foreground">
              <p className="font-semibold text-foreground">
                {isAr ? 'معاينة شكل شريط التنقل' : 'Navigation Bar Preview'}
              </p>
              <p className="mt-1">
                {isAr
                  ? 'اسحب وأفلت العناصر لتحديث الترتيب فوراً'
                  : 'Drag and drop tabs to reorder live'}
              </p>
            </div>
            <div className="grid border-t bg-card px-1 py-2" style={{ gridTemplateColumns: `repeat(${Math.max(previewTabs.length, 1)}, minmax(0, 1fr))` }}>
              {previewTabs.map((t, i) => (
                <div
                  key={t.id}
                  className={`flex flex-col items-center gap-1 rounded px-1 py-1 text-center ${
                    !t.enabled
                      ? 'opacity-40'
                      : i === 0
                        ? 'text-primary font-bold'
                        : 'text-muted-foreground'
                  }`}
                >
                  <span className="rounded-md bg-muted px-1.5 py-0.5 font-mono text-[9px]">
                    {t.icon.slice(0, 6)}
                  </span>
                  <span className="truncate text-[10px] w-full">
                    {isAr ? t.labelAr : t.labelEn}
                  </span>
                </div>
              ))}
            </div>
          </div>
        </Card>
      </div>

      <ConfirmDialog
        open={publishConfirm}
        title={isAr ? 'نشر إعدادات شريط التنقل' : 'Publish Navigation Bar'}
        description={
          isAr
            ? 'سيتم تطبيق ترتيب وظهور شريط التنقل الجديد على تطبيق Flutter.'
            : 'The updated navigation bar order and visibility will go live in Flutter.'
        }
        requireReason
        onClose={() => setPublishConfirm(false)}
        onConfirm={(reason) => publishMut.mutate(reason || 'Publish navigation')}
        loading={publishMut.isPending}
      />
    </div>
  );
}
