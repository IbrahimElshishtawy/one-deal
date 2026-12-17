import React, { useMemo, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import {
  Area,
  AreaChart,
  Bar,
  BarChart,
  CartesianGrid,
  Cell,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from 'recharts';
import {
  ArrowUpRight,
  BookmarkCheck,
  Eye,
  Flame,
  MapPin,
  TrendingUp,
} from 'lucide-react';
import { useI18n } from '../../../core/i18n/I18nContext';
import { Card, StatCard } from '../../../components/ui';
import { IntelligenceHeader } from '../components/IntelligenceHeader';
import {
  formatEgp,
  formatNumber,
  MARKETPLACE_CATEGORIES_INTEL,
  PRODUCT_INTELLIGENCE_LISTINGS,
  REGIONAL_INTEREST_DATA,
  TIME_ACTIVITY_BY_RANGE,
  type IntelligenceTimeframe,
} from '../data/intelligenceMockData';

export function MarketOverviewPage() {
  const { locale } = useI18n();
  const isAr = locale === 'ar';
  const navigate = useNavigate();
  const [timeframe, setTimeframe] = useState<IntelligenceTimeframe>('30d');

  const multiplier = timeframe === '7d' ? 0.28 : timeframe === '90d' ? 2.8 : 1;

  const kpis = useMemo(() => {
    const totalFavorites = Math.round(
      MARKETPLACE_CATEGORIES_INTEL.reduce((s, c) => s + c.favorites, 0) * multiplier,
    );
    const uniqueViewers = Math.round(
      MARKETPLACE_CATEGORIES_INTEL.reduce((s, c) => s + c.uniqueViewers, 0) * multiplier,
    );
    const avgConversion = (
      MARKETPLACE_CATEGORIES_INTEL.reduce((s, c) => s + c.contactConversionPct, 0) /
      MARKETPLACE_CATEGORIES_INTEL.length
    ).toFixed(1);
    return { totalFavorites, uniqueViewers, avgConversion };
  }, [multiplier]);

  const timeSeries = useMemo(
    () =>
      TIME_ACTIVITY_BY_RANGE[timeframe].map((pt) => ({
        ...pt,
        label: isAr ? pt.labelAr : pt.labelEn,
      })),
    [timeframe, isAr],
  );

  const categoryChartData = useMemo(
    () =>
      MARKETPLACE_CATEGORIES_INTEL.map((c) => ({
        name: isAr ? c.nameAr : c.nameEn,
        favorites: Math.round(c.favorites * multiplier),
        conversion: c.contactConversionPct,
        color: c.color,
      })),
    [isAr, multiplier],
  );

  return (
    <div className="space-y-6" data-testid="intelligence-market-overview">
      <IntelligenceHeader
        titleAr="نظرة عامة على السوق"
        titleEn="Market Overview"
        subtitleAr="رصد مجمّع لحركة المفضلة، المشاهدات الفريدة، تحويل الاهتمام، والطلب الإقليمي عبر ٦ فئات رئيسية."
        subtitleEn="Aggregated view of favorites activity, unique viewers, interest conversion, and regional demand across all 6 categories."
        timeframe={timeframe}
        onTimeframeChange={setTimeframe}
      />

      {/* Primary KPI Grid */}
      <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        <StatCard
          title={isAr ? 'إجمالي إجراءات المفضلة' : 'Total Favorite Actions'}
          value={formatNumber(kpis.totalFavorites)}
          subtitle={isAr ? '+14.6% مقارنة بالفترة السابقة (توضيحي)' : '+14.6% vs prior period (demo)'}
          icon={<BookmarkCheck className="h-5 w-5" />}
        />
        <StatCard
          title={isAr ? 'المشاهدون الفريدون' : 'Unique Viewers'}
          value={formatNumber(kpis.uniqueViewers)}
          subtitle={isAr ? 'عبر جميع المحافظات المصرية' : 'Across Egyptian governorates'}
          icon={<Eye className="h-5 w-5" />}
        />
        <StatCard
          title={isAr ? 'متوسط تحويل الاهتمام للتواصل' : 'Interest Conversion Rate'}
          value={`${kpis.avgConversion}%`}
          subtitle={isAr ? 'من الحفظ في المفضلة إلى التواصل' : 'Saved-to-contact conversion'}
          icon={<TrendingUp className="h-5 w-5" />}
        />
        <StatCard
          title={isAr ? 'الإعلانات الرائجة' : 'Trending Listings'}
          value={formatNumber(PRODUCT_INTELLIGENCE_LISTINGS.length * 14)}
          subtitle={isAr ? 'أعلى زخم حفظ ومقارنة' : 'Highest save & compare momentum'}
          icon={<Flame className="h-5 w-5" />}
        />
      </div>

      {/* Time-Based Activity + Popular Categories Charts */}
      <div className="grid gap-6 lg:grid-cols-2">
        <Card className="p-5">
          <div className="mb-4 flex items-center justify-between">
            <div>
              <h2 className="text-base font-bold">
                {isAr ? 'النشاط الزمني للاهتمام والمشاهدات' : 'Time-Based Activity'}
              </h2>
              <p className="text-xs text-muted-foreground">
                {isAr ? 'المفضلة والتواصل والمقارنات عبر الزمن' : 'Favorites, contacts, and comparisons over time'}
              </p>
            </div>
          </div>
          <div className="h-72 w-full">
            <ResponsiveContainer width="100%" height="100%">
              <AreaChart data={timeSeries}>
                <defs>
                  <linearGradient id="intelFavGrad" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="5%" stopColor="#3B82F6" stopOpacity={0.35} />
                    <stop offset="95%" stopColor="#3B82F6" stopOpacity={0.02} />
                  </linearGradient>
                  <linearGradient id="intelCompGrad" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="5%" stopColor="#F59E0B" stopOpacity={0.3} />
                    <stop offset="95%" stopColor="#F59E0B" stopOpacity={0.02} />
                  </linearGradient>
                </defs>
                <CartesianGrid strokeDasharray="3 3" stroke="hsl(var(--border))" />
                <XAxis dataKey="label" tick={{ fontSize: 11 }} stroke="hsl(var(--muted-foreground))" />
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
                  dataKey="favorites"
                  name={isAr ? 'إجراءات المفضلة' : 'Favorites'}
                  stroke="#3B82F6"
                  strokeWidth={2}
                  fill="url(#intelFavGrad)"
                />
                <Area
                  isAnimationActive={false}
                  type="monotone"
                  dataKey="comparisons"
                  name={isAr ? 'المقارنات' : 'Comparisons'}
                  stroke="#F59E0B"
                  strokeWidth={2}
                  fill="url(#intelCompGrad)"
                />
                <Area
                  isAnimationActive={false}
                  type="monotone"
                  dataKey="contacts"
                  name={isAr ? 'طلبات التواصل' : 'Contacts'}
                  stroke="#10B981"
                  strokeWidth={2}
                  fillOpacity={0}
                />
              </AreaChart>
            </ResponsiveContainer>
          </div>
        </Card>

        <Card className="p-5">
          <div className="mb-4">
            <h2 className="text-base font-bold">
              {isAr ? 'الفئات الأكثر شعبية (٦ فئات)' : 'Popular Categories (6 Categories)'}
            </h2>
            <p className="text-xs text-muted-foreground">
              {isAr ? 'توزيع إجراءات الحفظ في المفضلة حسب فئة السوق' : 'Favorite actions by marketplace category'}
            </p>
          </div>
          <div className="h-72 w-full" dir="ltr">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={categoryChartData} layout="vertical" margin={{ left: 16, right: 16 }}>
                <CartesianGrid strokeDasharray="3 3" stroke="hsl(var(--border))" />
                <XAxis type="number" tick={{ fontSize: 11 }} stroke="hsl(var(--muted-foreground))" />
                <YAxis
                  type="category"
                  dataKey="name"
                  width={126}
                  tick={{ fontSize: 11 }}
                  stroke="hsl(var(--muted-foreground))"
                />
                <Tooltip
                  contentStyle={{
                    backgroundColor: 'hsl(var(--card))',
                    borderColor: 'hsl(var(--border))',
                    borderRadius: '10px',
                    fontSize: '12px',
                  }}
                />
                <Bar
                  isAnimationActive={false}
                  dataKey="favorites"
                  name={isAr ? 'إجراءات المفضلة' : 'Favorites'}
                  radius={[0, 6, 6, 0]}
                >
                  {categoryChartData.map((entry, idx) => (
                    <Cell key={idx} fill={entry.color} />
                  ))}
                </Bar>
              </BarChart>
            </ResponsiveContainer>
          </div>
        </Card>
      </div>

      {/* Regional Interest Distribution + Trending Listings */}
      <div className="grid gap-6 xl:grid-cols-5">
        <Card className="p-5 xl:col-span-2">
          <div className="mb-4 flex items-center gap-2">
            <MapPin className="h-4 w-4 text-primary" />
            <div>
              <h2 className="text-base font-bold">
                {isAr ? 'التوزيع الإقليمي للاهتمام' : 'Regional Interest Distribution'}
              </h2>
              <p className="text-xs text-muted-foreground">
                {isAr ? 'المحافظات والمدن المصرية الأعلى تفاعلاً' : 'Top Egyptian governorates & cities'}
              </p>
            </div>
          </div>
          <div className="space-y-3.5">
            {REGIONAL_INTEREST_DATA.map((region) => (
              <div key={region.governorateEn} className="space-y-1.5">
                <div className="flex items-center justify-between text-xs">
                  <div>
                    <span className="font-semibold">
                      {isAr ? region.governorateAr : region.governorateEn}
                    </span>
                    <span className="ms-2 text-muted-foreground">{region.cityHighlightAr}</span>
                  </div>
                  <span className="font-bold text-primary">{region.sharePct}%</span>
                </div>
                <div className="h-2 w-full overflow-hidden rounded-full bg-secondary">
                  <div
                    className="h-full rounded-full bg-primary transition-all"
                    style={{ width: `${region.sharePct}%` }}
                  />
                </div>
                <div className="flex justify-between text-[11px] text-muted-foreground">
                  <span>
                    {formatNumber(Math.round(region.favorites * multiplier))}{' '}
                    {isAr ? 'مفضلة' : 'favorites'}
                  </span>
                  <span>
                    {isAr ? 'تحويل' : 'Conv.'}: {region.conversionPct}%
                  </span>
                </div>
              </div>
            ))}
          </div>
        </Card>

        <Card className="p-5 xl:col-span-3">
          <div className="mb-4 flex items-center justify-between">
            <div>
              <h2 className="text-base font-bold">
                {isAr ? 'الإعلانات الرائجة' : 'Trending Listings'}
              </h2>
              <p className="text-xs text-muted-foreground">
                {isAr
                  ? 'اضغط على أي إعلان لعرض تحليلاته التفصيلية في ذكاء المنتجات'
                  : 'Select any listing to open detailed analytics in Product Intelligence'}
              </p>
            </div>
          </div>
          <div className="overflow-x-auto">
            <table className="w-full text-start text-xs">
              <thead>
                <tr className="border-b text-muted-foreground">
                  <th className="pb-2.5 text-start font-semibold">{isAr ? 'الإعلان' : 'Listing'}</th>
                  <th className="pb-2.5 text-start font-semibold">{isAr ? 'الفئة' : 'Category'}</th>
                  <th className="pb-2.5 text-start font-semibold">{isAr ? 'السعر' : 'Price'}</th>
                  <th className="pb-2.5 text-start font-semibold">{isAr ? 'المفضلة' : 'Saves'}</th>
                  <th className="pb-2.5 text-start font-semibold">{isAr ? 'التحويل' : 'Conv.'}</th>
                  <th className="pb-2.5 text-end font-semibold" />
                </tr>
              </thead>
              <tbody className="divide-y">
                {PRODUCT_INTELLIGENCE_LISTINGS.map((item) => (
                  <tr
                    key={item.id}
                    onClick={() => navigate(`/intelligence/products?id=${item.id}`)}
                    className="cursor-pointer transition-colors hover:bg-muted/50"
                  >
                    <td className="py-3 pe-3">
                      <p className="max-w-xs truncate font-semibold">
                        {isAr ? item.titleAr : item.titleEn}
                      </p>
                      <p className="text-[11px] text-muted-foreground">
                        {item.cityAr}، {item.governorateAr}
                      </p>
                    </td>
                    <td className="py-3 pe-2 text-muted-foreground">
                      {isAr ? item.categoryNameAr : item.categoryNameEn}
                    </td>
                    <td className="py-3 pe-2 font-semibold text-amber-600 dark:text-amber-400">
                      {formatEgp(item.priceEgp, locale)}
                    </td>
                    <td className="py-3 pe-2 font-semibold">{formatNumber(item.favoritesCount)}</td>
                    <td className="py-3 pe-2">
                      <span className="inline-flex rounded-full bg-emerald-500/15 px-2 py-0.5 font-semibold text-emerald-600 dark:text-emerald-400">
                        {item.contactConversionPct}%
                      </span>
                    </td>
                    <td className="py-3 text-end">
                      <ArrowUpRight className="inline h-4 w-4 text-muted-foreground" />
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </Card>
      </div>
    </div>
  );
}
