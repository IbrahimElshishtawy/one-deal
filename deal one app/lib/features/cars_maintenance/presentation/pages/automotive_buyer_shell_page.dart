import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/config/section_navigation_registry.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/automotive_reels_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/cars_maintenance_home_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/maintenance_discovery_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/theme/automotive_dark_tokens.dart';
import 'package:market_space/features/cars_maintenance/presentation/widgets/automotive_buyer_drawer.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';
import 'package:market_space/features/maps/presentation/pages/category_map_page.dart';
import 'package:market_space/features/transactions/presentation/screens/buyer_transaction_center_screen.dart';

/// State-preserving 5-tab Buyer Shell for Automotive (Cars & Maintenance):
/// 1. استكشاف (Discover)
/// 2. الصيانة (Maintenance)
/// 3. Reels (Automotive Reels)
/// 4. عملياتي (My Activities — Unified Transaction Center)
/// 5. الخريطة (Map — Google Maps)
///
/// Strictly isolated from Seller Mode, Service Provider Mode, and other sections.
class AutomotiveBuyerShellPage extends ConsumerStatefulWidget {
  final String initialTabId;

  const AutomotiveBuyerShellPage({
    super.key,
    this.initialTabId = SectionNavigationRegistry.homeTabId,
  });

  @override
  ConsumerState<AutomotiveBuyerShellPage> createState() =>
      _AutomotiveBuyerShellPageState();
}

class _AutomotiveBuyerShellPageState
    extends ConsumerState<AutomotiveBuyerShellPage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  static const List<String> _tabOrder = [
    SectionNavigationRegistry.homeTabId,
    SectionNavigationRegistry.maintenanceTabId,
    SectionNavigationRegistry.reelsTabId,
    SectionNavigationRegistry.ordersTabId,
    SectionNavigationRegistry.mapTabId,
  ];

  late String _activeTabId;

  @override
  void initState() {
    super.initState();
    _activeTabId = _tabOrder.contains(widget.initialTabId)
        ? widget.initialTabId
        : SectionNavigationRegistry.homeTabId;
  }

  @override
  void didUpdateWidget(covariant AutomotiveBuyerShellPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTabId != oldWidget.initialTabId &&
        _tabOrder.contains(widget.initialTabId)) {
      _activeTabId = widget.initialTabId;
    }
  }

  void _openDrawer() {
    _scaffoldKey.currentState?.openDrawer();
  }

  void _selectTab(String tabId) {
    if (!_tabOrder.contains(tabId) || tabId == _activeTabId) return;
    setState(() => _activeTabId = tabId);
    final route = switch (tabId) {
      SectionNavigationRegistry.maintenanceTabId => RouteNames.carsMaintenance,
      SectionNavigationRegistry.reelsTabId => RouteNames.carsReels,
      SectionNavigationRegistry.ordersTabId => RouteNames.carsActivities,
      SectionNavigationRegistry.mapTabId => RouteNames.carsMap,
      _ => RouteNames.cars,
    };
    GoRouter.maybeOf(context)?.go(route);
  }

  @override
  Widget build(BuildContext context) {
    final activeIndex = _tabOrder.indexOf(_activeTabId).clamp(0, 4);
    final isOnHomeTab = _activeTabId == SectionNavigationRegistry.homeTabId;

    return PopScope(
      canPop: isOnHomeTab,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !isOnHomeTab) {
          _selectTab(SectionNavigationRegistry.homeTabId);
        }
      },
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: AutomotiveDarkTokens.canvas,
        extendBody: true,
        drawer: const AutomotiveBuyerDrawer(),
        bottomNavigationBar: DealOneSectionBottomNav(
          sectionId: MapCategoryRegistry.carsSlug,
          activeTabId: _activeTabId,
          allowInsideShell: true,
          onItemTap: (item) => _selectTab(item.id),
        ),
        body: IndexedStack(
          index: activeIndex,
          children: [
            CarsMaintenanceHomePage(
              embeddedInShell: true,
              onOpenDrawer: _openDrawer,
            ),
            const MaintenanceDiscoveryPage(),
            AutomotiveReelsPage(onOpenDrawer: _openDrawer),
            const BuyerTransactionCenterScreen(
              initialSectionSlug: MapCategoryRegistry.carsSlug,
            ),
            const CategoryMapPage(
              categorySlug: MapCategoryRegistry.carsSlug,
              showBottomNavigation: false,
            ),
          ],
        ),
      ),
    );
  }
}
