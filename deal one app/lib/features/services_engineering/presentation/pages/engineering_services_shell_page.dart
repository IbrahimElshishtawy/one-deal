import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/config/navigation_item_config.dart';
import 'package:market_space/core/navigation/config/section_navigation_registry.dart';
import 'package:market_space/core/navigation/drawer/config/categories/services_drawer.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/features/conversations/presentation/pages/conversations_page.dart';
import 'package:market_space/features/listings/presentation/screens/seller_management_page.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';
import 'package:market_space/features/search/presentation/screens/search_screen.dart';
import 'package:market_space/features/services_engineering/presentation/pages/engineering_buyer_requests_page.dart';
import 'package:market_space/features/services_engineering/presentation/pages/engineering_consultations_page.dart';
import 'package:market_space/features/services_engineering/presentation/pages/engineering_seller_dashboard_page.dart';
import 'package:market_space/features/services_engineering/presentation/pages/engineering_seller_projects_page.dart';
import 'package:market_space/features/services_engineering/presentation/pages/engineering_seller_requests_page.dart';
import 'package:market_space/features/services_engineering/presentation/pages/services_engineering_home_page.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';

/// Persistent, state-preserving Navigation Shell for **Engineering Services**.
///
/// - Preserves per-tab navigation state & scroll position via [IndexedStack].
/// - Prevents duplicate Requests / Conversations screens.
/// - Strictly enforces 5-tab Buyer Mode vs 5-tab Seller Mode via [AccountCapabilities].
class EngineeringServicesShellPage extends ConsumerStatefulWidget {
  final String initialTabId;

  const EngineeringServicesShellPage({
    super.key,
    this.initialTabId = SectionNavigationRegistry.homeTabId,
  });

  @override
  ConsumerState<EngineeringServicesShellPage> createState() =>
      _EngineeringServicesShellPageState();
}

class _EngineeringServicesShellPageState
    extends ConsumerState<EngineeringServicesShellPage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late String _activeTabId;

  @override
  void initState() {
    super.initState();
    _activeTabId = widget.initialTabId;
  }

  @override
  void didUpdateWidget(covariant EngineeringServicesShellPage oldWidget) {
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
    const slug = MapCategoryRegistry.servicesSlug;
    final capabilities = ref.watch(accountCapabilitiesProvider);
    final modeOverride = ref.watch(engineeringServicesModeOverrideProvider);
    final isSellerMode =
        capabilities.canManageEngineeringServices &&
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
        : SectionNavigationRegistry.homeTabId;

    final List<Widget> pages = isSellerMode
        ? [
            EngineeringSellerDashboardPage(
              key: const PageStorageKey<String>('eng_seller_dashboard_tab'),
              embeddedInShell: true,
              onOpenDrawer: _openDrawer,
            ),
            const SellerManagementPage(
              key: PageStorageKey<String>('eng_seller_services_tab'),
              categorySlug: slug,
              mode: 'services',
            ),
            EngineeringSellerRequestsPage(
              key: const PageStorageKey<String>('eng_seller_requests_tab'),
              embeddedInShell: true,
              onOpenDrawer: _openDrawer,
            ),
            const ConversationsPage(
              key: PageStorageKey<String>('eng_seller_conversations_tab'),
              sectionSlug: slug,
              embeddedInShell: true,
            ),
            EngineeringSellerProjectsPage(
              key: const PageStorageKey<String>('eng_seller_projects_tab'),
              embeddedInShell: true,
              onOpenDrawer: _openDrawer,
            ),
          ]
        : [
            ServicesEngineeringHomePage(
              key: const PageStorageKey<String>('eng_buyer_discover_tab'),
              embeddedInShell: true,
              onOpenDrawer: _openDrawer,
            ),
            const SearchScreen(
              key: PageStorageKey<String>('eng_buyer_search_tab'),
              initialCategorySlug: slug,
              lockRootCategory: true,
            ),
            EngineeringBuyerRequestsPage(
              key: const PageStorageKey<String>('eng_buyer_requests_tab'),
              embeddedInShell: true,
              onOpenDrawer: _openDrawer,
            ),
            EngineeringConsultationsPage(
              key: const PageStorageKey<String>('eng_buyer_consultations_tab'),
              embeddedInShell: true,
              onOpenDrawer: _openDrawer,
            ),
            const ConversationsPage(
              key: PageStorageKey<String>('eng_buyer_conversations_tab'),
              sectionSlug: slug,
              embeddedInShell: true,
            ),
          ];

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: ServicesDarkTokens.canvas,
      extendBody: true,
      drawer: const ServicesDrawer(),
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
