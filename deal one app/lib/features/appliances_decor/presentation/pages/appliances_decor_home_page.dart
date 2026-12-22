import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/loading/loading.dart';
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
import 'package:market_space/features/appliances_decor/application/providers/electronics_decor_config_provider.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/appliance_product_card.dart';
import 'package:market_space/features/appliances_decor/bundles/application/providers/smart_bundles_providers.dart';
import 'package:market_space/features/appliances_decor/bundles/presentation/widgets/smart_bundles_strip.dart';
import 'package:market_space/features/appliances_decor/pre_owned/application/providers/pre_owned_providers.dart';
import 'package:market_space/features/appliances_decor/pre_owned/presentation/widgets/verified_pre_owned_strip.dart';
import 'package:market_space/features/appliances_decor/rooms/application/providers/rooms_providers.dart';
import 'package:market_space/features/appliances_decor/rooms/presentation/pages/room_discovery_page.dart';
import 'package:market_space/features/appliances_decor/rooms/presentation/widgets/shop_by_room_strip.dart';
import 'package:market_space/features/appliances_decor/shop_the_look/application/providers/shop_the_look_providers.dart';
import 'package:market_space/features/appliances_decor/shop_the_look/presentation/widgets/interactive_look_viewer.dart';
import 'package:market_space/features/membership/presentation/widgets/section_membership_banner.dart';
import 'package:market_space/features/search/data/dto/search_dto.dart';
import 'package:market_space/features/search/presentation/providers/search_providers.dart';
import 'package:market_space/features/seller_verification/application/providers/seller_verification_providers.dart';
import 'package:market_space/features/seller_verification/domain/enums/seller_verification_enums.dart';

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
  String _selectedQuickCategoryId = 'all';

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
    final isOffline = ref.watch(isOfflineProvider).valueOrNull ?? false;
    final sellerBadge = ref.watch(sellerVerificationBadgeProvider).valueOrNull;
    final canOpenSellerCenter =
        sellerBadge != null &&
        sellerBadge.sellerStatus == VerificationStatus.approved &&
        sellerBadge.capabilities.canAccessSellerDashboard;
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
          onRefresh: () => controller.loadInitial(forceRefresh: true),
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              const SliverToBoxAdapter(
                child: DealOneHomeHeader(showBackToHub: true),
              ),
              if (canOpenSellerCenter)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(hPad, 2, hPad, 6),
                    child: InkWell(
                      key: const Key('appliances_open_seller_center_button'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => context.push(
                        RouteNames.sellerCenterTabFor(
                          sectionSlug: AppliancesDecorHomePage.sectionSlug,
                          tab: 0,
                        ),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: CommerceDesignTokens.primary.withValues(
                            alpha: 0.14,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: CommerceDesignTokens.primary.withValues(
                              alpha: 0.4,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.storefront_rounded,
                              size: 18,
                              color: CommerceDesignTokens.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isArabic
                                    ? 'مركز البائع — إدارة متجر الأجهزة والديكور'
                                    : 'Seller Center — Manage Electronics & Decor Store',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: CommerceDesignTokens.primary,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 14,
                              color: CommerceDesignTokens.primary,
                            ),
                          ],
                        ),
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
              if (remoteConfig.quickCategories.isNotEmpty)
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 44,
                    child: ListView.separated(
                      padding: EdgeInsets.symmetric(horizontal: hPad),
                      scrollDirection: Axis.horizontal,
                      itemCount: remoteConfig.quickCategories.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final qc = remoteConfig.quickCategories[index];
                        final selected = qc.id == _selectedQuickCategoryId;
                        return ChoiceChip(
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
                          backgroundColor:
                              CommerceDesignTokens.surfaceOf(context),
                          onSelected: (_) {
                            setState(() => _selectedQuickCategoryId = qc.id);
                            if (qc.id != 'all') {
                              ref.read(searchQueryProvider.notifier).state = '';
                              ref
                                  .read(searchActiveQueryDtoProvider.notifier)
                                  .state = SearchQueryDto(
                                categorySlug: qc.slug,
                              );
                              context.push(RouteNames.search);
                            }
                          },
                        );
                      },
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
          slivers.add(
            SliverToBoxAdapter(
              child: DealOneSectionHeader(
                title: title,
                actionLabel: isArabic ? 'عرض الكل' : 'View All',
                onActionTap: _openSearch,
              ),
            ),
          );
          if (state.isFiltering) {
            slivers.add(
              const SliverToBoxAdapter(
                child: ProductGridSkeleton(
                  itemCount: 4,
                  shrinkWrap: true,
                  padding: EdgeInsets.all(16),
                ),
              ),
            );
          } else if (state.listings.isEmpty) {
            slivers.add(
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
              ),
            );
          } else {
            slivers.add(
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: hPad),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) =>
                        ApplianceProductCard(item: state.listings[index]),
                    childCount: state.listings.length,
                  ),
                  gridDelegate: context.responsiveProductGridDelegate(
                    baseMainAxisExtent: 312,
                  ),
                ),
              ),
            );
            if (state.isLoadingMore || state.hasMore) {
              slivers.add(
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
