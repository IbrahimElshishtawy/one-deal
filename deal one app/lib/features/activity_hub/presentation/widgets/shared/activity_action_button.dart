import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/activity_hub/presentation/theme/activity_hub_theme.dart';

class ActivityActionButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool isOutlined;
  final bool isDestructive;
  final bool isLoading;

  const ActivityActionButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.isOutlined = false,
    this.isDestructive = false,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final baseColor = isDestructive
        ? ActivityHubTheme.errorOf(context)
        : ActivityHubTheme.primaryButtonOf(context);

    final child = isLoading
        ? SizedBox(
            width: 15,
            height: 15,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: isOutlined ? baseColor : Colors.white,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15),
                const SizedBox(width: 5),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          );

    if (isOutlined) {
      final outlineFg = isDestructive
          ? baseColor
          : ActivityHubTheme.textPrimaryOf(context);
      final outlineBorder = isDestructive
          ? baseColor.withValues(alpha: 0.4)
          : ActivityHubTheme.borderOf(context);

      return OutlinedButton(
        onPressed: isLoading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: outlineFg,
          backgroundColor: ActivityHubTheme.inputSurfaceOf(context),
          side: BorderSide(color: outlineBorder),
          minimumSize: const Size(40, 36),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ActivityHubTheme.controlRadius),
          ),
        ),
        child: child,
      );
    }

    return ElevatedButton(
      onPressed: isLoading ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: baseColor,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(40, 36),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ActivityHubTheme.controlRadius),
        ),
      ),
      child: child,
    );
  }
}
