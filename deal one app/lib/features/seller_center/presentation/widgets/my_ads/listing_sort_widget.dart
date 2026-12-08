import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/features/seller_center/domain/entities/my_ads_models.dart';

/// Sort selector button supporting Newest, Oldest, Highest/Lowest Price, Most Viewed, and Recently Updated.
class ListingSortWidget extends StatelessWidget {
  final MyAdsSortOption activeSort;
  final ValueChanged<MyAdsSortOption> onChanged;

  const ListingSortWidget({
    super.key,
    required this.activeSort,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return PopupMenuButton<MyAdsSortOption>(
      tooltip: isArabic ? 'ترتيب المنشورات' : 'Sort listings',
      initialValue: activeSort,
      onSelected: onChanged,
      itemBuilder: (_) => MyAdsSortOption.values
          .map(
            (opt) => PopupMenuItem<MyAdsSortOption>(
              value: opt,
              child: Row(
                children: [
                  Icon(
                    opt == activeSort
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    size: 16,
                    color: opt == activeSort
                        ? DealOneTokens.navy
                        : DealOneTokens.textSecondaryOf(context),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    opt.label(isArabic: isArabic),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: opt == activeSort
                          ? FontWeight.w700
                          : FontWeight.w500,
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
          color: DealOneTokens.cardSurfaceOf(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: DealOneTokens.cardBorderOf(context)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.sort_rounded, size: 18),
            const SizedBox(width: 4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 96),
              child: Text(
                activeSort.label(isArabic: isArabic),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
