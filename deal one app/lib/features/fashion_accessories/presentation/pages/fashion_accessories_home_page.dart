import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/fashion_accessories/presentation/widgets/fashion_production_drawer.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/activity_hub/application/providers/activity_hub_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/activity_hub_tab.dart';
import 'package:market_space/features/fashion_accessories/domain/entities/fashion_home_entities.dart';
import 'package:market_space/features/fashion_accessories/domain/repositories/fashion_repository.dart';
import 'package:market_space/features/fashion_accessories/presentation/providers/fashion_home_providers.dart';
import 'package:market_space/features/fashion_accessories/presentation/theme/fashion_dark_tokens.dart';
import 'package:market_space/features/fashion_accessories/presentation/widgets/best_selling_fashion_grid.dart';
import 'package:market_space/features/fashion_accessories/presentation/widgets/fashion_categories_grid.dart';
import 'package:market_space/features/fashion_accessories/presentation/widgets/fashion_filter_bottom_sheet.dart';
import 'package:market_space/features/fashion_accessories/presentation/widgets/fashion_hero_sliver_app_bar.dart';
import 'package:market_space/features/fashion_accessories/presentation/widgets/fashion_home_shimmer.dart';
import 'package:market_space/features/fashion_accessories/presentation/widgets/fashion_quick_filter_rail.dart';
import 'package:market_space/features/fashion_accessories/presentation/widgets/fashion_search_and_filter_row.dart';
import 'package:market_space/features/fashion_accessories/presentation/widgets/verified_fashion_brands_rail.dart';
import 'package:market_space/features/listings/presentation/widgets/location_selector_sheet.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';
import 'package:market_space/features/notifications/presentation/providers/user_notifications_providers.dart';
import 'package:market_space/features/search/data/dto/search_dto.dart';
import 'package:market_space/features/search/presentation/providers/search_providers.dart';

/// Production Buyer Home Screen for Fashion & Accessories
/// ("الأزياء والإكسسوارات") — Dark Mode, Arabic RTL.
///
/// Built with Feature-First Clean Architecture + SOLID + Riverpod:
/// every visual section lives in its own decoupled widget under `presentation/widgets/`.
class FashionAccessoriesHomePage extends ConsumerStatefulWidget {
  static const String sectionSlug = FashionRepository.sectionSlug;
  final bool embeddedInShell;
  final VoidCallback? onOpenDrawer;

  const FashionAccessoriesHomePage({
    super.key,
    this.embeddedInShell = false,
    this.onOpenDrawer,
  });

  @override
  ConsumerState<FashionAccessoriesHomePage> createState() =>
      _FashionAccessoriesHomePageState();
}

class _FashionAccessoriesHomePageState
    extends ConsumerState<FashionAccessoriesHomePage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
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
        _scrollController.position.maxScrollExtent - 320) {
      ref.read(fashionProductsProvider.notifier).loadMore();
    }
  }

  Future<void> _onRefresh() async {
    ref.invalidate(fashionHomeFeedProvider);
    ref.invalidate(fashionProductsProvider);
    await ref
        .read(fashionHomeFeedProvider.future)
        .catchError(
          (_) => const FashionHomeFeed(
            banners: [],
            quickFilters: [],
            brands: [],
            categories: [],
            bestSellers: [],
          ),
        );
  }

  void _openSearch({String? categorySlug}) {
    ref.read(searchQueryProvider.notifier).state = '';
    ref.read(searchActiveQueryDtoProvider.notifier).state = SearchQueryDto(
      categorySlug: categorySlug ?? FashionAccessoriesHomePage.sectionSlug,
    );
    context.push(RouteNames.search);
  }

  void _openCart() {
    ref
        .read(activityHubControllerProvider.notifier)
        .selectTab(ActivityHubTab.cart);
    context.go(
      RouteNames.activityHubFor(
        tab: 'cart',
        categorySlug: FashionAccessoriesHomePage.sectionSlug,
      ),
    );
  }

  Future<void> _openFilterSheet(
    List<FashionCategory> categories,
    List<VerifiedFashionBrand> brands,
  ) async {
    final current = ref.read(fashionFilterProvider);
    final updated = await showFashionFilterBottomSheet(
      context,
      currentFilters: current,
      categories: categories,
      brands: brands,
    );
    if (updated != null && mounted) {
      ref.read(fashionFilterProvider.notifier).updateFilters(updated);
    }
  }

  void _handleBannerCta(FashionHeroBanner banner) {
    if (banner.targetRoute != null && banner.targetRoute!.startsWith('/')) {
      context.push(banner.targetRoute!);
      return;
    }
    _openSearch(categorySlug: banner.targetCategorySlug);
  }

  Future<void> _handleQuickAdd(FashionProduct product) async {
    String? size;
    String? color;
    if (product.hasVariants) {
      final picked = await showFashionVariantSelectorSheet(
        context,
        product: product,
      );
      if (picked == null || !mounted) return;
      size = picked.size;
      color = picked.color;
    }

    final added = await ref.read(addFashionProductToCartUseCaseProvider)(
      listingId: product.id,
      selectedSize: size,
      selectedColor: color,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: FashionDarkTokens.surfaceElevated,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          content: Text(
            added
                ? 'تمت إضافة "${product.title}" إلى السلة'
                : 'تم حفظ "${product.title}" مؤقتاً — يرجى تسجيل الدخول لإتمام الطلب',
            style: const TextStyle(
              color: FashionDarkTokens.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
          ),
          action: SnackBarAction(
            label: 'عرض السلة',
            textColor: FashionDarkTokens.amber,
            onPressed: _openCart,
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

    final locationLabel = selectedCity != null
        ? '${selectedGov?.nameAr ?? ''} - ${selectedCity.nameAr}'
        : (selectedGov?.nameAr ?? 'الغربية');

    final homeFeedAsync = ref.watch(fashionHomeFeedProvider);
    final filters = ref.watch(fashionFilterProvider);
    final productsAsync = ref.watch(fashionProductsProvider);

    final bottomClearance = MediaQuery.paddingOf(context).bottom + 100;
    final banners = homeFeedAsync.valueOrNull?.banners ?? const [];
    final quickFilters = homeFeedAsync.valueOrNull?.quickFilters ?? const [];
    final brands = homeFeedAsync.valueOrNull?.brands ?? const [];
    final categories = homeFeedAsync.valueOrNull?.categories ?? const [];

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: FashionDarkTokens.canvas,
      extendBody: true,
      drawer: widget.embeddedInShell ? null : const FashionProductionDrawer(),
      bottomNavigationBar: widget.embeddedInShell
          ? null
          : const DealOneSectionBottomNav(
              sectionId: FashionAccessoriesHomePage.sectionSlug,
              activeTabId: 'home',
            ),
      body: RefreshIndicator(
        color: FashionDarkTokens.amber,
        backgroundColor: FashionDarkTokens.surface,
        onRefresh: _onRefresh,
        child: CustomScrollView(
          key: const PageStorageKey<String>('fashion_home_scroll'),
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Module 1: Immersive Full-Bleed Hero SliverAppBar
            FashionHeroSliverAppBar(
              banners: banners,
              locationLabel: locationLabel,
              unreadNotificationsCount: unreadNotifications,
              onLocationTap: () => showLocationSelectorSheet(context, ref),
              onNotificationsTap: () =>
                  context.push(RouteNames.globalNotifications),
              onDrawerTap:
                  widget.onOpenDrawer ??
                  () => _scaffoldKey.currentState?.openDrawer(),
              onBannerCtaTap: _handleBannerCta,
            ),

            // Core Feed Body
            ...homeFeedAsync.when(
              loading: () => const [
                SliverToBoxAdapter(child: FashionHomeShimmerSkeleton()),
              ],
              error: (err, _) => [
                SliverToBoxAdapter(
                  child: FashionErrorStateView(
                    message: err.toString(),
                    onRetry: () {
                      ref.invalidate(fashionHomeFeedProvider);
                      ref.invalidate(fashionProductsProvider);
                    },
                  ),
                ),
              ],
              data: (feed) => [
                // Module 2: Search & Filter Row
                SliverToBoxAdapter(
                  child: FashionSearchAndFilterRow(
                    initialQuery: filters.searchQuery,
                    activeFilterCount: filters.activeFilterCount,
                    onSearchChanged: (q) => ref
                        .read(fashionFilterProvider.notifier)
                        .setSearchQuery(q),
                    onFilterTap: () => _openFilterSheet(categories, brands),
                  ),
                ),

                // Module 3: Quick Filter Pills Rail
                SliverToBoxAdapter(
                  child: FashionQuickFilterRail(
                    filters: quickFilters,
                    activeFilter: filters.quickFilter,
                    onSelected: (id) => ref
                        .read(fashionFilterProvider.notifier)
                        .setQuickFilter(id),
                  ),
                ),

                // Module 4: Verified Fashion Brands & Stores Rail
                SliverToBoxAdapter(
                  child: VerifiedFashionBrandsRail(
                    brands: brands,
                    selectedBrandSlug: filters.brandSlug,
                    onAllBrandsTap: () => context.push(
                      RouteNames.departmentStoresFor(
                        FashionAccessoriesHomePage.sectionSlug,
                      ),
                    ),
                    onBrandTap: (brand) => ref
                        .read(fashionFilterProvider.notifier)
                        .setBrand(brand.slug),
                  ),
                ),

                // Module 5: Fashion Categories 2x3 Grid ("الأقسام والفئات")
                SliverToBoxAdapter(
                  child: FashionCategoriesGrid(
                    categories: categories,
                    selectedCategorySlug: filters.categorySlug,
                    onCategoryTap: (cat) => ref
                        .read(fashionFilterProvider.notifier)
                        .setCategory(cat.slug),
                    onViewAllTap: () => context.push(
                      RouteNames.sectionCategoriesFor(
                        FashionAccessoriesHomePage.sectionSlug,
                      ),
                    ),
                  ),
                ),

                // Module 6: Best Selling Fashion Header + 2-Column Grid
                SliverToBoxAdapter(
                  child: BestSellingFashionSectionHeader(
                    onViewAllTap: () =>
                        _openSearch(categorySlug: filters.categorySlug),
                  ),
                ),

                ...productsAsync.when(
                  loading: () => const [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: FashionProductsGridShimmer(),
                      ),
                    ),
                  ],
                  error: (err, _) => [
                    SliverToBoxAdapter(
                      child: FashionErrorStateView(
                        message: err.toString(),
                        onRetry: () => ref.invalidate(fashionProductsProvider),
                      ),
                    ),
                  ],
                  data: (pageState) {
                    if (pageState.items.isEmpty) {
                      return [
                        SliverToBoxAdapter(
                          child: FashionEmptyStateView(
                            title: 'لا توجد منتجات مطابقة للبحث حالياً',
                            subtitle: 'جرّب تعديل الفلاتر أو اختر فئة أخرى لاستعراض أحدث التشكيلات',
                            onResetFilters: filters.hasActiveFilters
                                ? () => ref
                                      .read(fashionFilterProvider.notifier)
                                      .clearAll()
                                : null,
                          ),
                        ),
                      ];
                    }
                    return [
                      BestSellingFashionSliverGrid(
                        products: pageState.items,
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
                                  color: FashionDarkTokens.amber,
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

            // Bottom clearance so nothing is obscured by the floating nav bar
            SliverToBoxAdapter(child: SizedBox(height: bottomClearance)),
          ],
        ),
      ),
    );
  }
}
