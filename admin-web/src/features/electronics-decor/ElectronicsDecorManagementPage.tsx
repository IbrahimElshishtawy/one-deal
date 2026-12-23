import { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Link } from 'react-router-dom';
import { apiClient } from '../../core/api/client';
import { PermissionGate } from '../../core/auth/PermissionGate';
import { HomeLivingModerationPanel } from './HomeLivingModerationPanel';

interface QuickCategoryConfig {
  id: string;
  slug: string;
  titleAr: string;
  titleEn: string;
  icon: string;
  enabled: boolean;
  sortOrder: number;
}

interface HomeSectionConfig {
  id: string;
  type: 'banners' | 'todays_deals' | 'verified_stores' | 'latest_products';
  titleAr: string;
  titleEn: string;
  enabled: boolean;
  sortOrder: number;
  maxItems: number;
}

interface HeroBannerConfig {
  enabled: boolean;
  imageUrl: string;
  badgeAr: string;
  badgeEn: string;
  titleAr: string;
  titleEn: string;
  subtitleAr: string;
  subtitleEn: string;
}

interface StoreStoriesConfig {
  enabled: boolean;
  titleAr: string;
  titleEn: string;
  pinnedStoreIds: string[];
  hiddenStoreIds: string[];
  maxItems: number;
}

interface AdminStoreItem {
  id: string;
  displayName: string;
  slug: string;
  accountType: string;
  logoUrl: string | null;
  isVerified: boolean;
  listingsCount: number;
}

interface ElectronicsDecorConfig {
  version: number;
  sectionSlug: string;
  defaultCategorySlug: string;
  heroBanner: HeroBannerConfig;
  storeStories: StoreStoriesConfig;
  quickCategories: QuickCategoryConfig[];
  homeSections: HomeSectionConfig[];
  productPolicies: {
    allowUsedItems: boolean;
    requireWarrantyForNew: boolean;
    requireWarrantyForUsed: boolean;
    maxImages: number;
    minImages: number;
    requireBrandAndModel: boolean;
    autoApproveVerifiedSellers: boolean;
    requiredFieldsByCategory: Record<string, string[]>;
  };
  commercialSettings: {
    maxDiscountPercent: number;
    defaultShippingFeeEgp: number;
    freeShippingThresholdEgp: number;
    returnWindowDays: number;
    lowStockThreshold: number;
    commissionPercent: number;
    allowCod: boolean;
    allowBankTransfer: boolean;
  };
  featureFlags: {
    enableUsedMarketplace: boolean;
    enableFlashDeals: boolean;
    enableSellerChat: boolean;
    enableReturns: boolean;
    enableProductComparison: boolean;
    enableVerifiedStoresStrip: boolean;
  };
  updatedAt?: string;
}

interface OverviewData {
  totalProducts: number;
  activeProducts: number;
  pendingReviewProducts: number;
  outOfStockProducts: number;
  lowStockProducts: number;
  verifiedStores: number;
  recentOrdersCount: number;
  lowStockThreshold: number;
}

interface AuditEntry {
  id: string;
  actorId: string | null;
  action: string;
  createdAt: string;
  diffPayload?: Record<string, unknown> | null;
}

type TabKey = 'immersive' | 'home' | 'policies' | 'commercial' | 'features' | 'audit';

export function ElectronicsDecorManagementPage() {
  const queryClient = useQueryClient();
  const [activeTab, setActiveTab] = useState<TabKey>('immersive');
  const [draft, setDraft] = useState<ElectronicsDecorConfig | null>(null);
  const [saveMessage, setSaveMessage] = useState<string | null>(null);

  const overviewQuery = useQuery({
    queryKey: ['admin-electronics-decor-overview'],
    queryFn: () =>
      apiClient.get<OverviewData>(
        '/admin/marketplace/electronics-decor/overview',
      ),
  });

  const storesQuery = useQuery({
    queryKey: ['admin-electronics-decor-stores'],
    queryFn: () =>
      apiClient.get<AdminStoreItem[]>(
        '/admin/marketplace/electronics-decor/stores',
      ),
  });

  const configQuery = useQuery({
    queryKey: ['admin-electronics-decor-config'],
    queryFn: () =>
      apiClient.get<{
        config: ElectronicsDecorConfig;
        auditHistory: AuditEntry[];
      }>('/admin/marketplace/electronics-decor/config'),
  });

  useEffect(() => {
    if (configQuery.data?.config) {
      setDraft(structuredClone(configQuery.data.config));
    }
  }, [configQuery.data]);

  const saveMutation = useMutation({
    mutationFn: (payload: ElectronicsDecorConfig) =>
      apiClient.put<ElectronicsDecorConfig>(
        '/admin/marketplace/electronics-decor/config',
        payload,
      ),
    onSuccess: () => {
      setSaveMessage('Configuration saved & cache invalidated.');
      queryClient.invalidateQueries({
        queryKey: ['admin-electronics-decor-config'],
      });
      queryClient.invalidateQueries({
        queryKey: ['admin-electronics-decor-overview'],
      });
      setTimeout(() => setSaveMessage(null), 4000);
    },
  });

  const overview = overviewQuery.data;

  const moveItem = <T extends { sortOrder: number }>(
    list: T[],
    index: number,
    delta: number,
  ): T[] => {
    const target = index + delta;
    if (target < 0 || target >= list.length) return list;
    const copy = [...list];
    const [item] = copy.splice(index, 1);
    copy.splice(target, 0, item);
    return copy.map((el, i) => ({ ...el, sortOrder: i }));
  };

  return (
    <div className="space-y-6 p-6">
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold text-slate-900 dark:text-white">
            Marketplace Management — Electronics &amp; Home Decor
          </h1>
          <p className="text-sm text-slate-500 dark:text-slate-400">
            Centralized policies, home layout, commercial rules, and feature
            flags propagated live to Flutter Seller &amp; Buyer apps.
          </p>
        </div>
        <div className="flex flex-wrap items-center gap-2">
          <Link
            to="/categories"
            className="rounded-lg border border-slate-300 px-3 py-2 text-xs font-medium hover:bg-slate-50 dark:border-slate-700 dark:hover:bg-slate-800"
          >
            Categories Tree
          </Link>
          <Link
            to="/verification"
            className="rounded-lg border border-slate-300 px-3 py-2 text-xs font-medium hover:bg-slate-50 dark:border-slate-700 dark:hover:bg-slate-800"
          >
            Seller Verification
          </Link>
          <Link
            to="/seller-department-permissions"
            className="rounded-lg border border-slate-300 px-3 py-2 text-xs font-medium hover:bg-slate-50 dark:border-slate-700 dark:hover:bg-slate-800"
          >
            Seller Permissions
          </Link>
          <Link
            to="/listings"
            className="rounded-lg border border-slate-300 px-3 py-2 text-xs font-medium hover:bg-slate-50 dark:border-slate-700 dark:hover:bg-slate-800"
          >
            Product Moderation
          </Link>
          <Link
            to="/orders"
            className="rounded-lg border border-slate-300 px-3 py-2 text-xs font-medium hover:bg-slate-50 dark:border-slate-700 dark:hover:bg-slate-800"
          >
            Orders
          </Link>
          <Link
            to="/audit-logs"
            className="rounded-lg border border-slate-300 px-3 py-2 text-xs font-medium hover:bg-slate-50 dark:border-slate-700 dark:hover:bg-slate-800"
          >
            Audit Logs
          </Link>
          <PermissionGate permission="settings.update">
            <button
              type="button"
              disabled={!draft || saveMutation.isPending}
              onClick={() => draft && saveMutation.mutate(draft)}
              className="rounded-lg bg-emerald-600 px-4 py-2 text-sm font-semibold text-white hover:bg-emerald-700 disabled:opacity-50"
            >
              {saveMutation.isPending ? 'Saving...' : 'Save Configuration'}
            </button>
          </PermissionGate>
        </div>
      </div>

      {saveMessage && (
        <div className="rounded-lg border border-emerald-500/40 bg-emerald-500/10 px-4 py-2 text-sm text-emerald-700 dark:text-emerald-300">
          {saveMessage}
        </div>
      )}

      {saveMutation.isError && (
        <div className="rounded-lg border border-rose-500/40 bg-rose-500/10 px-4 py-2 text-sm text-rose-700 dark:text-rose-300">
          Failed to save configuration. Check policy bounds and permissions.
        </div>
      )}

      {/* Overview KPIs */}
      <div className="grid grid-cols-2 gap-3 md:grid-cols-4 lg:grid-cols-7">
        {[
          { label: 'Total Products', value: overview?.totalProducts ?? '—' },
          { label: 'Active', value: overview?.activeProducts ?? '—' },
          {
            label: 'Pending Review',
            value: overview?.pendingReviewProducts ?? '—',
          },
          { label: 'Low Stock', value: overview?.lowStockProducts ?? '—' },
          { label: 'Out of Stock', value: overview?.outOfStockProducts ?? '—' },
          { label: 'Verified Stores', value: overview?.verifiedStores ?? '—' },
          { label: 'Active Orders', value: overview?.recentOrdersCount ?? '—' },
        ].map((kpi) => (
          <div
            key={kpi.label}
            className="rounded-xl border border-slate-200 bg-white p-3 dark:border-slate-800 dark:bg-slate-900"
          >
            <div className="text-xs text-slate-500 dark:text-slate-400">
              {kpi.label}
            </div>
            <div className="mt-1 text-xl font-bold text-slate-900 dark:text-white">
              {kpi.value}
            </div>
          </div>
        ))}
      </div>

      {/* Tabs */}
      <div className="flex flex-wrap gap-2 border-b border-slate-200 pb-2 dark:border-slate-800">
        {(
          [
            ['immersive', 'Immersive Hero & Store Stories'],
            ['home', 'Home Control & Quick Categories'],
            ['policies', 'Product Policies'],
            ['commercial', 'Commercial Settings'],
            ['features', 'Feature Flags & RBAC'],
            ['audit', 'Audit History'],
          ] as [TabKey, string][]
        ).map(([key, label]) => (
          <button
            key={key}
            type="button"
            onClick={() => setActiveTab(key)}
            className={`rounded-lg px-3 py-1.5 text-sm font-medium transition ${
              activeTab === key
                ? 'bg-emerald-600 text-white'
                : 'text-slate-600 hover:bg-slate-100 dark:text-slate-300 dark:hover:bg-slate-800'
            }`}
          >
            {label}
          </button>
        ))}
      </div>

      {!draft ? (
        <div className="py-12 text-center text-sm text-slate-500">
          Loading Electronics &amp; Home Decor configuration...
        </div>
      ) : (
        <>
          {activeTab === 'immersive' && (
            <div className="space-y-6">
              <div className="grid gap-6 lg:grid-cols-2">
                {/* Hero Management */}
                <div className="rounded-xl border border-slate-200 bg-white p-4 dark:border-slate-800 dark:bg-slate-900">
                  <div className="mb-3 flex items-center justify-between">
                    <h2 className="text-base font-semibold">
                      Immersive Hero Header
                    </h2>
                    <label className="flex items-center gap-2 text-xs font-medium">
                      <input
                        type="checkbox"
                        checked={draft.heroBanner.enabled}
                        onChange={(e) =>
                          setDraft({
                            ...draft,
                            heroBanner: {
                              ...draft.heroBanner,
                              enabled: e.target.checked,
                            },
                          })
                        }
                      />
                      Enabled
                    </label>
                  </div>
                  <div className="space-y-3 text-sm">
                    <div>
                      <label className="mb-1 block text-xs text-slate-500">
                        Hero Image URL (optional — falls back to feed promo/listing image)
                      </label>
                      <input
                        type="text"
                        value={draft.heroBanner.imageUrl}
                        placeholder="https://..."
                        onChange={(e) =>
                          setDraft({
                            ...draft,
                            heroBanner: {
                              ...draft.heroBanner,
                              imageUrl: e.target.value,
                            },
                          })
                        }
                        className="w-full rounded-lg border border-slate-300 px-3 py-1.5 text-sm dark:border-slate-700 dark:bg-slate-800"
                      />
                    </div>
                    <div className="grid gap-3 sm:grid-cols-2">
                      <div>
                        <label className="mb-1 block text-xs text-slate-500">
                          Title (AR)
                        </label>
                        <input
                          type="text"
                          dir="rtl"
                          value={draft.heroBanner.titleAr}
                          onChange={(e) =>
                            setDraft({
                              ...draft,
                              heroBanner: {
                                ...draft.heroBanner,
                                titleAr: e.target.value,
                              },
                            })
                          }
                          className="w-full rounded-lg border border-slate-300 px-3 py-1.5 text-sm dark:border-slate-700 dark:bg-slate-800"
                        />
                      </div>
                      <div>
                        <label className="mb-1 block text-xs text-slate-500">
                          Title (EN)
                        </label>
                        <input
                          type="text"
                          value={draft.heroBanner.titleEn}
                          onChange={(e) =>
                            setDraft({
                              ...draft,
                              heroBanner: {
                                ...draft.heroBanner,
                                titleEn: e.target.value,
                              },
                            })
                          }
                          className="w-full rounded-lg border border-slate-300 px-3 py-1.5 text-sm dark:border-slate-700 dark:bg-slate-800"
                        />
                      </div>
                    </div>
                    <div className="grid gap-3 sm:grid-cols-2">
                      <div>
                        <label className="mb-1 block text-xs text-slate-500">
                          Subtitle (AR)
                        </label>
                        <input
                          type="text"
                          dir="rtl"
                          value={draft.heroBanner.subtitleAr}
                          onChange={(e) =>
                            setDraft({
                              ...draft,
                              heroBanner: {
                                ...draft.heroBanner,
                                subtitleAr: e.target.value,
                              },
                            })
                          }
                          className="w-full rounded-lg border border-slate-300 px-3 py-1.5 text-sm dark:border-slate-700 dark:bg-slate-800"
                        />
                      </div>
                      <div>
                        <label className="mb-1 block text-xs text-slate-500">
                          Subtitle (EN)
                        </label>
                        <input
                          type="text"
                          value={draft.heroBanner.subtitleEn}
                          onChange={(e) =>
                            setDraft({
                              ...draft,
                              heroBanner: {
                                ...draft.heroBanner,
                                subtitleEn: e.target.value,
                              },
                            })
                          }
                          className="w-full rounded-lg border border-slate-300 px-3 py-1.5 text-sm dark:border-slate-700 dark:bg-slate-800"
                        />
                      </div>
                    </div>
                    <div>
                      <label className="mb-1 block text-xs text-slate-500">
                        Default Selected Category (Unified Selector)
                      </label>
                      <select
                        value={draft.defaultCategorySlug}
                        onChange={(e) =>
                          setDraft({
                            ...draft,
                            defaultCategorySlug: e.target.value,
                          })
                        }
                        className="w-full rounded-lg border border-slate-300 px-3 py-1.5 text-sm dark:border-slate-700 dark:bg-slate-800"
                      >
                        {draft.quickCategories.map((c) => (
                          <option key={c.id} value={c.slug}>
                            {c.titleAr} ({c.slug})
                          </option>
                        ))}
                      </select>
                    </div>
                  </div>
                </div>

                {/* Live Dark Mobile Preview */}
                <div className="rounded-xl border border-slate-200 bg-white p-4 dark:border-slate-800 dark:bg-slate-900">
                  <h2 className="mb-3 text-base font-semibold">
                    Live Mobile Preview (Dark RTL)
                  </h2>
                  <div
                    dir="rtl"
                    className="relative overflow-hidden rounded-2xl border border-slate-800 bg-[#12151B] p-4 text-white"
                    style={{ minHeight: 190 }}
                  >
                    {draft.heroBanner.imageUrl && (
                      <img
                        src={draft.heroBanner.imageUrl}
                        alt="Hero preview"
                        className="absolute inset-0 h-full w-full object-cover opacity-45"
                      />
                    )}
                    <div className="relative z-10 flex h-full flex-col justify-between gap-6">
                      <div className="flex items-center justify-between">
                        <div>
                          <div className="text-sm font-extrabold">
                            الأجهزة والديكور
                          </div>
                          <div className="text-[11px] text-slate-300">
                            كل المحافظات ▾
                          </div>
                        </div>
                        <div className="flex items-center gap-1.5">
                          <span className="rounded-lg bg-black/40 px-2 py-1 text-xs">
                            🧭
                          </span>
                          <span className="rounded-lg bg-black/40 px-2 py-1 text-xs">
                            🔔
                          </span>
                          <span className="rounded-lg bg-black/40 px-2 py-1 text-xs">
                            ☰
                          </span>
                        </div>
                      </div>
                      {draft.heroBanner.enabled ? (
                        <div>
                          <span className="inline-block rounded-full border border-orange-500/50 bg-orange-500/20 px-2.5 py-0.5 text-[10px] font-bold text-orange-300">
                            {draft.heroBanner.badgeAr}
                          </span>
                          <div className="mt-1.5 text-lg font-black leading-snug">
                            {draft.heroBanner.titleAr}
                          </div>
                          <div className="mt-0.5 text-xs text-slate-300">
                            {draft.heroBanner.subtitleAr}
                          </div>
                        </div>
                      ) : (
                        <div className="text-xs text-amber-300">
                          Hero Banner is currently disabled.
                        </div>
                      )}
                    </div>
                  </div>
                </div>
              </div>

              {/* Store Stories Management */}
              <div className="rounded-xl border border-slate-200 bg-white p-4 dark:border-slate-800 dark:bg-slate-900">
                <div className="mb-3 flex flex-wrap items-center justify-between gap-3">
                  <div>
                    <h2 className="text-base font-semibold">
                      Store Stories Rail (“اكتشف المتاجر”)
                    </h2>
                    <p className="text-xs text-slate-500">
                      Pin or hide real stores. Verified status is read-only from
                      Backend Seller Verification and cannot be edited here.
                    </p>
                  </div>
                  <div className="flex items-center gap-4 text-xs font-medium">
                    <label className="flex items-center gap-1.5">
                      <input
                        type="checkbox"
                        checked={draft.storeStories.enabled}
                        onChange={(e) =>
                          setDraft({
                            ...draft,
                            storeStories: {
                              ...draft.storeStories,
                              enabled: e.target.checked,
                            },
                          })
                        }
                      />
                      Show Store Stories
                    </label>
                    <label className="flex items-center gap-1.5">
                      Max Items:
                      <input
                        type="number"
                        min={1}
                        max={30}
                        value={draft.storeStories.maxItems}
                        onChange={(e) =>
                          setDraft({
                            ...draft,
                            storeStories: {
                              ...draft.storeStories,
                              maxItems: Number(e.target.value) || 12,
                            },
                          })
                        }
                        className="w-16 rounded border border-slate-300 px-2 py-1 text-xs dark:border-slate-700 dark:bg-slate-800"
                      />
                    </label>
                  </div>
                </div>

                {storesQuery.isLoading ? (
                  <div className="py-6 text-center text-xs text-slate-500">
                    Loading real stores from backend...
                  </div>
                ) : (storesQuery.data ?? []).length === 0 ? (
                  <div className="py-6 text-center text-xs text-slate-500">
                    No active store accounts found in backend.
                  </div>
                ) : (
                  <div className="grid gap-2 md:grid-cols-2 lg:grid-cols-3">
                    {(storesQuery.data ?? []).map((store) => {
                      const isPinned = draft.storeStories.pinnedStoreIds.includes(
                        store.id,
                      );
                      const isHidden = draft.storeStories.hiddenStoreIds.includes(
                        store.id,
                      );
                      return (
                        <div
                          key={store.id}
                          className={`flex items-center justify-between rounded-lg border p-2.5 text-xs ${
                            isHidden
                              ? 'border-rose-500/30 bg-rose-500/5 opacity-70'
                              : isPinned
                                ? 'border-orange-500/50 bg-orange-500/5'
                                : 'border-slate-200 dark:border-slate-800'
                          }`}
                        >
                          <div className="min-w-0 pr-2">
                            <div className="flex items-center gap-1 font-semibold">
                              <span className="truncate">
                                {store.displayName}
                              </span>
                              {store.isVerified && (
                                <span
                                  title="Backend Verified"
                                  className="rounded bg-sky-500/15 px-1.5 py-0.5 text-[10px] font-bold text-sky-500"
                                >
                                  Verified
                                </span>
                              )}
                            </div>
                            <div className="text-[11px] text-slate-500">
                              {store.accountType} · {store.listingsCount} items
                            </div>
                          </div>
                          <div className="flex shrink-0 items-center gap-1">
                            <button
                              type="button"
                              onClick={() => {
                                const pinned = isPinned
                                  ? draft.storeStories.pinnedStoreIds.filter(
                                      (id) => id !== store.id,
                                    )
                                  : [
                                      ...draft.storeStories.pinnedStoreIds,
                                      store.id,
                                    ];
                                setDraft({
                                  ...draft,
                                  storeStories: {
                                    ...draft.storeStories,
                                    pinnedStoreIds: pinned,
                                    hiddenStoreIds:
                                      draft.storeStories.hiddenStoreIds.filter(
                                        (id) => id !== store.id,
                                      ),
                                  },
                                });
                              }}
                              className={`rounded px-2 py-1 font-semibold ${
                                isPinned
                                  ? 'bg-orange-500 text-white'
                                  : 'border border-slate-300 dark:border-slate-700'
                              }`}
                            >
                              {isPinned ? 'Pinned' : 'Pin'}
                            </button>
                            <button
                              type="button"
                              onClick={() => {
                                const hidden = isHidden
                                  ? draft.storeStories.hiddenStoreIds.filter(
                                      (id) => id !== store.id,
                                    )
                                  : [
                                      ...draft.storeStories.hiddenStoreIds,
                                      store.id,
                                    ];
                                setDraft({
                                  ...draft,
                                  storeStories: {
                                    ...draft.storeStories,
                                    hiddenStoreIds: hidden,
                                    pinnedStoreIds:
                                      draft.storeStories.pinnedStoreIds.filter(
                                        (id) => id !== store.id,
                                      ),
                                  },
                                });
                              }}
                              className={`rounded px-2 py-1 font-semibold ${
                                isHidden
                                  ? 'bg-rose-600 text-white'
                                  : 'border border-slate-300 dark:border-slate-700'
                              }`}
                            >
                              {isHidden ? 'Hidden' : 'Hide'}
                            </button>
                          </div>
                        </div>
                      );
                    })}
                  </div>
                )}
              </div>
            </div>
          )}

          {activeTab === 'home' && (
            <div className="grid gap-6 lg:grid-cols-2">
              <div className="rounded-xl border border-slate-200 bg-white p-4 dark:border-slate-800 dark:bg-slate-900">
                <h2 className="mb-3 text-base font-semibold">
                  Quick Categories Order &amp; Visibility
                </h2>
                <div className="space-y-2">
                  {draft.quickCategories.map((cat, idx) => (
                    <div
                      key={cat.id}
                      className="flex items-center justify-between rounded-lg border border-slate-200 p-2.5 dark:border-slate-800"
                    >
                      <label className="flex items-center gap-2 text-sm">
                        <input
                          type="checkbox"
                          checked={cat.enabled}
                          onChange={(e) => {
                            const next = [...draft.quickCategories];
                            next[idx] = { ...cat, enabled: e.target.checked };
                            setDraft({ ...draft, quickCategories: next });
                          }}
                        />
                        <span className="font-medium">{cat.titleAr}</span>
                        <span className="text-xs text-slate-500">
                          ({cat.titleEn})
                        </span>
                      </label>
                      <div className="flex gap-1">
                        <button
                          type="button"
                          onClick={() =>
                            setDraft({
                              ...draft,
                              quickCategories: moveItem(
                                draft.quickCategories,
                                idx,
                                -1,
                              ),
                            })
                          }
                          className="rounded border px-2 py-0.5 text-xs"
                        >
                          ↑
                        </button>
                        <button
                          type="button"
                          onClick={() =>
                            setDraft({
                              ...draft,
                              quickCategories: moveItem(
                                draft.quickCategories,
                                idx,
                                1,
                              ),
                            })
                          }
                          className="rounded border px-2 py-0.5 text-xs"
                        >
                          ↓
                        </button>
                      </div>
                    </div>
                  ))}
                </div>
              </div>

              <div className="rounded-xl border border-slate-200 bg-white p-4 dark:border-slate-800 dark:bg-slate-900">
                <h2 className="mb-3 text-base font-semibold">
                  Home Sections Order, Visibility &amp; Limits
                </h2>
                <div className="space-y-2">
                  {draft.homeSections.map((sec, idx) => (
                    <div
                      key={sec.id}
                      className="flex flex-wrap items-center justify-between gap-2 rounded-lg border border-slate-200 p-2.5 dark:border-slate-800"
                    >
                      <label className="flex items-center gap-2 text-sm">
                        <input
                          type="checkbox"
                          checked={sec.enabled}
                          onChange={(e) => {
                            const next = [...draft.homeSections];
                            next[idx] = { ...sec, enabled: e.target.checked };
                            setDraft({ ...draft, homeSections: next });
                          }}
                        />
                        <span className="font-medium">{sec.titleAr}</span>
                        <span className="text-xs text-slate-500">
                          ({sec.type})
                        </span>
                      </label>
                      <div className="flex items-center gap-2">
                        <input
                          type="number"
                          min={1}
                          max={50}
                          value={sec.maxItems}
                          onChange={(e) => {
                            const next = [...draft.homeSections];
                            next[idx] = {
                              ...sec,
                              maxItems: Number(e.target.value) || 1,
                            };
                            setDraft({ ...draft, homeSections: next });
                          }}
                          className="w-16 rounded border border-slate-300 px-2 py-0.5 text-xs dark:border-slate-700 dark:bg-slate-800"
                        />
                        <button
                          type="button"
                          onClick={() =>
                            setDraft({
                              ...draft,
                              homeSections: moveItem(
                                draft.homeSections,
                                idx,
                                -1,
                              ),
                            })
                          }
                          className="rounded border px-2 py-0.5 text-xs"
                        >
                          ↑
                        </button>
                        <button
                          type="button"
                          onClick={() =>
                            setDraft({
                              ...draft,
                              homeSections: moveItem(
                                draft.homeSections,
                                idx,
                                1,
                              ),
                            })
                          }
                          className="rounded border px-2 py-0.5 text-xs"
                        >
                          ↓
                        </button>
                      </div>
                    </div>
                  ))}
                </div>
              </div>
            </div>
          )}

          {activeTab === 'policies' && (
            <div className="grid gap-4 rounded-xl border border-slate-200 bg-white p-5 md:grid-cols-2 dark:border-slate-800 dark:bg-slate-900">
              {(
                [
                  ['allowUsedItems', 'Allow Used / Pre-owned Products'],
                  ['requireWarrantyForNew', 'Require Warranty for New Products'],
                  [
                    'requireWarrantyForUsed',
                    'Require Warranty for Used Products',
                  ],
                  ['requireBrandAndModel', 'Require Brand & Model Fields'],
                  [
                    'autoApproveVerifiedSellers',
                    'Auto-approve Verified Store Products',
                  ],
                ] as const
              ).map(([field, label]) => (
                <label
                  key={field}
                  className="flex items-center gap-3 text-sm font-medium"
                >
                  <input
                    type="checkbox"
                    checked={draft.productPolicies[field]}
                    onChange={(e) =>
                      setDraft({
                        ...draft,
                        productPolicies: {
                          ...draft.productPolicies,
                          [field]: e.target.checked,
                        },
                      })
                    }
                  />
                  {label}
                </label>
              ))}

              <div className="flex items-center gap-4">
                <label className="text-sm">
                  Min Images
                  <input
                    type="number"
                    min={1}
                    max={10}
                    value={draft.productPolicies.minImages}
                    onChange={(e) =>
                      setDraft({
                        ...draft,
                        productPolicies: {
                          ...draft.productPolicies,
                          minImages: Number(e.target.value) || 1,
                        },
                      })
                    }
                    className="mt-1 block w-28 rounded border border-slate-300 px-2 py-1 text-sm dark:border-slate-700 dark:bg-slate-800"
                  />
                </label>
                <label className="text-sm">
                  Max Images
                  <input
                    type="number"
                    min={1}
                    max={20}
                    value={draft.productPolicies.maxImages}
                    onChange={(e) =>
                      setDraft({
                        ...draft,
                        productPolicies: {
                          ...draft.productPolicies,
                          maxImages: Number(e.target.value) || 1,
                        },
                      })
                    }
                    className="mt-1 block w-28 rounded border border-slate-300 px-2 py-1 text-sm dark:border-slate-700 dark:bg-slate-800"
                  />
                </label>
              </div>
            </div>
          )}

          {activeTab === 'commercial' && (
            <div className="grid gap-4 rounded-xl border border-slate-200 bg-white p-5 md:grid-cols-3 dark:border-slate-800 dark:bg-slate-900">
              {(
                [
                  ['maxDiscountPercent', 'Max Discount (%)', 0, 90],
                  ['defaultShippingFeeEgp', 'Default Shipping Fee (EGP)', 0, 5000],
                  [
                    'freeShippingThresholdEgp',
                    'Free Shipping Threshold (EGP)',
                    0,
                    100000,
                  ],
                  ['returnWindowDays', 'Return Window (Days)', 0, 60],
                  ['lowStockThreshold', 'Low Stock Alert Threshold', 1, 500],
                  ['commissionPercent', 'Commission (%)', 0, 50],
                ] as const
              ).map(([field, label, min, max]) => (
                <label key={field} className="text-sm font-medium">
                  {label}
                  <input
                    type="number"
                    min={min}
                    max={max}
                    value={draft.commercialSettings[field]}
                    onChange={(e) =>
                      setDraft({
                        ...draft,
                        commercialSettings: {
                          ...draft.commercialSettings,
                          [field]: Number(e.target.value) || 0,
                        },
                      })
                    }
                    className="mt-1 block w-full rounded border border-slate-300 px-3 py-1.5 text-sm dark:border-slate-700 dark:bg-slate-800"
                  />
                </label>
              ))}

              <label className="flex items-center gap-2 text-sm font-medium">
                <input
                  type="checkbox"
                  checked={draft.commercialSettings.allowCod}
                  onChange={(e) =>
                    setDraft({
                      ...draft,
                      commercialSettings: {
                        ...draft.commercialSettings,
                        allowCod: e.target.checked,
                      },
                    })
                  }
                />
                Allow Cash on Delivery (COD)
              </label>

              <label className="flex items-center gap-2 text-sm font-medium">
                <input
                  type="checkbox"
                  checked={draft.commercialSettings.allowBankTransfer}
                  onChange={(e) =>
                    setDraft({
                      ...draft,
                      commercialSettings: {
                        ...draft.commercialSettings,
                        allowBankTransfer: e.target.checked,
                      },
                    })
                  }
                />
                Allow Bank Transfer
              </label>
            </div>
          )}

          {activeTab === 'features' && (
            <div className="grid gap-4 rounded-xl border border-slate-200 bg-white p-5 md:grid-cols-2 dark:border-slate-800 dark:bg-slate-900">
              {(
                [
                  ['enableUsedMarketplace', 'Enable Used Items Marketplace'],
                  ['enableFlashDeals', "Enable Today's Deals / Flash Deals"],
                  ['enableSellerChat', 'Enable Buyer-Seller Chat'],
                  ['enableReturns', 'Enable Return Requests'],
                  [
                    'enableProductComparison',
                    'Enable Product Comparison (Detail Page)',
                  ],
                  [
                    'enableVerifiedStoresStrip',
                    'Enable Verified Stores Strip on Home',
                  ],
                ] as const
              ).map(([flag, label]) => (
                <label
                  key={flag}
                  className="flex items-center gap-3 text-sm font-medium"
                >
                  <input
                    type="checkbox"
                    checked={draft.featureFlags[flag]}
                    onChange={(e) =>
                      setDraft({
                        ...draft,
                        featureFlags: {
                          ...draft.featureFlags,
                          [flag]: e.target.checked,
                        },
                      })
                    }
                  />
                  {label}
                </label>
              ))}
            </div>
          )}

          {activeTab === 'audit' && (
            <div className="rounded-xl border border-slate-200 bg-white p-4 dark:border-slate-800 dark:bg-slate-900">
              <h2 className="mb-3 text-base font-semibold">
                Configuration Audit History
              </h2>
              {configQuery.data?.auditHistory?.length ? (
                <div className="space-y-2">
                  {configQuery.data.auditHistory.map((entry) => (
                    <div
                      key={entry.id}
                      className="flex items-center justify-between rounded-lg border border-slate-200 p-2.5 text-xs dark:border-slate-800"
                    >
                      <div>
                        <span className="font-semibold">{entry.action}</span>
                        <span className="ml-2 text-slate-500">
                          by {entry.actorId ?? 'system'}
                        </span>
                      </div>
                      <span className="text-slate-500">
                        {new Date(entry.createdAt).toLocaleString()}
                      </span>
                    </div>
                  ))}
                </div>
              ) : (
                <p className="text-sm text-slate-500">
                  No configuration changes recorded yet.
                </p>
              )}
            </div>
          )}
        </>
      )}

      <HomeLivingModerationPanel />
    </div>
  );
}
