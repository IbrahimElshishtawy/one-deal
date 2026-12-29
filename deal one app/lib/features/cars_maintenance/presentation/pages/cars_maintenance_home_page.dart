import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/cars_maintenance/presentation/widgets/cars_production_drawer.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/cars_maintenance/domain/entities/automotive_home_entities.dart';
import 'package:market_space/features/cars_maintenance/domain/repositories/automotive_repository.dart';
import 'package:market_space/features/cars_maintenance/presentation/providers/automotive_home_providers.dart';
import 'package:market_space/features/cars_maintenance/presentation/theme/automotive_dark_tokens.dart';
import 'package:market_space/features/cars_maintenance/presentation/widgets/automotive_categories_grid.dart';
import 'package:market_space/features/cars_maintenance/presentation/widgets/automotive_filter_bottom_sheet.dart';
import 'package:market_space/features/cars_maintenance/presentation/widgets/automotive_hero_sliver_app_bar.dart';
import 'package:market_space/features/cars_maintenance/presentation/widgets/automotive_home_shimmer.dart';
import 'package:market_space/features/cars_maintenance/presentation/widgets/automotive_search_and_filter_row.dart';
import 'package:market_space/features/cars_maintenance/presentation/widgets/brands_avatar_rail.dart';
import 'package:market_space/features/cars_maintenance/presentation/widgets/emergency_sos_strip.dart';
import 'package:market_space/features/cars_maintenance/presentation/widgets/recent_cars_grid.dart';
import 'package:market_space/features/listings/presentation/widgets/location_selector_sheet.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';
import 'package:market_space/features/notifications/presentation/providers/user_notifications_providers.dart';
import 'package:market_space/features/search/data/dto/search_dto.dart';
import 'package:market_space/features/search/presentation/providers/search_providers.dart';

/// Production Buyer Home Screen for Cars & Maintenance ("السيارات والصيانة") —
/// Dark Mode, Arabic RTL.
///
/// Built with Feature-First Clean Architecture + SOLID + Riverpod:
/// every visual section lives in its own decoupled widget under `presentation/widgets/`.
class CarsMaintenanceHomePage extends ConsumerStatefulWidget {
  static const String sectionSlug = AutomotiveRepository.sectionSlug;

  final bool embeddedInShell;
  final VoidCallback? onOpenDrawer;

  const CarsMaintenanceHomePage({
    super.key,
    this.embeddedInShell = false,
    this.onOpenDrawer,
  });

  @override
  ConsumerState<CarsMaintenanceHomePage> createState() =>
      _CarsMaintenanceHomePageState();
}

class _CarsMaintenanceHomePageState
    extends ConsumerState<CarsMaintenanceHomePage> {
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
      ref.read(automotiveListingsProvider.notifier).loadMore();
    }
  }

  Future<void> _onRefresh() async {
    ref.invalidate(automotiveHomeFeedProvider);
    ref.invalidate(automotiveListingsProvider);
    await ref.read(automotiveHomeFeedProvider.future).catchError(
      (_) => const AutomotiveHomeFeed(
        banners: [],
        sosOptions: [],
        brands: [],
        categories: [],
        recentCars: [],
      ),
    );
  }

  void _openSearch({String? categorySlug}) {
    ref.read(searchQueryProvider.notifier).state = '';
    ref.read(searchActiveQueryDtoProvider.notifier).state = SearchQueryDto(
      categorySlug: categorySlug ?? CarsMaintenanceHomePage.sectionSlug,
    );
    context.push(RouteNames.search);
  }

  Future<void> _openFilterSheet(List<CarBrand> brands) async {
    final current = ref.read(automotiveFilterProvider);
    final updated = await showAutomotiveFilterBottomSheet(
      context,
      currentFilters: current,
      brands: brands,
    );
    if (updated != null && mounted) {
      ref.read(automotiveFilterProvider.notifier).updateFilters(updated);
    }
  }

  void _handleBannerCta(AutomotiveHeroBanner banner) {
    if (banner.targetRoute != null && banner.targetRoute!.startsWith('/')) {
      context.push(banner.targetRoute!);
      return;
    }
    _openSearch(categorySlug: banner.targetCategorySlug);
  }

  void _handleSosTap(EmergencySosOption option, String locationLabel) {
    final slug = switch (option.type) {
      SosServiceType.towing => 'winch-rescue',
      SosServiceType.fuel => 'fuel-delivery',
      SosServiceType.battery => 'battery-jumpstart',
    };
    context.push(
      '/cars/emergency/$slug?label=${Uri.encodeComponent(option.labelAr)}',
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

    final homeFeedAsync = ref.watch(automotiveHomeFeedProvider);
    final filters = ref.watch(automotiveFilterProvider);
    final listingsAsync = ref.watch(automotiveListingsProvider);

    final bottomClearance = MediaQuery.paddingOf(context).bottom + 100;
    final banners = homeFeedAsync.valueOrNull?.banners ?? const [];
    final sosOptions = homeFeedAsync.valueOrNull?.sosOptions ?? const [];
    final brands = homeFeedAsync.valueOrNull?.brands ?? const [];
    final categories = homeFeedAsync.valueOrNull?.categories ?? const [];

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AutomotiveDarkTokens.canvas,
      extendBody: true,
      drawer: widget.embeddedInShell ? null : const CarsProductionDrawer(),
      bottomNavigationBar: widget.embeddedInShell
          ? null
          : const DealOneSectionBottomNav(
              sectionId: CarsMaintenanceHomePage.sectionSlug,
              activeTabId: 'home',
            ),
      body: RefreshIndicator(
        color: AutomotiveDarkTokens.amber,
        backgroundColor: AutomotiveDarkTokens.surface,
        onRefresh: _onRefresh,
        child: CustomScrollView(
          key: const PageStorageKey<String>('cars_home_scroll'),
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Module 1: Immersive Full-Bleed Hero SliverAppBar
            AutomotiveHeroSliverAppBar(
              banners: banners,
              locationLabel: locationLabel,
              unreadNotificationsCount: unreadNotifications,
              onLocationTap: () => showLocationSelectorSheet(context, ref),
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

            // Core Feed Body
            ...homeFeedAsync.when(
              loading: () => const [
                SliverToBoxAdapter(child: AutomotiveHomeShimmerSkeleton()),
              ],
              error: (err, _) => [
                SliverToBoxAdapter(
                  child: AutomotiveErrorStateView(
                    message: err.toString(),
                    onRetry: () {
                      ref.invalidate(automotiveHomeFeedProvider);
                      ref.invalidate(automotiveListingsProvider);
                    },
                  ),
                ),
              ],
              data: (feed) => [
                // Module 3: Search & Filter Row
                SliverToBoxAdapter(
                  child: AutomotiveSearchAndFilterRow(
                    initialQuery: filters.searchQuery,
                    activeFilterCount: filters.activeFilterCount,
                    onSearchChanged: (q) => ref
                        .read(automotiveFilterProvider.notifier)
                        .setSearchQuery(q),
                    onFilterTap: () => _openFilterSheet(brands),
                  ),
                ),

                // Module 2: Emergency SOS Strip ("🚨 طوارئ الطريق")
                SliverToBoxAdapter(
                  child: EmergencySosStrip(
                    options: sosOptions,
                    onOptionTap: (opt) => _handleSosTap(opt, locationLabel),
                  ),
                ),

                // Module 4: Browse by Brand ("تصفح حسب الماركة")
                SliverToBoxAdapter(
                  child: BrandsAvatarRail(
                    brands: brands,
                    selectedBrandSlug: filters.brandSlug,
                    onBrandSelected: (slug) {
                      ref.read(automotiveFilterProvider.notifier).setBrand(slug);
                      if (slug != null && slug.isNotEmpty && slug != 'all') {
                        context.push(
                          Uri(
                            path: '/cars/catalog',
                            queryParameters: {'mode': 'brands', 'brand': slug},
                          ).toString(),
                        );
                      }
                    },
                    onViewAllTap: () => context.push('/cars/catalog?mode=brands'),
                  ),
                ),

                // Module 5: Automotive Categories 2x3 Grid ("أقسام السيارات والصيانة")
                SliverToBoxAdapter(
                  child: AutomotiveCategoriesGrid(
                    categories: categories,
                    selectedCategorySlug: filters.categorySlug,
                    onCategoryTap: (cat) {
                      ref
                          .read(automotiveFilterProvider.notifier)
                          .setCategory(cat.slug);
                      context.push(
                        Uri(
                          path: '/cars/catalog',
                          queryParameters: {
                            'mode': 'categories',
                            'category': cat.slug,
                            'title': cat.nameAr,
                          },
                        ).toString(),
                      );
                    },
                    onViewAllTap: () =>
                        context.push('/cars/catalog?mode=categories'),
                  ),
                ),

                // Module 6: Recent Cars Grid ("أحدث السيارات المعروضة")
                SliverToBoxAdapter(
                  child: RecentCarsSectionHeader(
                    onViewAllTap: () =>
                        _openSearch(categorySlug: filters.categorySlug),
                  ),
                ),

                ...listingsAsync.when(
                  loading: () => const [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: AutomotiveCarsGridShimmer(),
                      ),
                    ),
                  ],
                  error: (err, _) => [
                    SliverToBoxAdapter(
                      child: AutomotiveErrorStateView(
                        message: err.toString(),
                        onRetry: () =>
                            ref.invalidate(automotiveListingsProvider),
                      ),
                    ),
                  ],
                  data: (pageState) {
                    if (pageState.items.isEmpty) {
                      return [
                        SliverToBoxAdapter(
                          child: AutomotiveEmptyStateView(
                            title: 'لا توجد سيارات مطابقة للبحث حالياً',
                            subtitle:
                                'جرّب تعديل الفلاتر أو اختر ماركة أخرى لاستعراض أحدث العروض',
                            onResetFilters: filters.hasActiveFilters
                                ? () => ref
                                      .read(automotiveFilterProvider.notifier)
                                      .clearAll()
                                : null,
                          ),
                        ),
                      ];
                    }
                    return [
                      RecentCarsSliverGrid(
                        cars: pageState.items,
                        onCarTap: (car) => context.push('/listings/${car.id}'),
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
                                  color: AutomotiveDarkTokens.amber,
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
