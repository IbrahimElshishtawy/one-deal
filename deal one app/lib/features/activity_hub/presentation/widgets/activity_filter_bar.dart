import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/activity_hub/presentation/theme/activity_hub_theme.dart';

class ActivityFilterOption<T> {
  final T value;
  final String label;

  const ActivityFilterOption({required this.value, required this.label});
}

/// Compact horizontally scrollable category chip row.
class ActivityFilterBar<T> extends StatelessWidget {
  final List<ActivityFilterOption<T>> options;
  final T selectedValue;
  final ValueChanged<T> onSelected;

  const ActivityFilterBar({
    super.key,
    required this.options,
    required this.selectedValue,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    if (options.isEmpty) return const SizedBox.shrink();
    final hPad = context.horizontalScreenPadding;
    final inputBg = ActivityHubTheme.inputSurfaceOf(context);
    final borderColor = ActivityHubTheme.borderOf(context);
    final secondaryText = ActivityHubTheme.textSecondaryOf(context);

    return SizedBox(
      height: 34,
      child: ListView.separated(
        padding: EdgeInsets.symmetric(horizontal: hPad),
        scrollDirection: Axis.horizontal,
        itemCount: options.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final option = options[index];
          final isSelected = option.value == selectedValue;
          final navyBg = ActivityHubTheme.primaryButtonOf(context);

          return Semantics(
            button: true,
            selected: isSelected,
            label: option.label,
            child: InkWell(
              onTap: () => onSelected(option.value),
              borderRadius: BorderRadius.circular(ActivityHubTheme.pillRadius),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? navyBg : inputBg,
                  borderRadius: BorderRadius.circular(
                    ActivityHubTheme.pillRadius,
                  ),
                  border: Border.all(
                    color: isSelected
                        ? (ActivityHubTheme.isDark(context)
                              ? Colors.white.withValues(alpha: 0.16)
                              : navyBg)
                        : borderColor,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  option.label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? Colors.white : secondaryText,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
