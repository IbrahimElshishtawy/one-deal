import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/core/design_system/deal_one_section_chrome.dart';
import 'package:market_space/core/navigation/drawer/deal_one_navigation_drawer.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_navigation_shell.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/features/listings/presentation/providers/listings_providers.dart';
import 'package:market_space/features/listings/presentation/widgets/floating_bottom_nav.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';
import 'package:market_space/features/main_hub/domain/entities/home_cms_config.dart';
import 'package:market_space/features/main_hub/presentation/providers/home_cms_providers.dart';
import 'package:market_space/features/main_hub/presentation/providers/main_hub_providers.dart';
import 'package:market_space/features/main_hub/presentation/widgets/home_widgets/home_widget_registry.dart';
import 'package:market_space/features/main_hub/presentation/widgets/main_hub_categories_grid.dart';
import 'package:market_space/features/search/data/dto/search_dto.dart';
import 'package:market_space/features/search/presentation/providers/search_providers.dart';
import 'package:market_space/shared/widgets/app_loading_indicator.dart';

/// Home 1 — Main Hub.
/// Dynamically driven by the published backend Home Widget Builder configuration
/// (`GET /api/v1/home/config`). Every section is rendered as an independent widget
/// with its own visibility, ordering, layout, and limits. Reservations are excluded.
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
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 320) {
      ref.read(paginatedLatestListingsProvider.notifier).loadMore();
    }
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      ref.read(homeCmsConfigProvider.notifier).refresh(),
      ref
          .read(mainHubControllerProvider.notifier)
          .loadInitial(forceRefresh: true),
      ref.read(paginatedLatestListingsProvider.notifier).loadInitial(),
    ]);
  }

  void _openSearch({String? categorySlug, bool openFilters = false}) {
    final gov = ref.read(selectedGovernorateProvider);
    final city = ref.read(selectedCityProvider);
    ref.read(searchQueryProvider.notifier).state = '';
    ref.read(searchActiveQueryDtoProvider.notifier).state = SearchQueryDto(
      categorySlug: categorySlug,
      governorateId: gov?.id,
      cityId: city?.id,
    );
    context.push(
      openFilters ? '${RouteNames.search}?filters=1' : RouteNames.search,
    );
  }

  void _openSectionHome(String slug) {
    final route = sectionRouteForSlug(slug);
    if (route == RouteNames.search) {
      _openSearch(categorySlug: slug);
    } else {
      context.push(route);
    }
  }

  void _handleShortcutTap(HomeShortcutModel shortcut) {
    if (shortcut.destinationType == 'section' &&
        shortcut.destinationSlug != null &&
        shortcut.destinationSlug!.isNotEmpty) {
      _openSectionHome(shortcut.destinationSlug!);
      return;
    }
    if (shortcut.destinationType == 'search') {
      _openSearch(categorySlug: shortcut.destinationSlug);
      return;
    }
    final route = shortcut.destinationRoute.trim();
    if (route.startsWith('/')) {
      context.push(route);
    } else {
      _openSearch(categorySlug: shortcut.destinationSlug);
    }
  }

  void _handleBannerTap(HomePromoBannerModel banner) {
    if (banner.ctaCategorySlug != null && banner.ctaCategorySlug!.isNotEmpty) {
      _openSectionHome(banner.ctaCategorySlug!);
      return;
    }
    final route = banner.ctaRoute.trim();
    if (route.startsWith('/')) {
      context.push(route);
    } else {
      _openSearch();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(activeTabReselectedProvider, (_, _) {
      if (!mounted || !_scrollController.hasClients) return;
      if (DealOneNavigationShellScope.maybeOf(context)?.activeIndex == 0 &&
          _scrollController.offset > 0) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
      }
    });

    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hubState = ref.watch(mainHubControllerProvider);
    final latestState = ref.watch(paginatedLatestListingsProvider);
    final isOffline = ref.watch(isOfflineProvider).valueOrNull ?? false;
    final cmsConfig = ref.watch(homeCmsConfigProvider).valueOrNull ??
        HomeCmsConfigModel.fallbackDefault();

    final feed = hubState.feed;
    final insideShell = DealOneNavigationShellScope.isInsideShell(context);

    final slivers = <Widget>[];
    var insertedOfflineBanner = false;

    for (final widgetConfig in cmsConfig.orderedWidgets) {
      slivers.addAll(
        HomeWidgetRegistry.buildSliversForWidget(
          context: context,
          ref: ref,
          widgetConfig: widgetConfig,
          cmsConfig: cmsConfig,
          feed: feed,
          isHubLoading: hubState.isInitialLoading,
          hubError: hubState.error,
          latestState: latestState,
          isArabic: isArabic,
          onRefreshAll: _refreshAll,
          onOpenSearch: _openSearch,
          onOpenSectionHome: _openSectionHome,
          onShortcutTap: _handleShortcutTap,
          onBannerTap: _handleBannerTap,
        ),
      );

      // Show offline banner right below the header when disconnected
      if (!insertedOfflineBanner &&
          widgetConfig.widgetKey == 'header' &&
          (isOffline || hubState.isOfflineFallback)) {
        insertedOfflineBanner = true;
        slivers.add(
          SliverToBoxAdapter(
            child: DealOneOfflineBanner(onRetry: _refreshAll),
          ),
        );
      }
    }

    // Initial loading / fatal error fallback when no cached feed exists yet
    if (hubState.isInitialLoading && feed == null) {
      slivers.add(
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 64),
            child: AppLoadingIndicator(),
          ),
        ),
      );
    } else if (hubState.error != null && feed == null) {
      slivers.add(
        SliverToBoxAdapter(
          child: DealOneSectionErrorCard(
            error: hubState.error!,
            onRetry: _refreshAll,
          ),
        ),
      );
    }

    slivers.add(
      SliverToBoxAdapter(
        child: SizedBox(
          height: CommerceDesignTokens.bottomNavClearance(context),
        ),
      ),
    );

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.darkBackground
          : DealOneDesignColors.canvasLight,
      extendBody: !insideShell,
      drawer: insideShell
          ? null
          : const DealOneNavigationDrawer(activeCategorySlug: 'deal_one'),
      bottomNavigationBar: insideShell
          ? null
          : const DealOneFloatingBottomNav(activeIndex: 0),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: DealOneDesignColors.navy,
          onRefresh: _refreshAll,
          child: CustomScrollView(
            key: const PageStorageKey<String>('main_hub_scroll'),
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: slivers,
          ),
        ),
      ),
    );
  }
}
