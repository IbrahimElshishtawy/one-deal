import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/navigation/config/section_navigation_registry.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
import 'package:market_space/features/fashion_accessories/presentation/theme/fashion_dark_tokens.dart';
import 'package:market_space/features/fashion_accessories/presentation/widgets/fashion_production_drawer.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';

class FashionBuyerNavigationShell extends StatefulWidget {
  final StatefulNavigationShell navigationShell;

  const FashionBuyerNavigationShell({super.key, required this.navigationShell});

  @override
  State<FashionBuyerNavigationShell> createState() =>
      _FashionBuyerNavigationShellState();
}

class _FashionBuyerNavigationShellState
    extends State<FashionBuyerNavigationShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  static const _tabIds = [
    SectionNavigationRegistry.homeTabId,
    SectionNavigationRegistry.reelsTabId,
    SectionNavigationRegistry.cartTabId,
    SectionNavigationRegistry.mapTabId,
    SectionNavigationRegistry.ordersTabId,
  ];

  void _selectTab(String tabId) {
    final index = _tabIds.indexOf(tabId);
    if (index < 0 || index == widget.navigationShell.currentIndex) return;
    widget.navigationShell.goBranch(index);
  }

  @override
  Widget build(BuildContext context) {
    final activeTabId = _tabIds[widget.navigationShell.currentIndex];

    return KeyedSubtree(
      key: const ValueKey('fashion_buyer_navigation_shell'),
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: FashionDarkTokens.canvas,
        extendBody: true,
        drawer: const FashionProductionDrawer(),
        bottomNavigationBar: DealOneSectionBottomNav(
          sectionId: MapCategoryRegistry.fashionSlug,
          activeTabId: activeTabId,
          allowInsideShell: true,
          forceBuyerMode: true,
          onItemTap: (item) => _selectTab(item.id),
        ),
        body: FashionBuyerShellScope(
          openDrawer: () => _scaffoldKey.currentState?.openDrawer(),
          child: widget.navigationShell,
        ),
      ),
    );
  }
}

class FashionBuyerShellScope extends InheritedWidget {
  final VoidCallback openDrawer;

  const FashionBuyerShellScope({
    super.key,
    required this.openDrawer,
    required super.child,
  });

  static void openDrawerOf(BuildContext context) {
    final element = context
        .getElementForInheritedWidgetOfExactType<FashionBuyerShellScope>();
    final scope = element?.widget as FashionBuyerShellScope?;
    scope?.openDrawer();
  }

  @override
  bool updateShouldNotify(FashionBuyerShellScope oldWidget) => false;
}
