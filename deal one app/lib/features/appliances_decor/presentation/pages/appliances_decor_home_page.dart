import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/design_system/deal_one_promo_banner.dart';
import 'package:market_space/core/design_system/deal_one_search_bar.dart';
import 'package:market_space/core/design_system/deal_one_section_chrome.dart';
import 'package:market_space/core/design_system/loading/loading.dart';
import 'package:market_space/core/design_system/server_driven_filter_sheet.dart';
import 'package:market_space/core/home/widgets/recently_viewed_section_widget.dart';
import 'package:market_space/core/home/widgets/suppliers_strip_section.dart';
import 'package:market_space/core/marketplace/section_home_controller.dart';
import 'package:market_space/core/marketplace/section_home_models.dart';
import 'package:market_space/core/navigation/drawer/config/categories/appliances_drawer.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/appliances_decor/application/providers/electronics_decor_config_provider.dart';
import 'package:market_space/features/appliances_decor/discovery/application/providers/appliances_discovery_providers.dart';
import 'package:market_space/features/appliances_decor/discovery/domain/models/appliances_discovery_models.dart';
import 'package:market_space/features/appliances_decor/discovery/presentation/pages/editorial_collection_detail_page.dart';
import 'package:market_space/features/appliances_decor/discovery/presentation/widgets/discovery_highlights_strip.dart';
import 'package:market_space/features/appliances_decor/discovery/presentation/widgets/discovery_masonry_grid.dart';
import 'package:market_space/features/appliances_decor/discovery/presentation/widgets/editorial_collections_strip.dart';
import 'package:market_space/features/appliances_decor/bundles/application/providers/smart_bundles_providers.dart';
import 'package:market_space/features/appliances_decor/bundles/presentation/widgets/smart_bundles_strip.dart';
import 'package:market_space/features/appliances_decor/pre_owned/application/providers/pre_owned_providers.dart';
import 'package:market_space/features/appliances_decor/pre_owned/presentation/widgets/verified_pre_owned_strip.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/features/appliances_decor/rooms/application/providers/rooms_providers.dart';
import 'package:market_space/features/appliances_decor/rooms/presentation/pages/room_discovery_page.dart';
import 'package:market_space/features/appliances_decor/rooms/presentation/widgets/shop_by_room_strip.dart';
import 'package:market_space/features/appliances_decor/shop_the_look/application/providers/shop_the_look_providers.dart';
import 'package:market_space/features/appliances_decor/shop_the_look/presentation/widgets/interactive_look_viewer.dart';
import 'package:market_space/features/listings/presentation/widgets/location_selector_sheet.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';
import 'package:market_space/features/membership/presentation/widgets/section_membership_banner.dart';
import 'package:market_space/features/notifications/presentation/providers/user_notifications_providers.dart';
import 'package:market_space/features/search/data/dto/search_dto.dart';
import 'package:market_space/features/search/presentation/providers/search_providers.dart';

/// Unified, Role-Aware Appliances & Decor Home Screen.
/// - Clean RTL AppBar (title + governorate selector | notifications + drawer).
/// - Interactive Category Selector + Quick Filters wired to `sectionHomeControllerProvider`.
/// - Dismissible Seller Pending Orders Alert Strip (Seller mode only).
/// - Premium Dark Mode Product Cards (`baseMainAxisExtent: 265`) with ownership awareness.
/// - Zero Verified Stores overflow & safe bottom navigation clearance.
class AppliancesDecorHomePage extends ConsumerStatefulWidget {
  static const String sectionSlug = 'home-appliances';

  const AppliancesDecorHomePage({super.key});

  @override
  ConsumerState<AppliancesDecorHomePage> createState() =>
      _AppliancesDecorHomePageState();
}

class _AppliancesDecorHomePageState
    extends ConsumerState<AppliancesDecorHomePage> {
  final ScrollController _scrollController = ScrollController();
  bool _dismissedPendingOrdersAlert = false;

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
        _scrollController.position.maxScrollExtent - 420) {
      ref.read(appliancesDiscoveryControllerProvider.notifier).loadMore();
      ref
          .read(
            sectionHomeControllerProvider(AppliancesDecorHomePage.sectionSlug)
                .notifier,
          )
          .loadMore();
    }
  }

  void _openSearch() {
    ref.read(searchQueryProvider.notifier).state = '';
    ref.read(searchActiveQueryDtoProvider.notifier).state =
        const SearchQueryDto(categorySlug: AppliancesDecorHomePage.sectionSlug);
    context.push(RouteNames.search);
  }

  SectionFilterConfig _effectiveFilterConfig(SectionFilterConfig? backend) {
    final existingFields = List<SectionFilterField>.from(
      backend?.fields ?? const [],
    );
    final existingKeys = existingFields.map((f) => f.key).toSet();

    if (!existingKeys.contains('brand')) {
      existingFields.add(
        const SectionFilterField(
          key: 'brand',
          labelAr: 'العلامة التجارية',
          labelEn: 'Brand',
          type: 'text',
        ),
      );
    }
    if (!existingKeys.contains('hasWarranty')) {
      existingFields.add(
        const SectionFilterField(
          key: 'hasWarranty',
          labelAr: 'بضمان',
          labelEn: 'With Warranty',
          type: 'boolean',
        ),
      );
    }
    if (!existingKeys.contains('deliveryAvailable')) {
      existingFields.add(
        const SectionFilterField(
          key: 'deliveryAvailable',
          labelAr: 'توصيل متاح',
          labelEn: 'Delivery Available',
          type: 'boolean',
        ),
      );
    }

    return SectionFilterConfig(
      sectionSlug: backend?.sectionSlug ?? AppliancesDecorHomePage.sectionSlug,
      supportsPriceRange: true,
      supportsCondition: true,
      supportsListingKind: backend?.supportsListingKind ?? false,
      listingKindOptions: backend?.listingKindOptions ?? const [],
      sortOptions: backend?.sortOptions.isNotEmpty == true
          ? backend!.sortOptions
          : const [
              SectionFilterOption(
                value: 'newest',
                labelAr: 'الأحدث',
                labelEn: 'Newest',
              ),
              SectionFilterOption(
                value: 'price_asc',
                labelAr: 'السعر: الأقل للأعلى',
                labelEn: 'Price: Low to High',
              ),
              SectionFilterOption(
                value: 'price_desc',
                labelAr: 'السعر: الأعلى للأقل',
                labelEn: 'Price: High to Low',
              ),
            ],
      fields: existingFields,
    );
  }

  Future<void> _openFilterSheet(SectionHomeState state) async {
    final filterConfig = _effectiveFilterConfig(state.feed?.filterConfig);
    final result = await showServerDrivenFilterSheet(
      context: context,
      filterConfig: filterConfig,
      currentFilters: state.filters,
    );
    if (result != null && mounted) {
      await Future.wait([
        ref
            .read(
              sectionHomeControllerProvider(AppliancesDecorHomePage.sectionSlug)
                  .notifier,
            )
            .applyFilters(result),
        ref
            .read(appliancesDiscoveryControllerProvider.notifier)
            .applyFilter(
              AppliancesDiscoveryFilter(
                subcategorySlug: result.subcategorySlug,
                condition: result.condition,
                minPrice: result.minPrice,
                maxPrice: result.maxPrice,
                hasDiscount: result.dynamicFilters['hasDiscount'] == true,
                hasWarranty: result.dynamicFilters['hasWarranty'] == true,
              ),
            ),
      ]);
    }
  }

  void _selectCategory(
    SectionHomeController controller,
    SectionFilterState currentFilters,
    QuickCategoryItemConfig category,
  ) {
    final discoveryCtrl =
        ref.read(appliancesDiscoveryControllerProvider.notifier);
    final currentDiscovery =
        ref.read(appliancesDiscoveryControllerProvider).filter;

    if (category.id == 'all') {
      controller.applyFilters(
        currentFilters.copyWith(clearSubcategory: true, clearCondition: true),
      );
      discoveryCtrl.applyFilter(
        currentDiscovery.copyWith(clearSubcategory: true, clearCondition: true),
      );
      return;
    }
    if (category.id == 'used' || category.slug == 'used-appliances') {
      controller.applyFilters(
        currentFilters.copyWith(clearSubcategory: true, condition: 'USED'),
      );
      discoveryCtrl.applyFilter(
        currentDiscovery.copyWith(clearSubcategory: true, condition: 'USED'),
      );
      return;
    }
    controller.applyFilters(
      currentFilters.copyWith(subcategorySlug: category.slug),
    );
    discoveryCtrl.applyFilter(
      currentDiscovery.copyWith(subcategorySlug: category.slug),
    );
    ref
        .read(discoveryPreferencesProvider.notifier)
        .recordCategoryInterest(category.slug);
  }

  bool _isCategorySelected(
    SectionFilterState filters,
    QuickCategoryItemConfig category,
  ) {
    if (category.id == 'all') {
      return (filters.subcategorySlug == null ||
              filters.subcategorySlug!.isEmpty) &&
          filters.condition != 'USED';
    }
    if (category.id == 'used' || category.slug == 'used-appliances') {
      return (filters.subcategorySlug == null ||
              filters.subcategorySlug!.isEmpty) &&
          filters.condition == 'USED';
    }
    return filters.subcategorySlug == category.slug;
  }

  void _toggleConditionQuickFilter(
    SectionHomeController controller,
    SectionFilterState currentFilters,
    String targetCondition,
  ) {
    final isSelected = currentFilters.condition == targetCondition;
    controller.applyFilters(
      isSelected
          ? currentFilters.copyWith(clearCondition: true)
          : currentFilters.copyWith(condition: targetCondition),
    );
    final discoveryCtrl =
        ref.read(appliancesDiscoveryControllerProvider.notifier);
    final currentDiscovery =
        ref.read(appliancesDiscoveryControllerProvider).filter;
    discoveryCtrl.applyFilter(
      isSelected
          ? currentDiscovery.copyWith(clearCondition: true)
          : currentDiscovery.copyWith(condition: targetCondition),
    );
  }

  void _toggleDynamicQuickFilter(
    SectionHomeController controller,
    SectionFilterState currentFilters,
    String key,
  ) {
    final updated = Map<String, dynamic>.from(currentFilters.dynamicFilters);
    final nextVal = updated[key] != true;
    if (!nextVal) {
      updated.remove(key);
    } else {
      updated[key] = true;
    }
    controller.applyFilters(currentFilters.copyWith(dynamicFilters: updated));
    final discoveryCtrl =
        ref.read(appliancesDiscoveryControllerProvider.notifier);
    final currentDiscovery =
        ref.read(appliancesDiscoveryControllerProvider).filter;
    if (key == 'hasDiscount') {
      discoveryCtrl.applyFilter(
        currentDiscovery.copyWith(hasDiscount: nextVal),
      );
    } else if (key == 'hasWarranty') {
      discoveryCtrl.applyFilter(
        currentDiscovery.copyWith(hasWarranty: nextVal),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final state = ref.watch(
      sectionHomeControllerProvider(AppliancesDecorHomePage.sectionSlug),
    );
    final controller = ref.read(
      sectionHomeControllerProvider(AppliancesDecorHomePage.sectionSlug)
          .notifier,
    );
    final isOffline = ref.watch(isOfflineProvider).valueOrNull ?? false;

    final capabilities = ref.watch(accountCapabilitiesProvider);
    final modeOverride = ref.watch(appliancesModeOverrideProvider);
    final isSellerMode =
        capabilities.canManageAppliancesListings &&
        modeOverride != RealEstateUserMode.buyer;

    final remoteConfig =
        ref.watch(electronicsDecorConfigProvider).valueOrNull ??
        ElectronicsDecorRemoteConfig.fallback;
    final feed = state.feed;
    final hPad = context.horizontalScreenPadding;

    return Scaffold(
      backgroundColor: CommerceDesignTokens.backgroundOf(context),
      extendBody: true,
      drawer: const AppliancesDrawer(),
      bottomNavigationBar: const DealOneSectionBottomNav(
        sectionId: AppliancesDecorHomePage.sectionSlug,
        activeTabId: 'home',
      ),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: CommerceDesignTokens.primary,
          onRefresh: () async {
            await Future.wait([
              controller.loadInitial(forceRefresh: true),
              ref
                  .read(appliancesDiscoveryControllerProvider.notifier)
                  .loadInitial(forceRefresh: true),
            ]);
          },
          child: CustomScrollView(
            key: const PageStorageKey<String>(
              'appliances_decor_discovery_scroll',
            ),
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Clean RTL AppBar (Title + Location | Notifications + Drawer)
              const SliverToBoxAdapter(child: _AppliancesHomeAppBar()),

              // Seller Pending Orders Alert Strip (Seller mode only, dismissible)
              if (isSellerMode && !_dismissedPendingOrdersAlert)
                SliverToBoxAdapter(
                  child: _SellerPendingOrdersAlertStrip(
                    onDismiss: () {
                      setState(() => _dismissedPendingOrdersAlert = true);
                    },
                    onOpenOrders: () => context.push(
                      RouteNames.sellerCenterTabFor(
                        sectionSlug: AppliancesDecorHomePage.sectionSlug,
                        tab: 3,
                      ),
                    ),
                  ),
                ),

              if (isOffline || state.isOfflineFallback)
                SliverToBoxAdapter(
                  child: DealOneOfflineBanner(
                    onRetry: () => controller.loadInitial(forceRefresh: true),
                  ),
                ),

              // Smart Search Bar + Filter Trigger
              SliverToBoxAdapter(
                child: DealOneSearchBar(
                  hintText: isArabic
                      ? 'ابحث عن منتج، غرفة، علامة تجارية، أو معرض...'
                      : 'Search products, rooms, brands, or showrooms...',
                  activeFilterCount: state.filters.activeFilterCount,
                  onSearchTap: _openSearch,
                  onFilterTap: () => _openFilterSheet(state),
                ),
              ),

              // Privacy-respecting Personalized Discovery Entry
              SliverToBoxAdapter(
                child: Builder(
                  builder: (context) {
                    final prefs = ref.watch(discoveryPreferencesProvider);
                    final prefsCtrl =
                        ref.read(discoveryPreferencesProvider.notifier);
                    return PersonalizedDiscoveryBar(
                      enabled: prefs.personalizationEnabled,
                      interestsCount: prefs.recentCategorySlugs.length,
                      horizontalPadding: hPad,
                      onToggle: prefsCtrl.setPersonalizationEnabled,
                      onClear: prefsCtrl.clearInterests,
                    );
                  },
                ),
              ),

              // Interactive Category Selector
              if (remoteConfig.quickCategories.isNotEmpty)
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 44,
                    child: ListView.separated(
                      key: const Key('appliances_category_selector'),
                      padding: EdgeInsets.symmetric(horizontal: hPad),
                      scrollDirection: Axis.horizontal,
                      itemCount: remoteConfig.quickCategories.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final qc = remoteConfig.quickCategories[index];
                        final selected = _isCategorySelected(state.filters, qc);
                        return ChoiceChip(
                          key: Key('appliances_category_chip_${qc.id}'),
                          selected: selected,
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
                          selectedColor: CommerceDesignTokens.primary,
                          backgroundColor: CommerceDesignTokens.surfaceOf(
                            context,
                          ),
                          onSelected: (_) =>
                              _selectCategory(controller, state.filters, qc),
                        );
                      },
                    ),
                  ),
                ),

              // Quick Filters Row (جديد / مستعمل / عروض اليوم / بضمان)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 2),
                  child: SizedBox(
                    height: 36,
                    child: ListView(
                      key: const Key('appliances_quick_filters'),
                      padding: EdgeInsets.symmetric(horizontal: hPad),
                      scrollDirection: Axis.horizontal,
                      children: [
                        _QuickFilterPill(
                          key: const Key('quick_filter_new'),
                          label: isArabic ? 'جديد' : 'New',
                          selected: state.filters.condition == 'NEW',
                          accentColor: const Color(0xFF22C55E),
                          onTap: () => _toggleConditionQuickFilter(
                            controller,
                            state.filters,
                            'NEW',
                          ),
                        ),
                        const SizedBox(width: 8),
                        _QuickFilterPill(
                          key: const Key('quick_filter_used'),
                          label: isArabic ? 'مستعمل' : 'Used',
                          selected: state.filters.condition == 'USED',
                          accentColor: const Color(0xFFF59E0B),
                          onTap: () => _toggleConditionQuickFilter(
                            controller,
                            state.filters,
                            'USED',
                          ),
                        ),
                        const SizedBox(width: 8),
                        _QuickFilterPill(
                          key: const Key('quick_filter_deals'),
                          label: isArabic ? 'عروض اليوم' : "Today's Deals",
                          selected:
                              state.filters.dynamicFilters['hasDiscount'] ==
                              true,
                          accentColor: const Color(0xFF60A5FA),
                          onTap: () => _toggleDynamicQuickFilter(
                            controller,
                            state.filters,
                            'hasDiscount',
                          ),
                        ),
                        const SizedBox(width: 8),
                        _QuickFilterPill(
                          key: const Key('quick_filter_warranty'),
                          label: isArabic ? 'بضمان' : 'With Warranty',
                          selected:
                              state.filters.dynamicFilters['hasWarranty'] ==
                              true,
                          accentColor: const Color(0xFF60A5FA),
                          onTap: () => _toggleDynamicQuickFilter(
                            controller,
                            state.filters,
                            'hasWarranty',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SliverToBoxAdapter(
                child: SectionMembershipBanner(
                  sectionSlug: AppliancesDecorHomePage.sectionSlug,
                ),
              ),

              if (state.isInitialLoading && feed == null)
                const SliverToBoxAdapter(
                  child: ProductGridSkeleton(
                    itemCount: 4,
                    shrinkWrap: true,
                    padding: EdgeInsets.all(16),
                  ),
                )
              else if (state.error != null && feed == null)
                SliverToBoxAdapter(
                  child: DealOneSectionErrorCard(
                    error: state.error!,
                    onRetry: () => controller.loadInitial(forceRefresh: true),
                  ),
                )
              else if (feed != null) ...[
                ..._buildDynamicHomeSlivers(
                  context: context,
                  isArabic: isArabic,
                  hPad: hPad,
                  state: state,
                  controller: controller,
                  remoteConfig: remoteConfig,
                ),
                const SliverToBoxAdapter(
                  child: RecentlyViewedSectionWidget(
                    categorySlug: AppliancesDecorHomePage.sectionSlug,
                    titleAr: 'منتجات شاهدتها مؤخراً',
                    titleEn: 'Recently Viewed',
                  ),
                ),
              ],

              // Exact safe-area + curved bottom nav clearance (no clipping, no overlap)
              SliverToBoxAdapter(
                child: SizedBox(
                  key: const Key('appliances_bottom_clearance'),
                  height: CommerceDesignTokens.bottomNavClearance(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildDynamicHomeSlivers({
    required BuildContext context,
    required bool isArabic,
    required double hPad,
    required SectionHomeState state,
    required SectionHomeController controller,
    required ElectronicsDecorRemoteConfig remoteConfig,
  }) {
    final feed = state.feed;
    if (feed == null) return const [];

    final sections = List<HomeSectionItemConfig>.from(remoteConfig.homeSections)
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    final slivers = <Widget>[];
    for (final section in sections) {
      if (!section.enabled) continue;
      final title = isArabic ? section.titleAr : section.titleEn;

      switch (section.type) {
        case 'banners':
          if (feed.promotions.isNotEmpty) {
            slivers.add(
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(
                    top: CommerceDesignTokens.spaceMd,
                  ),
                  child: DealOnePromoBannerCarousel(
                    promotions: feed.promotions.take(section.maxItems).toList(),
                    onActionTap: (_) => _openSearch(),
                  ),
                ),
              ),
            );
          }
          break;

        case 'verified_stores':
        case 'brands_and_stores':
          if (feed.providers.isNotEmpty &&
              remoteConfig.enableVerifiedStoresStrip) {
            slivers.add(
              SliverToBoxAdapter(
                child: SuppliersStripSection(
                  sectionKey: 'appliances_${section.id}',
                  title: title,
                  actionLabel: isArabic ? 'عرض الكل' : 'View All',
                  providers: feed.providers.take(section.maxItems).toList(),
                  onActionTap: _openSearch,
                ),
              ),
            );
          }
          break;

        case 'latest_products':
          final discoveryState = ref.watch(
            appliancesDiscoveryControllerProvider,
          );
          final discoveryController = ref.read(
            appliancesDiscoveryControllerProvider.notifier,
          );
          final collections =
              ref.watch(editorialCollectionsProvider).valueOrNull ?? const [];
          final highlights = ref.watch(dailyHighlightsProvider).valueOrNull;

          if (collections.isNotEmpty) {
            slivers.add(
              SliverToBoxAdapter(
                child: EditorialCollectionsStrip(
                  collections: collections,
                  horizontalPadding: hPad,
                  onCollectionTap: (collection) {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => EditorialCollectionDetailPage(
                          slug: collection.slug,
                          initialCollection: collection,
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          }

          if (!discoveryState.filter.hasActiveFilters &&
              highlights != null &&
              highlights.trendingProducts.isNotEmpty) {
            slivers.add(
              SliverToBoxAdapter(
                child: DiscoveryHighlightsStrip(
                  stripKey: 'trending_discoveries_strip',
                  title: isArabic ? 'الأكثر تفاعلاً الآن' : 'Trending Now',
                  subtitle: isArabic
                      ? 'منتجات عليها إقبال حقيقي في الأجهزة والديكور'
                      : 'Genuine trending picks in Appliances & Decor',
                  icon: Icons.local_fire_department_rounded,
                  accentColor: const Color(0xFFF59E0B),
                  items: highlights.trendingProducts,
                  horizontalPadding: hPad,
                ),
              ),
            );
          }

          if (!discoveryState.filter.hasActiveFilters &&
              highlights != null &&
              highlights.dailyDiscoveries.isNotEmpty) {
            slivers.add(
              SliverToBoxAdapter(
                child: DiscoveryHighlightsStrip(
                  stripKey: 'daily_discoveries_strip',
                  title: isArabic ? 'اكتشافات اليوم' : 'Daily Discoveries',
                  subtitle: isArabic
                      ? 'اختيارات متجددة يومياً لمنزلك'
                      : 'Fresh curated picks every day',
                  icon: Icons.auto_awesome_rounded,
                  accentColor: const Color(0xFF60A5FA),
                  items: highlights.dailyDiscoveries,
                  horizontalPadding: hPad,
                ),
              ),
            );
          }

          slivers.add(
            SliverToBoxAdapter(
              child: DealOneSectionHeader(
                title: isArabic ? 'اكتشف منتجات الأجهزة والديكور' : title,
                actionLabel: isArabic ? 'عرض الكل' : 'View All',
                onActionTap: _openSearch,
              ),
            ),
          );

          final displayItems = discoveryState.items.isNotEmpty
              ? discoveryState.items
              : state.listings
                    .map(
                      (l) => DiscoveryProductItem(
                        listing: l,
                        isSponsored: l.isFeatured,
                      ),
                    )
                    .toList();

          if (discoveryState.isFiltering ||
              (discoveryState.isInitialLoading && displayItems.isEmpty)) {
            slivers.add(
              SliverToBoxAdapter(
                child: DiscoveryMasonrySkeleton(
                  padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 8),
                ),
              ),
            );
          } else if (discoveryState.error != null && displayItems.isEmpty) {
            slivers.add(
              SliverToBoxAdapter(
                child: DealOneSectionErrorCard(
                  error: discoveryState.error!,
                  onRetry: () =>
                      discoveryController.loadInitial(forceRefresh: true),
                ),
              ),
            );
          } else if (displayItems.isEmpty) {
            slivers.add(
              SliverToBoxAdapter(
                child: DealOneSectionEmptyCard(
                  message: isArabic
                      ? 'لا توجد منتجات مطابقة حالياً'
                      : 'No matching products right now',
                  actionLabel:
                      (state.filters.hasActiveFilters ||
                          discoveryState.filter.hasActiveFilters)
                      ? (isArabic ? 'مسح الفلاتر' : 'Clear Filters')
                      : null,
                  onAction:
                      (state.filters.hasActiveFilters ||
                          discoveryState.filter.hasActiveFilters)
                      ? () {
                          controller.clearFilters();
                          discoveryController.clearFilters();
                        }
                      : null,
                ),
              ),
            );
          } else {
            slivers.add(
              SliverToBoxAdapter(
                child: DiscoveryMasonryGrid(
                  items: displayItems,
                  padding: EdgeInsets.symmetric(horizontal: hPad),
                ),
              ),
            );
            if (discoveryState.loadMoreError != null) {
              slivers.add(
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: CommerceDesignTokens.spaceMd,
                    ),
                    child: Center(
                      child: OutlinedButton.icon(
                        onPressed: () => discoveryController.loadMore(),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: Text(
                          isArabic ? 'إعادة المحاولة' : 'Retry loading more',
                        ),
                      ),
                    ),
                  ),
                ),
              );
            } else if (discoveryState.isLoadingMore) {
              slivers.add(
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      vertical: CommerceDesignTokens.spaceLg,
                    ),
                    child: Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator.adaptive(
                          strokeWidth: 2,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            } else if (!discoveryState.hasMore && displayItems.length >= 6) {
              slivers.add(
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: CommerceDesignTokens.spaceLg,
                    ),
                    child: Center(
                      child: Text(
                        isArabic
                            ? 'لقد شاهدت جميع المنتجات المتاحة حالياً'
                            : 'You have seen all available products',
                        style: CommerceDesignTokens.caption(context),
                      ),
                    ),
                  ),
                ),
              );
            }
          }
          break;

        case 'shop_the_look':
          final looks =
              ref.watch(publishedLooksProvider(null)).valueOrNull ?? const [];
          if (looks.isNotEmpty) {
            final visibleLooks = looks.take(section.maxItems).toList();
            slivers.add(
              SliverToBoxAdapter(
                child: DealOneSectionHeader(
                  title: title,
                  actionLabel: isArabic ? 'عرض الكل' : 'View All',
                  onActionTap: _openSearch,
                ),
              ),
            );
            slivers.add(
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: hPad),
                  child: Column(
                    children: [
                      for (final look in visibleLooks) ...[
                        InteractiveLookViewer(
                          look: look,
                          onProductTap: (product) => context.push(
                            '${RouteNames.listingDetail}/${product.id}',
                          ),
                        ),
                        const SizedBox(height: CommerceDesignTokens.spaceMd),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }
          break;

        case 'shop_by_room':
          final rooms = ref.watch(activeRoomsProvider).valueOrNull ?? const [];
          if (rooms.isNotEmpty) {
            final visibleRooms = rooms.take(section.maxItems).toList();
            slivers.add(
              SliverToBoxAdapter(
                child: DealOneSectionHeader(
                  title: title,
                  actionLabel: isArabic ? 'عرض الكل' : 'View All',
                  onActionTap: _openSearch,
                ),
              ),
            );
            slivers.add(
              SliverToBoxAdapter(
                child: ShopByRoomStrip(
                  rooms: visibleRooms,
                  horizontalPadding: hPad,
                  onRoomTap: (room) {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => RoomDiscoveryPage(room: room),
                      ),
                    );
                  },
                ),
              ),
            );
          }
          break;

        case 'smart_bundles':
          final bundles =
              ref.watch(publishedBundlesProvider(null)).valueOrNull ?? const [];
          if (bundles.isNotEmpty) {
            final visibleBundles = bundles.take(section.maxItems).toList();
            slivers.add(
              SliverToBoxAdapter(
                child: DealOneSectionHeader(
                  title: title,
                  actionLabel: isArabic ? 'عرض الكل' : 'View All',
                  onActionTap: _openSearch,
                ),
              ),
            );
            slivers.add(
              SliverToBoxAdapter(
                child: SmartBundlesStrip(
                  bundles: visibleBundles,
                  horizontalPadding: hPad,
                ),
              ),
            );
          }
          break;

        case 'verified_pre_owned':
          final preOwnedItems =
              ref.watch(preOwnedProductsProvider).valueOrNull ?? const [];
          if (preOwnedItems.isNotEmpty && remoteConfig.allowUsedItems) {
            slivers.add(
              SliverToBoxAdapter(
                child: DealOneSectionHeader(
                  title: title,
                  actionLabel: isArabic ? 'عرض الكل' : 'View All',
                  onActionTap: _openSearch,
                ),
              ),
            );
            slivers.add(
              SliverToBoxAdapter(
                child: VerifiedPreOwnedStrip(
                  items: preOwnedItems.take(section.maxItems).toList(),
                  horizontalPadding: hPad,
                  onItemTap: (item) => context.push(
                    '${RouteNames.listingDetail}/${item.id}',
                  ),
                ),
              ),
            );
          }
          break;

        case 'todays_deals':
        default:
          break;
      }
    }
    return slivers;
  }
}

/// Clean RTL AppBar for Appliances & Decor:
/// - Start (Right in RTL): Section Title + Compact Governorate Location Selector
/// - End (Left in RTL): Notifications button with unread badge + Drawer menu button
class _AppliancesHomeAppBar extends ConsumerWidget {
  const _AppliancesHomeAppBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSmall = context.isSmallPhone;
    final hPad = context.horizontalScreenPadding;

    final session = ref.watch(sessionProvider);
    final selectedGov = ref.watch(selectedGovernorateProvider);
    final selectedCity = ref.watch(selectedCityProvider);
    final locationDetection = ref.watch(deviceLocationDetectionProvider);
    final unreadCount = session.isAuthenticated
        ? ref.watch(userNotificationsProvider.select((s) => s.unreadCount))
        : 0;

    if (!locationDetection.hasAttempted &&
        !locationDetection.isDetecting &&
        selectedGov == null) {
      final locationNotifier = ref.read(
        deviceLocationDetectionProvider.notifier,
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        locationNotifier.detectIfNeeded(languageCode: isArabic ? 'ar' : 'en');
      });
    }

    final locationDisplay = locationDetection.isDetecting
        ? (isArabic ? 'جاري تحديد الموقع...' : 'Detecting...')
        : selectedCity != null
        ? '${isArabic ? selectedGov?.nameAr ?? '' : selectedGov?.nameEn ?? ''} - ${isArabic ? selectedCity.nameAr : selectedCity.nameEn}'
        : selectedGov != null
        ? (isArabic ? selectedGov.nameAr : selectedGov.nameEn)
        : (locationDetection.detectedLabel != null &&
              locationDetection.detectedLabel!.isNotEmpty)
        ? locationDetection.detectedLabel!
        : (isArabic ? 'كل المحافظات' : 'All Governorates');

    return Padding(
      key: const Key('appliances_home_app_bar'),
      padding: EdgeInsetsDirectional.fromSTEB(hPad, 12, hPad, 8),
      child: Row(
        children: [
          // Start: Title + Compact Location Selector
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isArabic ? 'الأجهزة والديكور' : 'Appliances & Decor',
                  key: const Key('appliances_app_bar_title'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: isSmall ? 17 : 19,
                    fontWeight: FontWeight.w900,
                    color: CommerceDesignTokens.textPrimaryOf(context),
                  ),
                ),
                const SizedBox(height: 2),
                InkWell(
                  key: const Key('appliances_location_selector'),
                  onTap: () => showLocationSelectorSheet(context, ref),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: isDark
                              ? const Color(0xFFF59E0B)
                              : CommerceDesignTokens.primary,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            locationDisplay,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: CommerceDesignTokens.textSecondaryOf(
                                context,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 16,
                          color: CommerceDesignTokens.textSecondaryOf(context),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // End: Notifications + Drawer Menu
          _AppBarIconButton(
            key: const Key('appliances_notifications_button'),
            icon: unreadCount > 0
                ? Icons.notifications_active_rounded
                : Icons.notifications_none_rounded,
            tooltip: isArabic ? 'الإشعارات' : 'Notifications',
            badgeCount: unreadCount,
            size: isSmall ? 38 : 42,
            onTap: () => context.push(RouteNames.globalNotifications),
          ),
          const SizedBox(width: 8),
          _AppBarIconButton(
            key: const Key('appliances_drawer_button'),
            icon: Icons.menu_rounded,
            tooltip: isArabic ? 'القائمة' : 'Menu',
            size: isSmall ? 38 : 42,
            onTap: () {
              final scaffold = Scaffold.maybeOf(context);
              if (scaffold?.hasDrawer == true) {
                scaffold!.openDrawer();
              } else if (context.canPop()) {
                context.pop();
              } else {
                context.go(RouteNames.root);
              }
            },
          ),
        ],
      ),
    );
  }
}

class _AppBarIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final double size;
  final int badgeCount;

  const _AppBarIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.size = 42,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Tooltip(
      message: tooltip,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: isDark ? const Color(0xFF1A1D21) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF2A2F36)
                        : Colors.black.withValues(alpha: 0.06),
                  ),
                ),
                child: Icon(
                  icon,
                  size: 21,
                  color: isDark ? Colors.white : CommerceDesignTokens.primary,
                ),
              ),
            ),
          ),
          if (badgeCount > 0)
            PositionedDirectional(
              top: -4,
              end: -4,
              child: Container(
                key: const Key('appliances_notifications_badge'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 5,
                  vertical: 1.5,
                ),
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                decoration: BoxDecoration(
                  color: const Color(0xFFDC2626),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isDark ? AppColors.darkBackground : Colors.white,
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Text(
                    badgeCount > 99 ? '99+' : '$badgeCount',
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
    );
  }
}

/// Dismissible Alert Strip for Sellers when there are pending orders.
/// Only mounted in Seller Mode so buyer sessions never fetch seller dashboard data.
class _SellerPendingOrdersAlertStrip extends ConsumerWidget {
  final VoidCallback onDismiss;
  final VoidCallback onOpenOrders;

  const _SellerPendingOrdersAlertStrip({
    required this.onDismiss,
    required this.onOpenOrders,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hPad = context.horizontalScreenPadding;
    final dashboard = ref.watch(sellerCommerceDashboardProvider).valueOrNull;
    if (dashboard == null) return const SizedBox.shrink();

    final pendingCount = dashboard.pendingConfirmationCount > 0
        ? dashboard.pendingConfirmationCount
        : dashboard.newOrdersCount;
    if (pendingCount <= 0) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 8),
      child: Material(
        key: const Key('seller_pending_orders_alert'),
        color: const Color(0xFFF59E0B).withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onOpenOrders,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 6, 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.45),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.pending_actions_rounded,
                  size: 18,
                  color: Color(0xFFF59E0B),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isArabic
                        ? 'لديك $pendingCount طلبات معلقة بانتظار المراجعة'
                        : 'You have $pendingCount pending orders awaiting review',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFF59E0B),
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('seller_pending_orders_dismiss'),
                  onPressed: onDismiss,
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: Color(0xFFF59E0B),
                  ),
                  padding: const EdgeInsets.all(4),
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                  tooltip: isArabic ? 'إخفاء' : 'Dismiss',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickFilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accentColor;
  final VoidCallback onTap;

  const _QuickFilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: selected
          ? accentColor.withValues(alpha: 0.18)
          : (isDark ? const Color(0xFF1A1D21) : Colors.white),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? accentColor
                  : (isDark
                        ? const Color(0xFF2A2F36)
                        : CommerceDesignTokens.borderLight),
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
