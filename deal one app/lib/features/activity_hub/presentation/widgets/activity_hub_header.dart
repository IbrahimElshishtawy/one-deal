import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/app/app_localization.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_navigation_shell.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/activity_hub/domain/entities/activity_hub_tab.dart';
import 'package:market_space/features/activity_hub/presentation/theme/activity_hub_theme.dart';
import 'package:market_space/features/activity_hub/presentation/utils/activity_hub_l10n.dart';

/// Compact Action-First header for the Activity Hub.
///
/// - Displays the title ("مركز النشاط" / "Activity Hub") centered in the top bar.
/// - Omits the back button when accessed from the main Bottom Navigation shell.
/// - Displays the Buyer/Seller segmented switch only when [showRoleSwitch] is true.
class ActivityHubHeader extends StatelessWidget {
  final VoidCallback? onClearCartTap;
  final bool showClearCart;
  final bool isFavoritesOnly;
  final bool showRoleSwitch;
  final ActivityHubRoleMode roleMode;
  final ValueChanged<ActivityHubRoleMode>? onRoleModeChanged;

  const ActivityHubHeader({
    super.key,
    this.onClearCartTap,
    this.showClearCart = false,
    this.isFavoritesOnly = false,
    this.showRoleSwitch = false,
    this.roleMode = ActivityHubRoleMode.buyer,
    this.onRoleModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalization.of(context);
    final hPad = context.horizontalScreenPadding;
    final isInsideShell = DealOneNavigationShellScope.isInsideShell(context);
    final showBackButton = !isInsideShell && Navigator.of(context).canPop();

    return Padding(
      padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 40,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (showBackButton)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Material(
                      color: ActivityHubTheme.inputSurfaceOf(context),
                      borderRadius: BorderRadius.circular(
                        ActivityHubTheme.controlRadius,
                      ),
                      child: InkWell(
                        onTap: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(RouteNames.root);
                          }
                        },
                        borderRadius: BorderRadius.circular(
                          ActivityHubTheme.controlRadius,
                        ),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              ActivityHubTheme.controlRadius,
                            ),
                            border: Border.all(
                              color: ActivityHubTheme.borderOf(context),
                            ),
                          ),
                          child: Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 16,
                            color: ActivityHubTheme.textPrimaryOf(context),
                          ),
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 44),
                  child: Semantics(
                    header: true,
                    child: Text(
                      ActivityHubL10n.hubTitle(
                        context,
                        isFavoritesOnly: isFavoritesOnly,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                        color: ActivityHubTheme.textPrimaryOf(context),
                      ),
                    ),
                  ),
                ),
                if (showClearCart && onClearCartTap != null)
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: SizedBox(
                      width: 36,
                      height: 36,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        tooltip: l10n.cartClearAction,
                        onPressed: onClearCartTap,
                        icon: Icon(
                          Icons.delete_sweep_outlined,
                          size: 20,
                          color: ActivityHubTheme.errorOf(context),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (showRoleSwitch && onRoleModeChanged != null) ...[
            const SizedBox(height: 6),
            Center(
              child: _BuyerSellerSwitch(
                key: const Key('activity_hub_role_switch'),
                selectedMode: roleMode,
                onChanged: onRoleModeChanged!,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BuyerSellerSwitch extends StatelessWidget {
  final ActivityHubRoleMode selectedMode;
  final ValueChanged<ActivityHubRoleMode> onChanged;

  const _BuyerSellerSwitch({
    super.key,
    required this.selectedMode,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 34,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: ActivityHubTheme.inputSurfaceOf(context),
        borderRadius: BorderRadius.circular(ActivityHubTheme.controlRadius),
        border: Border.all(color: ActivityHubTheme.borderOf(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SegmentButton(
            key: const Key('activity_role_buyer'),
            label: ActivityHubL10n.roleLabel(context, ActivityHubRoleMode.buyer),
            selected: selectedMode == ActivityHubRoleMode.buyer,
            onTap: () => onChanged(ActivityHubRoleMode.buyer),
          ),
          _SegmentButton(
            key: const Key('activity_role_seller'),
            label: ActivityHubL10n.roleLabel(
              context,
              ActivityHubRoleMode.seller,
            ),
            selected: selectedMode == ActivityHubRoleMode.seller,
            onTap: () => onChanged(ActivityHubRoleMode.seller),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final navyBg = ActivityHubTheme.primaryButtonOf(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(7),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: selected ? navyBg : Colors.transparent,
            borderRadius: BorderRadius.circular(7),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected
                  ? Colors.white
                  : ActivityHubTheme.textSecondaryOf(context),
            ),
          ),
        ),
      ),
    );
  }
}
