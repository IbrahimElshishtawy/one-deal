import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_section_chrome.dart';
import 'package:market_space/core/home/widgets/recently_viewed_section_widget.dart';
import 'package:market_space/core/marketplace/section_home_controller.dart';
import 'package:market_space/core/navigation/config/deal_one_navigation_tokens.dart';
import 'package:market_space/core/navigation/drawer/config/categories/real_estate_drawer.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/categories/domain/entities/category_entity.dart';
import 'package:market_space/features/listings/domain/entities/listing_entity.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';
import 'package:market_space/features/real_estate/presentation/providers/real_estate_view_mode_provider.dart';
import 'package:market_space/features/real_estate/presentation/widgets/property_card.dart';
import 'package:market_space/features/real_estate/presentation/widgets/real_estate_advanced_search_sheet.dart';
import 'package:market_space/features/real_estate/presentation/widgets/real_estate_discover_sections.dart';
import 'package:market_space/features/real_estate/presentation/widgets/real_estate_feed_chrome.dart';
import 'package:market_space/features/real_estate/presentation/widgets/real_estate_header.dart';
import 'package:market_space/features/search/data/dto/search_dto.dart';
import 'package:market_space/features/search/presentation/providers/search_providers.dart';

/// Home 2 — Real Estate & Land (Buyer Side).
/// Clean, above-the-fold property discovery with deduplicated two-row filters,
/// compact live previews bar, inline dismissible seller promo, and 3-mode
/// property card switcher (Large, Compact List, Grid 2x2).
class RealEstateHomePage extends ConsumerStatefulWidget {
  static const String sectionSlug = 'real-estate';

  const RealEstateHomePage({super.key});

  @override
  ConsumerState<RealEstateHomePage> createState() => _RealEstateHomePageState();
}

class _RealEstateHomePageState extends ConsumerState<RealEstateHomePage> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 340) {
      ref
          .read(
            sectionHomeControllerProvider(RealEstateHomePage.sectionSlug)
                .notifier,
          )
          .loadMore();
    }
  }

  Future<void> _openFilterSheet(SectionHomeState state) async {
    final feed = state.feed;
    if (feed == null) return;
    final initialCount = state.filters.hasActiveFilters
        ? state.listings.length
        : feed.section.listingsCount;
    final result = await showRealEstateAdvancedSearchSheet(
      context: context,
      filterConfig: feed.filterConfig,
      currentFilters: state.filters,
      initialMatchCount: initialCount,
      initialGovernorate: ref.read(selectedGovernorateProvider),
      initialCity: ref.read(selectedCityProvider),
    );
    if (result != null && mounted) {
      final prevGovId = ref.read(selectedGovernorateProvider)?.id;
      final prevCityId = ref.read(selectedCityProvider)?.id;
      if (prevGovId != result.governorate?.id) {
        ref.read(selectedGovernorateProvider.notifier).state =
            result.governorate;
      }
      if (prevCityId != result.city?.id) {
        ref.read(selectedCityProvider.notifier).state = result.city;
      }
      ref.read(selectedAreaProvider.notifier).state = null;

      await ref
          .read(
            sectionHomeControllerProvider(RealEstateHomePage.sectionSlug)
                .notifier,
          )
          .applyFilters(result.filters);
    }
  }

  void _openSearch() {
    ref.read(searchQueryProvider.notifier).state = '';
    ref.read(searchActiveQueryDtoProvider.notifier).state =
        const SearchQueryDto(categorySlug: RealEstateHomePage.sectionSlug);
    context.push(RouteNames.search);
  }

  void _selectOperationType(
    SectionHomeState state,
    SectionHomeController controller,
    String? listingKind,
  ) {
    // Keep active property type synchronized when switching between sale/rent.
    String? nextSubSlug = state.filters.subcategorySlug;
    if (nextSubSlug != null) {
      if (nextSubSlug == 'apartments-for-sale' && listingKind == 'rent') {
        nextSubSlug = 'apartments-for-rent';
      } else if (nextSubSlug == 'apartments-for-rent' &&
          listingKind == 'sale') {
        nextSubSlug = 'apartments-for-sale';
      } else if (nextSubSlug == 'villas-for-sale' && listingKind == 'rent') {
        nextSubSlug = 'villas-for-rent';
      } else if (nextSubSlug == 'villas-for-rent' && listingKind == 'sale') {
        nextSubSlug = 'villas-for-sale';
      }
    }

    controller.applyFilters(
      state.filters.copyWith(
        listingKind: listingKind,
        clearListingKind: listingKind == null,
        subcategorySlug: nextSubSlug,
      ),
    );
  }

  void _selectPropertyType(
    SectionHomeState state,
    SectionHomeController controller,
    _PropertyTypeFilterOption? option,
  ) {
    final nextDynamic = Map<String, dynamic>.from(state.filters.dynamicFilters);
    nextDynamic.remove('unit_type');

    if (option == null) {
      controller.applyFilters(
        state.filters.copyWith(
          clearSubcategory: true,
          dynamicFilters: nextDynamic,
        ),
      );
      return;
    }

    final resolvedSlug = option.resolveSlug(state.filters.listingKind);
    if (option.unitTypeValue != null) {
      nextDynamic['unit_type'] = option.unitTypeValue;
    }

    controller.applyFilters(
      state.filters.copyWith(
        subcategorySlug: resolvedSlug,
        dynamicFilters: nextDynamic,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hPad = context.horizontalScreenPadding;
    final chipRowHeight =
        38.0 + ((context.effectiveTextScale - 1.0).clamp(0.0, 1.2) * 16.0);

    final state = ref.watch(
      sectionHomeControllerProvider(RealEstateHomePage.sectionSlug),
    );
    final controller = ref.read(
      sectionHomeControllerProvider(RealEstateHomePage.sectionSlug).notifier,
    );
    final isOffline = ref.watch(isOfflineProvider).valueOrNull ?? false;

    final feed = state.feed;
    final propertyTypeOptions = _buildPropertyTypeOptions(
      feed?.section.subcategories ?? const [],
      isArabic: isArabic,
    );

    final selectedPropertyType = propertyTypeOptions
        .where((o) => o.isSelected(state.filters))
        .firstOrNull;
    final activeOperationLabel = switch (state.filters.listingKind) {
      'sale' => isArabic ? 'للبيع' : 'For Sale',
      'rent' => isArabic ? 'للإيجار' : 'For Rent',
      _ => isArabic ? 'الكل' : 'All',
    };

    final visibleCount = state.filters.hasActiveFilters
        ? state.listings.length
        : (feed?.section.listingsCount ?? state.listings.length);

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.darkBackground
          : DealOneDesignColors.canvasLight,
      extendBody: true,
      drawer: const RealEstateDrawer(),
      bottomNavigationBar: const DealOneSectionBottomNav(
        sectionId: RealEstateHomePage.sectionSlug,
        activeTabId: 'home',
      ),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: DealOneDesignColors.navy,
          onRefresh: () => controller.loadInitial(forceRefresh: true),
          child: CustomScrollView(
            key: const PageStorageKey<String>('real_estate_home_scroll'),
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // 1. Clean Real Estate Header
              const SliverToBoxAdapter(child: RealEstateHeader()),

              if (isOffline || state.isOfflineFallback)
                SliverToBoxAdapter(
                  child: DealOneOfflineBanner(
                    onRetry: () => controller.loadInitial(forceRefresh: true),
                  ),
                ),

              // 2. Expanded Search + Advanced Filters (Map lives in Bottom Nav only)
              SliverToBoxAdapter(
                child: RealEstateSearchRow(
                  hintText: isArabic
                      ? 'ابحث بالمنطقة أو نوع العقار...'
                      : 'Search by area or property type...',
                  activeFilterCount: state.filters.activeFilterCount,
                  onSearchTap: _openSearch,
                  onFilterTap: () => _openFilterSheet(state),
                ),
              ),

              // 3. Single-Row Quick Controls:
              //    [Operation Type Dropdown] [Property Type Dropdown] [Live Previews Button]
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(hPad, 2, hPad, 6),
                  child: SizedBox(
                    height: chipRowHeight,
                    child: Row(
                      children: [
                        Expanded(
                          child: _RealEstateFilterDropdownButton<String>(
                            key: const Key('op_filter_dropdown'),
                            label: activeOperationLabel,
                            isActive: state.filters.listingKind != null,
                            items: [
                              _DropdownChoice(
                                key: const Key('op_filter_all'),
                                value: 'all',
                                label: isArabic ? 'الكل' : 'All',
                                selected: state.filters.listingKind == null,
                              ),
                              _DropdownChoice(
                                key: const Key('op_filter_sale'),
                                value: 'sale',
                                label: isArabic ? 'للبيع' : 'For Sale',
                                selected: state.filters.listingKind == 'sale',
                              ),
                              _DropdownChoice(
                                key: const Key('op_filter_rent'),
                                value: 'rent',
                                label: isArabic ? 'للإيجار' : 'For Rent',
                                selected: state.filters.listingKind == 'rent',
                              ),
                            ],
                            onSelected: (value) => _selectOperationType(
                              state,
                              controller,
                              value == 'all' ? null : value,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _RealEstateFilterDropdownButton<String>(
                            key: const Key('type_filter_dropdown'),
                            label:
                                selectedPropertyType?.label ??
                                (isArabic ? 'نوع العقار' : 'Type'),
                            isActive: selectedPropertyType != null,
                            items: [
                              _DropdownChoice(
                                key: const Key('type_filter_all'),
                                value: '__all__',
                                label: isArabic ? 'الكل' : 'All',
                                selected: selectedPropertyType == null,
                              ),
                              for (final option in propertyTypeOptions)
                                _DropdownChoice(
                                  key: Key('type_filter_${option.id}'),
                                  value: option.id,
                                  label: option.label,
                                  selected: option.isSelected(state.filters),
                                ),
                            ],
                            onSelected: (value) {
                              if (value == '__all__') {
                                _selectPropertyType(state, controller, null);
                                return;
                              }
                              final match = propertyTypeOptions
                                  .where((o) => o.id == value)
                                  .firstOrNull;
                              _selectPropertyType(state, controller, match);
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _RealEstateLivePreviewsButton(
                            availableCount: feed?.livePreviews.length ?? 0,
                            onTap: () => context.push(RouteNames.liveViewings),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // 3. Property Categories Strip (Apartments, Villas, Lands, Commercial, Admin)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 4),
                  child: RealEstateCategoryStrip(
                    selectedCategoryId: selectedPropertyType?.id,
                    onCategorySelected: (catId) {
                      if (catId == null) {
                        _selectPropertyType(state, controller, null);
                        return;
                      }
                      final match = propertyTypeOptions
                          .where((o) => o.id == catId)
                          .firstOrNull;
                      if (match != null) {
                        _selectPropertyType(state, controller, match);
                      } else {
                        final nextDynamic = Map<String, dynamic>.from(
                          state.filters.dynamicFilters,
                        );
                        nextDynamic['unit_type'] = catId;
                        controller.applyFilters(
                          state.filters.copyWith(dynamicFilters: nextDynamic),
                        );
                      }
                    },
                  ),
                ),
              ),

              if (!state.filters.hasActiveFilters && feed != null) ...[
                // 4. Featured Properties
                SliverToBoxAdapter(
                  child: RealEstateHorizontalListingsSection(
                    titleAr: 'عقارات مميزة',
                    titleEn: 'Featured Properties',
                    icon: Icons.star_rounded,
                    listings: feed.featured,
                    onSeeAll: _openSearch,
                  ),
                ),

                // 5. Explore by Location
                SliverToBoxAdapter(
                  child: RealEstateExploreByLocationSection(
                    onGovernorateSelected: (gov) {
                      ref.read(selectedGovernorateProvider.notifier).state = gov;
                      ref.read(selectedCityProvider.notifier).state = null;
                      ref.read(selectedAreaProvider.notifier).state = null;
                      controller.loadInitial(forceRefresh: true);
                    },
                  ),
                ),
              ],

              // 6. New / Latest Properties Title + Count + 3-Mode View Switcher
              SliverToBoxAdapter(
                child: RealEstateSectionTitleBar(count: visibleCount),
              ),

              // Property Feed (isolated Consumer rebuilds only the list on mode switch)
              ..._buildFeedSlivers(
                context: context,
                state: state,
                controller: controller,
                isArabic: isArabic,
                hPad: hPad,
              ),

              if (!state.filters.hasActiveFilters && feed != null) ...[
                // 7. Property Deals (real listings with deals/discounts)
                SliverToBoxAdapter(
                  child: RealEstateHorizontalListingsSection(
                    titleAr: 'عروض عقارية مميزة',
                    titleEn: 'Property Deals',
                    icon: Icons.local_offer_rounded,
                    listings: feed.latest
                        .where((l) => l.isFeatured || l.price > 0)
                        .take(8)
                        .toList(growable: false),
                    onSeeAll: () => context.push(
                      RouteNames.realEstateExploreFor(tab: 'deals'),
                    ),
                  ),
                ),

                // 8. Property Reels & Tours
                const SliverToBoxAdapter(
                  child: RealEstateReelsPreviewStrip(),
                ),

                // 9. Recommended Properties
                SliverToBoxAdapter(
                  child: RealEstateHorizontalListingsSection(
                    titleAr: 'عقارات مقترحة لك',
                    titleEn: 'Recommended Properties',
                    icon: Icons.auto_awesome_rounded,
                    listings: feed.recommended,
                    onSeeAll: _openSearch,
                  ),
                ),
              ],

              // 10. Recently Viewed Properties
              const SliverToBoxAdapter(
                child: RecentlyViewedSectionWidget(
                  categorySlug: RealEstateHomePage.sectionSlug,
                  titleAr: 'عقارات شاهدتها مؤخراً',
                  titleEn: 'Recently Viewed Properties',
                ),
              ),

              // Safe bottom spacing above Floating Bottom Navigation Bar
              SliverToBoxAdapter(
                child: SizedBox(
                  height: DealOneBottomNavTokens.safeScrollBottomPadding(
                    context,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildFeedSlivers({
    required BuildContext context,
    required SectionHomeState state,
    required SectionHomeController controller,
    required bool isArabic,
    required double hPad,
  }) {
    final feed = state.feed;

    if ((state.isInitialLoading && feed == null) || state.isFiltering) {
      return [
        SliverToBoxAdapter(
          child: Consumer(
            builder: (context, ref, _) {
              final mode = ref.watch(propertyViewModeProvider);
              return RealEstateFeedSkeleton(mode: mode);
            },
          ),
        ),
      ];
    }

    if (state.error != null && feed == null) {
      return [
        SliverToBoxAdapter(
          child: DealOneSectionErrorCard(
            error: state.error!,
            onRetry: () => controller.loadInitial(forceRefresh: true),
          ),
        ),
      ];
    }

    if (state.listingsError != null && state.listings.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: DealOneSectionErrorCard(
            error: state.listingsError!,
            onRetry: () => controller.applyFilters(state.filters),
          ),
        ),
      ];
    }

    if (state.listings.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: DealOneSectionEmptyCard(
            message: isArabic
                ? 'لا توجد عقارات مطابقة للفلاتر المختارة'
                : 'No properties match the selected filters',
            actionLabel: state.filters.hasActiveFilters
                ? (isArabic ? 'مسح الفلاتر' : 'Clear Filters')
                : null,
            onAction: state.filters.hasActiveFilters
                ? () => controller.clearFilters()
                : null,
          ),
        ),
      ];
    }

    final listings = state.listings;
    // Insert dismissible seller promo after 4th listing (2 full rows in 2x2 grid),
    // or after 3rd listing when only 3 exist, or after the last item if fewer.
    final promoSplitIndex = listings.length >= 4
        ? 4
        : (listings.length >= 3 ? 3 : listings.length);
    final beforePromo = listings.sublist(0, promoSplitIndex);
    final afterPromo = promoSplitIndex < listings.length
        ? listings.sublist(promoSplitIndex)
        : const <ListingItem>[];

    return [
      _PropertyFeedSliverChunk(items: beforePromo, hPad: hPad),
      const SliverToBoxAdapter(
        child: RealEstateSellerPromoCard(
          sectionSlug: RealEstateHomePage.sectionSlug,
        ),
      ),
      if (afterPromo.isNotEmpty)
        _PropertyFeedSliverChunk(items: afterPromo, hPad: hPad),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Center(
            child: state.isLoadingMore
                ? const CircularProgressIndicator.adaptive()
                : state.hasMore
                ? OutlinedButton.icon(
                    onPressed: controller.loadMore,
                    icon: const Icon(Icons.expand_more_rounded),
                    label: Text(isArabic ? 'عرض المزيد' : 'Load More'),
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ),
    ];
  }
}

/// Renders a chunk of [ListingItem]s using either [SliverList] (Large / List)
/// or [SliverGrid] (2x2 Grid), watching ONLY [propertyViewModeProvider] so
/// view switches are instantaneous and never re-fetch API data.
class _PropertyFeedSliverChunk extends ConsumerWidget {
  final List<ListingItem> items;
  final double hPad;

  const _PropertyFeedSliverChunk({required this.items, required this.hPad});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(propertyViewModeProvider);

    if (mode == PropertyViewMode.grid) {
      final mainAxisExtent = computeRealEstateGridMainAxisExtent(
        context,
        horizontalPadding: hPad,
      );
      return SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 4),
        sliver: SliverGrid(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            mainAxisExtent: mainAxisExtent,
          ),
          delegate: SliverChildBuilderDelegate(
            (context, index) => RealEstatePropertyCard(
              item: items[index],
              mode: PropertyViewMode.grid,
            ),
            childCount: items.length,
          ),
        ),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) => RealEstatePropertyCard(
          item: items[index],
          mode: mode,
        ),
        childCount: items.length,
      ),
    );
  }
}

/// Deduplicated property type filter model that maps clean UI labels
/// (`شقق`, `فلل`, `أراضي`, `محلات`, `إداري`) to backend subcategory slugs.
class _PropertyTypeFilterOption {
  final String id;
  final String label;
  final String saleSlug;
  final String rentSlug;
  final String? unitTypeValue;

  const _PropertyTypeFilterOption({
    required this.id,
    required this.label,
    required this.saleSlug,
    required this.rentSlug,
    this.unitTypeValue,
  });

  String resolveSlug(String? listingKind) =>
      listingKind == 'rent' ? rentSlug : saleSlug;

  bool isSelected(SectionFilterState filters) {
    final activeSlug = filters.subcategorySlug;
    if (activeSlug == null) return false;
    final matchesSlug = activeSlug == saleSlug || activeSlug == rentSlug;
    if (!matchesSlug) return false;
    if (unitTypeValue != null) {
      return filters.dynamicFilters['unit_type'] == unitTypeValue;
    }
    return true;
  }
}

List<_PropertyTypeFilterOption> _buildPropertyTypeOptions(
  List<CategoryItem> subcategories, {
  required bool isArabic,
}) {
  final slugs = subcategories.map((e) => e.slug).toSet();

  const knownSlugs = {
    'apartments-for-sale',
    'apartments-for-rent',
    'villas-for-sale',
    'villas-for-rent',
    'lands-for-sale',
    'commercial-units',
  };

  final options = <_PropertyTypeFilterOption>[
    _PropertyTypeFilterOption(
      id: 'apartments',
      label: isArabic ? 'شقق' : 'Apartments',
      saleSlug: 'apartments-for-sale',
      rentSlug: slugs.contains('apartments-for-rent')
          ? 'apartments-for-rent'
          : 'apartments-for-sale',
    ),
    _PropertyTypeFilterOption(
      id: 'villas',
      label: isArabic ? 'فلل' : 'Villas',
      saleSlug: 'villas-for-sale',
      rentSlug: slugs.contains('villas-for-rent')
          ? 'villas-for-rent'
          : 'villas-for-sale',
    ),
    _PropertyTypeFilterOption(
      id: 'lands',
      label: isArabic ? 'أراضي' : 'Lands',
      saleSlug: 'lands-for-sale',
      rentSlug: 'lands-for-sale',
    ),
    _PropertyTypeFilterOption(
      id: 'shops',
      label: isArabic ? 'محلات' : 'Shops',
      saleSlug: 'commercial-units',
      rentSlug: 'commercial-units',
      unitTypeValue: 'محل تجاري',
    ),
    _PropertyTypeFilterOption(
      id: 'admin',
      label: isArabic ? 'إداري' : 'Office',
      saleSlug: 'commercial-units',
      rentSlug: 'commercial-units',
      unitTypeValue: 'مكتب إداري',
    ),
  ];

  // Append any additional unrecognized backend subcategories without duplicating
  // sale/rent wording.
  for (final sub in subcategories) {
    if (knownSlugs.contains(sub.slug)) continue;
    final cleanLabel = (isArabic ? sub.nameAr : sub.nameEn)
        .replaceAll(' للبيع', '')
        .replaceAll(' للإيجار', '')
        .replaceAll(' for Sale', '')
        .replaceAll(' for Rent', '')
        .trim();
    if (cleanLabel.isEmpty) continue;
    options.add(
      _PropertyTypeFilterOption(
        id: sub.slug,
        label: cleanLabel,
        saleSlug: sub.slug,
        rentSlug: sub.slug,
      ),
    );
  }

  return options;
}

class _DropdownChoice<T> {
  final Key? key;
  final T value;
  final String label;
  final bool selected;

  const _DropdownChoice({
    this.key,
    required this.value,
    required this.label,
    required this.selected,
  });
}

class _RealEstateFilterDropdownButton<T> extends StatelessWidget {
  final String label;
  final bool isActive;
  final List<_DropdownChoice<T>> items;
  final ValueChanged<T> onSelected;

  const _RealEstateFilterDropdownButton({
    super.key,
    required this.label,
    required this.isActive,
    required this.items,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isActive
        ? (isDark ? const Color(0xFF2B4268) : DealOneDesignColors.navy)
        : (isDark ? AppColors.darkSurface : Colors.white);
    final borderColor = isActive
        ? (isDark ? const Color(0xFF4B6FA8) : DealOneDesignColors.navy)
        : (isDark
              ? AppColors.darkBorder
              : Colors.black.withValues(alpha: 0.08));
    final fgColor = isActive
        ? Colors.white
        : (isDark ? AppColors.darkTextSecondary : DealOneDesignColors.navy);

    return PopupMenuButton<T>(
      onSelected: onSelected,
      position: PopupMenuPosition.under,
      offset: const Offset(0, 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isDark
              ? AppColors.darkBorder
              : Colors.black.withValues(alpha: 0.08),
        ),
      ),
      color: isDark ? AppColors.darkSurface : Colors.white,
      itemBuilder: (context) => [
        for (final item in items)
          PopupMenuItem<T>(
            key: item.key,
            value: item.value,
            height: 40,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: item.selected
                          ? FontWeight.w800
                          : FontWeight.w600,
                      color: item.selected
                          ? (isDark
                                ? const Color(0xFF93C5FD)
                                : DealOneDesignColors.navy)
                          : (isDark
                                ? AppColors.darkTextPrimary
                                : DealOneDesignColors.navy),
                    ),
                  ),
                ),
                if (item.selected)
                  Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: isDark
                        ? const Color(0xFF93C5FD)
                        : DealOneDesignColors.navy,
                  ),
              ],
            ),
          ),
      ],
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                  color: fgColor,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: fgColor,
            ),
          ],
        ),
      ),
    );
  }
}

class _RealEstateLivePreviewsButton extends StatelessWidget {
  final int availableCount;
  final VoidCallback onTap;

  const _RealEstateLivePreviewsButton({
    required this.availableCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: isDark
          ? AppColors.darkSurface
          : DealOneDesignColors.navy.withValues(alpha: 0.05),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        key: const Key('real_estate_live_previews_bar'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isDark
                  ? AppColors.darkBorder
                  : DealOneDesignColors.navy.withValues(alpha: 0.12),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.live_tv_rounded,
                size: 15,
                color: DealOneTokens.amberWarm,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  isArabic ? 'معاينات حية' : 'Live',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : DealOneDesignColors.navy,
                  ),
                ),
              ),
              if (availableCount > 0) ...[
                const SizedBox(width: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: DealOneTokens.amberWarm.withValues(
                      alpha: isDark ? 0.24 : 0.16,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$availableCount',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: isDark
                          ? DealOneTokens.amberWarm
                          : DealOneTokens.amber,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
