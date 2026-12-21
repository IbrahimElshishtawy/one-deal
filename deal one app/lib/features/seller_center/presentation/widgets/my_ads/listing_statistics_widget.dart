import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/features/seller_center/domain/entities/my_ads_models.dart';

/// Individual KPI statistic card inside [ListingStatisticsWidget].
class ListingStatCardWidget extends StatelessWidget {
  final String label;
  final int count;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final bool isLoading;
  final VoidCallback onTap;

  const ListingStatCardWidget({
    super.key,
    required this.label,
    required this.count,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final surface = DealOneTokens.cardSurfaceOf(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeAccent =
        isDark && color == DealOneTokens.navy ? const Color(0xFFF59E0B) : color;
    final border =
        isSelected ? activeAccent : DealOneTokens.cardBorderOf(context);

    return Material(
      color: isSelected ? activeAccent.withValues(alpha: 0.16) : surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: border,
              width: isSelected ? 1.4 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 15,
                color: isSelected
                    ? activeAccent
                    : DealOneTokens.textSecondaryOf(context),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected
                      ? activeAccent
                      : DealOneTokens.textPrimaryOf(context),
                ),
              ),
              const SizedBox(width: 6),
              if (isLoading)
                SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.6,
                    color: activeAccent,
                  ),
                )
              else
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: (isSelected
                            ? activeAccent
                            : DealOneTokens.textSecondaryOf(context))
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: isSelected
                          ? activeAccent
                          : DealOneTokens.textPrimaryOf(context),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Real server-side listing statistics strip backed by `GET /seller-center/listings/stats`.
/// Displays Total, Active, Pending Review, Rejected, Paused, Sold/Completed, Expired, and Drafts.
class ListingStatisticsWidget extends StatelessWidget {
  final MyAdsStatusCounts counts;
  final MyAdsStatusFilter activeFilter;
  final bool isLoading;
  final ValueChanged<MyAdsStatusFilter> onSelectFilter;

  const ListingStatisticsWidget({
    super.key,
    required this.counts,
    required this.activeFilter,
    required this.isLoading,
    required this.onSelectFilter,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    final cards = <({
      MyAdsStatusFilter filter,
      String label,
      int count,
      IconData icon,
      Color color,
    })>[
      (
        filter: MyAdsStatusFilter.all,
        label: isArabic ? 'الإجمالي' : 'Total',
        count: counts.all,
        icon: Icons.layers_outlined,
        color: DealOneTokens.navy,
      ),
      (
        filter: MyAdsStatusFilter.published,
        label: isArabic ? 'نشطة' : 'Active',
        count: counts.published,
        icon: Icons.check_circle_outline_rounded,
        color: DealOneTokens.successGreen,
      ),
      (
        filter: MyAdsStatusFilter.pending,
        label: isArabic ? 'قيد المراجعة' : 'Pending',
        count: counts.pending,
        icon: Icons.hourglass_top_rounded,
        color: DealOneTokens.amber,
      ),
      (
        filter: MyAdsStatusFilter.rejected,
        label: isArabic ? 'مرفوضة' : 'Rejected',
        count: counts.rejected,
        icon: Icons.cancel_outlined,
        color: DealOneTokens.dangerRed,
      ),
      (
        filter: MyAdsStatusFilter.paused,
        label: isArabic ? 'متوقفة' : 'Paused',
        count: counts.paused,
        icon: Icons.pause_circle_outline_rounded,
        color: Colors.blueGrey,
      ),
      (
        filter: MyAdsStatusFilter.sold,
        label: isArabic ? 'مباع / مكتمل' : 'Sold',
        count: counts.sold,
        icon: Icons.sell_outlined,
        color: const Color(0xFF4F46E5),
      ),
      (
        filter: MyAdsStatusFilter.expired,
        label: isArabic ? 'منتهية' : 'Expired',
        count: counts.expired,
        icon: Icons.event_busy_outlined,
        color: const Color(0xFFB45309),
      ),
      (
        filter: MyAdsStatusFilter.draft,
        label: isArabic ? 'مسودات' : 'Drafts',
        count: counts.draft,
        icon: Icons.edit_note_rounded,
        color: const Color(0xFF64748B),
      ),
      (
        filter: MyAdsStatusFilter.archived,
        label: isArabic ? 'مؤرشفة' : 'Archived',
        count: counts.archived,
        icon: Icons.archive_outlined,
        color: const Color(0xFF64748B),
      ),
      if (counts.adminSuspended > 0 ||
          activeFilter == MyAdsStatusFilter.adminSuspended)
        (
          filter: MyAdsStatusFilter.adminSuspended,
          label: isArabic ? 'معلق من الإدارة' : 'Admin Suspended',
          count: counts.adminSuspended,
          icon: Icons.gpp_maybe_outlined,
          color: DealOneTokens.dangerRed,
        ),
    ];

    final current = cards.firstWhere(
      (c) => c.filter == activeFilter,
      orElse: () => cards.first,
    );
    final isFiltered = activeFilter != MyAdsStatusFilter.all;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeAccent =
        isDark && current.color == DealOneTokens.navy
            ? const Color(0xFFF59E0B)
            : current.color;

    return PopupMenuButton<MyAdsStatusFilter>(
      key: const Key('seller_ads_status_dropdown_button'),
      tooltip: isArabic ? 'حالة المنشورات' : 'Listing Status',
      initialValue: activeFilter,
      onSelected: onSelectFilter,
      itemBuilder: (_) => cards
          .map(
            (c) => PopupMenuItem<MyAdsStatusFilter>(
              value: c.filter,
              child: Row(
                children: [
                  Icon(
                    c.icon,
                    size: 16,
                    color: c.filter == activeFilter
                        ? activeAccent
                        : DealOneTokens.textSecondaryOf(context),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      c.label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: c.filter == activeFilter
                            ? FontWeight.w800
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: (c.filter == activeFilter
                              ? activeAccent
                              : DealOneTokens.textSecondaryOf(context))
                          .withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${c.count}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: c.filter == activeFilter
                            ? activeAccent
                            : DealOneTokens.textPrimaryOf(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: isFiltered
              ? activeAccent.withValues(alpha: 0.16)
              : DealOneTokens.cardSurfaceOf(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isFiltered
                ? activeAccent
                : DealOneTokens.cardBorderOf(context),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              current.icon,
              size: 16,
              color: isFiltered
                  ? activeAccent
                  : DealOneTokens.textPrimaryOf(context),
            ),
            const SizedBox(width: 5),
            Text(
              isLoading && !counts.isLoaded
                  ? current.label
                  : '${current.label} (${current.count})',
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isFiltered
                    ? activeAccent
                    : DealOneTokens.textPrimaryOf(context),
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: isFiltered
                  ? activeAccent
                  : DealOneTokens.textSecondaryOf(context),
            ),
          ],
        ),
      ),
    );
  }
}
