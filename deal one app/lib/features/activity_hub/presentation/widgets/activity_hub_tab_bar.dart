import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/activity_hub/domain/entities/activity_hub_tab.dart';
import 'package:market_space/features/activity_hub/presentation/theme/activity_hub_theme.dart';
import 'package:market_space/features/activity_hub/presentation/utils/activity_hub_l10n.dart';

/// Compact horizontal underline tab bar for the Activity Hub.
///
/// Displays the 4 core tabs (Cart, Price Requests, Reservations, Negotiations)
/// with live count badges, underline active indicator, horizontal scrolling on
/// narrow devices, and full RTL support.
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

  @override
  Widget build(BuildContext context) {
    final hPad = context.horizontalScreenPadding;
    final borderColor = ActivityHubTheme.borderOf(context);
    final primaryText = ActivityHubTheme.textPrimaryOf(context);
    final secondaryText = ActivityHubTheme.textSecondaryOf(context);

    return Container(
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
              padding: const EdgeInsetsDirectional.only(end: 18),
              child: Semantics(
                button: true,
                selected: isSelected,
                label: count > 0 ? '$label ($count)' : label,
                child: InkWell(
                  key: Key('activity_tab_${tab.name}'),
                  onTap: () => onTabSelected(tab),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(6),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              label,
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelected ? primaryText : secondaryText,
                              ),
                            ),
                            if (count > 0) ...[
                              const SizedBox(width: 5),
                              Container(
                                key: Key('activity_tab_badge_${tab.name}'),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? ActivityHubTheme.accent.withValues(
                                          alpha: 0.18,
                                        )
                                      : ActivityHubTheme.inputSurfaceOf(
                                          context,
                                        ),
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
                                        ? ActivityHubTheme.accent
                                        : secondaryText,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        height: 2.5,
                        width: isSelected ? 28 : 0,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? ActivityHubTheme.accent
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ],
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
