import React, { useState } from 'react';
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
import { Search } from 'lucide-react';
import { useI18n } from '../../../core/i18n/I18nContext';
import {
  Card,
  EmptyState,
  ErrorState,
  Input,
  LoadingState,
  StatCard,
} from '../../../components/ui';
import { IntelligenceHeader } from '../components/IntelligenceHeader';
import {
  InterestConversionWidget,
  UnavailableMetricCard,
} from '../components/InterestConversionWidget';
import {
  useProductDetailIntelligence,
  useProductIntelligenceList,
  type IntelligenceTimeframe,
  type ProductIntelSort,
} from '../api/intelligenceApi';
import { formatEgp, formatNumber } from '../data/intelligenceMockData';

export function ProductIntelligencePage() {
  const { locale } = useI18n();
  const isAr = locale === 'ar';
  const [searchParams, setSearchParams] = useSearchParams();

  const [timeframe, setTimeframe] = useState<IntelligenceTimeframe>('30d');
  const [search, setSearch] = useState('');
  const [sortBy, setSortBy] = useState<ProductIntelSort>('score');
  const selectedId = searchParams.get('id');

  const listQuery = useProductIntelligenceList({
    timeframe,
    search,
    sortBy,
    page: 1,
    limit: 20,
  });

  const activeListingId =
    selectedId || listQuery.data?.data[0]?.listingId || null;

  const detailQuery = useProductDetailIntelligence(activeListingId, timeframe);

  return (
    <div data-testid="intelligence-product-page" className="space-y-6">
      <IntelligenceHeader
        titleAr="ذكاء المنتجات والإعلانات"
        titleEn="Product Intelligence"
        subtitleAr="أداء الإعلانات الفعلي: المشاهدات، المشاهدون الفريدون، المفضلة، المقارنات، والتواصل."
        subtitleEn="Real listing performance: views, unique viewers, favorites, comparisons, and contacts."
        timeframe={timeframe}
        onTimeframeChange={setTimeframe}
        onRefresh={() => {
          listQuery.refetch();
          if (activeListingId) detailQuery.refetch();
        }}
        isFetching={listQuery.isFetching || detailQuery.isFetching}
      />

      {/* Search & Sort Controls */}
      <Card className="flex flex-wrap items-center gap-3 p-4">
        <div className="relative min-w-[220px] flex-1">
          <Search className="pointer-events-none absolute start-3 top-2.5 h-4 w-4 text-muted-foreground" />
          <Input
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder={
              isAr ? 'ابحث بعنوان الإعلان...' : 'Search by listing title...'
            }
            className="ps-9"
          />
        </div>
        <select
          value={sortBy}
          onChange={(e) => setSortBy(e.target.value as ProductIntelSort)}
          aria-label={isAr ? 'ترتيب حسب' : 'Sort by'}
          className="rounded-lg border bg-background px-3 py-2 text-xs font-medium"
        >
          <option value="score">
            {isAr ? 'الأعلى تفاعلاً (متعدد الإشارات)' : 'Top Multi-Signal Score'}
          </option>
          <option value="views">{isAr ? 'الأكثر مشاهدة' : 'Most Viewed'}</option>
          <option value="favorites">{isAr ? 'الأكثر حفظاً' : 'Most Favorited'}</option>
          <option value="contacts">{isAr ? 'الأكثر تواصلاً' : 'Most Contacted'}</option>
          <option value="comparisons">{isAr ? 'الأكثر مقارنة' : 'Most Compared'}</option>
        </select>
      </Card>

      {listQuery.isLoading ? (
        <LoadingState
          message={
            isAr ? 'جارٍ تحميل بيانات المنتجات...' : 'Loading product rankings...'
          }
        />
      ) : listQuery.isError ? (
        <ErrorState
          message={
            listQuery.error instanceof Error
              ? listQuery.error.message
              : isAr
                ? 'تعذر تحميل ذكاء المنتجات'
                : 'Failed to load product intelligence'
          }
          onRetry={() => listQuery.refetch()}
        />
      ) : !listQuery.data || listQuery.data.data.length === 0 ? (
        <EmptyState
          title={isAr ? 'لا توجد إعلانات مطابقة' : 'No matching listings'}
          description={
            isAr
              ? 'جرب تعديل كلمات البحث أو النطاق الزمني.'
              : 'Try adjusting your search or timeframe.'
          }
        />
      ) : (
        <div className="grid grid-cols-1 gap-6 xl:grid-cols-12">
          {/* Product Ranking Table */}
          <Card className="p-4 xl:col-span-5">
            <h2 className="mb-3 text-sm font-semibold">
              {isAr ? 'ترتيب الإعلانات' : 'Listing Rankings'} (
              {listQuery.data.meta.total})
            </h2>
            <div className="space-y-2">
              {listQuery.data.data.map((item) => {
                const isSelected = item.listingId === activeListingId;
                return (
                  <button
                    key={item.listingId}
                    type="button"
                    onClick={() => setSearchParams({ id: item.listingId })}
                    className={`w-full rounded-lg border p-3 text-start transition-colors ${
                      isSelected
                        ? 'border-primary bg-primary/10'
                        : 'hover:bg-muted/40'
                    }`}
                  >
                    <div className="flex items-start justify-between gap-2">
                      <p className="line-clamp-1 text-xs font-semibold">
                        {item.title}
                      </p>
                      <span className="shrink-0 text-xs font-bold text-primary">
                        {formatEgp(item.price, locale)}
                      </span>
                    </div>
                    <p className="mt-0.5 text-[11px] text-muted-foreground">
                      {isAr ? item.categoryNameAr : item.categoryNameEn} •{' '}
                      {isAr ? item.governorateAr : item.governorateEn}
                    </p>
                    <div className="mt-2 flex flex-wrap gap-3 text-[11px] text-muted-foreground">
                      <span>
                        {isAr ? 'مشاهدون' : 'Viewers'}:{' '}
                        <strong>{item.uniqueViewers}</strong>
                      </span>
                      <span>
                        {isAr ? 'مفضلة' : 'Favs'}:{' '}
                        <strong>{item.favorites}</strong>
                      </span>
                      <span>
                        {isAr ? 'مقارنات' : 'Comp'}:{' '}
                        <strong>{item.comparisons}</strong>
                      </span>
                      <span>
                        {isAr ? 'تواصل' : 'Contacts'}:{' '}
                        <strong>{item.uniqueContacts}</strong>
                      </span>
                    </div>
                  </button>
                );
              })}
            </div>
          </Card>

          {/* Selected Listing Deep-Dive */}
          <div className="space-y-4 xl:col-span-7">
            {detailQuery.isLoading ? (
              <LoadingState
                message={
                  isAr ? 'جارٍ تحميل تفاصيل الإعلان...' : 'Loading listing details...'
                }
              />
            ) : detailQuery.isError ? (
              <ErrorState
                message={
                  isAr
                    ? 'تعذر تحميل تفاصيل هذا الإعلان'
                    : 'Failed to load listing intelligence'
                }
                onRetry={() => detailQuery.refetch()}
              />
            ) : detailQuery.data ? (
              <>
                <Card className="p-5">
                  <div className="flex flex-wrap items-start justify-between gap-2">
                    <div>
                      <h2 className="text-lg font-bold">
                        {detailQuery.data.listing.title}
                      </h2>
                      <p className="text-xs text-muted-foreground">
                        {isAr
                          ? `${detailQuery.data.listing.category.nameAr} • ${detailQuery.data.listing.cityAr}، ${detailQuery.data.listing.governorateAr}`
                          : `${detailQuery.data.listing.category.nameEn} • ${detailQuery.data.listing.cityEn}, ${detailQuery.data.listing.governorateEn}`}{' '}
                        • {detailQuery.data.listing.sellerName}
                      </p>
                    </div>
                    <span className="text-base font-bold text-primary">
                      {formatEgp(detailQuery.data.listing.price, locale)}
                    </span>
                  </div>

                  <div className="mt-4 grid grid-cols-2 gap-3 sm:grid-cols-4">
                    <StatCard
                      title={isAr ? 'مشاهدون فريدون' : 'Unique Viewers'}
                      value={formatNumber(detailQuery.data.metrics.uniqueViewers, locale)}
                      subtitle={`${isAr ? 'مشاهدات' : 'Views'}: ${detailQuery.data.metrics.views}`}
                    />
                    <StatCard
                      title={isAr ? 'المفضلة' : 'Favorites'}
                      value={formatNumber(detailQuery.data.metrics.favorites, locale)}
                    />
                    <StatCard
                      title={isAr ? 'المقارنات' : 'Comparisons'}
                      value={formatNumber(detailQuery.data.metrics.comparisons, locale)}
                      subtitle={`${isAr ? 'مجموعات' : 'Sets'}: ${detailQuery.data.metrics.uniqueComparisonSets}`}
                    />
                    <StatCard
                      title={isAr ? 'تواصل فريد' : 'Unique Contacts'}
                      value={formatNumber(
                        detailQuery.data.metrics.contacts.uniqueContactPairs,
                        locale,
                      )}
                      subtitle={
                        detailQuery.data.metrics.categoryRank
                          ? `${isAr ? 'الترتيب بالفئة' : 'Category Rank'}: #${detailQuery.data.metrics.categoryRank}/${detailQuery.data.metrics.categoryTotalListings}`
                          : undefined
                      }
                    />
                  </div>
                </Card>

                {/* Daily Performance Chart */}
                <Card className="p-5">
                  <h3 className="mb-3 text-sm font-semibold">
                    {isAr ? 'الأداء التاريخي للإعلان' : 'Listing Historical Performance'}
                  </h3>
                  <div className="h-60 w-full" dir="ltr">
                    <ResponsiveContainer width="100%" height="100%">
                      <AreaChart data={detailQuery.data.historicalPerformance}>
                        <CartesianGrid strokeDasharray="3 3" stroke="hsl(var(--border))" />
                        <XAxis dataKey="day" tick={{ fontSize: 11 }} />
                        <YAxis tick={{ fontSize: 11 }} />
                        <Tooltip />
                        <Area
                          type="monotone"
                          dataKey="views"
                          stroke="#06B6D4"
                          fill="#06B6D4"
                          fillOpacity={0.15}
                          isAnimationActive={false}
                        />
                        <Area
                          type="monotone"
                          dataKey="favorites"
                          stroke="#3B82F6"
                          fill="#3B82F6"
                          fillOpacity={0.2}
                          isAnimationActive={false}
                        />
                        <Area
                          type="monotone"
                          dataKey="contacts"
                          stroke="#22C55E"
                          fill="#22C55E"
                          fillOpacity={0.2}
                          isAnimationActive={false}
                        />
                      </AreaChart>
                    </ResponsiveContainer>
                  </div>
                </Card>

                <InterestConversionWidget
                  data={detailQuery.data.interestConversion}
                />

                {!detailQuery.data.regionalDemand.available && (
                  <UnavailableMetricCard
                    testId="product-viewer-geo-unavailable"
                    titleAr="التوزيع الجغرافي للمشاهدين"
                    titleEn="Viewer Geolocation Breakdown"
                    reasonAr={`لا يتم تتبع الموقع الجغرافي للمشاهدين. موقع الإعلان: ${detailQuery.data.regionalDemand.listingGovernorate.nameAr}.`}
                    reasonEn={detailQuery.data.regionalDemand.reason}
                  />
                )}
              </>
            ) : null}
          </div>
        </div>
      )}
    </div>
  );
}
