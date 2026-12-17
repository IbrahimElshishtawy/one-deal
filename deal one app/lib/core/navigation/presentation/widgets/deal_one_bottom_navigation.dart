import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/navigation/config/deal_one_navigation_routes.dart';
import 'package:market_space/core/navigation/models/navigation_item.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_curved_nav_bar.dart';

/// Reusable Deal One Bottom Navigation Bar implementing the curved-cradle
/// buyer and seller navigation bar design.
///
/// Pure presentation component: receives [activeIndex] and notifies
/// [onTabSelected] without embedding business or routing logic.
class DealOneBottomNavigation extends StatelessWidget {
  final int activeIndex;
  final ValueChanged<int> onTabSelected;
  final List<DealOneNavigationItem> items;
  final DealOneBottomNavStyle style;
  final Map<String, int> badgeCounts;

  const DealOneBottomNavigation({
    super.key,
    required this.activeIndex,
    required this.onTabSelected,
    this.items = DealOneNavigationRoutes.primaryItems,
    this.style = DealOneBottomNavStyle.floating,
    this.badgeCounts = const {},
  });

  @override
  Widget build(BuildContext context) {
    assert(
      items.isNotEmpty,
      'DealOneBottomNavigation requires at least 1 item',
    );
    final safeIndex = activeIndex < 0 || activeIndex >= items.length
        ? -1
        : activeIndex;

    final curvedItems = items.map((item) {
      return DealOneCurvedNavItem(
        id: item.id,
        label: item.labelFor(context),
        icon: item.icon,
        activeIcon: item.activeIcon,
        useBrandMarkIcon: item.useBrandMarkIcon,
        badgeCount: badgeCounts[item.id] ?? 0,
        itemKey: Key('deal_one_nav_item_${item.id}'),
        badgeKey: Key('deal_one_nav_badge_${item.id}'),
      );
    }).toList(growable: false);

    return DealOneCurvedNavBar(
      barKey: const Key('deal_one_bottom_navigation_bar'),
      items: curvedItems,
      activeIndex: safeIndex,
      onItemTap: onTabSelected,
    );
  }
}
