import React, { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  AlertTriangle,
  ArrowDown,
  ArrowUp,
  CheckCircle2,
  Eye,
  EyeOff,
  History,
  Palette,
  RotateCcw,
  Save,
  Send,
  ShieldAlert,
  Sliders,
  Smartphone,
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

interface LayoutElement {
  key: string;
  labelAr: string;
  labelEn: string;
  icon: string;
  order: number;
  visible: boolean;
  enabled: boolean;
  audience: Audience;
  requiresVerifiedSeller?: boolean;
}

interface PageItem {
  id: string;
  route: string;
  titleAr: string;
  titleEn: string;
  enabled: boolean;
  isDefault: boolean;
  audience: Audience;
  accessMode: 'public' | 'authenticated' | 'buyer_only' | 'seller_only';
}

interface SnapshotSummary {
  id: string;
  version: number;
  status: string;
  minAppVersion: string;
  maxAppVersion: string | null;
  changeNote: string | null;
  publishedAt: string | null;
  createdAt: string;
}

interface MobileConfigOverview {
  environment: string;
  published: (SnapshotSummary & { resolvedPayload: any }) | null;
  draft: (SnapshotSummary & { resolvedPayload: any }) | null;
  defaults: any;
  history: SnapshotSummary[];
}

const LAYOUT_GROUPS: Array<{ key: string; labelAr: string; labelEn: string }> = [
  { key: 'headerIcons', labelAr: 'أيقونات الهيدر', labelEn: 'Header Icons' },
  { key: 'searchAndFilters', labelAr: 'البحث والفلاتر', labelEn: 'Search & Filters' },
  { key: 'listingActions', labelAr: 'أزرار الإعلانات', labelEn: 'Listing Actions' },
  { key: 'sellerCenterActions', labelAr: 'مركز البائع', labelEn: 'Seller Center Actions' },
  { key: 'serviceActions', labelAr: 'أزرار الخدمات', labelEn: 'Service Actions' },
  { key: 'contactActions', labelAr: 'أزرار التواصل', labelEn: 'Contact Actions' },
];

export function MobileAppControlPage() {
  const { locale } = useI18n();
  const { hasPermission } = useAuth();
  const qc = useQueryClient();
  const isAr = locale === 'ar';

  const canUpdate = hasPermission('mobile_config.update');
  const canPublish = hasPermission('mobile_config.publish');
  const canRollback = hasPermission('mobile_config.rollback');

  const [tab, setTab] = useState<'layouts' | 'pages' | 'theme' | 'limits' | 'history'>('layouts');
  const [selectedGroup, setSelectedGroup] = useState('headerIcons');
  const [minAppVersion, setMinAppVersion] = useState('1.0.0');
  const [maxAppVersion, setMaxAppVersion] = useState('');
  const [changeNote, setChangeNote] = useState('');
  const [screenLayouts, setScreenLayouts] = useState<Record<string, LayoutElement[]>>({});
  const [pagesConfig, setPagesConfig] = useState<PageItem[]>([]);
  const [themeTokens, setThemeTokens] = useState<Record<string, string>>({});
  const [textsConfig, setTextsConfig] = useState<Record<string, string>>({});
  const [mediaLimits, setMediaLimits] = useState<Record<string, any>>({});
  const [emergencySwitches, setEmergencySwitches] = useState<Record<string, any>>({});
  const [feedback, setFeedback] = useState<string | null>(null);
  const [publishConfirm, setPublishConfirm] = useState(false);
  const [rollbackTarget, setRollbackTarget] = useState<number | null>(null);

  const overviewQuery = useQuery({
    queryKey: ['admin-mobile-config'],
    queryFn: ({ signal }) =>
      apiClient.get<MobileConfigOverview>('/admin/mobile-config', undefined, { signal }),
  });

  useEffect(() => {
    if (!overviewQuery.data) return;
    const source = overviewQuery.data.draft ?? overviewQuery.data.published;
    const payload = source?.resolvedPayload ?? overviewQuery.data.defaults;
    setMinAppVersion(source?.minAppVersion ?? '1.0.0');
    setMaxAppVersion(source?.maxAppVersion ?? '');
    setChangeNote(overviewQuery.data.draft?.changeNote ?? '');
    setScreenLayouts(payload.screenLayouts ?? {});
    setPagesConfig(payload.pagesConfig ?? []);
    setThemeTokens(payload.themeTokens ?? {});
    setTextsConfig(payload.textsConfig ?? {});
    setMediaLimits(payload.mediaLimits ?? {});
    setEmergencySwitches(payload.emergencySwitches ?? {});
  }, [overviewQuery.data]);

  const saveDraftMut = useMutation({
    mutationFn: () =>
      apiClient.post<{ id: string; version: number }>('/admin/mobile-config/draft', {
        minAppVersion,
        maxAppVersion: maxAppVersion.trim() || null,
        changeNote: changeNote.trim() || 'Updated mobile app control settings',
        screenLayouts,
        pagesConfig,
        themeTokens,
        textsConfig,
        mediaLimits,
        emergencySwitches,
      }),
    onSuccess: (res) => {
      setFeedback(
        isAr
          ? `تم حفظ المسودة (الإصدار v${res.version}) بنجاح.`
          : `Draft saved successfully (v${res.version}).`,
      );
      qc.invalidateQueries({ queryKey: ['admin-mobile-config'] });
    },
  });

  const publishMut = useMutation({
    mutationFn: async (reason: string) => {
      const saved = await apiClient.post<{ id: string }>('/admin/mobile-config/draft', {
        minAppVersion,
        maxAppVersion: maxAppVersion.trim() || null,
        changeNote: reason || changeNote || 'Published mobile app settings',
        screenLayouts,
        pagesConfig,
        themeTokens,
        textsConfig,
        mediaLimits,
        emergencySwitches,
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
          ? `تم نشر الإعدادات الحية v${res.version} لتطبيق Flutter بنجاح.`
          : `Published live mobile config v${res.version} to Flutter clients.`,
      );
      qc.invalidateQueries({ queryKey: ['admin-mobile-config'] });
    },
  });

  const rollbackMut = useMutation({
    mutationFn: ({ version, reason }: { version: number; reason: string }) =>
      apiClient.post(`/admin/mobile-config/rollback/${version}`, { reason }),
    onSuccess: () => {
      setRollbackTarget(null);
      setFeedback(
        isAr
          ? 'تم التراجع واستعادة الإصدار المحدد بنجاح.'
          : 'Successfully rolled back to selected version.',
      );
      qc.invalidateQueries({ queryKey: ['admin-mobile-config'] });
    },
  });

  const moveLayoutItem = (groupKey: string, idx: number, dir: -1 | 1) => {
    setScreenLayouts((prev) => {
      const list = [...(prev[groupKey] ?? [])];
      const nextIdx = idx + dir;
      if (nextIdx < 0 || nextIdx >= list.length) return prev;
      [list[idx], list[nextIdx]] = [list[nextIdx], list[idx]];
      return {
        ...prev,
        [groupKey]: list.map((item, i) => ({ ...item, order: i })),
      };
    });
  };

  const updateLayoutItem = (
    groupKey: string,
    idx: number,
    patch: Partial<LayoutElement>,
  ) => {
    setScreenLayouts((prev) => {
      const list = [...(prev[groupKey] ?? [])];
      list[idx] = { ...list[idx], ...patch };
      return { ...prev, [groupKey]: list };
    });
  };

  if (overviewQuery.isLoading) return <LoadingState />;
  if (overviewQuery.isError)
    return <ErrorState onRetry={() => overviewQuery.refetch()} />;

  const overview = overviewQuery.data!;
  const currentGroupItems = screenLayouts[selectedGroup] ?? [];

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-start justify-between gap-4">
        <div>
          <h1 className="flex items-center gap-2 text-2xl font-bold">
            <Smartphone className="h-6 w-6 text-primary" />
            {isAr ? 'التحكم المركزي في تطبيق الموبايل' : 'Mobile App Management'}
          </h1>
          <p className="mt-1 text-sm text-muted-foreground">
            {isAr
              ? 'إدارة عناصر الواجهة، مواضع الأزرار، الصفحات، الألوان، حدود الوسائط، ومفاتيح الإيقاف الطارئ مع دعم المسودات والنشر والتراجع.'
              : 'Control UI elements, screen layouts, pages, theme tokens, media limits, and emergency switches with Draft, Publish, and Rollback.'}
          </p>
        </div>

        <div className="flex flex-wrap items-center gap-2">
          {overview.published && (
            <StatusBadge status={`Live v${overview.published.version}`} />
          )}
          {overview.draft && (
            <StatusBadge status={`Draft v${overview.draft.version}`} />
          )}
          {canUpdate && (
            <Button
              variant="outline"
              onClick={() => saveDraftMut.mutate()}
              disabled={saveDraftMut.isPending}
            >
              <Save className="h-4 w-4" />
              {isAr ? 'حفظ كمسودة' : 'Save Draft'}
            </Button>
          )}
          {canPublish && (
            <Button
              onClick={() => setPublishConfirm(true)}
              disabled={publishMut.isPending}
            >
              <Send className="h-4 w-4" />
              {isAr ? 'نشر للتطبيق' : 'Publish Live'}
            </Button>
          )}
        </div>
      </div>

      {feedback && (
        <div className="flex items-center gap-2 rounded-lg border border-emerald-500/30 bg-emerald-500/10 px-4 py-3 text-sm text-emerald-700 dark:text-emerald-300">
          <CheckCircle2 className="h-4 w-4 shrink-0" />
          <span>{feedback}</span>
        </div>
      )}

      {/* Version Compatibility Bar */}
      <Card className="p-4">
        <div className="grid gap-3 md:grid-cols-3">
          <div>
            <label className="mb-1 block text-xs font-semibold text-muted-foreground">
              {isAr ? 'أقل إصدار تطبيق متوافق (Min Semver)' : 'Min Compatible App Version'}
            </label>
            <Input
              value={minAppVersion}
              onChange={(e) => setMinAppVersion(e.target.value)}
              placeholder="1.0.0"
            />
          </div>
          <div>
            <label className="mb-1 block text-xs font-semibold text-muted-foreground">
              {isAr ? 'أعلى إصدار متوافق (اختياري)' : 'Max Compatible App Version (Optional)'}
            </label>
            <Input
              value={maxAppVersion}
              onChange={(e) => setMaxAppVersion(e.target.value)}
              placeholder="2.9.9"
            />
          </div>
          <div>
            <label className="mb-1 block text-xs font-semibold text-muted-foreground">
              {isAr ? 'ملاحظة التغيير (Change Note)' : 'Change Note'}
            </label>
            <Input
              value={changeNote}
              onChange={(e) => setChangeNote(e.target.value)}
              placeholder={isAr ? 'وصف موجز للتعديل...' : 'Describe what changed...'}
            />
          </div>
        </div>
      </Card>

      {/* Tabs */}
      <div className="flex flex-wrap gap-2 border-b pb-2">
        {[
          { id: 'layouts', icon: Sliders, ar: 'عناصر الواجهة والأزرار', en: 'Screen Layouts & Buttons' },
          { id: 'pages', icon: Smartphone, ar: 'التحكم في الصفحات', en: 'Pages Control' },
          { id: 'theme', icon: Palette, ar: 'الألوان والنصوص', en: 'Theme & Texts' },
          { id: 'limits', icon: ShieldAlert, ar: 'حدود الوسائط والطوارئ', en: 'Media Limits & Emergency' },
          { id: 'history', icon: History, ar: 'سجل الإصدارات والتراجع', en: 'Version History & Rollback' },
        ].map((t) => {
          const Icon = t.icon;
          const active = tab === t.id;
          return (
            <button
              key={t.id}
              type="button"
              onClick={() => setTab(t.id as any)}
              className={`flex items-center gap-2 rounded-lg px-3 py-2 text-sm font-medium transition ${
                active
                  ? 'bg-primary text-primary-foreground'
                  : 'text-muted-foreground hover:bg-muted hover:text-foreground'
              }`}
            >
              <Icon className="h-4 w-4" />
              {isAr ? t.ar : t.en}
            </button>
          );
        })}
      </div>

      {/* TAB 1: Screen Layouts */}
      {tab === 'layouts' && (
        <div className="grid gap-4 lg:grid-cols-4">
          <Card className="space-y-1 p-3">
            <p className="px-2 pb-1 text-xs font-semibold text-muted-foreground">
              {isAr ? 'مناطق التطبيق المحددة' : 'Structured Screen Regions'}
            </p>
            {LAYOUT_GROUPS.map((g) => (
              <button
                key={g.key}
                type="button"
                onClick={() => setSelectedGroup(g.key)}
                className={`flex w-full items-center justify-between rounded-lg px-3 py-2 text-start text-sm font-medium ${
                  selectedGroup === g.key
                    ? 'bg-primary text-primary-foreground'
                    : 'hover:bg-muted'
                }`}
              >
                <span>{isAr ? g.labelAr : g.labelEn}</span>
                <span className="text-xs opacity-75">
                  {(screenLayouts[g.key] ?? []).length}
                </span>
              </button>
            ))}
          </Card>

          <Card className="space-y-3 p-4 lg:col-span-3">
            <h2 className="text-base font-bold">
              {isAr
                ? LAYOUT_GROUPS.find((g) => g.key === selectedGroup)?.labelAr
                : LAYOUT_GROUPS.find((g) => g.key === selectedGroup)?.labelEn}
            </h2>
            <div className="space-y-3">
              {currentGroupItems.map((item, idx) => (
                <div
                  key={item.key}
                  className="grid items-center gap-3 rounded-xl border p-3 md:grid-cols-12"
                >
                  <div className="flex items-center gap-1 md:col-span-1">
                    <Button
                      size="sm"
                      variant="outline"
                      onClick={() => moveLayoutItem(selectedGroup, idx, -1)}
                      disabled={idx === 0}
                    >
                      <ArrowUp className="h-3.5 w-3.5" />
                    </Button>
                    <Button
                      size="sm"
                      variant="outline"
                      onClick={() => moveLayoutItem(selectedGroup, idx, 1)}
                      disabled={idx === currentGroupItems.length - 1}
                    >
                      <ArrowDown className="h-3.5 w-3.5" />
                    </Button>
                  </div>
                  <div className="md:col-span-3">
                    <p className="text-xs font-mono text-muted-foreground">{item.key}</p>
                    <Input
                      value={item.labelAr}
                      onChange={(e) =>
                        updateLayoutItem(selectedGroup, idx, { labelAr: e.target.value })
                      }
                      placeholder="AR Label"
                      className="mt-1"
                    />
                  </div>
                  <div className="md:col-span-3">
                    <p className="text-xs text-muted-foreground">EN Label</p>
                    <Input
                      value={item.labelEn}
                      onChange={(e) =>
                        updateLayoutItem(selectedGroup, idx, { labelEn: e.target.value })
                      }
                      placeholder="EN Label"
                      className="mt-1"
                    />
                  </div>
                  <div className="md:col-span-2">
                    <p className="text-xs text-muted-foreground">
                      {isAr ? 'الجمهور' : 'Audience'}
                    </p>
                    <Select
                      value={item.audience}
                      onChange={(e) =>
                        updateLayoutItem(selectedGroup, idx, {
                          audience: e.target.value as Audience,
                        })
                      }
                      className="mt-1"
                    >
                      <option value="all">All</option>
                      <option value="guest">Guest</option>
                      <option value="buyer">Buyer</option>
                      <option value="seller">Seller</option>
                      <option value="verified_seller">Verified Seller</option>
                    </Select>
                  </div>
                  <div className="flex items-center justify-end gap-2 md:col-span-3">
                    <Button
                      size="sm"
                      variant={item.visible ? 'primary' : 'outline'}
                      onClick={() =>
                        updateLayoutItem(selectedGroup, idx, { visible: !item.visible })
                      }
                    >
                      {item.visible ? <Eye className="h-3.5 w-3.5" /> : <EyeOff className="h-3.5 w-3.5" />}
                      {item.visible ? (isAr ? 'ظاهر' : 'Visible') : (isAr ? 'مخفي' : 'Hidden')}
                    </Button>
                    <Button
                      size="sm"
                      variant={item.enabled ? 'outline' : 'destructive'}
                      onClick={() =>
                        updateLayoutItem(selectedGroup, idx, { enabled: !item.enabled })
                      }
                    >
                      {item.enabled ? (isAr ? 'مفعل' : 'Enabled') : (isAr ? 'معطل' : 'Disabled')}
                    </Button>
                  </div>
                </div>
              ))}
            </div>
          </Card>
        </div>
      )}

      {/* TAB 2: Pages Control */}
      {tab === 'pages' && (
        <Card className="overflow-x-auto p-4">
          <table className="w-full text-sm">
            <thead>
              <tr className="border-b text-start text-xs text-muted-foreground">
                <th className="p-2">{isAr ? 'المسار' : 'Route'}</th>
                <th className="p-2">{isAr ? 'العنوان (AR)' : 'Title (AR)'}</th>
                <th className="p-2">{isAr ? 'العنوان (EN)' : 'Title (EN)'}</th>
                <th className="p-2">{isAr ? 'الوصول' : 'Access Mode'}</th>
                <th className="p-2">{isAr ? 'الجمهور' : 'Audience'}</th>
                <th className="p-2">{isAr ? 'افتراضية' : 'Default'}</th>
                <th className="p-2">{isAr ? 'الحالة' : 'Status'}</th>
              </tr>
            </thead>
            <tbody>
              {pagesConfig.map((p, idx) => (
                <tr key={p.id} className="border-b">
                  <td className="p-2 font-mono text-xs">{p.route}</td>
                  <td className="p-2">
                    <Input
                      value={p.titleAr}
                      onChange={(e) => {
                        const next = [...pagesConfig];
                        next[idx] = { ...p, titleAr: e.target.value };
                        setPagesConfig(next);
                      }}
                    />
                  </td>
                  <td className="p-2">
                    <Input
                      value={p.titleEn}
                      onChange={(e) => {
                        const next = [...pagesConfig];
                        next[idx] = { ...p, titleEn: e.target.value };
                        setPagesConfig(next);
                      }}
                    />
                  </td>
                  <td className="p-2">
                    <Select
                      value={p.accessMode}
                      onChange={(e) => {
                        const next = [...pagesConfig];
                        next[idx] = { ...p, accessMode: e.target.value as any };
                        setPagesConfig(next);
                      }}
                    >
                      <option value="public">Public</option>
                      <option value="authenticated">Authenticated</option>
                      <option value="buyer_only">Buyer Only</option>
                      <option value="seller_only">Seller Only</option>
                    </Select>
                  </td>
                  <td className="p-2">
                    <Select
                      value={p.audience}
                      onChange={(e) => {
                        const next = [...pagesConfig];
                        next[idx] = { ...p, audience: e.target.value as Audience };
                        setPagesConfig(next);
                      }}
                    >
                      <option value="all">All</option>
                      <option value="buyer">Buyer</option>
                      <option value="seller">Seller</option>
                      <option value="verified_seller">Verified Seller</option>
                    </Select>
                  </td>
                  <td className="p-2">
                    <input
                      type="radio"
                      name="defaultPage"
                      checked={p.isDefault}
                      onChange={() =>
                        setPagesConfig(
                          pagesConfig.map((item, i) => ({ ...item, isDefault: i === idx })),
                        )
                      }
                    />
                  </td>
                  <td className="p-2">
                    <Button
                      size="sm"
                      variant={p.enabled ? 'primary' : 'outline'}
                      onClick={() => {
                        const next = [...pagesConfig];
                        next[idx] = { ...p, enabled: !p.enabled };
                        setPagesConfig(next);
                      }}
                    >
                      {p.enabled ? (isAr ? 'مفعلة' : 'Active') : (isAr ? 'موقوفة' : 'Off')}
                    </Button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </Card>
      )}

      {/* TAB 3: Theme & Texts */}
      {tab === 'theme' && (
        <div className="grid gap-4 lg:grid-cols-2">
          <Card className="space-y-4 p-4">
            <h2 className="font-bold">{isAr ? 'ألوان التطبيق' : 'App Theme Tokens'}</h2>
            {Object.entries(themeTokens).map(([key, value]) => (
              <div key={key} className="flex items-center justify-between gap-3">
                <span className="text-sm font-medium">{key}</span>
                <div className="flex items-center gap-2">
                  <input
                    type="color"
                    value={value || '#1E40AF'}
                    onChange={(e) =>
                      setThemeTokens((prev) => ({ ...prev, [key]: e.target.value }))
                    }
                    className="h-9 w-12 cursor-pointer rounded border"
                  />
                  <Input
                    value={value}
                    onChange={(e) =>
                      setThemeTokens((prev) => ({ ...prev, [key]: e.target.value }))
                    }
                    className="w-32 font-mono text-xs"
                  />
                </div>
              </div>
            ))}
          </Card>

          <Card className="space-y-3 p-4">
            <h2 className="font-bold">{isAr ? 'النصوص والرسائل' : 'Dynamic Texts & Messages'}</h2>
            {Object.entries(textsConfig).map(([key, value]) => (
              <div key={key}>
                <label className="mb-1 block text-xs font-semibold text-muted-foreground">
                  {key}
                </label>
                <Input
                  value={value}
                  onChange={(e) =>
                    setTextsConfig((prev) => ({ ...prev, [key]: e.target.value }))
                  }
                />
              </div>
            ))}
          </Card>
        </div>
      )}

      {/* TAB 4: Media Limits & Emergency Switches */}
      {tab === 'limits' && (
        <div className="grid gap-4 lg:grid-cols-2">
          <Card className="space-y-3 p-4">
            <h2 className="font-bold">
              {isAr ? 'حدود الوسائط والإعلانات' : 'Media & Listing Limits'}
            </h2>
            {[
              { k: 'maxImagesPerListing', ar: 'أقصى عدد صور للإعلان', en: 'Max Images / Listing' },
              { k: 'maxImageSizeMb', ar: 'أقصى حجم للصورة (MB)', en: 'Max Image Size (MB)' },
              { k: 'maxVideosPerListing', ar: 'أقصى عدد فيديوهات', en: 'Max Videos / Listing' },
              { k: 'maxVideoSizeMb', ar: 'أقصى حجم للفيديو (MB)', en: 'Max Video Size (MB)' },
              { k: 'maxVideoDurationSec', ar: 'أقصى مدة فيديو (ثانية)', en: 'Max Video Duration (sec)' },
              { k: 'maxListingsPerSeller', ar: 'الحد الأقصى للإعلانات لكل بائع', en: 'Max Listings / Seller' },
            ].map((f) => (
              <div key={f.k} className="flex items-center justify-between gap-4">
                <span className="text-sm">{isAr ? f.ar : f.en}</span>
                <Input
                  type="number"
                  value={mediaLimits[f.k] ?? 0}
                  onChange={(e) =>
                    setMediaLimits((prev) => ({
                      ...prev,
                      [f.k]: Number(e.target.value),
                    }))
                  }
                  className="w-28"
                />
              </div>
            ))}
          </Card>

          <Card className="space-y-4 border-rose-500/30 p-4">
            <h2 className="flex items-center gap-2 font-bold text-rose-600 dark:text-rose-400">
              <AlertTriangle className="h-5 w-5" />
              {isAr ? 'مفاتيح الإيقاف الطارئ (تُفرض في Backend فوراً)' : 'Emergency Disable Switches (Backend Enforced)'}
            </h2>
            {[
              { k: 'maintenanceMode', ar: 'وضع الصيانة الشامل', en: 'Global Maintenance Mode' },
              { k: 'disableListingCreation', ar: 'إيقاف إضافة الإعلانات مؤقتاً', en: 'Disable Listing Creation' },
              { k: 'disableChat', ar: 'إيقاف المحادثات مؤقتاً', en: 'Disable In-App Chat' },
              { k: 'disableVideoUpload', ar: 'إيقاف رفع الفيديوهات', en: 'Disable Video Uploads' },
            ].map((sw) => (
              <label
                key={sw.k}
                className="flex cursor-pointer items-center justify-between rounded-lg border p-3"
              >
                <span className="text-sm font-medium">{isAr ? sw.ar : sw.en}</span>
                <input
                  type="checkbox"
                  checked={Boolean(emergencySwitches[sw.k])}
                  onChange={(e) =>
                    setEmergencySwitches((prev) => ({
                      ...prev,
                      [sw.k]: e.target.checked,
                    }))
                  }
                  className="h-4 w-4 accent-rose-600"
                />
              </label>
            ))}
          </Card>
        </div>
      )}

      {/* TAB 5: Version History & Rollback */}
      {tab === 'history' && (
        <Card className="overflow-x-auto p-4">
          <table className="w-full text-sm">
            <thead>
              <tr className="border-b text-start text-xs text-muted-foreground">
                <th className="p-2">{isAr ? 'الإصدار' : 'Version'}</th>
                <th className="p-2">{isAr ? 'الحالة' : 'Status'}</th>
                <th className="p-2">{isAr ? 'توافق التطبيق' : 'App Compatibility'}</th>
                <th className="p-2">{isAr ? 'ملاحظة التغيير' : 'Change Note'}</th>
                <th className="p-2">{isAr ? 'تاريخ النشر' : 'Published At'}</th>
                <th className="p-2">{isAr ? 'إجراء' : 'Action'}</th>
              </tr>
            </thead>
            <tbody>
              {overview.history.map((h) => (
                <tr key={h.id} className="border-b">
                  <td className="p-2 font-bold">v{h.version}</td>
                  <td className="p-2">
                    <StatusBadge status={h.status} />
                  </td>
                  <td className="p-2 font-mono text-xs">
                    {h.minAppVersion} {h.maxAppVersion ? `→ ${h.maxAppVersion}` : '+'}
                  </td>
                  <td className="p-2">{h.changeNote || '—'}</td>
                  <td className="p-2 text-xs text-muted-foreground">
                    {h.publishedAt ? new Date(h.publishedAt).toLocaleString() : '—'}
                  </td>
                  <td className="p-2">
                    {canRollback && h.status !== 'PUBLISHED' && (
                      <Button
                        size="sm"
                        variant="outline"
                        onClick={() => setRollbackTarget(h.version)}
                      >
                        <RotateCcw className="h-3.5 w-3.5" />
                        {isAr ? 'تراجع لهذا الإصدار' : 'Rollback'}
                      </Button>
                    )}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </Card>
      )}

      <ConfirmDialog
        open={publishConfirm}
        title={isAr ? 'تأكيد نشر إعدادات التطبيق' : 'Confirm Live Publish'}
        description={
          isAr
            ? 'سيتم تفعيل هذه الإعدادات فوراً لجميع مستخدمي تطبيق Flutter المتوافقين مع الإصدار المحدد.'
            : 'These settings will become live immediately for all compatible Flutter clients.'
        }
        requireReason
        onClose={() => setPublishConfirm(false)}
        onConfirm={(reason) => publishMut.mutate(reason || 'Live publish')}
        loading={publishMut.isPending}
      />

      <ConfirmDialog
        open={rollbackTarget !== null}
        title={isAr ? `تأكيد التراجع إلى الإصدار v${rollbackTarget}` : `Rollback to v${rollbackTarget}`}
        description={
          isAr
            ? 'سيتم استرجاع الإعدادات السابقة كإصدار حي جديد مع تسجيل العملية في سجل التدقيق.'
            : 'This will restore the selected snapshot as the new live version and record an audit log entry.'
        }
        requireReason
        destructive
        onClose={() => setRollbackTarget(null)}
        onConfirm={(reason) =>
          rollbackTarget !== null &&
          rollbackMut.mutate({ version: rollbackTarget, reason: reason || 'Rollback' })
        }
        loading={rollbackMut.isPending}
      />
    </div>
  );
}
