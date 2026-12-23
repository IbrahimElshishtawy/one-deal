import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/marketplace/section_home_controller.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/appliances_decor/application/providers/electronics_decor_config_provider.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';

/// Compact Search + Unified Category Selector Dropdown + Filter Button + Quick Filters.
/// - Row 1: Compact Search Field (40dp).
/// - Row 2: [ Unified Category Dropdown ▼ ] [ الفلاتر ] — replaces horizontal category chips.
/// - Row 3: Compact Quick Filters (جديد / مستعمل / عروض اليوم / بضمان).
class AppliancesCompactFilterRail extends StatelessWidget {
  final SectionFilterState filters;
  final List<QuickCategoryItemConfig> categories;
  final bool Function(SectionFilterState, QuickCategoryItemConfig)
  isCategorySelected;
  final VoidCallback onSearchTap;
  final VoidCallback onFilterTap;
  final ValueChanged<QuickCategoryItemConfig> onCategoryTap;
  final VoidCallback? onResetQuickFilters;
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
    this.onResetQuickFilters,
    required this.onConditionToggle,
    required this.onDynamicFilterToggle,
  });

  static const Color _activeOrange = Color(0xFFF97316);

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hPad = context.horizontalScreenPadding;
    final activeCount = filters.activeFilterCount;
    final isAllQuickFilterSelected =
        filters.condition == null &&
        filters.dynamicFilters['flashDeal'] != true &&
        filters.dynamicFilters['hasWarranty'] != true;

    return Column(
      key: const Key('appliances_compact_filter_rail'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Row 1: Primary Search Field + Filter Button (with active count badge)
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(hPad, 6, hPad, 8),
          child: Row(
            children: [
              Expanded(
                child: Material(
                  color: CommerceDesignTokens.surfaceOf(context),
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    key: const Key('appliances_compact_search_field'),
                    onTap: onSearchTap,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: CommerceDesignTokens.borderOf(context),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.search_rounded,
                            size: 18,
                            color: CommerceDesignTokens.textSecondaryOf(context),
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
                                fontSize: 12.5,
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
              const SizedBox(width: 8),

              // Compact Filter Button at the end of Search Row
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Material(
                    color: _activeOrange,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      key: const Key('appliances_compact_filter_button'),
                      onTap: onFilterTap,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        height: 40,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.tune_rounded,
                              color: Colors.white,
                              size: 17,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              isArabic ? 'الفلاتر' : 'Filters',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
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
                          horizontal: 5,
                          vertical: 1,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 18,
                          minHeight: 18,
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
                              fontSize: 9.5,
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

        // Row 2: Unified Quick Chips (الكل / جديد / مستعمل / عروض اليوم / بضمان)
        Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 4),
          child: SizedBox(
            height: 32,
            child: ListView(
              key: const Key('appliances_quick_filters'),
              padding: EdgeInsets.symmetric(horizontal: hPad),
              scrollDirection: Axis.horizontal,
              children: [
                _CompactQuickFilterPill(
                  key: const Key('quick_filter_all'),
                  label: isArabic ? 'الكل' : 'All',
                  selected: isAllQuickFilterSelected,
                  accentColor: _activeOrange,
                  isDark: isDark,
                  onTap: () => onResetQuickFilters?.call(),
                ),
                const SizedBox(width: 8),
                _CompactQuickFilterPill(
                  key: const Key('quick_filter_new'),
                  label: isArabic ? 'جديد' : 'New',
                  selected: filters.condition == 'NEW',
                  accentColor: const Color(0xFF22C55E),
                  isDark: isDark,
                  onTap: () => onConditionToggle('NEW'),
                ),
                const SizedBox(width: 6),
                _CompactQuickFilterPill(
                  key: const Key('quick_filter_used'),
                  label: isArabic ? 'مستعمل' : 'Used',
                  selected: filters.condition == 'USED',
                  accentColor: _activeOrange,
                  isDark: isDark,
                  onTap: () => onConditionToggle('USED'),
                ),
                const SizedBox(width: 6),
                _CompactQuickFilterPill(
                  key: const Key('quick_filter_deals'),
                  label: isArabic ? 'عروض اليوم' : "Today's Deals",
                  selected: filters.dynamicFilters['hasDiscount'] == true,
                  accentColor: const Color(0xFF38BDF8),
                  isDark: isDark,
                  onTap: () => onDynamicFilterToggle('hasDiscount'),
                ),
                const SizedBox(width: 6),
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
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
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
                fontSize: 11,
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
