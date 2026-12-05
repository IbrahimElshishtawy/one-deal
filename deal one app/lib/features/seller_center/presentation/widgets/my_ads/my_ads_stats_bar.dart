import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/seller_center/domain/entities/my_ads_models.dart';

/// Compact 4-metric KPI summary bar showing real backend-sourced counts
/// for Published, Pending Review, Drafts, and Rejected ads.
/// Tapping any card jumps directly to that status filter.
class MyAdsStatsBar extends StatelessWidget {
  final MyAdsStatusCounts counts;
  final bool isLoading;
  final MyAdsStatusFilter activeFilter;
  final ValueChanged<MyAdsStatusFilter> onSelectFilter;

  const MyAdsStatsBar({
    super.key,
    required this.counts,
    required this.isLoading,
    required this.activeFilter,
    required this.onSelectFilter,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    final cards = [
      (
        filter: MyAdsStatusFilter.published,
        label: isArabic ? 'منشورة' : 'Published',
        value: counts.published,
        color: DealOneTokens.successGreen,
        icon: Icons.check_circle_outline_rounded,
      ),
      (
        filter: MyAdsStatusFilter.pending,
        label: isArabic ? 'تحت المراجعة' : 'Pending',
        value: counts.pending,
        color: DealOneTokens.amberWarm,
        icon: Icons.hourglass_top_rounded,
      ),
      (
        filter: MyAdsStatusFilter.draft,
        label: isArabic ? 'مسودات' : 'Drafts',
        value: counts.draft,
        color: AppColors.info,
        icon: Icons.edit_note_rounded,
      ),
      (
        filter: MyAdsStatusFilter.rejected,
        label: isArabic ? 'مرفوضة' : 'Rejected',
        value: counts.rejected,
        color: DealOneTokens.dangerRed,
        icon: Icons.report_gmailerrorred_rounded,
      ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 360;
          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: cards.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: isCompact ? 2 : 4,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: isCompact ? 2.4 : 1.15,
            ),
            itemBuilder: (context, index) {
              final item = cards[index];
              final isSelected = activeFilter == item.filter;
              return Material(
                color: isSelected
                    ? item.color.withValues(alpha: 0.14)
                    : DealOneTokens.cardSurfaceOf(context),
                borderRadius: AppRadii.md,
                child: InkWell(
                  key: Key('my_ads_stat_${item.filter.apiValue}'),
                  borderRadius: AppRadii.md,
                  onTap: () => onSelectFilter(item.filter),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: AppRadii.md,
                      border: Border.all(
                        color: isSelected
                            ? item.color
                            : DealOneTokens.cardBorderOf(context),
                        width: isSelected ? 1.4 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(item.icon, size: 14, color: item.color),
                            const SizedBox(width: 4),
                            Text(
                              isLoading && !counts.isLoaded
                                  ? '—'
                                  : '${item.value}',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: DealOneTokens.textPrimaryOf(context),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: DealOneTokens.textSecondaryOf(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
