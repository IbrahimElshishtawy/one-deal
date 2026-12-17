import React, { useMemo, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import {
  Area,
  AreaChart,
  CartesianGrid,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from 'recharts';
import {
  Award,
  BadgeCheck,
  Bookmark,
  Eye,
  GitCompareArrows,
  MapPin,
  Search,
  TrendingUp,
  Users,
} from 'lucide-react';
import { useI18n } from '../../../core/i18n/I18nContext';
import { Card, cn, Input, StatCard } from '../../../components/ui';
import { IntelligenceHeader } from '../components/IntelligenceHeader';
import {
  formatEgp,
  formatNumber,
  PRODUCT_INTELLIGENCE_LISTINGS,
} from '../data/intelligenceMockData';

export function ProductIntelligencePage() {
  const { locale } = useI18n();
  const isAr = locale === 'ar';
  const [searchParams, setSearchParams] = useSearchParams();
  const [query, setQuery] = useState('');

  const selectedId = searchParams.get('id') || PRODUCT_INTELLIGENCE_LISTINGS[0].id;

  const filteredProducts = useMemo(() => {
    const q = query.trim().toLowerCase();
    if (!q) return PRODUCT_INTELLIGENCE_LISTINGS;
    return PRODUCT_INTELLIGENCE_LISTINGS.filter(
      (p) =>
        p.titleAr.toLowerCase().includes(q) ||
        p.titleEn.toLowerCase().includes(q) ||
        p.categoryNameAr.toLowerCase().includes(q) ||
        p.governorateAr.toLowerCase().includes(q),
    );
  }, [query]);

  const product = useMemo(
    () =>
      PRODUCT_INTELLIGENCE_LISTINGS.find((p) => p.id === selectedId) ||
      PRODUCT_INTELLIGENCE_LISTINGS[0],
    [selectedId],
  );

  const historyData = useMemo(
    () =>
      product.history.map((h) => ({
        ...h,
        period: isAr ? h.periodAr : h.periodEn,
      })),
    [product, isAr],
  );

  return (
    <div className="space-y-6" data-testid="intelligence-product-page">
      <IntelligenceHeader
        titleAr="ذكاء المنتجات"
        titleEn="Product Intelligence"
        subtitleAr="تحليل تفصيلي لأداء الإعلانات: المشاهدات، المفضلة، المقارنات، الترتيب داخل الفئة، والطلب الإقليمي."
        subtitleEn="Granular listing analytics covering views, unique viewers, saves, comparisons, category rank, and regional demand."
      />

      <div className="grid gap-6 xl:grid-cols-12">
        {/* Product Selector List */}
        <Card className="p-4 xl:col-span-4">
          <div className="relative mb-3">
            <Search className="pointer-events-none absolute top-2.5 h-4 w-4 text-muted-foreground ltr:left-3 rtl:right-3" />
            <Input
              value={query}
              onChange={(e) => setQuery(e.target.value)}
              placeholder={isAr ? 'ابحث باسم الإعلان أو الفئة...' : 'Search listing or category...'}
              className="ltr:pl-9 rtl:pr-9"
            />
          </div>
          <div className="space-y-2">
            {filteredProducts.map((item) => {
              const active = item.id === product.id;
              return (
                <button
                  key={item.id}
                  type="button"
                  onClick={() => setSearchParams({ id: item.id })}
                  className={cn(
                    'w-full rounded-xl border p-3 text-start transition-colors',
                    active
                      ? 'border-primary bg-primary/10'
                      : 'border-border bg-card hover:bg-muted/50',
                  )}
                >
                  <div className="flex items-center justify-between gap-2 text-[11px]">
                    <span className="font-semibold text-primary">
                      {isAr ? item.categoryNameAr : item.categoryNameEn}
                    </span>
                    <span className="rounded-full bg-secondary px-2 py-0.5 font-semibold">
                      #{item.categoryRank}
                    </span>
                  </div>
                  <p className="mt-1 line-clamp-1 text-xs font-bold">
                    {isAr ? item.titleAr : item.titleEn}
                  </p>
                  <div className="mt-1.5 flex items-center justify-between text-[11px] text-muted-foreground">
                    <span className="font-semibold text-amber-600 dark:text-amber-400">
                      {formatEgp(item.priceEgp, locale)}
                    </span>
                    <span>
                      {formatNumber(item.favoritesCount)} {isAr ? 'مفضلة' : 'saves'}
                    </span>
                  </div>
                </button>
              );
            })}
          </div>
        </Card>

        {/* Detailed Analytics Workspace */}
        <div className="space-y-5 xl:col-span-8">
          {/* Listing Information Summary */}
          <Card className="p-5">
            <div className="flex flex-wrap items-start justify-between gap-3">
              <div className="space-y-1">
                <div className="flex flex-wrap items-center gap-2 text-xs">
                  <span className="rounded-full bg-primary/10 px-2.5 py-0.5 font-semibold text-primary">
                    {isAr ? product.categoryNameAr : product.categoryNameEn}
                  </span>
                  <span className="inline-flex items-center gap-1 rounded-full bg-amber-500/15 px-2.5 py-0.5 font-semibold text-amber-600 dark:text-amber-400">
                    <Award className="h-3.5 w-3.5" />
                    {isAr
                      ? `المركز #${product.categoryRank} في الفئة`
                      : `Rank #${product.categoryRank} in Category`}
                  </span>
                </div>
                <h2 className="text-lg font-bold">
                  {isAr ? product.titleAr : product.titleEn}
                </h2>
                <div className="flex flex-wrap items-center gap-4 text-xs text-muted-foreground">
                  <span className="inline-flex items-center gap-1">
                    <MapPin className="h-3.5 w-3.5" />
                    {product.cityAr}، {product.governorateAr}
                  </span>
                  <span className="inline-flex items-center gap-1">
                    {product.isVerifiedSeller && (
                      <BadgeCheck className="h-3.5 w-3.5 text-emerald-500" />
                    )}
                    {product.sellerNameAr}
                  </span>
                </div>
              </div>
              <div className="text-end">
                <p className="text-xl font-extrabold text-amber-600 dark:text-amber-400">
                  {formatEgp(product.priceEgp, locale)}
                  {product.priceUnitAr ? ` ${product.priceUnitAr}` : ''}
                </p>
                <p className="text-xs font-semibold text-emerald-600 dark:text-emerald-400">
                  +{product.trendDeltaPct}% {isAr ? 'زخم أسبوعي' : 'weekly momentum'}
                </p>
              </div>
            </div>
          </Card>

          {/* 5 Product KPIs */}
          <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
            <StatCard
              title={isAr ? 'إجمالي المشاهدات' : 'Total Views'}
              value={formatNumber(product.views)}
              icon={<Eye className="h-4 w-4" />}
            />
            <StatCard
              title={isAr ? 'المشاهدون الفريدون' : 'Unique Viewers'}
              value={formatNumber(product.uniqueViewers)}
              icon={<Users className="h-4 w-4" />}
            />
            <StatCard
              title={isAr ? 'عدد الحفظ في المفضلة' : 'Favorite Count'}
              value={formatNumber(product.favoritesCount)}
              icon={<Bookmark className="h-4 w-4" />}
            />
            <StatCard
              title={isAr ? 'عدد المقارنات' : 'Comparison Count'}
              value={formatNumber(product.comparisonsCount)}
              icon={<GitCompareArrows className="h-4 w-4" />}
            />
            <StatCard
              title={isAr ? 'معدل تحويل التواصل' : 'Contact Conversion'}
              value={`${product.contactConversionPct}%`}
              icon={<TrendingUp className="h-4 w-4" />}
            />
            <StatCard
              title={isAr ? 'الترتيب داخل الفئة' : 'Category Ranking'}
              value={`#${product.categoryRank}`}
              subtitle={isAr ? product.categoryNameAr : product.categoryNameEn}
              icon={<Award className="h-4 w-4" />}
            />
          </div>

          {/* Historical Performance Visualization + Regional Demand */}
          <div className="grid gap-5 lg:grid-cols-5">
            <Card className="p-5 lg:col-span-3">
              <h3 className="mb-1 text-sm font-bold">
                {isAr ? 'الأداء التاريخي للإعلان' : 'Historical Performance'}
              </h3>
              <p className="mb-4 text-xs text-muted-foreground">
                {isAr ? 'تطور المشاهدات والمفضلة والتواصل عبر ٤ أسابيع' : 'Views, favorites, and contacts across 4 weeks'}
              </p>
              <div className="h-60 w-full">
                <ResponsiveContainer width="100%" height="100%">
                  <AreaChart data={historyData}>
                    <CartesianGrid strokeDasharray="3 3" stroke="hsl(var(--border))" />
                    <XAxis dataKey="period" tick={{ fontSize: 11 }} stroke="hsl(var(--muted-foreground))" />
                    <YAxis tick={{ fontSize: 11 }} stroke="hsl(var(--muted-foreground))" />
                    <Tooltip
                      contentStyle={{
                        backgroundColor: 'hsl(var(--card))',
                        borderColor: 'hsl(var(--border))',
                        borderRadius: '10px',
                        fontSize: '12px',
                      }}
                    />
                    <Area
                      isAnimationActive={false}
                      type="monotone"
                      dataKey="views"
                      name={isAr ? 'المشاهدات' : 'Views'}
                      stroke="#3B82F6"
                      fill="#3B82F6"
                      fillOpacity={0.14}
                      strokeWidth={2}
                    />
                    <Area
                      isAnimationActive={false}
                      type="monotone"
                      dataKey="favorites"
                      name={isAr ? 'المفضلة' : 'Favorites'}
                      stroke="#F59E0B"
                      fill="#F59E0B"
                      fillOpacity={0.15}
                      strokeWidth={2}
                    />
                  </AreaChart>
                </ResponsiveContainer>
              </div>
            </Card>

            <Card className="p-5 lg:col-span-2">
              <h3 className="mb-1 text-sm font-bold">
                {isAr ? 'الطلب الإقليمي' : 'Regional Demand'}
              </h3>
              <p className="mb-4 text-xs text-muted-foreground">
                {isAr ? 'نسبة الاهتمام حسب المحافظة' : 'Interest share by governorate'}
              </p>
              <div className="space-y-3">
                {product.regionalDemand.map((reg) => (
                  <div key={reg.governorateEn} className="space-y-1">
                    <div className="flex justify-between text-xs">
                      <span className="font-medium">
                        {isAr ? reg.governorateAr : reg.governorateEn}
                      </span>
                      <span className="font-bold text-primary">{reg.sharePct}%</span>
                    </div>
                    <div className="h-2 w-full overflow-hidden rounded-full bg-secondary">
                      <div
                        className="h-full rounded-full bg-primary"
                        style={{ width: `${reg.sharePct}%` }}
                      />
                    </div>
                  </div>
                ))}
              </div>
            </Card>
          </div>
        </div>
      </div>
    </div>
  );
}
