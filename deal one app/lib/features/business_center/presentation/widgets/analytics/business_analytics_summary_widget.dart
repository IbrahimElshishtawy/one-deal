import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/features/business_center/presentation/providers/business_analytics_provider.dart';
import 'package:market_space/features/business_center/presentation/widgets/common/business_center_state_widgets.dart';

class BusinessAnalyticsSummaryWidget extends ConsumerWidget {
  const BusinessAnalyticsSummaryWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final range = ref.watch(businessAnalyticsRangeProvider);
    final analyticsAsync = ref.watch(businessAnalyticsProvider);

    return BusinessCenterSectionShell(
      key: const Key('business_analytics_summary_widget'),
      title: isArabic ? 'تحليلات وإحصائيات الأداء' : 'Business Analytics',
      icon: Icons.insights_rounded,
      trailing: DropdownButton<String>(
        value: range,
        underline: const SizedBox.shrink(),
        items: [
          DropdownMenuItem(
            value: '7d',
            child: Text(isArabic ? '7 أيام' : '7d'),
          ),
          DropdownMenuItem(
            value: '30d',
            child: Text(isArabic ? '30 يوم' : '30d'),
          ),
          DropdownMenuItem(
            value: '90d',
            child: Text(isArabic ? '90 يوم' : '90d'),
          ),
          DropdownMenuItem(
            value: 'all',
            child: Text(isArabic ? 'الكل' : 'All'),
          ),
        ],
        onChanged: (v) {
          if (v != null) {
            ref.read(businessAnalyticsRangeProvider.notifier).state = v;
          }
        },
      ),
      child: analyticsAsync.when(
        loading: () => const BusinessCenterLoadingWidget(),
        error: (_, _) => BusinessCenterErrorWidget(
          message: isArabic
              ? 'فشل تحميل التحليلات'
              : 'Failed to load analytics',
          onRetry: () => ref.invalidate(businessAnalyticsProvider),
        ),
        data: (analytics) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      '${isArabic ? 'المشاهدات' : 'Views'}: ${analytics.totalViews}',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      '${isArabic ? 'نقرات التواصل' : 'Contact Clicks'}: ${analytics.totalContactClicks}',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      '${isArabic ? 'المفضلة' : 'Favorites'}: ${analytics.totalFavorites}',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      '${isArabic ? 'معدل التحويل' : 'Conversion'}: ${analytics.inquiryConversionRate}%',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                ],
              ),
              if (analytics.topViewedListings.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  isArabic ? 'الأكثر مشاهدة' : 'Most Viewed Listings',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: DealOneTokens.textPrimaryOf(context),
                  ),
                ),
                ...analytics.topViewedListings
                    .take(3)
                    .map(
                      (l) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          l.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5),
                        ),
                        trailing: Text(
                          '${l.viewsCount} ${isArabic ? 'مشاهدة' : 'views'}',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: DealOneTokens.textSecondaryOf(context),
                          ),
                        ),
                      ),
                    ),
              ],
            ],
          );
        },
      ),
    );
  }
}
