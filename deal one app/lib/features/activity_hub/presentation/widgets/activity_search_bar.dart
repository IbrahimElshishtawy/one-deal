import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/activity_hub/domain/entities/activity_hub_tab.dart';
import 'package:market_space/features/activity_hub/presentation/theme/activity_hub_theme.dart';
import 'package:market_space/features/activity_hub/presentation/utils/activity_hub_l10n.dart';

/// Compact search and status filter row placed directly below the unified tabs.
class ActivitySearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final String? hintText;
  final bool showFilterButton;
  final ActivityStatusFilter statusFilter;
  final VoidCallback? onFilterTap;

  const ActivitySearchBar({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onClear,
    this.hintText,
    this.showFilterButton = false,
    this.statusFilter = ActivityStatusFilter.all,
    this.onFilterTap,
  });

  static Future<ActivityStatusFilter?> showStatusFilterSheet(
    BuildContext context, {
    required ActivityStatusFilter current,
  }) {
    return showModalBottomSheet<ActivityStatusFilter>(
      context: context,
      backgroundColor: ActivityHubTheme.cardSurfaceOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) {
        final primaryText = ActivityHubTheme.textPrimaryOf(sheetContext);
        final secondaryText = ActivityHubTheme.textSecondaryOf(sheetContext);
        final borderColor = ActivityHubTheme.borderOf(sheetContext);

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: borderColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  ActivityHubL10n.filterSheetTitle(sheetContext),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: primaryText,
                  ),
                ),
                const SizedBox(height: 10),
                ...ActivityStatusFilter.values.map((option) {
                  final isSelected = option == current;
                  return ListTile(
                    key: Key('status_filter_option_${option.name}'),
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    tileColor: isSelected
                        ? ActivityHubTheme.primaryButtonOf(
                            sheetContext,
                          ).withValues(alpha: 0.18)
                        : Colors.transparent,
                    title: Text(
                      ActivityHubL10n.statusFilterLabel(sheetContext, option),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isSelected
                            ? ActivityHubTheme.accentForegroundOf(sheetContext)
                            : primaryText,
                      ),
                    ),
                    trailing: isSelected
                        ? Icon(
                            Icons.check_rounded,
                            size: 18,
                            color: ActivityHubTheme.accentForegroundOf(
                              sheetContext,
                            ),
                          )
                        : Icon(
                            Icons.circle_outlined,
                            size: 16,
                            color: secondaryText.withValues(alpha: 0.4),
                          ),
                    onTap: () => Navigator.of(sheetContext).pop(option),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final hPad = context.horizontalScreenPadding;
    final inputBg = ActivityHubTheme.inputSurfaceOf(context);
    final borderColor = ActivityHubTheme.borderOf(context);
    final primaryText = ActivityHubTheme.textPrimaryOf(context);
    final secondaryText = ActivityHubTheme.textSecondaryOf(context);
    final hasActiveFilter = statusFilter != ActivityStatusFilter.all;

    return Padding(
      padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 6),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 40,
              child: TextField(
                key: const Key('activity_hub_search_field'),
                controller: controller,
                onChanged: onChanged,
                textInputAction: TextInputAction.search,
                style: TextStyle(fontSize: 13.5, color: primaryText),
                decoration: InputDecoration(
                  hintText:
                      hintText ?? ActivityHubL10n.searchPlaceholder(context),
                  hintStyle: TextStyle(fontSize: 13, color: secondaryText),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 19,
                    color: secondaryText,
                  ),
                  prefixIconConstraints: const BoxConstraints(
                    minWidth: 38,
                    minHeight: 38,
                  ),
                  suffixIcon: controller.text.isNotEmpty
                      ? IconButton(
                          key: const Key('activity_hub_search_clear'),
                          padding: EdgeInsets.zero,
                          onPressed: onClear,
                          icon: Icon(
                            Icons.close_rounded,
                            size: 17,
                            color: secondaryText,
                          ),
                        )
                      : null,
                  filled: true,
                  fillColor: inputBg,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(
                      ActivityHubTheme.controlRadius,
                    ),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(
                      ActivityHubTheme.controlRadius,
                    ),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(
                      ActivityHubTheme.controlRadius,
                    ),
                    borderSide: BorderSide(
                      color: ActivityHubTheme.accentForegroundOf(context),
                      width: 1.2,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (showFilterButton && onFilterTap != null) ...[
            const SizedBox(width: 8),
            Semantics(
              button: true,
              label: ActivityHubL10n.filterSheetTitle(context),
              child: Material(
                color: hasActiveFilter
                    ? ActivityHubTheme.primaryButtonOf(context)
                    : inputBg,
                borderRadius: BorderRadius.circular(
                  ActivityHubTheme.controlRadius,
                ),
                child: InkWell(
                  key: const Key('activity_hub_filter_button'),
                  onTap: onFilterTap,
                  borderRadius: BorderRadius.circular(
                    ActivityHubTheme.controlRadius,
                  ),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(
                        ActivityHubTheme.controlRadius,
                      ),
                      border: Border.all(
                        color: hasActiveFilter
                            ? (ActivityHubTheme.isDark(context)
                                  ? Colors.white.withValues(alpha: 0.18)
                                  : ActivityHubTheme.primaryButtonOf(context))
                            : borderColor,
                      ),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Icon(
                          Icons.tune_rounded,
                          size: 19,
                          color: hasActiveFilter ? Colors.white : primaryText,
                        ),
                        if (hasActiveFilter)
                          PositionedDirectional(
                            top: 7,
                            end: 7,
                            child: Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
