import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/listings/presentation/widgets/location_selector_sheet.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';
import 'package:market_space/features/main_hub/domain/entities/main_home_entities.dart';
import 'package:market_space/features/main_hub/presentation/providers/main_home_providers.dart';
import 'package:market_space/features/main_hub/presentation/theme/main_home_dark_tokens.dart';
import 'package:market_space/features/main_hub/presentation/widgets/global_filter_bottom_sheet.dart';
import 'package:market_space/features/main_hub/presentation/widgets/latest_global_listings_grid.dart';
import 'package:market_space/features/main_hub/presentation/widgets/main_home_discovery_catalog.dart';
import 'package:market_space/features/main_hub/presentation/widgets/main_home_hero_sliver_app_bar.dart';
import 'package:market_space/features/main_hub/presentation/widgets/main_home_search_and_filter_row.dart';
import 'package:market_space/features/main_hub/presentation/widgets/main_home_shimmer.dart';
import 'package:market_space/features/main_hub/presentation/widgets/main_sections_grid.dart';
import 'package:market_space/features/main_hub/presentation/widgets/seller_verification_banner.dart';
import 'package:market_space/features/notifications/presentation/providers/user_notifications_providers.dart';
import 'package:market_space/features/search/data/dto/search_dto.dart';
import 'package:market_space/features/search/presentation/providers/search_providers.dart';

/// Flagship Main Super-App Home Screen ("الصفحة الرئيسية الأم" — Deal One).
///
/// Hosted directly inside `DealOneNavigationShell` (`StatefulShellRoute` Branch 0)
/// with NO duplicate `BottomNavigationBar` so the existing floating dark pill bar
/// (`المفضلة`, `الطلبات`, center `الرئيسية`, `الشات`, `القائمة`) remains completely intact.
class MainHubPage extends ConsumerStatefulWidget {
  const MainHubPage({super.key});

  @override
  ConsumerState<MainHubPage> createState() => _MainHubPageState();
}

class _MainHubPageState extends ConsumerState<MainHubPage> {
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
      ref.read(globalListingsProvider.notifier).loadMore();
    }
  }

  Future<void> _onRefresh() async {
    ref.invalidate(mainHomeFeedProvider);
    ref.invalidate(globalListingsProvider);
    await ref.read(mainHomeFeedProvider.future).catchError(
      (_) => const MainHomeFeed(
        banners: [],
        sections: [],
        verificationBanner: VerificationBannerConfig(),
        latestListings: [],
      ),
    );
  }

  void _openGlobalSearch({String? sectionSlug}) {
    final gov = ref.read(selectedGovernorateProvider);
    final city = ref.read(selectedCityProvider);
    ref.read(searchQueryProvider.notifier).state = '';
    ref.read(searchActiveQueryDtoProvider.notifier).state = SearchQueryDto(
      categorySlug: sectionSlug,
      governorateId: gov?.id,
      cityId: city?.id,
    );
    context.push(RouteNames.search);
  }

  Future<void> _openFilterSheet(List<SuperAppSection> sections) async {
    final current = ref.read(globalFilterProvider);
    final updated = await showGlobalFilterBottomSheet(
      context,
      currentFilters: current,
      sections: sections,
    );
    if (updated != null && mounted) {
      ref.read(globalFilterProvider.notifier).updateFilters(updated);
    }
  }

  void _openListingDetail(GlobalListingItem item) {
    context.push('/listings/${item.id}');
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final selectedGov = ref.watch(selectedGovernorateProvider);
    final selectedCity = ref.watch(selectedCityProvider);
    final unreadNotifications = session.isAuthenticated
        ? ref.watch(userNotificationsProvider.select((s) => s.unreadCount))
        : 0;
    final capabilities = ref.watch(accountCapabilitiesProvider);
    final isAlreadyVerifiedSeller = capabilities.hasCapability(
      NavigationCapability.verifiedSeller,
    );

    final locationLabel = selectedCity != null
        ? '${selectedGov?.nameAr ?? ''} - ${selectedCity.nameAr}'
        : (selectedGov?.nameAr ?? 'الغربية');

    final homeFeedAsync = ref.watch(mainHomeFeedProvider);
    final filters = ref.watch(globalFilterProvider);
    final listingsAsync = ref.watch(globalListingsProvider);

    final bottomClearance = MediaQuery.paddingOf(context).bottom + 100;
    final banners = homeFeedAsync.valueOrNull?.banners ?? const [];
    final sections = homeFeedAsync.valueOrNull?.sections ?? const [];

    return ColoredBox(
      color: MainHomeDarkTokens.canvas,
      child: RefreshIndicator(
        color: MainHomeDarkTokens.amber,
        backgroundColor: MainHomeDarkTokens.surface,
        onRefresh: _onRefresh,
        child: CustomScrollView(
          key: const PageStorageKey<String>('main_hub_scroll'),
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Module 1: Immersive Full-Bleed Hero SliverAppBar (no avatar)
            MainHomeHeroSliverAppBar(
              banners: banners,
              locationLabel: locationLabel,
              unreadNotificationsCount: unreadNotifications,
              onLocationTap: () => showLocationSelectorSheet(context, ref),
              onNotificationsTap: () =>
                  context.push(RouteNames.globalNotifications),
              onBannerCtaTap: (banner) => context.push(banner.targetRoute),
            ),

            // Core Feed Body
            ...homeFeedAsync.when(
              loading: () => const [
                SliverToBoxAdapter(child: MainHomeShimmerSkeleton()),
              ],
              error: (err, _) => [
                SliverToBoxAdapter(
                  child: MainHomeErrorStateView(
                    message: err.toString(),
                    onRetry: () {
                      ref.invalidate(mainHomeFeedProvider);
                      ref.invalidate(globalListingsProvider);
                    },
                  ),
                ),
              ],
              data: (feed) => [
                // Module 2: Global Search & Filter Row
                SliverToBoxAdapter(
                  child: MainHomeSearchAndFilterRow(
                    initialQuery: filters.searchQuery,
                    activeFilterCount: filters.activeFilterCount,
                    onSearchChanged: (q) => ref
                        .read(globalFilterProvider.notifier)
                        .setSearchQuery(q),
                    onFilterTap: () => _openFilterSheet(sections),
                  ),
                ),

                // Module 3: 6 Main Super-App Sections Grid ("الأقسام الرئيسية")
                SliverToBoxAdapter(
                  child: MainSectionsGrid(
                    sections: sections,
                    onSectionTap: (section) => context.push(section.route),
                    onViewAllTap: () => _openGlobalSearch(),
                  ),
                ),

                // Module 4: Seller Verification CTA Banner (auto-hides if verified)
                if (!isAlreadyVerifiedSeller)
                  SliverToBoxAdapter(
                    child: SellerVerificationBanner(
                      config: feed.verificationBanner,
                      onTap: () => context.push(RouteNames.sellerVerification),
                    ),
                  ),

                // Module 4.5: 42 Structured Discovery Channels across all 6 sections, stores, companies & offices
                const SliverToBoxAdapter(
                  child: MainHomeDiscoveryCatalog(),
                ),

                // Module 5: Latest Global Listings Header + 2-Column Grid
                SliverToBoxAdapter(
                  child: LatestGlobalListingsHeader(
                    onFilterTap: () => _openFilterSheet(sections),
                  ),
                ),

                ...listingsAsync.when(
                  loading: () => const [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: GlobalListingsGridShimmer(),
                      ),
                    ),
                  ],
                  error: (err, _) => [
                    SliverToBoxAdapter(
                      child: MainHomeErrorStateView(
                        message: err.toString(),
                        onRetry: () => ref.invalidate(globalListingsProvider),
                      ),
                    ),
                  ],
                  data: (pageState) {
                    if (pageState.items.isEmpty) {
                      return [
                        SliverToBoxAdapter(
                          child: MainHomeEmptyStateView(
                            title: 'لا توجد إعلانات مطابقة للبحث حالياً',
                            subtitle:
                                'جرّب تعديل الفلاتر أو استكشف أحد الأقسام الرئيسية',
                            onResetFilters: filters.hasActiveFilters
                                ? () => ref
                                      .read(globalFilterProvider.notifier)
                                      .clearAll()
                                : null,
                          ),
                        ),
                      ];
                    }
                    return [
                      LatestGlobalListingsSliverGrid(
                        items: pageState.items,
                        onItemTap: _openListingDetail,
                        onQuickActionTap: _openListingDetail,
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
                                  color: MainHomeDarkTokens.amber,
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
