import React, { useMemo, useState } from 'react';
import {
  Bar,
  BarChart,
  CartesianGrid,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from 'recharts';
import {
  Award,
  FileBarChart2,
  FlaskConical,
  Megaphone,
  Sparkles,
  Star,
} from 'lucide-react';
import { useI18n } from '../../../core/i18n/I18nContext';
import { useToast } from '../../../components/ToastContext';
import { Button, Card, StatusBadge } from '../../../components/ui';
import { IntelligenceHeader } from '../components/IntelligenceHeader';
import {
  DEMO_COMMERCIAL_REPORT_SERIES,
  DEMO_SELLER_OPPORTUNITIES,
  formatEgp,
  formatNumber,
  INITIAL_DEMO_CAMPAIGNS,
  INITIAL_DEMO_FEATURED_LISTINGS,
  type DemoCampaignItem,
  type DemoFeaturedListing,
} from '../data/intelligenceMockData';

export function CommercialOperationsPage() {
  const { locale } = useI18n();
  const isAr = locale === 'ar';
  const { notify } = useToast();

  const [featuredListings, setFeaturedListings] = useState<DemoFeaturedListing[]>(
    INITIAL_DEMO_FEATURED_LISTINGS,
  );
  const [campaigns, setCampaigns] = useState<DemoCampaignItem[]>(
    INITIAL_DEMO_CAMPAIGNS,
  );
  const [campaignFilter, setCampaignFilter] = useState<
    'all' | 'sponsored' | 'category' | 'regional'
  >('all');

  const filteredCampaigns = useMemo(
    () =>
      campaignFilter === 'all'
        ? campaigns
        : campaigns.filter((c) => c.scopeType === campaignFilter),
    [campaigns, campaignFilter],
  );

  const reportSeries = useMemo(
    () =>
      DEMO_COMMERCIAL_REPORT_SERIES.map((r) => ({
        ...r,
        month: isAr ? r.monthAr : r.monthEn,
      })),
    [isAr],
  );

  const toggleDemoFeatured = (id: string) => {
    setFeaturedListings((prev) =>
      prev.map((item) =>
        item.id === id ? { ...item, isFeatured: !item.isFeatured } : item,
      ),
    );
    notify(
      isAr
        ? 'تم تحديث حالة التمييز محلياً (وضع تجريبي فقط — لم يتم إرسال أي طلب للخادم).'
        : 'Featured toggle updated locally (Demo-only — no backend or billing action).',
      'info',
    );
  };

  const cycleCampaignStatus = (id: string) => {
    setCampaigns((prev) =>
      prev.map((cmp) => {
        if (cmp.id !== id) return cmp;
        const nextStatus =
          cmp.status === 'active'
            ? 'paused'
            : cmp.status === 'paused'
              ? 'active'
              : 'active';
        return { ...cmp, status: nextStatus };
      }),
    );
    notify(
      isAr
        ? 'تم تحديث حالة الحملة التوضيحية محلياً (تجريبي فقط).'
        : 'Demo campaign status updated locally (Demo-only).',
      'info',
    );
  };

  return (
    <div className="space-y-6" data-testid="intelligence-commercial-page">
      <IntelligenceHeader
        titleAr="العمليات التجارية (واجهة تجريبية مستقبلية)"
        titleEn="Commercial Operations (Demo-Only UI)"
        subtitleAr="نموذج إداري للإعلانات المميزة، مواضع الرعاية، حملات الفئات والمحافظات، وفرص ترويج البائعين."
        subtitleEn="Administrative preview for featured listings, sponsored placements, category/regional campaigns, and seller promotions."
        isDemoOnly={true}
        extraBadge={
          <span className="inline-flex items-center gap-1 rounded-full bg-amber-500/20 px-2.5 py-0.5 text-[11px] font-bold text-amber-700 dark:text-amber-300">
            <FlaskConical className="h-3 w-3" />
            {isAr ? 'أدوات تحكم تجريبية فقط' : 'Demo-Only Controls'}
          </span>
        }
      />

      {/* Explicit Demo-Only Financial/Ad Disclaimer */}
      <Card className="border-amber-500/35 bg-amber-500/5 p-4 text-xs">
        <p className="font-bold text-amber-700 dark:text-amber-300">
          {isAr
            ? 'تنبيه هام: جميع عناصر التحكم في هذه الصفحة تجريبية (Demo-Only)'
            : 'Important Notice: All Controls on This Screen Are Demo-Only'}
        </p>
        <p className="mt-1 text-muted-foreground">
          {isAr
            ? 'لا توجد أي عمليات دفع أو فوترة أو تشغيل إعلانات حقيقية. التغييرات تُحفظ في الذاكرة المحلية للعرض التصميمي فقط.'
            : 'No live ad delivery, billing, or financial operations are connected. Interactions update local UI preview state only.'}
        </p>
      </Card>

      {/* 1. Featured Listings & Sponsored Placements */}
      <Card className="p-5">
        <div className="mb-4 flex flex-wrap items-center justify-between gap-2">
          <div className="flex items-center gap-2">
            <Star className="h-4 w-4 text-amber-500" />
            <div>
              <h2 className="text-base font-bold">
                {isAr ? 'الإعلانات المميزة ومواضع الترويج' : 'Featured Listings & Spotlight Slots'}
              </h2>
              <p className="text-xs text-muted-foreground">
                {isAr ? 'تحكم تجريبي في إبراز الإعلانات الأعلى طلباً' : 'Demo-only toggles for high-demand featured placements'}
              </p>
            </div>
          </div>
          <span className="rounded-full border border-amber-500/40 bg-amber-500/10 px-2.5 py-0.5 text-[11px] font-semibold text-amber-600 dark:text-amber-400">
            {isAr ? 'تجريبي فقط' : 'Demo Only'}
          </span>
        </div>

        <div className="overflow-x-auto">
          <table className="w-full text-start text-xs">
            <thead>
              <tr className="border-b text-muted-foreground">
                <th className="pb-2.5 text-start font-semibold">{isAr ? 'الإعلان' : 'Listing'}</th>
                <th className="pb-2.5 text-start font-semibold">{isAr ? 'الموضع' : 'Placement Slot'}</th>
                <th className="pb-2.5 text-start font-semibold">{isAr ? 'السعر' : 'Price'}</th>
                <th className="pb-2.5 text-start font-semibold">{isAr ? 'نسبة النقر التوضيحية' : 'Demo CTR'}</th>
                <th className="pb-2.5 text-start font-semibold">{isAr ? 'الحالة' : 'Status'}</th>
                <th className="pb-2.5 text-end font-semibold">{isAr ? 'تحكم تجريبي' : 'Demo Control'}</th>
              </tr>
            </thead>
            <tbody className="divide-y">
              {featuredListings.map((item) => (
                <tr key={item.id}>
                  <td className="py-3 pe-3">
                    <p className="font-semibold">{item.titleAr}</p>
                    <p className="text-[11px] text-muted-foreground">
                      {item.categoryNameAr} • {item.governorateAr}
                    </p>
                  </td>
                  <td className="py-3 pe-2 text-muted-foreground">{item.slotLabelAr}</td>
                  <td className="py-3 pe-2 font-semibold text-amber-600 dark:text-amber-400">
                    {formatEgp(item.priceEgp, locale)}
                  </td>
                  <td className="py-3 pe-2 font-semibold">{item.demoCtrPct}%</td>
                  <td className="py-3 pe-2">
                    <StatusBadge status={item.isFeatured ? 'ACTIVE' : 'DRAFT'} />
                  </td>
                  <td className="py-3 text-end">
                    <Button
                      size="sm"
                      variant={item.isFeatured ? 'outline' : 'primary'}
                      onClick={() => toggleDemoFeatured(item.id)}
                    >
                      {item.isFeatured
                        ? isAr
                          ? 'إيقاف (تجريبي)'
                          : 'Unfeature (Demo)'
                        : isAr
                          ? 'تمييز (تجريبي)'
                          : 'Feature (Demo)'}
                    </Button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </Card>

      {/* 2. Sponsored Placements, Category Campaigns & Regional Campaigns */}
      <Card className="p-5">
        <div className="mb-4 flex flex-wrap items-center justify-between gap-3">
          <div className="flex items-center gap-2">
            <Megaphone className="h-4 w-4 text-primary" />
            <div>
              <h2 className="text-base font-bold">
                {isAr
                  ? 'حملات الفئات، الحملات الإقليمية، ومواضع الرعاية'
                  : 'Sponsored Placements, Category & Regional Campaigns'}
              </h2>
              <p className="text-xs text-muted-foreground">
                {isAr ? 'معاينة تخطيطية للحملات التسويقية المستقبلية' : 'Planning preview for future commercial campaigns'}
              </p>
            </div>
          </div>

          <div className="flex flex-wrap gap-1.5">
            {(
              [
                ['all', isAr ? 'الكل' : 'All'],
                ['sponsored', isAr ? 'مواضع رعاية' : 'Sponsored'],
                ['category', isAr ? 'حملات الفئات' : 'Category'],
                ['regional', isAr ? 'حملات إقليمية' : 'Regional'],
              ] as const
            ).map(([key, label]) => (
              <Button
                key={key}
                size="sm"
                variant={campaignFilter === key ? 'primary' : 'outline'}
                onClick={() => setCampaignFilter(key)}
              >
                {label}
              </Button>
            ))}
          </div>
        </div>

        <div className="grid gap-3 md:grid-cols-2">
          {filteredCampaigns.map((cmp) => (
            <div
              key={cmp.id}
              className="flex flex-col justify-between rounded-xl border bg-background/50 p-4"
            >
              <div className="space-y-1.5">
                <div className="flex items-center justify-between gap-2">
                  <span className="rounded-full bg-primary/10 px-2 py-0.5 text-[11px] font-semibold text-primary">
                    {cmp.scopeType === 'sponsored'
                      ? isAr
                        ? 'موضع رعاية (تجريبي)'
                        : 'Sponsored (Demo)'
                      : cmp.scopeType === 'category'
                        ? isAr
                          ? 'حملة فئة (تجريبي)'
                          : 'Category (Demo)'
                        : isAr
                          ? 'حملة إقليمية (تجريبي)'
                          : 'Regional (Demo)'}
                  </span>
                  <StatusBadge status={cmp.status.toUpperCase()} />
                </div>
                <p className="text-sm font-bold">{isAr ? cmp.nameAr : cmp.nameEn}</p>
                <p className="text-xs text-muted-foreground">{cmp.targetAr}</p>
              </div>
              <div className="mt-4 flex items-center justify-between border-t pt-3 text-xs">
                <div className="flex gap-4 text-muted-foreground">
                  <span>
                    {isAr ? 'الوصول التقديري' : 'Est. Reach'}:{' '}
                    <strong className="text-foreground">{formatNumber(cmp.estimatedReach)}</strong>
                  </span>
                  <span>
                    {isAr ? 'تحويل' : 'Conv.'}:{' '}
                    <strong className="text-emerald-600 dark:text-emerald-400">
                      {cmp.demoConversionPct}%
                    </strong>
                  </span>
                </div>
                <Button
                  size="sm"
                  variant="outline"
                  onClick={() => cycleCampaignStatus(cmp.id)}
                >
                  {cmp.status === 'active'
                    ? isAr
                      ? 'إيقاف مؤقت'
                      : 'Pause'
                    : isAr
                      ? 'تفعيل تجريبي'
                      : 'Activate Demo'}
                </Button>
              </div>
            </div>
          ))}
        </div>
      </Card>

      {/* 3. Seller Promotion Opportunities + Commercial Performance Reports */}
      <div className="grid gap-6 lg:grid-cols-2">
        <Card className="p-5">
          <div className="mb-4 flex items-center gap-2">
            <Sparkles className="h-4 w-4 text-amber-500" />
            <div>
              <h2 className="text-base font-bold">
                {isAr ? 'فرص ترويج البائعين' : 'Seller Promotion Opportunities'}
              </h2>
              <p className="text-xs text-muted-foreground">
                {isAr
                  ? 'بائعون موثقون لديهم إعلانات عالية التفاعل مرشحون للترقية الترويجية'
                  : 'Verified sellers with high-intent listings eligible for future promotion'}
              </p>
            </div>
          </div>
          <div className="space-y-3">
            {DEMO_SELLER_OPPORTUNITIES.map((opp) => (
              <div
                key={opp.id}
                className="rounded-xl border bg-background/50 p-3.5 text-xs"
              >
                <div className="flex items-center justify-between gap-2">
                  <span className="font-bold">{opp.sellerNameAr}</span>
                  <span className="inline-flex items-center gap-1 rounded-full bg-emerald-500/15 px-2 py-0.5 font-bold text-emerald-600 dark:text-emerald-400">
                    <Award className="h-3 w-3" />+{opp.estimatedLiftPct}%
                  </span>
                </div>
                <p className="mt-1 text-muted-foreground">
                  {opp.categoryNameAr} • {opp.governorateAr} •{' '}
                  {formatNumber(opp.highIntentFavorites)} {isAr ? 'حفظ عالي النية' : 'high-intent saves'}
                </p>
                <p className="mt-2 font-medium text-foreground/90">{opp.recommendedActionAr}</p>
              </div>
            ))}
          </div>
        </Card>

        <Card className="p-5">
          <div className="mb-4 flex items-center justify-between gap-2">
            <div className="flex items-center gap-2">
              <FileBarChart2 className="h-4 w-4 text-primary" />
              <div>
                <h2 className="text-base font-bold">
                  {isAr ? 'تقارير الأداء التجاري (توضيحية)' : 'Commercial Performance Reports (Demo)'}
                </h2>
                <p className="text-xs text-muted-foreground">
                  {isAr ? 'نقرات الإعلانات المميزة والعملاء المحتملين شهرياً' : 'Monthly demo featured clicks and campaign leads'}
                </p>
              </div>
            </div>
            <Button
              size="sm"
              variant="outline"
              onClick={() =>
                notify(
                  isAr
                    ? 'التصدير متاح كمعاينة تجريبية فقط بدون بيانات مالية فعلية.'
                    : 'Export is demo-only with synthetic commercial data.',
                  'info',
                )
              }
            >
              {isAr ? 'تصدير تجريبي' : 'Demo Export'}
            </Button>
          </div>
          <div className="h-64 w-full">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={reportSeries}>
                <CartesianGrid strokeDasharray="3 3" stroke="hsl(var(--border))" />
                <XAxis dataKey="month" tick={{ fontSize: 11 }} stroke="hsl(var(--muted-foreground))" />
                <YAxis tick={{ fontSize: 11 }} stroke="hsl(var(--muted-foreground))" />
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
                  dataKey="featuredClicks"
                  name={isAr ? 'نقرات المميز (توضيحي)' : 'Featured Clicks (Demo)'}
                  fill="#3B82F6"
                  radius={[6, 6, 0, 0]}
                />
                <Bar
                  isAnimationActive={false}
                  dataKey="campaignLeads"
                  name={isAr ? 'فرص تواصل (توضيحي)' : 'Campaign Leads (Demo)'}
                  fill="#F59E0B"
                  radius={[6, 6, 0, 0]}
                />
              </BarChart>
            </ResponsiveContainer>
          </div>
        </Card>
      </div>
    </div>
  );
}
