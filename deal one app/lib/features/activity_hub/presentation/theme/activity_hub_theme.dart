import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/theme/app_colors.dart';

/// Compact Action-First visual design tokens for the Deal One Activity Hub.
///
/// Anchored to the Dark Mode marketplace palette:
/// - Background: `#0D0D0F`
/// - Card Surface: `#16161A`
/// - Input Surface: `#1C1C21`
/// - Primary Text: `#F5F5F7`
/// - Secondary Text: `#92929A`
/// - Subtle Border: white at 6% opacity
/// - Brand Accent: Deal One Amber (`#D97706`)
///
/// Adapts gracefully to Light Mode when the user switches app theme.
class ActivityHubTheme {
  ActivityHubTheme._();

  // Core Dark Mode Palette
  static const Color darkBackground = Color(0xFF0D0D0F);
  static const Color darkCardSurface = Color(0xFF16161A);
  static const Color darkInputSurface = Color(0xFF1C1C21);
  static const Color darkTextPrimary = Color(0xFFF5F5F7);
  static const Color darkTextSecondary = Color(0xFF92929A);
  static final Color darkSubtleBorder = Colors.white.withValues(alpha: 0.06);

  // Single consistent Deal One primary accent (Classic Navy)
  static const Color accent = DealOneDesignColors.navy; // #1B2B48
  static const Color accentDarkSurface = Color(0xFF1E3A5F); // Crisp navy on dark bg
  static const Color accentLightText = Color(0xFF60A5FA); // Legible navy-blue tint for text/icons on dark

  // Semantic Status Colors (used strictly for statuses, never decorative)
  static const Color statusSuccessDark = Color(0xFF22C55E);
  static const Color statusSuccessLight = Color(0xFF16A34A);
  static const Color statusPendingDark = Color(0xFFF59E0B);
  static const Color statusPendingLight = Color(0xFFD97706);
  static const Color statusErrorDark = Color(0xFFEF4444);
  static const Color statusErrorLight = Color(0xFFDC2626);

  // Radii & Spacing
  static const double cardRadius = 12;
  static const double controlRadius = 10;
  static const double pillRadius = 999;

  static bool isDark(BuildContext context) => AppColors.isDark(context);

  static Color backgroundOf(BuildContext context) =>
      isDark(context) ? darkBackground : DealOneDesignColors.canvasLight;

  static Color cardSurfaceOf(BuildContext context) =>
      isDark(context) ? darkCardSurface : AppColors.surface;

  static Color inputSurfaceOf(BuildContext context) =>
      isDark(context) ? darkInputSurface : AppColors.surfaceSecondary;

  static Color textPrimaryOf(BuildContext context) =>
      isDark(context) ? darkTextPrimary : AppColors.textPrimary;

  static Color textSecondaryOf(BuildContext context) =>
      isDark(context) ? darkTextSecondary : AppColors.textSecondary;

  static Color borderOf(BuildContext context) =>
      isDark(context) ? darkSubtleBorder : AppColors.border;

  /// Primary navy fill for buttons, active tabs, and interactive controls.
  static Color primaryButtonOf(BuildContext context) =>
      isDark(context) ? accentDarkSurface : accent;

  /// Legible accent color for inline highlights (focus border, active filter, badges).
  static Color accentForegroundOf(BuildContext context) =>
      isDark(context) ? accentLightText : accent;

  static Color successOf(BuildContext context) =>
      isDark(context) ? statusSuccessDark : statusSuccessLight;

  static Color pendingOf(BuildContext context) =>
      isDark(context) ? statusPendingDark : statusPendingLight;

  static Color errorOf(BuildContext context) =>
      isDark(context) ? statusErrorDark : statusErrorLight;

  static Color statusTintOf(BuildContext context, Color statusColor) =>
      statusColor.withValues(alpha: isDark(context) ? 0.14 : 0.10);
}
