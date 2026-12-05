import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/seller_center/domain/entities/my_ads_models.dart';

/// Search (by title or ID), Sort dropdown, and Status Filter chips with counts.
class MyAdsFilterBar extends StatelessWidget {
  final TextEditingController searchController;
  final MyAdsStatusFilter selectedFilter;
  final MyAdsSortOption selectedSort;
  final MyAdsStatusCounts counts;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<MyAdsStatusFilter> onFilterSelected;
  final ValueChanged<MyAdsSortOption> onSortSelected;

  const MyAdsFilterBar({
    super.key,
    required this.searchController,
    required this.selectedFilter,
    required this.selectedSort,
    required this.counts,
    required this.onSearchChanged,
    required this.onFilterSelected,
    required this.onSortSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('my_ads_search_field'),
                  controller: searchController,
                  decoration: InputDecoration(
                    hintText: isArabic
                        ? 'ابحث بالعنوان أو رقم الإعلان (ID)...'
                        : 'Search by title or listing ID...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              searchController.clear();
                              onSearchChanged('');
                            },
                          )
                        : null,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    filled: true,
                    fillColor: DealOneTokens.cardSurfaceOf(context),
                    border: OutlineInputBorder(
                      borderRadius: AppRadii.md,
                      borderSide: BorderSide(
                        color: DealOneTokens.cardBorderOf(context),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: AppRadii.md,
                      borderSide: BorderSide(
                        color: DealOneTokens.cardBorderOf(context),
                      ),
                    ),
                  ),
                  onChanged: onSearchChanged,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              PopupMenuButton<MyAdsSortOption>(
                key: const Key('my_ads_sort_button'),
                tooltip: isArabic ? 'ترتيب الإعلانات' : 'Sort listings',
                initialValue: selectedSort,
                onSelected: onSortSelected,
                itemBuilder: (_) => MyAdsSortOption.values
                    .map(
                      (opt) => PopupMenuItem<MyAdsSortOption>(
                        value: opt,
                        child: Row(
                          children: [
                            if (opt == selectedSort)
                              const Icon(
                                Icons.check_rounded,
                                size: 16,
                                color: DealOneTokens.navy,
                              )
                            else
                              const SizedBox(width: 16),
                            const SizedBox(width: 8),
                            Text(opt.label(isArabic: isArabic)),
                          ],
                        ),
                      ),
                    )
                    .toList(),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: DealOneTokens.cardSurfaceOf(context),
                    borderRadius: AppRadii.md,
                    border: Border.all(
                      color: DealOneTokens.cardBorderOf(context),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.swap_vert_rounded,
                        size: 18,
                        color: DealOneTokens.textPrimaryOf(context),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        selectedSort.label(isArabic: isArabic),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: DealOneTokens.textPrimaryOf(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 42,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            itemCount: MyAdsStatusFilter.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, idx) {
              final filter = MyAdsStatusFilter.values[idx];
              final isSelected = selectedFilter == filter;
              final count = counts.countFor(filter);
              final labelText = counts.isLoaded
                  ? '${filter.label(isArabic: isArabic)} ($count)'
                  : filter.label(isArabic: isArabic);

              return ChoiceChip(
                key: Key('my_ads_filter_${filter.apiValue}'),
                label: Text(
                  labelText,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
                selected: isSelected,
                onSelected: (_) => onFilterSelected(filter),
              );
            },
          ),
        ),
      ],
    );
  }
}
