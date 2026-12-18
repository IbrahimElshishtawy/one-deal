import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/buyer_journey/application/providers/buyer_journey_provider.dart';
import 'package:market_space/features/buyer_journey/data/dto/buyer_journey_dtos.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_interest_status.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_journey_models.dart';
import 'package:market_space/features/buyer_journey/presentation/theme/buyer_journey_theme.dart';
import 'package:market_space/features/buyer_journey/presentation/theme/buyer_responsive_metrics.dart';
import 'package:market_space/features/buyer_journey/presentation/widgets/buyer_journey_states.dart';
import 'package:market_space/features/buyer_journey/presentation/widgets/buyer_listing_sheets.dart';
import 'package:market_space/features/buyer_journey/presentation/widgets/buyer_saved_listing_card.dart';
import 'package:market_space/features/comparison/application/providers/product_comparison_provider.dart';
import 'package:market_space/features/comparison/domain/models/comparison_models.dart';
import 'package:market_space/features/comparison/presentation/widgets/compare_toggle_button.dart';

/// Buyer Journey Center — Tab 2: Saved Listings with Category Filters,
/// Search, Sorting, Interest Status Filters, Notes, and Compare toggles.
class BuyerSavedListingsTab extends ConsumerStatefulWidget {
  const BuyerSavedListingsTab({super.key});

  @override
  ConsumerState<BuyerSavedListingsTab> createState() =>
      _BuyerSavedListingsTabState();
}

class _BuyerSavedListingsTabState extends ConsumerState<BuyerSavedListingsTab> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(buyerJourneyProvider).searchQuery,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(buyerJourneyProvider);
    final notifier = ref.read(buyerJourneyProvider.notifier);
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final items = state.filteredListings;
    final activeCollection = state.selectedCollectionId == null
        ? null
        : state.collections
              .where((c) => c.id == state.selectedCollectionId)
              .firstOrNull;

    final m = BuyerResponsiveMetrics.of(context);
    final hPad = m.pageHorizontalPadding;

    return Column(
      key: const Key('buyer_saved_listings_tab'),
      children: [
        // Search + Sort bar
        Padding(
          padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 6),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('buyer_search_input'),
                  controller: _searchController,
                  onChanged: notifier.setSearchQuery,
                  style: TextStyle(
                    fontSize: 13,
                    color: BuyerJourneyTheme.textPrimary(context),
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 9,
                    ),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: BuyerJourneyTheme.textMuted(context),
                    ),
                    suffixIcon: state.searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              notifier.setSearchQuery('');
                            },
                          )
                        : null,
                    hintText: isArabic
                        ? 'ابحث في المحفوظات، المدينة، أو ملاحظاتك...'
                        : 'Search saved listings, city, or notes...',
                    hintStyle: TextStyle(
                      fontSize: 12.5,
                      color: BuyerJourneyTheme.textMuted(context),
                    ),
                    filled: true,
                    fillColor: BuyerJourneyTheme.surface(context),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: BorderSide(
                        color: BuyerJourneyTheme.border(context),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: BorderSide(
                        color: BuyerJourneyTheme.border(context),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              PopupMenuButton<BuyerSortOption>(
                key: const Key('buyer_sort_menu'),
                tooltip: isArabic ? 'ترتيب النتائج' : 'Sort',
                color: BuyerJourneyTheme.surface(context),
                onSelected: notifier.setSortOption,
                itemBuilder: (_) => BuyerSortOption.values
                    .map(
                      (opt) => PopupMenuItem<BuyerSortOption>(
                        value: opt,
                        child: Row(
                          children: [
                            Icon(
                              state.sortOption == opt
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 16,
                              color: state.sortOption == opt
                                  ? BuyerJourneyTheme.accentBlue(context)
                                  : BuyerJourneyTheme.textMuted(context),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              opt.label(isArabic: isArabic),
                              style: TextStyle(
                                fontSize: 13,
                                color: BuyerJourneyTheme.textPrimary(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(growable: false),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 10,
                  ),
                  decoration: BuyerJourneyTheme.cardDecoration(
                    context,
                    radius: 13,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.sort_rounded,
                        size: 18,
                        color: BuyerJourneyTheme.accentBlue(context),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isArabic ? 'ترتيب' : 'Sort',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: BuyerJourneyTheme.textPrimary(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // Category Filter Chips (All + 6 Canonical Categories)
        SizedBox(
          height: 34,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: hPad),
            children: [
              _FilterChipPill(
                label: isArabic ? 'كل الفئات' : 'All Categories',
                selected: state.selectedCategorySlug == 'all',
                onTap: () => notifier.setCategoryFilter('all'),
              ),
              const SizedBox(width: 8),
              ...BuyerCategoryCatalog.canonical.map((cat) {
                return Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: _FilterChipPill(
                    key: Key('buyer_cat_chip_${cat.slug}'),
                    icon: cat.icon,
                    label: cat.label(isArabic: isArabic),
                    accentColor: cat.accentColor,
                    selected: state.selectedCategorySlug == cat.slug,
                    onTap: () => notifier.setCategoryFilter(cat.slug),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 6),

        // Availability Filter Chips (All / Available / Unavailable)
        SizedBox(
          height: 31,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: hPad),
            children: BuyerAvailabilityFilter.values.map((filter) {
              final accent = switch (filter) {
                BuyerAvailabilityFilter.all =>
                  BuyerJourneyTheme.accentBlue(context),
                BuyerAvailabilityFilter.available => const Color(0xFF22C55E),
                BuyerAvailabilityFilter.unavailable => const Color(0xFFF59E0B),
              };
              return Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: _FilterChipPill(
                  key: Key('buyer_availability_chip_${filter.id}'),
                  label: filter.label(isArabic: isArabic),
                  accentColor: accent,
                  selected: state.availabilityFilter == filter,
                  onTap: () => notifier.setAvailabilityFilter(filter),
                ),
              );
            }).toList(growable: false),
          ),
        ),
        const SizedBox(height: 6),

        // Interest Status Filter Chips (All + 6 Statuses)
        SizedBox(
          height: 31,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: hPad),
            children: [
              _FilterChipPill(
                label: isArabic ? 'كل الحالات' : 'All Statuses',
                selected: state.selectedStatusFilter == null,
                onTap: () => notifier.setStatusFilter(null),
              ),
              const SizedBox(width: 8),
              ...BuyerInterestStatus.values.map((status) {
                return Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: _FilterChipPill(
                    label: status.label(isArabic: isArabic),
                    accentColor: status.color,
                    selected: state.selectedStatusFilter == status,
                    onTap: () => notifier.setStatusFilter(
                      state.selectedStatusFilter == status ? null : status,
                    ),
                  ),
                );
              }),
            ],
          ),
        ),

        // Active collection / clear filters banner
        if (activeCollection != null || state.hasActiveFilters)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 2),
            child: Row(
              children: [
                Text(
                  isArabic
                      ? '${items.length} نتيجة'
                      : '${items.length} results',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: BuyerJourneyTheme.textMuted(context),
                  ),
                ),
                if (activeCollection != null) ...[
                  const SizedBox(width: 8),
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      activeCollection.title(isArabic: isArabic),
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    onDeleted: () => notifier.setCollectionFilter(null),
                  ),
                ],
                const Spacer(),
                TextButton(
                  onPressed: () {
                    _searchController.clear();
                    notifier.clearFilters();
                  },
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  child: Text(
                    isArabic ? 'مسح الفلاتر' : 'Reset Filters',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),

        // Listing Results
        Expanded(
          child: items.isEmpty
              ? BuyerEmptyStateView(
                  icon: Icons.filter_list_off_rounded,
                  title: state.activeListings.isEmpty
                      ? (isArabic
                            ? 'لا توجد إعلانات محفوظة حالياً'
                            : 'No saved listings yet')
                      : (isArabic
                            ? 'لا توجد نتائج مطابقة للفلاتر'
                            : 'No matching listings'),
                  description: state.activeListings.isEmpty
                      ? (isArabic
                            ? 'ابدأ بحفظ الإعلانات المميزة لمتابعة رحلة الشراء.'
                            : 'Save listings to start tracking your buyer journey.')
                      : (isArabic
                            ? 'جرب تعديل الفئة أو حالة الاهتمام أو مسح نص البحث.'
                            : 'Try clearing category, status, or search filters.'),
                  actionLabel: state.activeListings.isEmpty
                      ? (isArabic ? 'تحديث' : 'Refresh')
                      : (isArabic ? 'إعادة ضبط الفلاتر' : 'Reset Filters'),
                  onAction: () {
                    _searchController.clear();
                    if (state.activeListings.isEmpty) {
                      notifier.refresh();
                    } else {
                      notifier.clearFilters();
                    }
                  },
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final gridM = BuyerResponsiveMetrics.fromConstraints(
                      context,
                      constraints,
                    );
                    if (gridM.savedListingColumns == 1) {
                      return ListView.separated(
                        padding: EdgeInsets.fromLTRB(
                          gridM.pageHorizontalPadding,
                          8,
                          gridM.pageHorizontalPadding,
                          118,
                        ),
                        itemCount: items.length,
                        separatorBuilder: (_, _) =>
                            SizedBox(height: gridM.cardGap),
                        itemBuilder: (ctx, i) => _buildCard(ctx, items[i], state),
                      );
                    }
                    return GridView.builder(
                      padding: EdgeInsets.fromLTRB(
                        gridM.pageHorizontalPadding,
                        8,
                        gridM.pageHorizontalPadding,
                        118,
                      ),
                      itemCount: items.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                            mainAxisExtent: 222,
                          ),
                      itemBuilder: (ctx, i) => _buildCard(ctx, items[i], state),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildCard(
    BuildContext context,
    BuyerSavedListing listing,
    BuyerJourneyState state,
  ) {
    final notifier = ref.read(buyerJourneyProvider.notifier);
    final isCompared = ref.watch(
      productComparisonProvider.select((s) => s.contains(listing.id)),
    );

    return BuyerSavedListingCard(
      listing: listing,
      isCompared: isCompared,
      onChangeStatus: () async {
        final next = await showBuyerInterestStatusSheet(
          context,
          listing: listing,
        );
        if (next != null) {
          notifier.updateInterestStatus(listing.id, next);
        }
      },
      onEditNote: () async {
        final note = await showBuyerNoteEditorSheet(context, listing: listing);
        if (note != null) {
          notifier.updatePrivateNote(listing.id, note);
        }
      },
      onToggleCompare: () {
        final candidate = ComparisonCandidate.fromBuyerSavedListing(listing);
        final res = handleCompareCandidateTap(context, ref, candidate);
        if (res.changed) {
          notifier.toggleCompare(listing.id);
        }
      },
      onManageCollections: () {
        showBuyerCollectionAssignSheet(
          context,
          listing: listing,
          collections: state.collections,
          onToggleCollection: (colId) =>
              notifier.toggleCollectionMembership(listing.id, colId),
        );
      },
      onRemove: () {
        ref.read(productComparisonProvider.notifier).remove(listing.id);
        notifier.removeSavedListing(listing.id);
      },
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color? accentColor;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChipPill({
    super.key,
    required this.label,
    this.icon,
    this.accentColor,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = accentColor ?? BuyerJourneyTheme.accentBlue(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? activeColor.withValues(alpha: 0.18)
              : BuyerJourneyTheme.surface(context),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? activeColor
                : BuyerJourneyTheme.border(context),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: selected
                    ? activeColor
                    : BuyerJourneyTheme.textMuted(context),
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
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
