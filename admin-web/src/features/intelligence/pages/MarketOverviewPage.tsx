import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import {
  Area,
  AreaChart,
  Bar,
  BarChart,
  CartesianGrid,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from 'recharts';
import {
  Bookmark,
  Eye,
  GitCompareArrows,
  Info,
  MessageSquare,
  TrendingUp,
} from 'lucide-react';
import { useI18n } from '../../../core/i18n/I18nContext';
import {
  Card,
  EmptyState,
  ErrorState,
  LoadingState,
  StatCard,
} from '../../../components/ui';
import { IntelligenceHeader } from '../components/IntelligenceHeader';
import {
  InterestConversionWidget,
  UnavailableMetricCard,
} from '../components/InterestConversionWidget';
import {
  useMarketOverview,
  type IntelligenceTimeframe,
} from '../api/intelligenceApi';
import { formatEgp, formatNumber } from '../data/intelligenceMockData';

export function MarketOverviewPage() {
  const { locale } = useI18n();
  const isAr = locale === 'ar';
  const navigate = useNavigate();

  const [timeframe, setTimeframe] = useState<IntelligenceTimeframe>('30d');
  const [categorySlug, setCategorySlug] = useState<string>('');
  const { data, isLoading, isError, error, refetch, isFetching } =
    useMarketOverview({
      timeframe,
      ...(categorySlug ? { categorySlug } : {}),
    });

  return (
    <div data-testid="intelligence-market-overview" className="space-y-6">
      <IntelligenceHeader
        titleAr="نظرة عامة على السوق"
        titleEn="Market Overview"
        subtitleAr="مؤشرات حقيقية مجمعة للاهتمام، الوصول لكل إعلان، التواصل، والطلب الإقليمي."
        subtitleEn="Real aggregated market signals across favorites, per-listing reach, contacts, and regional demand."
        timeframe={timeframe}
        onTimeframeChange={setTimeframe}
        onRefresh={() => refetch()}
        isFetching={isFetching}
        extraBadge={
          <select
            aria-label={isAr ? 'تصفية حسب الفئة' : 'Filter by category'}
            value={categorySlug}
            onChange={(e) => setCategorySlug(e.target.value)}
            className="rounded-lg border bg-background px-2.5 py-1 text-xs font-medium text-foreground"
          >
            <option value="">{isAr ? 'كل الفئات' : 'All Categories'}</option>
            <option value="real-estate">{isAr ? 'عقارات' : 'Real Estate'}</option>
            <option value="cars">{isAr ? 'سيارات' : 'Cars'}</option>
            <option value="home-appliances">{isAr ? 'أجهزة منزلية' : 'Home Appliances'}</option>
            <option value="services">{isAr ? 'خدمات' : 'Services'}</option>
            <option value="building-materials">{isAr ? 'مواد بناء' : 'Building Materials'}</option>
            <option value="fashion">{isAr ? 'موضة وأزياء' : 'Fashion'}</option>
          </select>
        }
      />

      {isLoading ? (
        <LoadingState message={isAr ? 'جارٍ تحميل تحليلات السوق...' : 'Loading market analytics...'} />
      ) : isError ? (
        <ErrorState
          message={
            error instanceof Error
              ? error.message
              : isAr
                ? 'تعذر تحميل بيانات السوق'
                : 'Failed to load market overview'
          }
          onRetry={() => refetch()}
        />
      ) : !data ? (
        <EmptyState
          title={isAr ? 'لا توجد بيانات متاحة' : 'No analytics data available'}
          description={
            isAr
              ? 'لم يتم تسجيل نشاط سوقي في الفترة المحددة.'
              : 'No marketplace activity recorded in the selected window.'
          }
        />
      ) : (
        <>
          {/* KPI Grid */}
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
            <StatCard
              title={isAr ? 'إجمالي المفضلة' : 'Total Favorites'}
              value={formatNumber(data.kpis.totalFavorites, locale)}
              subtitle={isAr ? 'إجراءات حفظ موثقة' : 'Verified save actions'}
              icon={<Bookmark className="h-5 w-5 text-blue-500" />}
            />
            <StatCard
              title={isAr ? 'وصول المشاهدين لكل إعلان' : 'Listing-Viewer Reach'}
              value={formatNumber(data.kpis.listingViewerReach, locale)}
              subtitle={
                isAr
                  ? `إجمالي المشاهدات: ${formatNumber(data.kpis.totalViews, locale)}`
                  : `Total views: ${formatNumber(data.kpis.totalViews, locale)}`
              }
              icon={<Eye className="h-5 w-5 text-cyan-500" />}
            />
            <StatCard
              title={isAr ? 'جهات اتصال فريدة (مُزال التكرار)' : 'Deduplicated Contacts'}
              value={formatNumber(data.kpis.contacts.uniqueContactPairs, locale)}
              subtitle={
                isAr
                  ? `كشف هاتف: ${data.kpis.contacts.uniquePhoneRevealPairs} | محادثات: ${data.kpis.contacts.conversationsStarted} | أول رسالة: ${data.kpis.contacts.conversationsWithFirstMessage}`
                  : `Phone: ${data.kpis.contacts.uniquePhoneRevealPairs} | Chats: ${data.kpis.contacts.conversationsStarted} | 1st Msg: ${data.kpis.contacts.conversationsWithFirstMessage}`
              }
              icon={<MessageSquare className="h-5 w-5 text-emerald-500" />}
            />
            <StatCard
              title={isAr ? 'معدل التواصل لكل إعلان' : 'Per-Listing Contact Rate'}
              value={
                data.kpis.contacts.perListingContactRatePct !== null
                  ? `${data.kpis.contacts.perListingContactRatePct}%`
                  : isAr
                    ? 'غير متاح'
                    : 'N/A'
              }
              subtitle={
                isAr
                  ? `مقارنات يومية: ${formatNumber(data.kpis.comparisonEvents, locale)}`
                  : `Daily comparisons: ${formatNumber(data.kpis.comparisonEvents, locale)}`
              }
              icon={<GitCompareArrows className="h-5 w-5 text-violet-500" />}
            />
          </div>

          {/* Explicit listingViewerReach & Cross-Listing Unique Viewers Disclaimers */}
          <div className="grid grid-cols-1 gap-4 lg:grid-cols-2">
            <Card className="border-blue-500/30 bg-blue-500/5 p-4 text-xs">
              <div
                data-testid="listing-viewer-reach-disclaimer"
                className="flex items-start gap-3"
              >
                <Info className="mt-0.5 h-4 w-4 shrink-0 text-blue-500" />
                <div className="space-y-0.5">
                  <p className="font-semibold text-foreground">
                    {isAr
                      ? 'توضيح نطاق وصول المشاهدين (listingViewerReach)'
                      : 'Listing-Viewer Reach Scope'}
                  </p>
                  <p className="text-muted-foreground">
                    {isAr
                      ? 'يمثل هذا الرقم مجموع المشاهدين الفريدين لكل إعلان على حدة، وليس إجمالي المستخدمين الفريدين عبر المنصة بالكامل.'
                      : data.metricAvailability.listingViewerReachNote}
                  </p>
                </div>
              </div>
            </Card>

            <UnavailableMetricCard
              testId="cross-listing-unique-viewers-unavailable"
              titleAr="المستخدمون الفريدون عبر جميع الإعلانات"
              titleEn="Platform-Wide Cross-Listing Unique Viewers"
              reasonAr="معرّف المشاهد مشفّر على مستوى كل إعلان؛ لا يتم تتبع المستخدم الفريد عبر إعلانات متعددة."
              reasonEn={data.metricAvailability.crossListingUniqueViewers.reason}
            />
          </div>

          {/* Separated Interest Conversion Widget */}
          <InterestConversionWidget data={data.interestConversion} />

          {/* Historical Activity Chart */}
          <Card className="p-5">
            <h2 className="mb-4 text-base font-semibold">
              {isAr ? 'النشاط اليومي التاريخي' : 'Historical Daily Activity'}
            </h2>
            <div className="h-72 w-full" dir="ltr">
              <ResponsiveContainer width="100%" height="100%">
                <AreaChart data={data.historicalActivity}>
                  <CartesianGrid strokeDasharray="3 3" stroke="hsl(var(--border))" />
                  <XAxis dataKey="day" tick={{ fontSize: 11 }} />
                  <YAxis tick={{ fontSize: 11 }} />
                  <Tooltip />
                  <Area
                    type="monotone"
                    dataKey="views"
                    name={isAr ? 'المشاهدات' : 'Views'}
                    stroke="#06B6D4"
                    fill="#06B6D4"
                    fillOpacity={0.15}
                    isAnimationActive={false}
                  />
                  <Area
                    type="monotone"
                    dataKey="favorites"
                    name={isAr ? 'المفضلة' : 'Favorites'}
                    stroke="#3B82F6"
                    fill="#3B82F6"
                    fillOpacity={0.2}
                    isAnimationActive={false}
                  />
                  <Area
                    type="monotone"
                    dataKey="contacts"
                    name={isAr ? 'التواصل الفريد' : 'Unique Contacts'}
                    stroke="#22C55E"
                    fill="#22C55E"
                    fillOpacity={0.2}
                    isAnimationActive={false}
                  />
                </AreaChart>
              </ResponsiveContainer>
            </div>
          </Card>

          {/* Popular Categories & Regional Demand */}
          <div className="grid grid-cols-1 gap-6 lg:grid-cols-2">
            <Card className="p-5">
              <h2 className="mb-4 text-base font-semibold">
                {isAr ? 'الفئات الأكثر طلباً' : 'Popular Categories'}
              </h2>
              {data.popularCategories.length === 0 ? (
                <p className="text-sm text-muted-foreground">
                  {isAr ? 'لا توجد بيانات فئات.' : 'No category activity yet.'}
                </p>
              ) : (
                <div className="h-64 w-full" dir="ltr">
                  <ResponsiveContainer width="100%" height="100%">
                    <BarChart
                      data={data.popularCategories.map((c) => ({
                        name: isAr ? c.nameAr : c.nameEn,
                        favorites: c.favorites,
                        contacts: c.uniqueContacts,
                      }))}
                    >
                      <CartesianGrid strokeDasharray="3 3" stroke="hsl(var(--border))" />
                      <XAxis dataKey="name" tick={{ fontSize: 11 }} />
                      <YAxis tick={{ fontSize: 11 }} />
                      <Tooltip />
                      <Bar dataKey="favorites" fill="#3B82F6" isAnimationActive={false} />
                      <Bar dataKey="contacts" fill="#22C55E" isAnimationActive={false} />
                    </BarChart>
                  </ResponsiveContainer>
                </div>
              )}
            </Card>

            <Card className="p-5">
              <div className="mb-3">
                <h2 className="text-base font-semibold">
                  {isAr ? 'الطلب الإقليمي حسب المحافظة' : 'Regional Demand by Governorate'}
                </h2>
                <p className="text-xs text-muted-foreground">
                  {isAr
                    ? 'بناءً على الموقع الجغرافي للإعلانات (لا يتم تتبع موقع المشاهدين).'
                    : data.metricAvailability.regionalDemandNote}
                </p>
              </div>
              {data.regionalDemand.length === 0 ? (
                <p className="text-sm text-muted-foreground">
                  {isAr ? 'لا توجد بيانات إقليمية.' : 'No regional demand data yet.'}
                </p>
              ) : (
                <div className="space-y-2.5">
                  {data.regionalDemand.slice(0, 8).map((r) => (
                    <div
                      key={r.governorateId}
                      className="flex items-center justify-between rounded-lg border px-3 py-2 text-xs"
                    >
                      <span className="font-semibold">
                        {isAr ? r.nameAr : r.nameEn}
                      </span>
                      <div className="flex items-center gap-3 text-muted-foreground">
                        <span>
                          {isAr ? 'مشاهدات' : 'Views'}: <strong>{r.views}</strong>
                        </span>
                        <span>
                          {isAr ? 'مفضلة' : 'Favs'}: <strong>{r.favorites}</strong>
                        </span>
                        <span>
                          {isAr ? 'تواصل' : 'Contacts'}: <strong>{r.uniqueContacts}</strong>
                        </span>
                      </div>
                    </div>
                  ))}
                </div>
              )}
            </Card>
          </div>

          {/* Multi-Signal Trending Listings Table */}
          <Card className="p-5">
            <div className="mb-4 flex items-center gap-2">
              <TrendingUp className="h-4 w-4 text-primary" />
              <h2 className="text-base font-semibold">
                {isAr
                  ? 'الإعلانات الرائجة (ترتيب متعدد الإشارات)'
                  : 'Trending Listings (Multi-Signal Ranking)'}
              </h2>
            </div>
            {data.trendingListings.length === 0 ? (
              <p className="text-sm text-muted-foreground">
                {isAr
                  ? 'لا توجد إعلانات نشطة مسجلة في هذه الفترة.'
                  : 'No active trending listings in this timeframe.'}
              </p>
            ) : (
              <div className="overflow-x-auto">
                <table className="w-full text-start text-xs">
                  <thead>
                    <tr className="border-b text-muted-foreground">
                      <th className="py-2 text-start">{isAr ? 'الإعلان' : 'Listing'}</th>
                      <th className="py-2 text-start">{isAr ? 'الفئة' : 'Category'}</th>
                      <th className="py-2 text-end">{isAr ? 'السعر' : 'Price'}</th>
                      <th className="py-2 text-end">{isAr ? 'مشاهدون فريدون' : 'Unique Viewers'}</th>
                      <th className="py-2 text-end">{isAr ? 'مفضلة' : 'Favorites'}</th>
                      <th className="py-2 text-end">{isAr ? 'مقارنات' : 'Comparisons'}</th>
                      <th className="py-2 text-end">{isAr ? 'تواصل فريد' : 'Contacts'}</th>
                    </tr>
                  </thead>
                  <tbody>
                    {data.trendingListings.map((item) => (
                      <tr
                        key={item.listingId}
                        onClick={() =>
                          navigate(`/intelligence/products?id=${item.listingId}`)
                        }
                        className="cursor-pointer border-b last:border-0 hover:bg-muted/40"
                      >
                        <td className="py-2.5 font-medium">{item.title}</td>
                        <td className="py-2.5 text-muted-foreground">
                          {isAr ? item.categoryNameAr : item.categoryNameEn}
                        </td>
                        <td className="py-2.5 text-end font-semibold">
                          {formatEgp(item.price, locale)}
                        </td>
                        <td className="py-2.5 text-end">{item.uniqueViewers}</td>
                        <td className="py-2.5 text-end">{item.favorites}</td>
                        <td className="py-2.5 text-end">{item.comparisons}</td>
                        <td className="py-2.5 text-end font-semibold text-emerald-500">
                          {item.uniqueContacts}
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            )}
          </Card>
        </>
      )}
    </div>
  );
}
