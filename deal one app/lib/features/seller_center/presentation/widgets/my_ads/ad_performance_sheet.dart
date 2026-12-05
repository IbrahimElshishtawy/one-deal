import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/seller_center/application/providers/my_ads_providers.dart';
import 'package:market_space/features/seller_center/domain/entities/my_ads_models.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';
import 'package:market_space/shared/widgets/app_loading_indicator.dart';

/// Bottom sheet displaying real, backend-sourced per-listing performance metrics
/// (`GET /seller-center/listings/:id/analytics`): total views, unique daily views,
/// last 7d & 30d views, 7-day bar chart, favorites, inquiries, and contact reveals.
class AdPerformanceSheet extends ConsumerWidget {
  final SellerListingItemEntity ad;

  const AdPerformanceSheet({super.key, required this.ad});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final analyticsAsync = ref.watch(listingAnalyticsProvider(ad.id));
    final analytics = analyticsAsync.valueOrNull;

    final totalViews = analytics?.totalViews ?? ad.viewsCount;
    final favoritesCount = analytics?.favoritesCount ?? ad.favoritesCount;
    final inquiriesCount = analytics?.inquiriesCount ?? ad.inquiriesCount;
    final contactReveals =
        analytics?.contactRevealsCount ?? ad.contactRevealsCount;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: DealOneTokens.cardBorderOf(context),
                  borderRadius: AppRadii.full,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              isArabic ? 'تفاصيل أداء الإعلان' : 'Advertisement Performance',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: DealOneTokens.textPrimaryOf(context),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              ad.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                color: DealOneTokens.textSecondaryOf(context),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.9,
              children: [
                _MetricCard(
                  icon: Icons.visibility_outlined,
                  label: isArabic ? 'إجمالي المشاهدات' : 'Total Views',
                  value: '$totalViews',
                  accent: DealOneTokens.navy,
                ),
                _MetricCard(
                  icon: Icons.favorite_border_rounded,
                  label: isArabic ? 'الإضافة للمفضلة' : 'Favorites',
                  value: '$favoritesCount',
                  accent: DealOneTokens.dangerRed,
                ),
                _MetricCard(
                  icon: Icons.chat_bubble_outline_rounded,
                  label: isArabic ? 'الرسائل والاستفسارات' : 'Inquiries',
                  value: '$inquiriesCount',
                  accent: DealOneTokens.successGreen,
                ),
                _MetricCard(
                  icon: Icons.phone_in_talk_outlined,
                  label: isArabic ? 'كشف رقم التواصل' : 'Contact Reveals',
                  value: '$contactReveals',
                  accent: DealOneTokens.amberWarm,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            analyticsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: DealOneDotLoader(dotSize: 8)),
              ),
              error: (_, _) => Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: DealOneTokens.softTileBgOf(context),
                  borderRadius: AppRadii.md,
                  border: Border.all(
                    color: DealOneTokens.cardBorderOf(context),
                  ),
                ),
                child: Text(
                  isArabic
                      ? 'تعذر تحميل التوزيع الزمني للمشاهدات حالياً؛ يتم عرض الإحصائيات الأساسية.'
                      : 'Unable to load time-series views right now; showing recorded totals.',
                  style: TextStyle(
                    fontSize: 12,
                    color: DealOneTokens.textSecondaryOf(context),
                  ),
                ),
              ),
              data: (data) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _CompactMetricTile(
                          label: isArabic ? 'آخر 7 أيام' : 'Last 7 Days',
                          value: '${data.viewsLast7Days}',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _CompactMetricTile(
                          label: isArabic ? 'آخر 30 يوماً' : 'Last 30 Days',
                          value: '${data.viewsLast30Days}',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _CompactMetricTile(
                          label: isArabic ? 'مشاهدات فريدة' : 'Unique Viewers',
                          value: '${data.uniqueViews}',
                        ),
                      ),
                    ],
                  ),
                  if (data.dailyViews.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    _DailyViewsChart(
                      points: data.dailyViews,
                      isArabic: isArabic,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactMetricTile extends StatelessWidget {
  final String label;
  final String value;

  const _CompactMetricTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: DealOneTokens.softTileBgOf(context),
        borderRadius: AppRadii.md,
        border: Border.all(color: DealOneTokens.cardBorderOf(context)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: DealOneTokens.textPrimaryOf(context),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: DealOneTokens.textSecondaryOf(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyViewsChart extends StatelessWidget {
  final List<DailyViewPoint> points;
  final bool isArabic;

  const _DailyViewsChart({required this.points, required this.isArabic});

  @override
  Widget build(BuildContext context) {
    final maxViews = points.fold<int>(
      1,
      (prev, e) => e.views > prev ? e.views : prev,
    );

    return Container(
      key: const Key('ad_performance_daily_chart'),
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: DealOneTokens.cardSurfaceOf(context),
        borderRadius: AppRadii.md,
        border: Border.all(color: DealOneTokens.cardBorderOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isArabic
                ? 'المشاهدات اليومية (آخر 7 أيام)'
                : 'Daily Views (Last 7 Days)',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: DealOneTokens.textPrimaryOf(context),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 92,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: points.map((p) {
                final ratio = (p.views / maxViews).clamp(0.06, 1.0);
                final shortLabel = p.date.length >= 10
                    ? p.date.substring(5, 10)
                    : p.date;
                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        '${p.views}',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: DealOneTokens.textSecondaryOf(context),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Flexible(
                        child: FractionallySizedBox(
                          heightFactor: ratio,
                          child: Container(
                            width: 16,
                            decoration: BoxDecoration(
                              color: p.views > 0
                                  ? DealOneTokens.navy
                                  : DealOneTokens.cardBorderOf(context),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(5),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        shortLabel,
                        style: TextStyle(
                          fontSize: 9.5,
                          color: DealOneTokens.textSecondaryOf(context),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DealOneTokens.cardSurfaceOf(context),
        borderRadius: AppRadii.md,
        border: Border.all(color: DealOneTokens.cardBorderOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: DealOneTokens.textSecondaryOf(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: DealOneTokens.textPrimaryOf(context),
            ),
          ),
        ],
      ),
    );
  }
}
