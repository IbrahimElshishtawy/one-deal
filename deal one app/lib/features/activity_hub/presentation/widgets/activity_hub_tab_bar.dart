import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/activity_hub/domain/entities/activity_hub_tab.dart';
import 'package:market_space/features/activity_hub/presentation/theme/activity_hub_theme.dart';
import 'package:market_space/features/activity_hub/presentation/utils/activity_hub_l10n.dart';

/// Compact, refined horizontal tab bar for the Activity Hub.
///
/// Displays the 4 core tabs (Cart, Price Requests, Reservations, Negotiations)
/// as crisp navy-accented buttons with icons, live count badges, horizontal
/// scrolling on narrow devices, and full RTL support.
class ActivityHubTabBar extends StatelessWidget {
  final ActivityHubTab selectedTab;
  final ValueChanged<ActivityHubTab> onTabSelected;
  final Map<ActivityHubTab, int> badgeCounts;
  final ActivityHubRoleMode roleMode;

  const ActivityHubTabBar({
    super.key,
    required this.selectedTab,
    required this.onTabSelected,
    this.badgeCounts = const {},
    this.roleMode = ActivityHubRoleMode.buyer,
  });

  IconData _iconFor(ActivityHubTab tab) {
    switch (tab) {
      case ActivityHubTab.cart:
        return roleMode == ActivityHubRoleMode.seller
            ? Icons.receipt_long_rounded
            : Icons.shopping_bag_outlined;
      case ActivityHubTab.rfq:
        return Icons.request_quote_outlined;
      case ActivityHubTab.bookings:
        return Icons.calendar_today_rounded;
      case ActivityHubTab.purchaseRequests:
        return Icons.handshake_outlined;
      case ActivityHubTab.favorites:
        return Icons.favorite_border_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hPad = context.horizontalScreenPadding;
    final navyBg = ActivityHubTheme.primaryButtonOf(context);
    final inputBg = ActivityHubTheme.inputSurfaceOf(context);
    final borderColor = ActivityHubTheme.borderOf(context);
    final secondaryText = ActivityHubTheme.textSecondaryOf(context);
    final isDark = ActivityHubTheme.isDark(context);

    return Container(
      padding: const EdgeInsets.only(top: 2, bottom: 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: borderColor, width: 1)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: hPad),
        child: Row(
          children: ActivityHubTab.hubTabs.map((tab) {
            final isSelected = tab == selectedTab;
            final count = badgeCounts[tab] ?? 0;
            final label = ActivityHubL10n.tabLabel(
              context,
              tab,
              roleMode: roleMode,
            );

            return Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: Semantics(
                button: true,
                selected: isSelected,
                label: count > 0 ? '$label ($count)' : label,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: Key('activity_tab_${tab.name}'),
                    onTap: () => onTabSelected(tab),
                    borderRadius: BorderRadius.circular(10),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      height: 38,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: isSelected ? navyBg : inputBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected
                              ? (isDark
                                    ? Colors.white.withValues(alpha: 0.16)
                                    : navyBg)
                              : borderColor,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _iconFor(tab),
                            size: 16,
                            color: isSelected ? Colors.white : secondaryText,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            label,
                            maxLines: 1,
                            softWrap: false,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: isSelected ? Colors.white : secondaryText,
                            ),
                          ),
                          if (count > 0) ...[
                            const SizedBox(width: 6),
                            Container(
                              key: Key('activity_tab_badge_${tab.name}'),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? Colors.white.withValues(alpha: 0.2)
                                    : ActivityHubTheme.cardSurfaceOf(context),
                                borderRadius: BorderRadius.circular(
                                  ActivityHubTheme.pillRadius,
                                ),
                              ),
                              child: Text(
                                '$count',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: isSelected
                                      ? Colors.white
                                      : secondaryText,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
