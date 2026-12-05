import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/navigation/config/deal_one_navigation_routes.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_bottom_navigation.dart';

/// Backward-compatible wrapper around [DealOneBottomNavigation] used when
/// [ProfileScreen] or [FavoritesScreen] is rendered standalone (outside
/// [DealOneNavigationShell]).
///
/// [activeIndex] accepts the [DealOneNavTab.index] (`0=home, 1=favorites,
/// 2=orders, 3=profile`) and maps it to the visual buyer slot index.
class ProfileBottomNav extends StatelessWidget {
  final int activeIndex;

  const ProfileBottomNav({super.key, this.activeIndex = 3});

  @override
  Widget build(BuildContext context) {
    final visualActiveIndex = DealOneNavigationRoutes.buyerActiveIndexForBranch(
      activeIndex,
    );
    return DealOneBottomNavigation(
      activeIndex: visualActiveIndex,
      onTabSelected: (index) {
        final items = DealOneNavigationRoutes.primaryItems;
        if (index < 0 || index >= items.length) return;
        final selected = items[index];
        if (selected.id == DealOneNavigationRoutes.menuItemId) {
          Scaffold.maybeOf(context)?.openDrawer();
          return;
        }
        if (index == visualActiveIndex) return;
        final router = GoRouter.maybeOf(context);
        router?.go(selected.route);
      },
    );
  }
}
