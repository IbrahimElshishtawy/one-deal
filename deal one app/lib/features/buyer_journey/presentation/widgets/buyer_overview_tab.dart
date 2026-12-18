import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/buyer_journey/application/providers/buyer_journey_provider.dart';
import 'package:market_space/features/buyer_journey/data/dto/buyer_journey_dtos.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_interest_status.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_journey_models.dart';
import 'package:market_space/features/buyer_journey/presentation/theme/buyer_journey_theme.dart';
import 'package:market_space/features/buyer_journey/presentation/theme/buyer_responsive_metrics.dart';
import 'package:market_space/features/buyer_journey/presentation/widgets/buyer_journey_states.dart';
import 'package:market_space/features/comparison/application/providers/product_comparison_provider.dart';
import 'package:market_space/features/listings/presentation/widgets/deal_one_listing_card.dart'
    show formatEgpPrice;

/// Buyer Journey Center — Tab 1: Compact, Responsive Favorites Overview.
///
/// Displays compact summary KPIs (Total Saved, Interested, Contacted, Compare),
/// purchase journey progress, 6-category interest distribution, recently saved
/// listings, and collection previews — engineered to fit cleanly on 320px–430px
/// phones as well as landscape & tablet layouts.
class BuyerOverviewTab extends ConsumerWidget {
  const BuyerOverviewTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(buyerJourneyProvider);
    final notifier = ref.read(buyerJourneyProvider.notifier);
    final compCount = ref.watch(
      productComparisonProvider.select((s) => s.count),
    );
    final effectiveComparedCount = compCount > 0
        ? compCount
        : state.summary.comparedCount;
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final summary = state.summary;
    final activeCategoriesCount = summary.categoryCounts.values
        .where((c) => c > 0)
        .length;

    if (summary.totalSaved == 0) {
      return BuyerEmptyStateView(
        icon: Icons.bookmark_border_rounded,
        showBrandMark: true,
        title: isArabic
            ? 'رحلتك الشرائية تبدأ من هنا'
            : 'Your Buyer Journey starts here',
        description: isArabic
            ? 'احفظ الإعلانات التي تهمك لمتابعة حالتها، كتابة ملاحظاتك الخاصة، ومقارنة الخيارات بسهولة.'
            : 'Save listings to track status, keep private notes, and compare options.',
        actionLabel: isArabic ? 'تحديث' : 'Refresh',
        onAction: notifier.refresh,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final m = BuyerResponsiveMetrics.fromConstraints(context, constraints);
        final hPad = m.pageHorizontalPadding;
        final gap = m.cardGap;

        final kpis = [
          _OverviewKpi(
            label: isArabic ? 'إجمالي المحفوظات' : 'Total Saved',
            value: '${summary.totalSaved}',
            subtitle: isArabic
                ? '$activeCategoriesCount فئات نشطة'
                : '$activeCategoriesCount active categories',
            icon: Icons.bookmark_rounded,
            accent: const Color(0xFF3B82F6),
            onTap: () {
              notifier.clearFilters();
              notifier.setSection(BuyerJourneySection.saved);
            },
          ),
          _OverviewKpi(
            label: isArabic ? 'مهتم بها' : 'Interested',
            value: '${summary.interestedCount}',
            subtitle: isArabic ? 'حالة مهتم' : 'Marked interested',
            icon: Icons.star_rounded,
            accent: const Color(0xFF8B5CF6),
            onTap: () {
              notifier.clearFilters();
              notifier.setStatusFilter(BuyerInterestStatus.interested);
              notifier.setSection(BuyerJourneySection.saved);
            },
          ),
          _OverviewKpi(
            label: isArabic ? 'تم التواصل' : 'Contacted',
            value: '${summary.contactedCount}',
            subtitle: isArabic ? 'محادثات نشطة' : 'In progress',
            icon: Icons.chat_bubble_rounded,
            accent: const Color(0xFF06B6D4),
            onTap: () {
              notifier.clearFilters();
              notifier.setStatusFilter(BuyerInterestStatus.contacted);
              notifier.setSection(BuyerJourneySection.saved);
            },
          ),
          _OverviewKpi(
            label: isArabic ? 'قيد المقارنة' : 'Compare',
            value: '$effectiveComparedCount/$kMaxComparisonItems',
            subtitle: isArabic ? 'مقارنة سريعة' : 'Side-by-side',
            icon: Icons.compare_arrows_rounded,
            accent: BuyerJourneyTheme.copperWarm,
            onTap: () => notifier.setSection(BuyerJourneySection.compare),
          ),
        ];

        return ListView(
          key: const Key('buyer_overview_tab'),
          padding: EdgeInsets.fromLTRB(
            hPad,
            8,
            hPad,
            m.bottomNavScrollPadding,
          ),
          children: [
            // 1. Compact Adaptive Summary KPI Grid
            GridView.builder(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: kpis.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: m.kpiColumns,
                crossAxisSpacing: gap,
                mainAxisSpacing: gap,
                mainAxisExtent: m.kpiTileHeight,
              ),
              itemBuilder: (_, i) => _CompactKpiTile(kpi: kpis[i], metrics: m),
            ),
            SizedBox(height: gap + 2),

            // 2. Compact Purchase Journey Progress Card
            Container(
              padding: EdgeInsets.all(m.cardPadding),
              decoration: BuyerJourneyTheme.cardDecoration(context, radius: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.route_rounded,
                        size: 16,
                        color: BuyerJourneyTheme.accentBlue(context),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          isArabic
                              ? 'تقدم رحلة الشراء'
                              : 'Purchase Journey Progress',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: m.titleSize,
                            fontWeight: FontWeight.w700,
                            color: BuyerJourneyTheme.textPrimary(context),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF22C55E).withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${(summary.journeyProgress * 100).round()}%',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF22C55E),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: summary.journeyProgress,
                      minHeight: 6,
                      backgroundColor: BuyerJourneyTheme.surfaceElevated(
                        context,
                      ),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Color(0xFF3B82F6),
                      ),
                    ),
                  ),
                  const SizedBox(height: 9),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      // Default stage: Saved (unclassified / null in DB)
                      InkWell(
                        key: const Key('overview_status_chip_saved'),
                        onTap: () {
                          notifier.clearFilters();
                          notifier.setUnclassifiedFilter(true);
                          notifier.setSection(BuyerJourneySection.saved);
                        },
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF64748B).withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: const Color(0xFF64748B).withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF64748B),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                '${BuyerInterestStatus.unclassifiedLabel(isArabic: isArabic)} (${summary.unclassifiedCount})',
                                style: TextStyle(
                                  fontSize: m.chipFontSize,
                                  fontWeight: FontWeight.w600,
                                  color: BuyerJourneyTheme.textPrimary(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      ...BuyerInterestStatus.values.map((status) {
                        final count = state.activeListings
                            .where((l) => l.interestStatus == status)
                            .length;
                        return InkWell(
                          key: Key('overview_status_chip_${status.id}'),
                          onTap: () {
                            notifier.clearFilters();
                            notifier.setStatusFilter(status);
                            notifier.setSection(BuyerJourneySection.saved);
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: status.color.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: status.color.withValues(alpha: 0.28),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: status.color,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  '${status.label(isArabic: isArabic)} ($count)',
                                  style: TextStyle(
                                    fontSize: m.chipFontSize,
                                    fontWeight: FontWeight.w600,
                                    color: BuyerJourneyTheme.textPrimary(
                                      context,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: gap + 2),

            // 3. Compact Category Interest Distribution (6 Canonical Categories)
            Container(
              padding: EdgeInsets.all(m.cardPadding),
              decoration: BuyerJourneyTheme.cardDecoration(context, radius: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          isArabic
                              ? 'توزيع الاهتمام حسب الفئة'
                              : 'Category Interest Distribution',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: m.titleSize,
                            fontWeight: FontWeight.w700,
                            color: BuyerJourneyTheme.textPrimary(context),
                          ),
                        ),
                      ),
                      Text(
                        isArabic ? 'اضغط للتصفية' : 'Tap to filter',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: BuyerJourneyTheme.textMuted(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  GridView.builder(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: BuyerCategoryCatalog.canonical.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: m.isExtraCompact ? 1 : (m.isWide ? 3 : 2),
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      mainAxisExtent: 46,
                    ),
                    itemBuilder: (_, idx) {
                      final cat = BuyerCategoryCatalog.canonical[idx];
                      final count = summary.categoryCounts[cat.slug] ?? 0;
                      final ratio = summary.totalSaved == 0
                          ? 0.0
                          : count / summary.totalSaved;
                      return InkWell(
                        onTap: () {
                          notifier.clearFilters();
                          notifier.setCategoryFilter(cat.slug);
                          notifier.setSection(BuyerJourneySection.saved);
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: BuyerJourneyTheme.surfaceElevated(context),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: BuyerJourneyTheme.border(context),
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    cat.icon,
                                    size: 13,
                                    color: cat.accentColor,
                                  ),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      cat.label(isArabic: isArabic),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: BuyerJourneyTheme.textPrimary(
                                          context,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '$count',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: cat.accentColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: ratio,
                                  minHeight: 4,
                                  backgroundColor:
                                      BuyerJourneyTheme.surface(context),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    cat.accentColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            SizedBox(height: gap + 2),

            // 4. Compact Recently Saved Listings
            _SectionHeader(
              title: isArabic ? 'المحفوظات مؤخراً' : 'Recently Saved',
              actionLabel: isArabic ? 'عرض المحفوظات' : 'View Saved',
              onAction: () => notifier.setSection(BuyerJourneySection.saved),
            ),
            const SizedBox(height: 6),
            ...state.recentlySaved.map((item) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: InkWell(
                  onTap: () {
                    final router = GoRouter.maybeOf(context);
                    if (router != null) {
                      router.push(RouteNames.listingDetailFor(item.id));
                    } else {
                      notifier.setSection(BuyerJourneySection.saved);
                    }
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BuyerJourneyTheme.cardDecoration(
                      context,
                      radius: 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: item.accentColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Icon(
                            item.categoryIcon,
                            color: item.accentColor,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: BuyerJourneyTheme.textPrimary(context),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      formatEgpPrice(
                                        item.price,
                                        isArabic: isArabic,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: BuyerJourneyTheme.priceColor(
                                          context,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      '• ${item.cityAr}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: BuyerJourneyTheme.textMuted(
                                          context,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: (item.interestStatus?.color ??
                                    const Color(0xFF64748B))
                                .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            item.interestStatus?.label(isArabic: isArabic) ??
                                BuyerInterestStatus.unclassifiedLabel(
                                  isArabic: isArabic,
                                ),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: item.interestStatus?.color ??
                                  const Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 6),

            // 5. Compact Collections Preview Strip
            _SectionHeader(
              title: isArabic ? 'مجموعاتك المختارة' : 'Your Collections',
              actionLabel: isArabic ? 'إدارة' : 'Manage',
              onAction: () =>
                  notifier.setSection(BuyerJourneySection.collections),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 88,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: state.collections.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final col = state.collections[index];
                  final count = state.listingsInCollection(col.id).length;
                  return InkWell(
                    onTap: () => notifier.setCollectionFilter(col.id),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: m.overviewCollectionWidth,
                      padding: const EdgeInsets.all(10),
                      decoration: BuyerJourneyTheme.cardDecoration(
                        context,
                        radius: 12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(col.icon, size: 15, color: col.accentColor),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: col.accentColor.withValues(
                                    alpha: 0.15,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '$count',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: col.accentColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            col.title(isArabic: isArabic),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: BuyerJourneyTheme.textPrimary(context),
                            ),
                          ),
                          Text(
                            col.descriptionAr,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              color: BuyerJourneyTheme.textMuted(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _OverviewKpi {
  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  const _OverviewKpi({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onTap,
  });
}

class _CompactKpiTile extends StatelessWidget {
  final _OverviewKpi kpi;
  final BuyerResponsiveMetrics metrics;

  const _CompactKpiTile({required this.kpi, required this.metrics});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: kpi.onTap,
      borderRadius: BorderRadius.circular(13),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: metrics.isExtraCompact ? 9 : 11,
          vertical: 8,
        ),
        decoration: BuyerJourneyTheme.cardDecoration(context, radius: 13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: kpi.accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Icon(kpi.icon, size: 14, color: kpi.accent),
                ),
                const Spacer(),
                Flexible(
                  child: Text(
                    kpi.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: metrics.isExtraCompact ? 16 : 18,
                      fontWeight: FontWeight.w800,
                      color: BuyerJourneyTheme.textPrimary(context),
                    ),
                  ),
                ),
              ],
            ),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    kpi.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: metrics.isExtraCompact ? 11.5 : 12,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                      color: BuyerJourneyTheme.textPrimary(context),
                    ),
                  ),
                  Text(
                    kpi.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      height: 1.2,
                      color: BuyerJourneyTheme.textMuted(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: BuyerJourneyTheme.textPrimary(context),
            ),
          ),
        ),
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            minimumSize: const Size(44, 30),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            actionLabel,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: BuyerJourneyTheme.accentBlue(context),
            ),
          ),
        ),
      ],
    );
  }
}
