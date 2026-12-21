import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/features/seller_center/domain/entities/my_ads_models.dart';

/// Horizontal status filter chips with server-side counts.
class ListingStatusFilterWidget extends StatelessWidget {
  final MyAdsStatusFilter activeFilter;
  final MyAdsStatusCounts counts;
  final ValueChanged<MyAdsStatusFilter> onChanged;

  const ListingStatusFilterWidget({
    super.key,
    required this.activeFilter,
    required this.counts,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final filters = [
      MyAdsStatusFilter.all,
      MyAdsStatusFilter.published,
      MyAdsStatusFilter.pending,
      MyAdsStatusFilter.rejected,
      MyAdsStatusFilter.paused,
      MyAdsStatusFilter.sold,
      MyAdsStatusFilter.expired,
      MyAdsStatusFilter.draft,
      MyAdsStatusFilter.archived,
      if (counts.adminSuspended > 0 ||
          activeFilter == MyAdsStatusFilter.adminSuspended)
        MyAdsStatusFilter.adminSuspended,
    ];

    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final filter = filters[index];
          final selected = filter == activeFilter;
          final count = counts.countFor(filter);

          return ChoiceChip(
            selected: selected,
            showCheckmark: false,
            onSelected: (_) => onChanged(filter),
            selectedColor: const Color(0xFFF59E0B).withValues(alpha: 0.16),
            backgroundColor: DealOneTokens.cardSurfaceOf(context),
            side: BorderSide(
              color: selected
                  ? const Color(0xFFF59E0B)
                  : DealOneTokens.cardBorderOf(context),
            ),
            label: Text(
              counts.isLoaded
                  ? '${filter.label(isArabic: isArabic)} ($count)'
                  : filter.label(isArabic: isArabic),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected
                    ? const Color(0xFFF59E0B)
                    : DealOneTokens.textPrimaryOf(context),
              ),
            ),
          );
        },
      ),
    );
  }
}
