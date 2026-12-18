import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_colors.dart';

/// Visual style variants for [DealOneLoadingButton].
enum DealOneButtonVariant { primary, secondary, outlined, danger }

/// Reusable loading button for submissions across Deal One (login, registration,
/// save favorite, submit offer, checkout, send message, update profile).
///
/// Guarantees:
/// - Disables duplicate submissions while [isLoading] is `true`.
/// - Preserves exact button dimensions (no jitter when toggling loading state).
/// - Renders an inline compact loading indicator with optional Arabic/English label.
/// - Restores original button state cleanly after completion or failure.
class DealOneLoadingButton extends StatelessWidget {
  final String label;
  final String? loadingLabel;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool enabled;
  final IconData? icon;
  final DealOneButtonVariant variant;
  final double height;
  final double? minWidth;
  final bool expand;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry? padding;

  const DealOneLoadingButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loadingLabel,
    this.isLoading = false,
    this.enabled = true,
    this.icon,
    this.variant = DealOneButtonVariant.primary,
    this.height = 50,
    this.minWidth,
    this.expand = true,
    this.borderRadius,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canTap = enabled && !isLoading && onPressed != null;
    final radius = borderRadius ?? BorderRadius.circular(14);

    final Color backgroundColor;
    final Color foregroundColor;
    final BorderSide? borderSide;

    switch (variant) {
      case DealOneButtonVariant.primary:
        backgroundColor = isDark ? AppColors.darkPrimary : DealOneTokens.navy;
        foregroundColor = isDark ? AppColors.darkOnPrimary : Colors.white;
        borderSide = null;
        break;
      case DealOneButtonVariant.secondary:
        backgroundColor = DealOneTokens.softTileBgOf(context);
        foregroundColor = DealOneTokens.textPrimaryOf(context);
        borderSide = null;
        break;
      case DealOneButtonVariant.outlined:
        backgroundColor = Colors.transparent;
        foregroundColor = DealOneTokens.textPrimaryOf(context);
        borderSide = BorderSide(
          color: DealOneTokens.cardBorderOf(context),
          width: 1.2,
        );
        break;
      case DealOneButtonVariant.danger:
        backgroundColor = AppColors.errorOf(context);
        foregroundColor = Colors.white;
        borderSide = null;
        break;
    }

    final idleChild = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 18, color: foregroundColor),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: foregroundColor,
            ),
          ),
        ),
      ],
    );

    final loadingChild = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2.2,
            valueColor: AlwaysStoppedAnimation<Color>(foregroundColor),
          ),
        ),
        if (loadingLabel != null && loadingLabel!.isNotEmpty) ...[
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              loadingLabel!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: foregroundColor,
              ),
            ),
          ),
        ],
      ],
    );

    // Stack preserves exact width & height between idle and loading states.
    final content = Stack(
      alignment: Alignment.center,
      children: [
        Opacity(
          opacity: isLoading ? 0.0 : 1.0,
          child: IgnorePointer(ignoring: isLoading, child: idleChild),
        ),
        if (isLoading) loadingChild,
      ],
    );

    final buttonStyle = ElevatedButton.styleFrom(
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      disabledBackgroundColor: isLoading
          ? backgroundColor.withValues(alpha: 0.88)
          : backgroundColor.withValues(alpha: 0.45),
      disabledForegroundColor: foregroundColor.withValues(alpha: 0.8),
      elevation: 0,
      shadowColor: Colors.transparent,
      side: borderSide,
      minimumSize: Size(minWidth ?? (expand ? double.infinity : 0), height),
      padding:
          padding ?? const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: radius),
    );

    return Semantics(
      button: true,
      enabled: canTap,
      label: isLoading ? (loadingLabel ?? label) : label,
      child: SizedBox(
        width: expand ? double.infinity : null,
        height: height,
        child: ElevatedButton(
          onPressed: canTap ? onPressed : null,
          style: buttonStyle,
          child: content,
        ),
      ),
    );
  }
}
