import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/config/navigation_item_config.dart';
import 'package:market_space/core/navigation/config/section_navigation_registry.dart';
import 'package:market_space/core/navigation/drawer/config/categories/building_materials_drawer.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/features/building_materials/presentation/pages/building_materials_projects_page.dart';
import 'package:market_space/features/building_materials/presentation/pages/building_materials_rfq_page.dart';
import 'package:market_space/features/building_materials/presentation/pages/building_materials_seller_dashboard_page.dart';
import 'package:market_space/features/building_materials/presentation/pages/building_materials_seller_fulfillment_page.dart';
import 'package:market_space/features/building_materials/presentation/pages/building_materials_seller_inventory_page.dart';
import 'package:market_space/features/construction_electrical/presentation/pages/construction_electrical_home_page.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';
import 'package:market_space/features/listings/presentation/screens/seller_management_page.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';
import 'package:market_space/features/maps/presentation/pages/category_map_page.dart';
import 'package:market_space/features/stores/presentation/pages/department_stores_page.dart';

/// Persistent, state-preserving Navigation Shell for **Building Materials & Electrical**.
///
/// - Preserves per-tab navigation state & scroll position via [IndexedStack].
/// - Strictly enforces 5-tab Buyer Mode vs 5-tab Seller Mode via [AccountCapabilities]:
///   - Buyer: Materials -> Suppliers -> Map -> Request Pricing -> My Projects
///   - Seller: Dashboard -> Products -> Quotations -> Inventory -> Fulfillment
/// - Hosts the isolated [BuildingMaterialsDrawer] (never mixed with Global Home Drawer).
class BuildingMaterialsShellPage extends ConsumerStatefulWidget {
  final String initialTabId;

  const BuildingMaterialsShellPage({
    super.key,
    this.initialTabId = SectionNavigationRegistry.homeTabId,
  });

  @override
  ConsumerState<BuildingMaterialsShellPage> createState() =>
      _BuildingMaterialsShellPageState();
}

class _BuildingMaterialsShellPageState
    extends ConsumerState<BuildingMaterialsShellPage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late String _activeTabId;

  @override
  void initState() {
    super.initState();
    _activeTabId = widget.initialTabId;
  }

  @override
  void didUpdateWidget(covariant BuildingMaterialsShellPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTabId != widget.initialTabId) {
      _activeTabId = widget.initialTabId;
    }
  }

  void _openDrawer() {
    _scaffoldKey.currentState?.openDrawer();
  }

  void _onNavItemTap(NavigationItemConfig item) {
    if (item.id == _activeTabId) return;
    setState(() => _activeTabId = item.id);
  }

  @override
  Widget build(BuildContext context) {
    const slug = MapCategoryRegistry.buildingMaterialsSlug;
    final capabilities = ref.watch(accountCapabilitiesProvider);
    final modeOverride = ref.watch(buildingMaterialsModeOverrideProvider);
    final isSellerMode =
        capabilities.canManageBuildingMaterialsProducts &&
        modeOverride != RealEstateUserMode.buyer;

    final config = ref.watch(sectionNavigationConfigProvider(slug));
    final items = config.items;

    final tabIds = items.map((e) => e.id).toList();
    var currentIndex = tabIds.indexOf(_activeTabId);
    if (currentIndex < 0) {
      currentIndex = 0;
    }
    final resolvedActiveTabId = tabIds.isNotEmpty
        ? tabIds[currentIndex]
        : (isSellerMode
              ? SectionNavigationRegistry.dashboardTabId
              : SectionNavigationRegistry.homeTabId);

    final List<Widget> pages = isSellerMode
        ? [
            BuildingMaterialsSellerDashboardPage(
              key: const PageStorageKey<String>('bm_seller_dashboard_tab'),
              embeddedInShell: true,
              onOpenDrawer: _openDrawer,
            ),
            const SellerManagementPage(
              key: PageStorageKey<String>('bm_seller_products_tab'),
              categorySlug: slug,
              mode: 'products',
              initialTabIndex: 0,
            ),
            const SellerManagementPage(
              key: PageStorageKey<String>('bm_seller_quotations_tab'),
              categorySlug: slug,
              mode: 'products',
              initialTabIndex: 1,
            ),
            BuildingMaterialsSellerInventoryPage(
              key: const PageStorageKey<String>('bm_seller_inventory_tab'),
              embeddedInShell: true,
              onOpenDrawer: _openDrawer,
            ),
            BuildingMaterialsSellerFulfillmentPage(
              key: const PageStorageKey<String>('bm_seller_fulfillment_tab'),
              embeddedInShell: true,
              onOpenDrawer: _openDrawer,
            ),
          ]
        : [
            ConstructionElectricalHomePage(
              key: const PageStorageKey<String>('bm_buyer_materials_tab'),
              embeddedInShell: true,
              onOpenDrawer: _openDrawer,
            ),
            const DepartmentStoresPage(
              key: PageStorageKey<String>('bm_buyer_suppliers_tab'),
              sectionSlug: slug,
            ),
            const CategoryMapPage(
              key: PageStorageKey<String>('bm_buyer_map_tab'),
              categorySlug: slug,
              showBottomNavigation: false,
            ),
            BuildingMaterialsRfqPage(
              key: const PageStorageKey<String>('bm_buyer_rfq_tab'),
              embeddedInShell: true,
              onOpenDrawer: _openDrawer,
            ),
            BuildingMaterialsProjectsPage(
              key: const PageStorageKey<String>('bm_buyer_projects_tab'),
              embeddedInShell: true,
              onOpenDrawer: _openDrawer,
            ),
          ];

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: MaterialsDarkTokens.canvas,
      extendBody: true,
      drawer: const BuildingMaterialsDrawer(),
      bottomNavigationBar: DealOneSectionBottomNav(
        sectionId: slug,
        activeTabId: resolvedActiveTabId,
        allowInsideShell: true,
        onItemTap: _onNavItemTap,
      ),
      body: IndexedStack(index: currentIndex, children: pages),
    );
  }
}
