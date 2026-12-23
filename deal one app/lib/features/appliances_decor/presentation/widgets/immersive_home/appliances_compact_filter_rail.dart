import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/marketplace/section_home_controller.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/appliances_decor/application/providers/electronics_decor_config_provider.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';

/// Compact Search, Filter, Category & Quick-Filter Rail for Appliances & Decor.
/// - Row 1: Search field + prominent Deal One orange Filter button with badge.
/// - Row 2: Deduplicated horizontal subcategory chips (active in orange, others neutral).
/// - Row 3: Quick filters (جديد / مستعمل / عروض اليوم / بضمان).
class AppliancesCompactFilterRail extends StatelessWidget {
  final SectionFilterState filters;
  final List<QuickCategoryItemConfig> categories;
  final bool Function(SectionFilterState, QuickCategoryItemConfig)
  isCategorySelected;
  final VoidCallback onSearchTap;
  final VoidCallback onFilterTap;
  final ValueChanged<QuickCategoryItemConfig> onCategoryTap;
  final ValueChanged<String> onConditionToggle;
  final ValueChanged<String> onDynamicFilterToggle;

  const AppliancesCompactFilterRail({
    super.key,
    required this.filters,
    required this.categories,
    required this.isCategorySelected,
    required this.onSearchTap,
    required this.onFilterTap,
    required this.onCategoryTap,
    required this.onConditionToggle,
    required this.onDynamicFilterToggle,
  });

  static const Color _activeOrange = Color(0xFFF97316);

  List<QuickCategoryItemConfig> _deduplicatedCategories() {
    final seen = <String>{};
    final result = <QuickCategoryItemConfig>[];
    for (final item in categories) {
      final key = item.slug.trim().isNotEmpty
          ? item.slug.trim().toLowerCase()
          : item.id.trim().toLowerCase();
      if (seen.add(key)) {
        result.add(item);
      }
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hPad = context.horizontalScreenPadding;
    final uniqueCategories = _deduplicatedCategories();
    final activeCount = filters.activeFilterCount;

    return Column(
      key: const Key('appliances_compact_filter_rail'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Row 1: Compact Search Field + Deal One Orange Filter Button
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(hPad, 10, hPad, 10),
          child: Row(
            children: [
              Expanded(
                child: Material(
                  color: CommerceDesignTokens.surfaceOf(context),
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    key: const Key('appliances_compact_search_field'),
                    onTap: onSearchTap,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      height: 46,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: CommerceDesignTokens.borderOf(context),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.search_rounded,
                            size: 20,
                            color: CommerceDesignTokens.textSecondaryOf(
                              context,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isArabic
                                  ? 'ابحث عن جهاز، ديكور، ماركة، أو معرض...'
                                  : 'Search appliances, decor, brands...',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: CommerceDesignTokens.textSecondaryOf(
                                  context,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Prominent Deal One Orange Filter Button
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Material(
                    color: _activeOrange,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      key: const Key('appliances_compact_filter_button'),
                      onTap: onFilterTap,
                      borderRadius: BorderRadius.circular(14),
                      child: const SizedBox(
                        width: 46,
                        height: 46,
                        child: Icon(
                          Icons.tune_rounded,
                          color: Colors.white,
                          size: 21,
                        ),
                      ),
                    ),
                  ),
                  if (activeCount > 0)
                    PositionedDirectional(
                      top: -5,
                      end: -5,
                      child: Container(
                        key: const Key('appliances_filter_count_badge'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5.5,
                          vertical: 1.5,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 19,
                          minHeight: 19,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: _activeOrange,
                            width: 1.5,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            '$activeCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              height: 1.1,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),

        // Row 2: Horizontal Category Rail (Orange active, neutral inactive)
        if (uniqueCategories.isNotEmpty)
          SizedBox(
            height: 40,
            child: ListView.separated(
              key: const Key('appliances_category_selector'),
              padding: EdgeInsets.symmetric(horizontal: hPad),
              scrollDirection: Axis.horizontal,
              itemCount: uniqueCategories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final qc = uniqueCategories[index];
                final selected = isCategorySelected(filters, qc);
                return ChoiceChip(
                  key: Key('appliances_category_chip_${qc.id}'),
                  selected: selected,
                  showCheckmark: false,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  label: Text(
                    isArabic ? qc.titleAr : qc.titleEn,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? Colors.white
                          : CommerceDesignTokens.textPrimaryOf(context),
                    ),
                  ),
                  selectedColor: _activeOrange,
                  backgroundColor: CommerceDesignTokens.surfaceOf(context),
                  side: BorderSide(
                    color: selected
                        ? _activeOrange
                        : CommerceDesignTokens.borderOf(context),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                  onSelected: (_) => onCategoryTap(qc),
                );
              },
            ),
          ),

        // Row 3: Quick Filters (جديد / مستعمل / عروض اليوم / بضمان)
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 2),
          child: SizedBox(
            height: 34,
            child: ListView(
              key: const Key('appliances_quick_filters'),
              padding: EdgeInsets.symmetric(horizontal: hPad),
              scrollDirection: Axis.horizontal,
              children: [
                _CompactQuickFilterPill(
                  key: const Key('quick_filter_new'),
                  label: isArabic ? 'جديد' : 'New',
                  selected: filters.condition == 'NEW',
                  accentColor: const Color(0xFF22C55E),
                  isDark: isDark,
                  onTap: () => onConditionToggle('NEW'),
                ),
                const SizedBox(width: 8),
                _CompactQuickFilterPill(
                  key: const Key('quick_filter_used'),
                  label: isArabic ? 'مستعمل' : 'Used',
                  selected: filters.condition == 'USED',
                  accentColor: _activeOrange,
                  isDark: isDark,
                  onTap: () => onConditionToggle('USED'),
                ),
                const SizedBox(width: 8),
                _CompactQuickFilterPill(
                  key: const Key('quick_filter_deals'),
                  label: isArabic ? 'عروض اليوم' : "Today's Deals",
                  selected: filters.dynamicFilters['hasDiscount'] == true,
                  accentColor: const Color(0xFF38BDF8),
                  isDark: isDark,
                  onTap: () => onDynamicFilterToggle('hasDiscount'),
                ),
                const SizedBox(width: 8),
                _CompactQuickFilterPill(
                  key: const Key('quick_filter_warranty'),
                  label: isArabic ? 'بضمان' : 'With Warranty',
                  selected: filters.dynamicFilters['hasWarranty'] == true,
                  accentColor: const Color(0xFF38BDF8),
                  isDark: isDark,
                  onTap: () => onDynamicFilterToggle('hasWarranty'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CompactQuickFilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accentColor;
  final bool isDark;
  final VoidCallback onTap;

  const _CompactQuickFilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.accentColor,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? accentColor.withValues(alpha: 0.18)
          : (isDark ? const Color(0xFF1A1D24) : Colors.white),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? accentColor
                  : CommerceDesignTokens.borderOf(context),
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: selected
                    ? accentColor
                    : CommerceDesignTokens.textPrimaryOf(context),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
