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
import 'package:market_space/features/buyer_journey/presentation/widgets/buyer_smart_filter_sheet.dart';
import 'package:market_space/features/comparison/application/providers/product_comparison_provider.dart';
import 'package:market_space/features/comparison/domain/models/comparison_models.dart';
import 'package:market_space/features/comparison/presentation/widgets/compare_toggle_button.dart';

/// Buyer Journey Center — Tab 2: Saved Listings with Unified Smart Filter Bottom Sheet,
/// Search, Removable Active Filter Chips, Notes, and Synchronized Compare toggles.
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

  Future<void> _openFilterSheet(BuyerJourneyState state) async {
    final result = await showBuyerSmartFilterSheet(
      context,
      initial: BuyerFilterSelection(
        sort: state.sortOption,
        categorySlug: state.selectedCategorySlug,
        availability: state.availabilityFilter,
        status: state.selectedStatusFilter,
        savedOnly: state.filterUnclassifiedOnly,
      ),
    );
    if (result == null || !mounted) return;
    ref
        .read(buyerJourneyProvider.notifier)
        .applyFilters(
          categorySlug: result.categorySlug,
          availability: result.availability,
          sort: result.sort,
          status: result.status,
          savedOnly: result.savedOnly,
        );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(buyerJourneyProvider);
    final notifier = ref.read(buyerJourneyProvider.notifier);
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final items = state.filteredListings;
    final activeFilterCount = state.activeFilterCount;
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
        // Compact Search + Unified Filter Button Row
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
              // Compact Filter Button with Active Filter Dimensions Badge
              InkWell(
                key: const Key('buyer_filter_button'),
                onTap: () => _openFilterSheet(state),
                borderRadius: BorderRadius.circular(13),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: activeFilterCount > 0
                        ? BuyerJourneyTheme.accentBlue(
                            context,
                          ).withValues(alpha: 0.16)
                        : BuyerJourneyTheme.surface(context),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: activeFilterCount > 0
                          ? BuyerJourneyTheme.accentBlue(context)
                          : BuyerJourneyTheme.border(context),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.tune_rounded,
                        size: 18,
                        color: BuyerJourneyTheme.accentBlue(context),
                      ),
                      if (activeFilterCount > 0) ...[
                        const SizedBox(width: 5),
                        Container(
                          key: const Key('buyer_active_filter_badge'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: BuyerJourneyTheme.accentBlue(context),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$activeFilterCount',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // Active Filter Chips Row (only shown when at least 1 filter dimension is applied)
        if (activeFilterCount > 0)
          SizedBox(
            key: const Key('buyer_active_filters_row'),
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: hPad),
              children: [
                if (state.selectedCategorySlug != 'all')
                  _ActiveFilterRemovableChip(
                    key: Key('active_chip_cat_${state.selectedCategorySlug}'),
                    label: BuyerCategoryCatalog.resolve(
                      state.selectedCategorySlug,
                    ).label(isArabic: isArabic),
                    onRemove: () => notifier.setCategoryFilter('all'),
                  ),
                if (state.availabilityFilter != BuyerAvailabilityFilter.all)
                  _ActiveFilterRemovableChip(
                    key: Key('active_chip_avail_${state.availabilityFilter.id}'),
                    label: state.availabilityFilter.label(isArabic: isArabic),
                    onRemove: () => notifier.setAvailabilityFilter(
                      BuyerAvailabilityFilter.all,
                    ),
                  ),
                if (state.filterUnclassifiedOnly)
                  _ActiveFilterRemovableChip(
                    key: const Key('active_chip_status_saved'),
                    label: BuyerInterestStatus.unclassifiedLabel(
                      isArabic: isArabic,
                    ),
                    onRemove: () => notifier.setUnclassifiedFilter(false),
                  ),
                if (state.selectedStatusFilter != null)
                  _ActiveFilterRemovableChip(
                    key: Key(
                      'active_chip_status_${state.selectedStatusFilter!.id}',
                    ),
                    label: state.selectedStatusFilter!.label(
                      isArabic: isArabic,
                    ),
                    onRemove: () => notifier.setStatusFilter(null),
                  ),
                if (state.sortOption != BuyerSortOption.newestSaved)
                  _ActiveFilterRemovableChip(
                    key: Key('active_chip_sort_${state.sortOption.apiValue}'),
                    label: state.sortOption.label(isArabic: isArabic),
                    onRemove: () =>
                        notifier.setSortOption(BuyerSortOption.newestSaved),
                  ),
                if (activeCollection != null)
                  _ActiveFilterRemovableChip(
                    key: Key('active_chip_col_${activeCollection.id}'),
                    label: activeCollection.title(isArabic: isArabic),
                    onRemove: () => notifier.setCollectionFilter(null),
                  ),
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 2),
                  child: TextButton(
                    key: const Key('buyer_clear_all_filters_btn'),
                    onPressed: () => notifier.clearFilters(clearSearch: false),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: Text(
                      isArabic ? 'مسح الكل' : 'Clear All',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFEF4444),
                      ),
                    ),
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
                            ? 'جرب تعديل الفلاتر أو مسح نص البحث.'
                            : 'Try adjusting your filters or clearing search.'),
                  actionLabel: state.activeListings.isEmpty
                      ? (isArabic ? 'تحديث' : 'Refresh')
                      : (isArabic ? 'إعادة ضبط الفلاتر' : 'Reset Filters'),
                  onAction: () {
                    if (state.activeListings.isEmpty) {
                      notifier.refresh();
                    } else {
                      _searchController.clear();
                      notifier.clearFilters(clearSearch: true);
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
                          gridM.bottomNavScrollPadding,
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
                        gridM.bottomNavScrollPadding,
                      ),
                      itemCount: items.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                            mainAxisExtent: 196,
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

class _ActiveFilterRemovableChip extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;

  const _ActiveFilterRemovableChip({
    super.key,
    required this.label,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final accent = BuyerJourneyTheme.accentBlue(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 6, top: 2, bottom: 2),
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(10, 4, 6, 4),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: accent.withValues(alpha: 0.5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: BuyerJourneyTheme.textPrimary(context),
              ),
            ),
            const SizedBox(width: 4),
            InkWell(
              onTap: onRemove,
              borderRadius: BorderRadius.circular(999),
              child: Icon(
                Icons.close_rounded,
                size: 14,
                color: BuyerJourneyTheme.textPrimary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
