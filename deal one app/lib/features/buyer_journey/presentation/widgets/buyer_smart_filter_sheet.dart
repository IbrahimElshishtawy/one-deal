import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/buyer_journey/data/dto/buyer_journey_dtos.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_interest_status.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_journey_models.dart';
import 'package:market_space/features/buyer_journey/presentation/theme/buyer_journey_theme.dart';

/// Temporary draft selection returned by [showBuyerSmartFilterSheet] only when
/// the user explicitly taps "Apply Filters".
@immutable
class BuyerFilterSelection {
  final BuyerSortOption sort;
  final String categorySlug;
  final BuyerAvailabilityFilter availability;
  final BuyerInterestStatus? status;
  final bool savedOnly;

  const BuyerFilterSelection({
    this.sort = BuyerSortOption.newestSaved,
    this.categorySlug = 'all',
    this.availability = BuyerAvailabilityFilter.all,
    this.status,
    this.savedOnly = false,
  });

  static const BuyerFilterSelection defaults = BuyerFilterSelection();
}

const List<BuyerSortOption> _kSheetSortOptions = [
  BuyerSortOption.newestSaved,
  BuyerSortOption.oldestSaved,
  BuyerSortOption.priceLowToHigh,
  BuyerSortOption.priceHighToLow,
];

/// Displays the unified Arabic RTL Smart Filter Bottom Sheet for Favorites Center.
/// Returns a [BuyerFilterSelection] only when "Apply Filters" is pressed;
/// dismissing/cancelling returns `null` without mutating applied state.
Future<BuyerFilterSelection?> showBuyerSmartFilterSheet(
  BuildContext context, {
  required BuyerFilterSelection initial,
}) {
  return showModalBottomSheet<BuyerFilterSelection>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: BuyerJourneyTheme.surface(context),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => _BuyerSmartFilterSheetContent(initial: initial),
  );
}

class _BuyerSmartFilterSheetContent extends StatefulWidget {
  final BuyerFilterSelection initial;

  const _BuyerSmartFilterSheetContent({required this.initial});

  @override
  State<_BuyerSmartFilterSheetContent> createState() =>
      _BuyerSmartFilterSheetContentState();
}

class _BuyerSmartFilterSheetContentState
    extends State<_BuyerSmartFilterSheetContent> {
  late BuyerSortOption _sort;
  late String _categorySlug;
  late BuyerAvailabilityFilter _availability;
  BuyerInterestStatus? _status;
  late bool _savedOnly;

  @override
  void initState() {
    super.initState();
    _sort = widget.initial.sort;
    _categorySlug = widget.initial.categorySlug;
    _availability = widget.initial.availability;
    _status = widget.initial.status;
    _savedOnly = widget.initial.savedOnly;
  }

  void _resetDraft() {
    setState(() {
      _sort = BuyerSortOption.newestSaved;
      _categorySlug = 'all';
      _availability = BuyerAvailabilityFilter.all;
      _status = null;
      _savedOnly = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.84;

    return ConstrainedBox(
      key: const Key('buyer_smart_filter_sheet'),
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle + Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: Column(
              children: [
                Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: BuyerJourneyTheme.border(context),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.tune_rounded,
                      size: 19,
                      color: BuyerJourneyTheme.accentBlue(context),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isArabic ? 'تصفية وترتيب المحفوظات' : 'Filter & Sort',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: BuyerJourneyTheme.textPrimary(context),
                        ),
                      ),
                    ),
                    IconButton(
                      key: const Key('buyer_filter_close_btn'),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => Navigator.of(context).pop(null),
                      icon: Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: BuyerJourneyTheme.textMuted(context),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Divider(height: 1, color: BuyerJourneyTheme.border(context)),

          // Scrollable Filter Sections
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Sorting
                  _SheetSectionTitle(
                    title: isArabic ? 'الترتيب' : 'Sorting',
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _kSheetSortOptions.map((opt) {
                      final selected = _sort == opt;
                      return _SheetChoicePill(
                        key: Key('sheet_sort_${opt.apiValue}'),
                        label: opt.label(isArabic: isArabic),
                        selected: selected,
                        onTap: () => setState(() => _sort = opt),
                      );
                    }).toList(growable: false),
                  ),
                  const SizedBox(height: 18),

                  // 2. Category
                  _SheetSectionTitle(
                    title: isArabic ? 'الفئة' : 'Category',
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _SheetChoicePill(
                        key: const Key('sheet_cat_all'),
                        label: isArabic ? 'الكل' : 'All',
                        selected: _categorySlug == 'all',
                        onTap: () => setState(() => _categorySlug = 'all'),
                      ),
                      ...BuyerCategoryCatalog.canonical.map((cat) {
                        return _SheetChoicePill(
                          key: Key('sheet_cat_${cat.slug}'),
                          icon: cat.icon,
                          accentColor: cat.accentColor,
                          label: cat.label(isArabic: isArabic),
                          selected: _categorySlug == cat.slug,
                          onTap: () =>
                              setState(() => _categorySlug = cat.slug),
                        );
                      }),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // 3. Availability
                  _SheetSectionTitle(
                    title: isArabic ? 'التوفر' : 'Availability',
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: BuyerAvailabilityFilter.values.map((avail) {
                      final accent = switch (avail) {
                        BuyerAvailabilityFilter.all =>
                          BuyerJourneyTheme.accentBlue(context),
                        BuyerAvailabilityFilter.available =>
                          const Color(0xFF22C55E),
                        BuyerAvailabilityFilter.unavailable =>
                          const Color(0xFFF59E0B),
                      };
                      return _SheetChoicePill(
                        key: Key('sheet_avail_${avail.id}'),
                        label: avail.label(isArabic: isArabic),
                        accentColor: accent,
                        selected: _availability == avail,
                        onTap: () => setState(() => _availability = avail),
                      );
                    }).toList(growable: false),
                  ),
                  const SizedBox(height: 18),

                  // 4. Buyer Journey Status (All + Saved + 6 stages)
                  _SheetSectionTitle(
                    title: isArabic
                        ? 'حالة رحلة الشراء'
                        : 'Buyer Journey Status',
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _SheetChoicePill(
                        key: const Key('sheet_status_all'),
                        label: isArabic ? 'الكل' : 'All',
                        selected: _status == null && !_savedOnly,
                        onTap: () => setState(() {
                          _status = null;
                          _savedOnly = false;
                        }),
                      ),
                      _SheetChoicePill(
                        key: const Key('sheet_status_saved'),
                        label: BuyerInterestStatus.unclassifiedLabel(
                          isArabic: isArabic,
                        ),
                        accentColor: const Color(0xFF64748B),
                        selected: _savedOnly,
                        onTap: () => setState(() {
                          _status = null;
                          _savedOnly = true;
                        }),
                      ),
                      ...BuyerInterestStatus.values.map((st) {
                        return _SheetChoicePill(
                          key: Key('sheet_status_${st.id}'),
                          label: st.label(isArabic: isArabic),
                          accentColor: st.color,
                          selected: !_savedOnly && _status == st,
                          onTap: () => setState(() {
                            _savedOnly = false;
                            _status = st;
                          }),
                        );
                      }),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Fixed Bottom Actions (Apply + Reset)
          Container(
            padding: EdgeInsets.fromLTRB(
              16,
              10,
              16,
              12 + MediaQuery.paddingOf(context).bottom,
            ),
            decoration: BoxDecoration(
              color: BuyerJourneyTheme.surface(context),
              border: Border(
                top: BorderSide(color: BuyerJourneyTheme.border(context)),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 4,
                  child: OutlinedButton(
                    key: const Key('buyer_filter_reset_btn'),
                    onPressed: _resetDraft,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: BorderSide(color: BuyerJourneyTheme.border(context)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      isArabic ? 'إعادة ضبط' : 'Reset Filters',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: BuyerJourneyTheme.textPrimary(context),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 6,
                  child: ElevatedButton(
                    key: const Key('buyer_filter_apply_btn'),
                    onPressed: () {
                      Navigator.of(context).pop(
                        BuyerFilterSelection(
                          sort: _sort,
                          categorySlug: _categorySlug,
                          availability: _availability,
                          status: _status,
                          savedOnly: _savedOnly,
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: BuyerJourneyTheme.navyPrimary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      isArabic ? 'تطبيق الفلاتر' : 'Apply Filters',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetSectionTitle extends StatelessWidget {
  final String title;
  const _SheetSectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: BuyerJourneyTheme.textSecondary(context),
      ),
    );
  }
}

class _SheetChoicePill extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color? accentColor;
  final bool selected;
  final VoidCallback onTap;

  const _SheetChoicePill({
    super.key,
    required this.label,
    this.icon,
    this.accentColor,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final active = accentColor ?? BuyerJourneyTheme.accentBlue(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? active.withValues(alpha: 0.18)
              : BuyerJourneyTheme.surfaceElevated(context),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? active : BuyerJourneyTheme.border(context),
            width: selected ? 1.3 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: selected ? active : BuyerJourneyTheme.textMuted(context),
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected
                    ? BuyerJourneyTheme.textPrimary(context)
                    : BuyerJourneyTheme.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
