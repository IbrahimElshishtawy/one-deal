import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/core/design_system/deal_one_header.dart';
import 'package:market_space/core/design_system/deal_one_promo_banner.dart';
import 'package:market_space/core/design_system/deal_one_search_bar.dart';
import 'package:market_space/core/design_system/deal_one_section_chrome.dart';
import 'package:market_space/core/design_system/server_driven_filter_sheet.dart';
import 'package:market_space/core/home/widgets/recently_viewed_section_widget.dart';
import 'package:market_space/core/home/widgets/suppliers_strip_section.dart';
import 'package:market_space/core/marketplace/section_home_controller.dart';
import 'package:market_space/core/navigation/drawer/config/categories/appliances_drawer.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/appliances_decor/application/providers/commerce_categories_providers.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/appliance_product_card.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/category_title_widget.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/subcategory_grid_widget.dart';
import 'package:market_space/features/membership/presentation/widgets/section_membership_banner.dart';
import 'package:market_space/features/search/data/dto/search_dto.dart';
import 'package:market_space/features/search/presentation/providers/search_providers.dart';

/// Redesigned Home 3 — Electronics, Furniture & Home Decor Hub.
/// - 100% backend-driven global categories tree (`homeAppliancesTaxonomyProvider`).
/// - Fixed bottom nav clearance (safe-area + curved nav height, zero clipping).
/// - Eliminated dead whitespace, hardcoded countdowns, and mock promos.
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

  Future<void> _openFilterSheet(SectionHomeState state) async {
    final feed = state.feed;
    if (feed == null) return;
    final result = await showServerDrivenFilterSheet(
      context: context,
      filterConfig: feed.filterConfig,
      currentFilters: state.filters,
    );
    if (result != null && mounted) {
      await ref
          .read(
            sectionHomeControllerProvider(AppliancesDecorHomePage.sectionSlug)
                .notifier,
          )
          .applyFilters(result);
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
    final taxonomyAsync = ref.watch(homeAppliancesTaxonomyProvider);
    final isOffline = ref.watch(isOfflineProvider).valueOrNull ?? false;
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
            ref.invalidate(homeAppliancesTaxonomyProvider);
            await controller.loadInitial(forceRefresh: true);
          },
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              const SliverToBoxAdapter(
                child: DealOneHomeHeader(showBackToHub: true),
              ),
              if (isOffline || state.isOfflineFallback)
                SliverToBoxAdapter(
                  child: DealOneOfflineBanner(
                    onRetry: () => controller.loadInitial(forceRefresh: true),
                  ),
                ),
              SliverToBoxAdapter(
                child: DealOneSearchBar(
                  hintText: isArabic
                      ? 'ابحث عن أجهزة كهربائية، أثاث، أو ديكور...'
                      : 'Search electronics, furniture, or home decor...',
                  activeFilterCount: state.filters.activeFilterCount,
                  onSearchTap: _openSearch,
                  onFilterTap: () => _openFilterSheet(state),
                ),
              ),
              const SliverToBoxAdapter(
                child: SectionMembershipBanner(
                  sectionSlug: AppliancesDecorHomePage.sectionSlug,
                ),
              ),
              if (feed != null && feed.promotions.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(
                      top: CommerceDesignTokens.spaceMd,
                    ),
                    child: DealOnePromoBannerCarousel(
                      promotions: feed.promotions,
                      onActionTap: (_) => _openSearch(),
                    ),
                  ),
                ),

              // Dynamic Global Categories Hierarchy (8 main branches from DB)
              taxonomyAsync.when(
                loading: () => const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: CircularProgressIndicator.adaptive(),
                    ),
                  ),
                ),
                error: (_, _) => const SliverToBoxAdapter(
                  child: SizedBox.shrink(),
                ),
                data: (rootNode) {
                  final branches = rootNode?.children ?? const [];
                  if (branches.isEmpty) {
                    return const SliverToBoxAdapter(child: SizedBox.shrink());
                  }
                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(
                        top: CommerceDesignTokens.spaceLg,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: hPad),
                            child: CategoryTitleWidget(
                              title: isArabic
                                  ? 'أقسام الأجهزة والأثاث والديكور'
                                  : 'Electronics, Furniture & Decor',
                              icon: Icons.grid_view_rounded,
                            ),
                          ),
                          const SizedBox(height: CommerceDesignTokens.spaceXs),
                          SubcategoryGridWidget(
                            subcategories: branches,
                            isArabic: isArabic,
                            onSubcategoryTap: (branch) {
                              context.push(
                                RouteNames.categoryLandingFor(branch.id),
                                extra: branch.localizedName(isArabic: isArabic),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              if (state.isInitialLoading && feed == null)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: CircularProgressIndicator.adaptive(),
                    ),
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
                SliverToBoxAdapter(
                  child: DealOneSectionHeader(
                    title: isArabic
                        ? 'أحدث المنتجات المتاحة'
                        : 'Latest Available Products',
                    actionLabel: isArabic ? 'عرض الكل' : 'View All',
                    onActionTap: () => _openSearch(),
                  ),
                ),
                if (state.isFiltering)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: CircularProgressIndicator.adaptive(),
                      ),
                    ),
                  )
                else if (state.listings.isEmpty)
                  SliverToBoxAdapter(
                    child: DealOneSectionEmptyCard(
                      message: isArabic
                          ? 'لا توجد منتجات مطابقة حالياً'
                          : 'No matching products right now',
                      actionLabel: state.filters.hasActiveFilters
                          ? (isArabic ? 'مسح الفلاتر' : 'Clear Filters')
                          : null,
                      onAction: state.filters.hasActiveFilters
                          ? () => controller.clearFilters()
                          : null,
                    ),
                  )
                else ...[
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: hPad),
                    sliver: SliverGrid(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) =>
                            ApplianceProductCard(item: state.listings[index]),
                        childCount: state.listings.length,
                      ),
                      gridDelegate: context.responsiveProductGridDelegate(
                        baseMainAxisExtent: 268,
                      ),
                    ),
                  ),
                  if (state.isLoadingMore || state.hasMore)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: CommerceDesignTokens.spaceLg,
                        ),
                        child: Center(
                          child: state.isLoadingMore
                              ? const CircularProgressIndicator.adaptive()
                              : OutlinedButton(
                                  onPressed: () => controller.loadMore(),
                                  child: Text(
                                    isArabic ? 'عرض المزيد' : 'Load More',
                                  ),
                                ),
                        ),
                      ),
                    ),
                ],
                if (feed.providers.isNotEmpty)
                  SliverToBoxAdapter(
                    child: SuppliersStripSection(
                      sectionKey: 'appliances_sellers',
                      title: isArabic
                          ? 'متاجر ومعارض موثقة'
                          : 'Verified Stores & Showrooms',
                      actionLabel: isArabic ? 'عرض الكل' : 'View All',
                      providers: feed.providers,
                      onActionTap: _openSearch,
                    ),
                  ),
                const SliverToBoxAdapter(
                  child: RecentlyViewedSectionWidget(
                    categorySlug: AppliancesDecorHomePage.sectionSlug,
                    titleAr: 'منتجات شاهدتها مؤخراً',
                    titleEn: 'Recently Viewed',
                  ),
                ),
              ],

              // Exact safe-area + curved bottom nav clearance (no clipping, no dead whitespace)
              SliverToBoxAdapter(
                child: SizedBox(
                  height: CommerceDesignTokens.bottomNavClearance(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
