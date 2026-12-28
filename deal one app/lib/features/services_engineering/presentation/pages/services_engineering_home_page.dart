import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/drawer/config/categories/services_drawer.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/activity_hub/application/providers/activity_hub_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/activity_hub_tab.dart';
import 'package:market_space/features/listings/presentation/widgets/location_selector_sheet.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';
import 'package:market_space/features/notifications/presentation/providers/user_notifications_providers.dart';
import 'package:market_space/features/search/data/dto/search_dto.dart';
import 'package:market_space/features/search/presentation/providers/search_providers.dart';
import 'package:market_space/features/services_engineering/domain/entities/services_home_entities.dart';
import 'package:market_space/features/services_engineering/domain/repositories/home_services_repository.dart';
import 'package:market_space/features/services_engineering/presentation/providers/services_home_providers.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';
import 'package:market_space/features/services_engineering/presentation/widgets/popular_services_grid.dart';
import 'package:market_space/features/services_engineering/presentation/widgets/services_categories_grid.dart';
import 'package:market_space/features/services_engineering/presentation/widgets/services_filter_bottom_sheet.dart';
import 'package:market_space/features/services_engineering/presentation/widgets/services_hero_sliver_app_bar.dart';
import 'package:market_space/features/services_engineering/presentation/widgets/services_home_shimmer.dart';
import 'package:market_space/features/services_engineering/presentation/widgets/services_search_and_filter_row.dart';
import 'package:market_space/features/services_engineering/presentation/widgets/urgent_home_service_strip.dart';
import 'package:market_space/features/services_engineering/presentation/widgets/verified_providers_rail.dart';

/// Production Buyer Home Screen for Home Services & Maintenance
/// ("الخدمات والصيانة") — Dark Mode, Arabic RTL.
///
/// Built with Feature-First Clean Architecture + SOLID + Riverpod:
/// every visual section lives in its own decoupled widget under `presentation/widgets/`.
class ServicesEngineeringHomePage extends ConsumerStatefulWidget {
  static const String sectionSlug = HomeServicesRepository.sectionSlug;

  final bool embeddedInShell;
  final VoidCallback? onOpenDrawer;

  const ServicesEngineeringHomePage({
    super.key,
    this.embeddedInShell = false,
    this.onOpenDrawer,
  });

  @override
  ConsumerState<ServicesEngineeringHomePage> createState() =>
      _ServicesEngineeringHomePageState();
}

class _ServicesEngineeringHomePageState
    extends ConsumerState<ServicesEngineeringHomePage> {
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
      ref.read(servicesListProvider.notifier).loadMore();
    }
  }

  Future<void> _onRefresh() async {
    ref.invalidate(servicesHomeFeedProvider);
    ref.invalidate(servicesListProvider);
    await ref.read(servicesHomeFeedProvider.future).catchError(
      (_) => const ServicesHomeFeed(
        banners: [],
        urgentOptions: [],
        providers: [],
        categories: [],
        popularServices: [],
      ),
    );
  }

  void _openSearch({String? categorySlug}) {
    ref.read(searchQueryProvider.notifier).state = '';
    ref.read(searchActiveQueryDtoProvider.notifier).state = SearchQueryDto(
      categorySlug: categorySlug ?? ServicesEngineeringHomePage.sectionSlug,
    );
    context.push(RouteNames.search);
  }

  void _openBookings() {
    ref
        .read(activityHubControllerProvider.notifier)
        .selectTab(ActivityHubTab.bookings);
    context.go(
      RouteNames.activityHubFor(
        tab: 'bookings',
        categorySlug: ServicesEngineeringHomePage.sectionSlug,
      ),
    );
  }

  Future<void> _openFilterSheet(List<ServiceCategory> categories) async {
    final current = ref.read(servicesFilterProvider);
    final updated = await showServicesFilterBottomSheet(
      context,
      currentFilters: current,
      categories: categories,
    );
    if (updated != null && mounted) {
      ref.read(servicesFilterProvider.notifier).updateFilters(updated);
    }
  }

  void _handleBannerCta(ServicesHeroBanner banner, String locationLabel) {
    if (banner.targetRoute != null && banner.targetRoute!.startsWith('/')) {
      context.push(banner.targetRoute!);
      return;
    }
    final urgentOpts = ref.read(servicesHomeFeedProvider).valueOrNull?.urgentOptions;
    if (urgentOpts != null && urgentOpts.isNotEmpty) {
      _handleUrgentTap(urgentOpts.first, locationLabel);
      return;
    }
    _openSearch(categorySlug: banner.targetCategorySlug);
  }

  void _handleUrgentTap(UrgentServiceOption option, String locationLabel) {
    final gov = ref.read(selectedGovernorateProvider);
    showUrgentServiceBookingSheet(
      context,
      option: option,
      locationLabel: locationLabel,
      onConfirmBooking: (phone, notes) {
        return ref.read(requestUrgentServiceUseCaseProvider)(
          type: option.type,
          phoneNumber: phone,
          addressNotes: notes,
          governorateId: gov?.id,
        );
      },
    );
  }

  void _handleQuickBook(ServiceItem service) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: ServicesDarkTokens.surfaceElevated,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          content: Text(
            'تم تحديد "${service.title}" للحجز السريع',
            style: const TextStyle(
              color: ServicesDarkTokens.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
          ),
          action: SnackBarAction(
            label: 'حجوزاتي',
            textColor: ServicesDarkTokens.amber,
            onPressed: _openBookings,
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

    final homeFeedAsync = ref.watch(servicesHomeFeedProvider);
    final filters = ref.watch(servicesFilterProvider);
    final servicesAsync = ref.watch(servicesListProvider);

    final bottomClearance = MediaQuery.paddingOf(context).bottom + 100;
    final banners = homeFeedAsync.valueOrNull?.banners ?? const [];
    final urgentOptions = homeFeedAsync.valueOrNull?.urgentOptions ?? const [];
    final providers = homeFeedAsync.valueOrNull?.providers ?? const [];
    final categories = homeFeedAsync.valueOrNull?.categories ?? const [];

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: ServicesDarkTokens.canvas,
      extendBody: true,
      drawer: widget.embeddedInShell ? null : const ServicesDrawer(),
      bottomNavigationBar: widget.embeddedInShell
          ? null
          : const DealOneSectionBottomNav(
              sectionId: ServicesEngineeringHomePage.sectionSlug,
              activeTabId: 'home',
            ),
      body: RefreshIndicator(
        color: ServicesDarkTokens.amber,
        backgroundColor: ServicesDarkTokens.surface,
        onRefresh: _onRefresh,
        child: CustomScrollView(
          key: const PageStorageKey<String>('services_home_scroll'),
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Module 1: Immersive Full-Bleed Hero SliverAppBar
            ServicesHeroSliverAppBar(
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
              onBannerCtaTap: (b) => _handleBannerCta(b, locationLabel),
            ),

            // Core Feed Body
            ...homeFeedAsync.when(
              loading: () => const [
                SliverToBoxAdapter(child: ServicesHomeShimmerSkeleton()),
              ],
              error: (err, _) => [
                SliverToBoxAdapter(
                  child: ServicesErrorStateView(
                    message: err.toString(),
                    onRetry: () {
                      ref.invalidate(servicesHomeFeedProvider);
                      ref.invalidate(servicesListProvider);
                    },
                  ),
                ),
              ],
              data: (feed) => [
                // Module 2: Search & Filter Row
                SliverToBoxAdapter(
                  child: ServicesSearchAndFilterRow(
                    initialQuery: filters.searchQuery,
                    activeFilterCount: filters.activeFilterCount,
                    onSearchChanged: (q) => ref
                        .read(servicesFilterProvider.notifier)
                        .setSearchQuery(q),
                    onFilterTap: () => _openFilterSheet(categories),
                  ),
                ),

                // Module 3: Urgent Home Service Strip ("🚨 خدمة فورية للمنزل")
                SliverToBoxAdapter(
                  child: UrgentHomeServiceStrip(
                    options: urgentOptions,
                    onOptionTap: (opt) => _handleUrgentTap(opt, locationLabel),
                  ),
                ),

                // Module 4: Verified Technicians & Companies Rail
                SliverToBoxAdapter(
                  child: VerifiedProvidersRail(
                    providers: providers,
                    onAllProvidersTap: () => context.push(
                      RouteNames.departmentStoresFor(
                        ServicesEngineeringHomePage.sectionSlug,
                      ),
                    ),
                    onProviderTap: (provider) => context.push(
                      RouteNames.departmentStoreProfileFor(
                        ServicesEngineeringHomePage.sectionSlug,
                        provider.id,
                      ),
                    ),
                  ),
                ),

                // Module 5: Services Categories 2x3 Grid ("الأقسام والخدمات")
                SliverToBoxAdapter(
                  child: ServicesCategoriesGrid(
                    categories: categories,
                    selectedCategorySlug: filters.categorySlug,
                    onCategoryTap: (cat) => ref
                        .read(servicesFilterProvider.notifier)
                        .setCategory(cat.slug),
                    onViewAllTap: () => context.push(
                      RouteNames.sectionCategoriesFor(
                        ServicesEngineeringHomePage.sectionSlug,
                      ),
                    ),
                  ),
                ),

                // Module 6: Popular Services Header + 2-Column Grid
                SliverToBoxAdapter(
                  child: PopularServicesSectionHeader(
                    onViewAllTap: () =>
                        _openSearch(categorySlug: filters.categorySlug),
                  ),
                ),

                ...servicesAsync.when(
                  loading: () => const [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: ServicesPopularGridShimmer(),
                      ),
                    ),
                  ],
                  error: (err, _) => [
                    SliverToBoxAdapter(
                      child: ServicesErrorStateView(
                        message: err.toString(),
                        onRetry: () => ref.invalidate(servicesListProvider),
                      ),
                    ),
                  ],
                  data: (pageState) {
                    if (pageState.items.isEmpty) {
                      return [
                        SliverToBoxAdapter(
                          child: ServicesEmptyStateView(
                            title: 'لا توجد خدمات مطابقة للبحث حالياً',
                            subtitle:
                                'جرّب تعديل الفلاتر أو اطلب زيارة فورية من أقرب فني معتمد',
                            onResetFilters: filters.hasActiveFilters
                                ? () => ref
                                      .read(servicesFilterProvider.notifier)
                                      .clearAll()
                                : null,
                          ),
                        ),
                      ];
                    }
                    final allItems = pageState.items;
                    final firstGrid = allItems.take(4).toList();
                    final carouselItems = allItems.skip(4).take(4).toList();
                    final remainingItems = allItems.skip(8).toList();

                    return [
                      // Layout 1: 2-Column Services Grid
                      PopularServicesSliverGrid(
                        services: firstGrid,
                        onServiceTap: (srv) =>
                            context.push('/listings/${srv.id}'),
                        onQuickBookTap: _handleQuickBook,
                      ),

                      // Layout 2: Interspersed Companies & Offices Logo Storefronts
                      if (providers.isNotEmpty)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 16, bottom: 8),
                            child: VerifiedProvidersRail(
                              providers: providers,
                              onAllProvidersTap: () => context.push(
                                RouteNames.departmentStoresFor(
                                  ServicesEngineeringHomePage.sectionSlug,
                                ),
                              ),
                              onProviderTap: (provider) => context.push(
                                RouteNames.departmentStoreProfileFor(
                                  ServicesEngineeringHomePage.sectionSlug,
                                  provider.id,
                                ),
                              ),
                            ),
                          ),
                        ),

                      // Layout 3: Horizontal Carousel Strip
                      if (carouselItems.isNotEmpty)
                        SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
                                child: Text(
                                  'خدمات هندسية مختارة',
                                  style: TextStyle(
                                    color: ServicesDarkTokens.textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              SizedBox(
                                height: 154,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  itemCount: carouselItems.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(width: 12),
                                  itemBuilder: (ctx, idx) {
                                    final srv = carouselItems[idx];
                                    return InkWell(
                                      borderRadius: BorderRadius.circular(14),
                                      onTap: () =>
                                          context.push('/listings/${srv.id}'),
                                      child: Container(
                                        width: 240,
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: ServicesDarkTokens.surface,
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          border: Border.all(
                                            color: ServicesDarkTokens.border,
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              srv.title,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: ServicesDarkTokens
                                                    .textPrimary,
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            Text(
                                              srv.warrantyAndVisitTag,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: ServicesDarkTokens
                                                    .textSecondary,
                                                fontSize: 12,
                                              ),
                                            ),
                                            Row(
                                              children: [
                                                Text(
                                                  '${srv.price.toStringAsFixed(0)} ج.م',
                                                  style: const TextStyle(
                                                    color: ServicesDarkTokens
                                                        .amber,
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w900,
                                                  ),
                                                ),
                                                const Spacer(),
                                                TextButton(
                                                  onPressed: () =>
                                                      _handleQuickBook(srv),
                                                  child: const Text('احجز الآن'),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),

                      // Layout 4: Remaining Services Grid
                      if (remainingItems.isNotEmpty)
                        PopularServicesSliverGrid(
                          services: remainingItems,
                          onServiceTap: (srv) =>
                              context.push('/listings/${srv.id}'),
                          onQuickBookTap: _handleQuickBook,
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
                                  color: ServicesDarkTokens.amber,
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
