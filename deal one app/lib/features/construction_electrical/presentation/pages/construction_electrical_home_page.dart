import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/drawer/config/categories/building_materials_drawer.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/activity_hub/application/providers/activity_hub_provider.dart';
import 'package:market_space/features/activity_hub/application/providers/cart_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/activity_hub_tab.dart';
import 'package:market_space/features/construction_electrical/domain/entities/materials_home_entities.dart';
import 'package:market_space/features/construction_electrical/domain/repositories/building_materials_repository.dart';
import 'package:market_space/features/construction_electrical/presentation/pages/building_material_category_page.dart';
import 'package:market_space/features/construction_electrical/presentation/providers/materials_home_providers.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';
import 'package:market_space/features/construction_electrical/presentation/widgets/market_price_ticker_bar.dart';
import 'package:market_space/features/construction_electrical/presentation/widgets/materials_categories_grid.dart';
import 'package:market_space/features/construction_electrical/presentation/widgets/materials_filter_bottom_sheet.dart';
import 'package:market_space/features/construction_electrical/presentation/widgets/materials_hero_sliver_app_bar.dart';
import 'package:market_space/features/construction_electrical/presentation/widgets/materials_home_shimmer.dart';
import 'package:market_space/features/construction_electrical/presentation/widgets/materials_search_and_filter_row.dart';
import 'package:market_space/features/construction_electrical/presentation/widgets/most_requested_materials_grid.dart';
import 'package:market_space/features/construction_electrical/presentation/widgets/rfq_quick_action_banner.dart';
import 'package:market_space/features/construction_electrical/presentation/widgets/verified_suppliers_rail.dart';
import 'package:market_space/features/listings/presentation/widgets/location_selector_sheet.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';
import 'package:market_space/features/notifications/presentation/providers/user_notifications_providers.dart';
import 'package:market_space/features/search/data/dto/search_dto.dart';
import 'package:market_space/features/search/presentation/providers/search_providers.dart';

/// Production Buyer Home Screen for Building Materials & Infrastructure
/// ("مواد البناء والتأسيس") — Dark Mode, Arabic RTL.
///
/// Built with Feature-First Clean Architecture + SOLID + Riverpod:
/// every visual section lives in its own decoupled widget under `presentation/widgets/`.
class ConstructionElectricalHomePage extends ConsumerStatefulWidget {
  static const String sectionSlug = BuildingMaterialsRepository.sectionSlug;

  final bool embeddedInShell;
  final VoidCallback? onOpenDrawer;

  const ConstructionElectricalHomePage({
    super.key,
    this.embeddedInShell = false,
    this.onOpenDrawer,
  });

  @override
  ConsumerState<ConstructionElectricalHomePage> createState() =>
      _ConstructionElectricalHomePageState();
}

class _ConstructionElectricalHomePageState
    extends ConsumerState<ConstructionElectricalHomePage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final ScrollController _scrollController = ScrollController();
  MaterialsListViewMode _viewMode = MaterialsListViewMode.list;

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
        _scrollController.position.maxScrollExtent - 320) {
      ref.read(materialsProductsProvider.notifier).loadMore();
    }
  }

  Future<void> _onRefresh() async {
    ref.invalidate(materialsHomeFeedProvider);
    ref.invalidate(marketPriceTickerProvider);
    ref.invalidate(materialsProductsProvider);
    await Future.wait([
      ref.read(materialsHomeFeedProvider.future).catchError((_) => const MaterialsHomeFeed(
        banners: [],
        categories: [],
        suppliers: [],
        mostRequested: [],
      )),
      ref.read(marketPriceTickerProvider.future).catchError((_) => const <MarketPriceTickerItem>[]),
    ]);
  }

  void _openRfqFlow() {
    context.go(RouteNames.buildingMaterialsRfq);
  }

  void _openCart() {
    ref
        .read(activityHubControllerProvider.notifier)
        .selectTab(ActivityHubTab.cart);
    context.push(
      RouteNames.activityHubFor(
        tab: 'cart',
        categorySlug: ConstructionElectricalHomePage.sectionSlug,
      ),
    );
  }

  void _openSearch({String? categorySlug}) {
    ref.read(searchQueryProvider.notifier).state = '';
    ref.read(searchActiveQueryDtoProvider.notifier).state = SearchQueryDto(
      categorySlug: categorySlug ?? ConstructionElectricalHomePage.sectionSlug,
    );
    context.push(RouteNames.search);
  }

  Future<void> _openFilterSheet(List<MaterialCategory> categories) async {
    final current = ref.read(materialsFilterProvider);
    final updated = await showMaterialsFilterBottomSheet(
      context,
      currentFilters: current,
      categories: categories,
    );
    if (updated != null && mounted) {
      ref.read(materialsFilterProvider.notifier).updateFilters(updated);
    }
  }

  Future<void> _openLocationSelector() async {
    await showLocationSelectorSheet(context, ref);
  }

  void _handleBannerCta(HeroPromoBanner banner) {
    if (banner.targetRoute == 'rfq') {
      _openRfqFlow();
      return;
    }
    if (banner.targetRoute != null && banner.targetRoute!.startsWith('/')) {
      context.push(banner.targetRoute!);
      return;
    }
    _openSearch(categorySlug: banner.targetCategorySlug);
  }

  void _handleQuickAdd(MaterialProduct product) {
    ref.read(materialsQuickAddProvider.notifier).increment(product.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: MaterialsDarkTokens.surfaceElevated,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          content: Text(
            'تمت إضافة "${product.title}" إلى قائمة المقايسة',
            style: const TextStyle(
              color: MaterialsDarkTokens.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
          ),
          action: SnackBarAction(
            label: 'طلب مقايسة',
            textColor: MaterialsDarkTokens.amber,
            onPressed: _openRfqFlow,
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final selectedGov = ref.watch(selectedGovernorateProvider);
    final selectedCity = ref.watch(selectedCityProvider);
    final unreadNotifications = session.isAuthenticated
        ? ref.watch(userNotificationsProvider.select((s) => s.unreadCount))
        : 0;
    int cartCount = 0;
    try {
      cartCount = ref.watch(cartSummaryProvider).totalQuantity;
    } catch (_) {
      cartCount = 0;
    }

    final locationLabel = selectedCity != null
        ? '${selectedGov?.nameAr ?? ''} - ${selectedCity.nameAr}'
        : (selectedGov?.nameAr ?? 'الغربية');

    final homeFeedAsync = ref.watch(materialsHomeFeedProvider);
    final tickerAsync = ref.watch(marketPriceTickerProvider);
    final filters = ref.watch(materialsFilterProvider);
    final productsAsync = ref.watch(materialsProductsProvider);
    final quickAddQuantities = ref.watch(materialsQuickAddProvider);

    final bottomClearance = MediaQuery.paddingOf(context).bottom + 100;
    final banners = homeFeedAsync.valueOrNull?.banners ?? const [];
    final categories = homeFeedAsync.valueOrNull?.categories ?? const [];
    final suppliers = homeFeedAsync.valueOrNull?.suppliers ?? const [];

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: MaterialsDarkTokens.canvas,
      extendBody: true,
      drawer: widget.embeddedInShell ? null : const BuildingMaterialsDrawer(),
      bottomNavigationBar: widget.embeddedInShell
          ? null
          : const DealOneSectionBottomNav(
              sectionId: ConstructionElectricalHomePage.sectionSlug,
              activeTabId: 'home',
            ),
      body: RefreshIndicator(
        color: MaterialsDarkTokens.amber,
        backgroundColor: MaterialsDarkTokens.surface,
        onRefresh: _onRefresh,
        child: CustomScrollView(
          key: const PageStorageKey<String>('construction_home_scroll'),
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Module 1: Immersive Full-Bleed Hero SliverAppBar
            MaterialsHeroSliverAppBar(
              banners: banners,
              locationLabel: locationLabel,
              unreadNotificationsCount: unreadNotifications,
              cartItemCount: cartCount,
              onLocationTap: _openLocationSelector,
              onCartTap: _openCart,
              onNotificationsTap: () =>
                  context.push(RouteNames.globalNotifications),
              onDrawerTap: () {
                if (widget.onOpenDrawer != null) {
                  widget.onOpenDrawer!();
                } else {
                  _scaffoldKey.currentState?.openDrawer();
                }
              },
              onBannerCtaTap: _handleBannerCta,
            ),

            // Module 2: Live Daily Market Prices Ticker Strip (independent state)
            SliverToBoxAdapter(
              child: tickerAsync.when(
                data: (items) => MarketPriceTickerBar(
                  items: items,
                  onItemTap: (item) => showMarketPricesDetailSheet(
                    context,
                    items: items,
                    onCategoryFilterSelected: (slug) => ref
                        .read(materialsFilterProvider.notifier)
                        .setCategory(slug),
                  ),
                ),
                loading: () => const SizedBox(
                  height: 36,
                  child: MaterialsShimmerBox(height: 36, borderRadius: 0),
                ),
                error: (_, _) => const SizedBox.shrink(),
              ),
            ),

            // Core Feed Body (Loading / Error / Data)
            ...homeFeedAsync.when(
              loading: () => const [
                SliverToBoxAdapter(child: MaterialsHomeShimmerSkeleton()),
              ],
              error: (err, _) => [
                SliverToBoxAdapter(
                  child: MaterialsErrorStateView(
                    message: err.toString(),
                    onRetry: () {
                      ref.invalidate(materialsHomeFeedProvider);
                      ref.invalidate(materialsProductsProvider);
                    },
                  ),
                ),
              ],
              data: (feed) => [
                // Module 3: Search & Filter Row
                SliverToBoxAdapter(
                  child: MaterialsSearchAndFilterRow(
                    initialQuery: filters.searchQuery,
                    activeFilterCount: filters.activeFilterCount,
                    onSearchChanged: (q) => ref
                        .read(materialsFilterProvider.notifier)
                        .setSearchQuery(q),
                    onFilterTap: () => _openFilterSheet(categories),
                  ),
                ),

                // Module 4: RFQ Quick Action Banner
                SliverToBoxAdapter(
                  child: RfqQuickActionBanner(onRequestQuoteTap: _openRfqFlow),
                ),

                // Module 5: Building Materials Categories 2x3 Grid
                SliverToBoxAdapter(
                  child: MaterialsCategoriesGrid(
                    categories: categories,
                    selectedCategorySlug: filters.categorySlug,
                    onCategoryTap: (cat) => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => BuildingMaterialCategoryPage(
                          categorySlug: cat.slug,
                          titleAr: cat.nameAr,
                          suppliers: suppliers,
                        ),
                      ),
                    ),
                    onViewAllTap: () => context.push(
                      RouteNames.sectionCategoriesFor(
                        ConstructionElectricalHomePage.sectionSlug,
                      ),
                    ),
                  ),
                ),

                // Module 6: Verified Suppliers & Warehouses Horizontal Rail
                SliverToBoxAdapter(
                  child: VerifiedSuppliersRail(
                    suppliers: suppliers,
                    onAllSuppliersTap: () => context.push(
                      RouteNames.departmentStoresFor(
                        ConstructionElectricalHomePage.sectionSlug,
                      ),
                    ),
                    onSupplierTap: (supplier) => context.push(
                      RouteNames.departmentStoreProfileFor(
                        ConstructionElectricalHomePage.sectionSlug,
                        supplier.id,
                      ),
                    ),
                  ),
                ),

                // Module 7: Most Requested Materials Header + Stacked List
                SliverToBoxAdapter(
                  child: MostRequestedMaterialsSectionHeader(
                    viewMode: _viewMode,
                    onViewModeChanged: (mode) =>
                        setState(() => _viewMode = mode),
                    onViewAllTap: () => _openSearch(
                      categorySlug: filters.categorySlug,
                    ),
                  ),
                ),

                ...productsAsync.when(
                  loading: () => const [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: MaterialsProductsGridShimmer(),
                      ),
                    ),
                  ],
                  error: (err, _) => [
                    SliverToBoxAdapter(
                      child: MaterialsErrorStateView(
                        message: err.toString(),
                        onRetry: () => ref.invalidate(materialsProductsProvider),
                      ),
                    ),
                  ],
                  data: (pageState) {
                    if (pageState.items.isEmpty) {
                      return [
                        SliverToBoxAdapter(
                          child: MaterialsEmptyStateView(
                            title: 'لا توجد خامات مطابقة للبحث حالياً',
                            subtitle:
                                'جرّب تعديل الفلاتر أو اطلب عرض سعر مباشر من الموردين',
                            onResetFilters: filters.hasActiveFilters
                                ? () => ref
                                      .read(materialsFilterProvider.notifier)
                                      .clearAll()
                                : null,
                          ),
                        ),
                      ];
                    }
                    return [
                      MostRequestedMaterialsSliverGrid(
                        products: pageState.items,
                        quickAddQuantities: quickAddQuantities,
                        viewMode: _viewMode,
                        onProductTap: (product) =>
                            context.push('/listings/${product.id}'),
                        onQuickAddTap: _handleQuickAdd,
                      ),
                      if (pageState.isLoadingMore)
                        const SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: Center(
                              child: SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: MaterialsDarkTokens.amber,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ];
                  },
                ),
              ],
            ),

            // Proper bottom clearance so nothing is obscured by the floating nav bar
            SliverToBoxAdapter(child: SizedBox(height: bottomClearance)),
          ],
        ),
      ),
    );
  }
}
