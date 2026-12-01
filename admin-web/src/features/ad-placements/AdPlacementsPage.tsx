import React, { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  CheckCircle2,
  Eye,
  LayoutGrid,
  Megaphone,
  Pause,
  Play,
  Plus,
  Save,
  ShieldCheck,
  SlidersHorizontal,
} from 'lucide-react';
import { apiClient } from '../../core/api/client';
import { useAuth } from '../../core/auth/AuthContext';
import { useI18n } from '../../core/i18n/I18nContext';
import {
  Button,
  Card,
  ErrorState,
  Input,
  LoadingState,
  Modal,
  Select,
  StatusBadge,
} from '../../components/ui';

interface AdPlacement {
  id: string;
  slotKey: string;
  nameAr: string;
  nameEn: string;
  screenKey: string;
  isActive: boolean;
  mode: 'ORGANIC' | 'PROMOTED' | 'MIXED';
  allowOrganic: boolean;
  allowPromoted: boolean;
  prioritizeFeatured: boolean;
  allowedCategories: string[];
  maxItems: number;
  sortOrder: number;
  sortMethod: string;
  targetAudience: string;
  maxImpressions: number | null;
  frequencyCapPerUser: number | null;
  _count?: { promotionalAds: number };
}

interface PromotionalAd {
  id: string;
  placementId: string;
  titleAr: string;
  titleEn: string;
  subtitleAr: string | null;
  subtitleEn: string | null;
  imageUrl: string | null;
  actionUrl: string | null;
  targetAudience: string;
  priority: number;
  status: 'DRAFT' | 'ACTIVE' | 'PAUSED' | 'ENDED';
  impressionsCount: number;
  clicksCount: number;
  placement?: { slotKey: string; nameAr: string; nameEn: string };
}

interface RankingRule {
  pinnedWeight: number;
  featuredWeight: number;
  recencyWeight: number;
  priorityWeight: number;
  categoryAffinityWeight: number;
  geoProximityWeight: number;
  userActivityWeight: number;
}

export function AdPlacementsPage() {
  const { locale } = useI18n();
  const { hasPermission } = useAuth();
  const qc = useQueryClient();
  const isAr = locale === 'ar';

  const canManage = hasPermission('ad_placements.manage');
  const canPublish = hasPermission('ad_placements.publish');

  const [tab, setTab] = useState<'placements' | 'promotional' | 'ranking'>('placements');
  const [editing, setEditing] = useState<AdPlacement | null>(null);
  const [previewSlot, setPreviewSlot] = useState<AdPlacement | null>(null);
  const [createPromoOpen, setCreatePromoOpen] = useState(false);
  const [promoForm, setPromoForm] = useState({
    placementId: '',
    titleAr: '',
    titleEn: '',
    subtitleAr: '',
    subtitleEn: '',
    imageUrl: '',
    actionUrl: '',
    priority: 10,
  });
  const [rankingForm, setRankingForm] = useState<RankingRule>({
    pinnedWeight: 100,
    featuredWeight: 60,
    recencyWeight: 40,
    priorityWeight: 30,
    categoryAffinityWeight: 20,
    geoProximityWeight: 25,
    userActivityWeight: 15,
  });
  const [feedback, setFeedback] = useState<string | null>(null);

  const placementsQ = useQuery({
    queryKey: ['admin-ad-placements'],
    queryFn: ({ signal }) =>
      apiClient.get<AdPlacement[]>('/admin/ad-placements', undefined, { signal }),
  });

  const promosQ = useQuery({
    queryKey: ['admin-promotional-ads'],
    queryFn: ({ signal }) =>
      apiClient.get<PromotionalAd[]>('/admin/ad-placements/promotional', undefined, { signal }),
  });

  const rankingQ = useQuery({
    queryKey: ['admin-ranking-rules'],
    queryFn: ({ signal }) =>
      apiClient.get<RankingRule>('/admin/ad-placements/ranking-rules', undefined, { signal }),
  });

  useEffect(() => {
    if (rankingQ.data) setRankingForm(rankingQ.data);
  }, [rankingQ.data]);

  const savePlacementMut = useMutation({
    mutationFn: (p: AdPlacement) => apiClient.post('/admin/ad-placements', p),
    onSuccess: () => {
      setEditing(null);
      setFeedback(isAr ? 'تم حفظ إعدادات موضع الإعلان.' : 'Ad placement saved.');
      qc.invalidateQueries({ queryKey: ['admin-ad-placements'] });
    },
  });

  const createPromoMut = useMutation({
    mutationFn: () =>
      apiClient.post('/admin/ad-placements/promotional', {
        ...promoForm,
        priority: Number(promoForm.priority),
      }),
    onSuccess: () => {
      setCreatePromoOpen(false);
      setFeedback(isAr ? 'تم إنشاء الإعلان الترويجي بنجاح.' : 'Promotional ad created.');
      qc.invalidateQueries({ queryKey: ['admin-promotional-ads'] });
    },
  });

  const togglePromoMut = useMutation({
    mutationFn: ({ id, status }: { id: string; status: string }) =>
      apiClient.patch(`/admin/ad-placements/promotional/${id}/status`, { status }),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['admin-promotional-ads'] }),
  });

  const saveRankingMut = useMutation({
    mutationFn: () =>
      apiClient.put('/admin/ad-placements/ranking-rules', {
        ...rankingForm,
        reason: 'Updated fair ranking engine weights',
      }),
    onSuccess: () => {
      setFeedback(isAr ? 'تم تحديث أوزان محرك الترتيب.' : 'Ranking weights updated.');
      qc.invalidateQueries({ queryKey: ['admin-ranking-rules'] });
    },
  });

  if (placementsQ.isLoading) return <LoadingState />;
  if (placementsQ.isError) return <ErrorState onRetry={() => placementsQ.refetch()} />;

  const placements = placementsQ.data ?? [];
  const promos = promosQ.data ?? [];

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-start justify-between gap-4">
        <div>
          <h1 className="flex items-center gap-2 text-2xl font-bold">
            <Megaphone className="h-6 w-6 text-primary" />
            {isAr ? 'إدارة مواضع الإعلانات ومحرك الترتيب' : 'Advertisement Placement Manager'}
          </h1>
          <p className="mt-1 text-sm text-muted-foreground">
            {isAr
              ? 'تحكم في أماكن ظهور الإعلانات، الإعلانات الترويجية المنفصلة عن إعلانات البائعين، ومحرك الترتيب العادل.'
              : 'Manage app ad placements, platform-owned promotional ads (isolated from seller listings), and fair ranking weights.'}
          </p>
        </div>
        {canManage && tab === 'promotional' && (
          <Button
            onClick={() => {
              setPromoForm((f) => ({ ...f, placementId: placements[0]?.id ?? '' }));
              setCreatePromoOpen(true);
            }}
          >
            <Plus className="h-4 w-4" />
            {isAr ? 'إعلان ترويجي جديد' : 'New Promotional Ad'}
          </Button>
        )}
      </div>

      {feedback && (
        <div className="flex items-center gap-2 rounded-lg border border-emerald-500/30 bg-emerald-500/10 px-4 py-3 text-sm text-emerald-700 dark:text-emerald-300">
          <CheckCircle2 className="h-4 w-4" />
          <span>{feedback}</span>
        </div>
      )}

      <div className="flex flex-wrap gap-2 border-b pb-2">
        {[
          { id: 'placements', icon: LayoutGrid, ar: 'مواضع الإعلانات', en: 'Ad Placements' },
          { id: 'promotional', icon: Megaphone, ar: 'الإعلانات الترويجية للمنصة', en: 'Platform Promotional Ads' },
          { id: 'ranking', icon: SlidersHorizontal, ar: 'محرك الترتيب (Ranking)', en: 'Ranking Engine' },
        ].map((item) => {
          const Icon = item.icon;
          return (
            <button
              key={item.id}
              type="button"
              onClick={() => setTab(item.id as any)}
              className={`flex items-center gap-2 rounded-lg px-3 py-2 text-sm font-medium transition ${
                tab === item.id
                  ? 'bg-primary text-primary-foreground'
                  : 'text-muted-foreground hover:bg-muted'
              }`}
            >
              <Icon className="h-4 w-4" />
              {isAr ? item.ar : item.en}
            </button>
          );
        })}
      </div>

      {tab === 'placements' && (
        <div className="grid gap-4 md:grid-cols-2 xl:grid-cols-3">
          {placements.map((p) => (
            <Card key={p.id} className="flex flex-col justify-between space-y-3 p-4">
              <div>
                <div className="flex items-center justify-between gap-2">
                  <span className="font-mono text-xs text-muted-foreground">{p.slotKey}</span>
                  <StatusBadge status={p.isActive ? 'active' : 'inactive'} />
                </div>
                <h3 className="mt-1 text-base font-bold">{isAr ? p.nameAr : p.nameEn}</h3>
                <div className="mt-3 grid grid-cols-2 gap-2 text-xs text-muted-foreground">
                  <span>{isAr ? 'النمط:' : 'Mode:'} <b>{p.mode}</b></span>
                  <span>{isAr ? 'الحد الأقصى:' : 'Max:'} <b>{p.maxItems}</b></span>
                  <span>{isAr ? 'الترتيب:' : 'Sort:'} <b>{p.sortMethod}</b></span>
                  <span>{isAr ? 'الجمهور:' : 'Audience:'} <b>{p.targetAudience}</b></span>
                </div>
              </div>
              <div className="flex items-center justify-end gap-2 border-t pt-3">
                <Button size="sm" variant="outline" onClick={() => setPreviewSlot(p)}>
                  <Eye className="h-3.5 w-3.5" />
                  {isAr ? 'معاينة' : 'Preview'}
                </Button>
                {canManage && (
                  <Button size="sm" onClick={() => setEditing(p)}>
                    {isAr ? 'تخصيص' : 'Configure'}
                  </Button>
                )}
              </div>
            </Card>
          ))}
        </div>
      )}

      {tab === 'promotional' && (
        <Card className="overflow-x-auto p-4">
          <table className="w-full text-sm">
            <thead>
              <tr className="border-b text-start text-xs text-muted-foreground">
                <th className="p-2">{isAr ? 'العنوان' : 'Title'}</th>
                <th className="p-2">{isAr ? 'الموضع' : 'Placement'}</th>
                <th className="p-2">{isAr ? 'الأولوية' : 'Priority'}</th>
                <th className="p-2">{isAr ? 'الظهور / النقرات' : 'Impressions / Clicks'}</th>
                <th className="p-2">{isAr ? 'الحالة' : 'Status'}</th>
                <th className="p-2">{isAr ? 'إجراء' : 'Action'}</th>
              </tr>
            </thead>
            <tbody>
              {promos.map((ad) => (
                <tr key={ad.id} className="border-b">
                  <td className="p-2 font-medium">{isAr ? ad.titleAr : ad.titleEn}</td>
                  <td className="p-2 font-mono text-xs">{ad.placement?.slotKey ?? ad.placementId}</td>
                  <td className="p-2">{ad.priority}</td>
                  <td className="p-2 text-xs">
                    {ad.impressionsCount} / {ad.clicksCount}
                  </td>
                  <td className="p-2">
                    <StatusBadge status={ad.status} />
                  </td>
                  <td className="p-2">
                    {canPublish && (
                      <Button
                        size="sm"
                        variant="outline"
                        onClick={() =>
                          togglePromoMut.mutate({
                            id: ad.id,
                            status: ad.status === 'ACTIVE' ? 'PAUSED' : 'ACTIVE',
                          })
                        }
                      >
                        {ad.status === 'ACTIVE' ? <Pause className="h-3.5 w-3.5" /> : <Play className="h-3.5 w-3.5" />}
                        {ad.status === 'ACTIVE' ? (isAr ? 'إيقاف' : 'Pause') : (isAr ? 'تفعيل' : 'Activate')}
                      </Button>
                    )}
                  </td>
                </tr>
              ))}
              {promos.length === 0 && (
                <tr>
                  <td colSpan={6} className="p-6 text-center text-muted-foreground">
                    {isAr ? 'لا توجد إعلانات ترويجية بعد.' : 'No platform promotional ads yet.'}
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </Card>
      )}

      {tab === 'ranking' && (
        <Card className="max-w-2xl space-y-4 p-5">
          <div className="flex items-start gap-2 rounded-lg border border-blue-500/30 bg-blue-500/10 p-3 text-xs text-blue-700 dark:text-blue-300">
            <ShieldCheck className="h-4 w-4 shrink-0" />
            <span>
              {isAr
                ? 'ضمان الأمان: أوزان الترتيب تُطبَّق فقط على الإعلانات المعتمدة والمنشورة ولا يمكنها أبداً تجاوز قواعد المراجعة أو إظهار إعلان مرفوض أو موقوف.'
                : 'Safety Guarantee: Ranking weights apply strictly to APPROVED & PUBLISHED listings and can never bypass moderation rules.'}
            </span>
          </div>

          {[
            { k: 'pinnedWeight', ar: 'وزن الإعلانات المثبتة (Pinned)', en: 'Pinned Listings Weight' },
            { k: 'featuredWeight', ar: 'وزن الإعلانات المميزة (Featured)', en: 'Featured Listings Weight' },
            { k: 'recencyWeight', ar: 'وزن حداثة النشر (Recency)', en: 'Recency Weight' },
            { k: 'priorityWeight', ar: 'وزن الأولوية الإدارية (Priority)', en: 'Priority Score Weight' },
            { k: 'categoryAffinityWeight', ar: 'وزن القسم (Category)', en: 'Category Affinity Weight' },
            { k: 'geoProximityWeight', ar: 'وزن الموقع الجغرافي (Geo)', en: 'Geo Proximity Weight' },
            { k: 'userActivityWeight', ar: 'وزن نشاط المستخدم (Activity)', en: 'User Activity Weight' },
          ].map((item) => (
            <div key={item.k} className="flex items-center justify-between gap-4">
              <span className="text-sm font-medium">{isAr ? item.ar : item.en}</span>
              <Input
                type="number"
                className="w-28"
                value={(rankingForm as any)[item.k] ?? 0}
                onChange={(e) =>
                  setRankingForm((prev) => ({ ...prev, [item.k]: Number(e.target.value) }))
                }
              />
            </div>
          ))}

          {canManage && (
            <div className="pt-2">
              <Button onClick={() => saveRankingMut.mutate()} disabled={saveRankingMut.isPending}>
                <Save className="h-4 w-4" />
                {isAr ? 'حفظ قواعد الترتيب' : 'Save Ranking Rules'}
              </Button>
            </div>
          )}
        </Card>
      )}

      {/* Placement Editor Modal */}
      <Modal
        open={Boolean(editing)}
        onClose={() => setEditing(null)}
        title={editing ? `${isAr ? 'تعديل الموضع:' : 'Configure Placement:'} ${editing.slotKey}` : ''}
      >
        {editing && (
          <div className="space-y-3">
            <div className="grid gap-3 sm:grid-cols-2">
              <div>
                <label className="text-xs text-muted-foreground">Mode</label>
                <Select
                  value={editing.mode}
                  onChange={(e) => setEditing({ ...editing, mode: e.target.value as any })}
                >
                  <option value="ORGANIC">Organic Only</option>
                  <option value="PROMOTED">Promoted Only</option>
                  <option value="MIXED">Mixed</option>
                </Select>
              </div>
              <div>
                <label className="text-xs text-muted-foreground">Max Items</label>
                <Input
                  type="number"
                  value={editing.maxItems}
                  onChange={(e) => setEditing({ ...editing, maxItems: Number(e.target.value) })}
                />
              </div>
              <div>
                <label className="text-xs text-muted-foreground">Sort Method</label>
                <Select
                  value={editing.sortMethod}
                  onChange={(e) => setEditing({ ...editing, sortMethod: e.target.value })}
                >
                  <option value="RANKED">Ranked Engine</option>
                  <option value="NEWEST">Newest First</option>
                  <option value="FEATURED_FIRST">Featured First</option>
                </Select>
              </div>
              <div>
                <label className="text-xs text-muted-foreground">Frequency Cap / User</label>
                <Input
                  type="number"
                  value={editing.frequencyCapPerUser ?? ''}
                  onChange={(e) =>
                    setEditing({
                      ...editing,
                      frequencyCapPerUser: e.target.value ? Number(e.target.value) : null,
                    })
                  }
                />
              </div>
            </div>
            <div className="flex flex-wrap gap-4 pt-2 text-sm">
              <label className="flex items-center gap-2">
                <input
                  type="checkbox"
                  checked={editing.isActive}
                  onChange={(e) => setEditing({ ...editing, isActive: e.target.checked })}
                />
                {isAr ? 'مفعل' : 'Active'}
              </label>
              <label className="flex items-center gap-2">
                <input
                  type="checkbox"
                  checked={editing.allowOrganic}
                  onChange={(e) => setEditing({ ...editing, allowOrganic: e.target.checked })}
                />
                {isAr ? 'سماح بالإعلانات العادية' : 'Allow Organic'}
              </label>
              <label className="flex items-center gap-2">
                <input
                  type="checkbox"
                  checked={editing.allowPromoted}
                  onChange={(e) => setEditing({ ...editing, allowPromoted: e.target.checked })}
                />
                {isAr ? 'سماح بالممولة' : 'Allow Promoted'}
              </label>
            </div>
            <div className="flex justify-end gap-2 pt-3">
              <Button variant="outline" onClick={() => setEditing(null)}>
                {isAr ? 'إلغاء' : 'Cancel'}
              </Button>
              <Button onClick={() => savePlacementMut.mutate(editing)} disabled={savePlacementMut.isPending}>
                {isAr ? 'حفظ' : 'Save'}
              </Button>
            </div>
          </div>
        )}
      </Modal>

      {/* Preview Modal */}
      <Modal
        open={Boolean(previewSlot)}
        onClose={() => setPreviewSlot(null)}
        title={previewSlot ? `${isAr ? 'معاينة الموضع:' : 'Placement Preview:'} ${previewSlot.nameEn}` : ''}
      >
        {previewSlot && (
          <div className="mx-auto w-64 rounded-2xl border-4 border-slate-800 bg-slate-50 p-3 dark:bg-slate-900">
            <div className="rounded bg-primary/10 p-2 text-center text-xs font-bold text-primary">
              Screen: {previewSlot.screenKey}
            </div>
            <div className="my-3 rounded-lg border-2 border-dashed border-amber-500 bg-amber-500/10 p-4 text-center">
              <p className="text-xs font-bold">{isAr ? previewSlot.nameAr : previewSlot.nameEn}</p>
              <p className="mt-1 text-[11px] text-muted-foreground">
                Mode: {previewSlot.mode} · Max: {previewSlot.maxItems}
              </p>
            </div>
            <div className="h-16 rounded bg-muted/60" />
          </div>
        )}
      </Modal>

      {/* Create Promotional Ad Modal */}
      <Modal
        open={createPromoOpen}
        onClose={() => setCreatePromoOpen(false)}
        title={isAr ? 'إنشاء إعلان ترويجي للمنصة' : 'Create Platform Promotional Ad'}
      >
        <div className="space-y-3">
          <Select
            value={promoForm.placementId}
            onChange={(e) => setPromoForm({ ...promoForm, placementId: e.target.value })}
          >
            {placements.map((p) => (
              <option key={p.id} value={p.id}>
                {p.slotKey} — {isAr ? p.nameAr : p.nameEn}
              </option>
            ))}
          </Select>
          <Input
            placeholder="Title (AR)"
            value={promoForm.titleAr}
            onChange={(e) => setPromoForm({ ...promoForm, titleAr: e.target.value })}
          />
          <Input
            placeholder="Title (EN)"
            value={promoForm.titleEn}
            onChange={(e) => setPromoForm({ ...promoForm, titleEn: e.target.value })}
          />
          <Input
            placeholder="Image URL (https://...)"
            value={promoForm.imageUrl}
            onChange={(e) => setPromoForm({ ...promoForm, imageUrl: e.target.value })}
          />
          <Input
            placeholder="Action Route / URL (e.g. /real-estate)"
            value={promoForm.actionUrl}
            onChange={(e) => setPromoForm({ ...promoForm, actionUrl: e.target.value })}
          />
          <div className="flex justify-end gap-2 pt-2">
            <Button variant="outline" onClick={() => setCreatePromoOpen(false)}>
              {isAr ? 'إلغاء' : 'Cancel'}
            </Button>
            <Button
              onClick={() => createPromoMut.mutate()}
              disabled={!promoForm.titleAr || !promoForm.titleEn || createPromoMut.isPending}
            >
              {isAr ? 'إنشاء ونشر' : 'Create & Activate'}
            </Button>
          </div>
        </div>
      </Modal>
    </div>
  );
}
