import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/theme/app_colors.dart';

/// Centralized WCAG AA high-contrast design tokens for Deal One's
/// Electronics, Furniture & Home Decor commerce experience.
class CommerceDesignTokens {
  CommerceDesignTokens._();

  // Brand & Semantic Colors (WCAG AA verified contrast >= 4.5:1 on surfaces)
  static const Color primary = Color(0xFF1B2B48); // Deal One Navy
  static const Color primaryDark = Color(0xFF0F1B30);
  static const Color secondary = Color(0xFFB45309); // Deep Amber (contrast 5.02:1 on white)
  static const Color secondarySoft = Color(0xFFFFF7ED);

  static const Color backgroundLight = Color(0xFFF5F7FB);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceMutedLight = Color(0xFFEEF2F7);
  static const Color borderLight = Color(0xFFD6DFEC);

  static const Color textPrimaryLight = Color(0xFF0F172A); // 16.5:1 on white
  static const Color textSecondaryLight = Color(0xFF475569); // 7.5:1 on white

  static const Color success = Color(0xFF15803D);
  static const Color successSoft = Color(0xFFECFDF3);
  static const Color warning = Color(0xFFB45309);
  static const Color warningSoft = Color(0xFFFFFBEB);
  static const Color error = Color(0xFFB91C1C);
  static const Color errorSoft = Color(0xFFFEF2F2);

  // Vertical Commerce Semantic Accents (Shop The Look, Bundles, Pre-Owned)
  static const Color bundleAccent = Color(0xFF0F766E); // Deep Teal
  static const Color bundleAccentSoft = Color(0xFFF0FDFA);
  static const Color preOwnedVerified = Color(0xFF1D4ED8); // Verified Royal Blue
  static const Color preOwnedVerifiedSoft = Color(0xFFEFF6FF);
  static const Color hotspotPin = Color(0xFFFFFFFF);
  static const Color hotspotPinBorder = Color(0xFF1B2B48);

  // Spacing Scale
  static const double spaceXxs = 2;
  static const double spaceXs = 4;
  static const double spaceSm = 8;
  static const double spaceMd = 12;
  static const double spaceLg = 16;
  static const double spaceXl = 20;
  static const double spaceXxl = 24;
  static const double sectionGap = 24;

  // Border Radius Scale
  static const double radiusXs = 6;
  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 20;
  static const double radiusPill = 999;

  // Image Aspect Ratios
  static const double productCardAspectRatio = 1.05;
  static const double roomCardAspectRatio = 1.25;
  static const double lookDesignAspectRatio = 4 / 3;
  static const double bundleCardAspectRatio = 16 / 9;
  static const double brandLogoAspectRatio = 1.0;

  // Responsive Breakpoints
  static const double mobileMaxWidth = 600;
  static const double tabletMaxWidth = 1024;

  static int productGridColumnsForWidth(double width) {
    if (width >= tabletMaxWidth) return 4;
    if (width >= mobileMaxWidth) return 3;
    return 2;
  }

  static int roomGridColumnsForWidth(double width) {
    if (width >= tabletMaxWidth) return 4;
    if (width >= mobileMaxWidth) return 3;
    return 2;
  }

  // Adaptive Theme Accessors
  static Color backgroundOf(BuildContext context) =>
      AppColors.isDark(context) ? AppColors.darkBackground : backgroundLight;

  static Color surfaceOf(BuildContext context) =>
      AppColors.isDark(context) ? AppColors.darkSurface : surfaceLight;

  static Color surfaceMutedOf(BuildContext context) =>
      AppColors.isDark(context) ? AppColors.darkSurfaceElevated : surfaceMutedLight;

  static Color borderOf(BuildContext context) =>
      AppColors.isDark(context) ? AppColors.darkBorder : borderLight;

  static Color textPrimaryOf(BuildContext context) =>
      AppColors.isDark(context) ? AppColors.darkTextPrimary : textPrimaryLight;

  static Color textSecondaryOf(BuildContext context) =>
      AppColors.isDark(context) ? AppColors.darkTextSecondary : textSecondaryLight;

  static Color primaryAccentOf(BuildContext context) =>
      AppColors.isDark(context) ? const Color(0xFF93C5FD) : primary;

  static Color priceAccentOf(BuildContext context) =>
      AppColors.isDark(context) ? const Color(0xFFFBBF24) : secondary;

  // Typography Scale
  static TextStyle displaySmall(BuildContext context) => TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w800,
        height: 1.2,
        color: textPrimaryOf(context),
      );

  static TextStyle titleLarge(BuildContext context) => TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        height: 1.25,
        color: textPrimaryOf(context),
      );

  static TextStyle titleMedium(BuildContext context) => TextStyle(
        fontSize: 15.5,
        fontWeight: FontWeight.w800,
        height: 1.3,
        color: textPrimaryOf(context),
      );

  static TextStyle titleSmall(BuildContext context) => TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        height: 1.3,
        color: textPrimaryOf(context),
      );

  static TextStyle bodyLarge(BuildContext context) => TextStyle(
        fontSize: 14.5,
        fontWeight: FontWeight.w500,
        height: 1.45,
        color: textPrimaryOf(context),
      );

  static TextStyle bodyMedium(BuildContext context) => TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        height: 1.4,
        color: textSecondaryOf(context),
      );

  static TextStyle labelLarge(BuildContext context) => TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        height: 1.2,
        color: textPrimaryOf(context),
      );

  static TextStyle priceStyle(BuildContext context, {double fontSize = 15}) =>
      TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w800,
        height: 1.2,
        color: priceAccentOf(context),
      );

  static TextStyle caption(BuildContext context) => TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        height: 1.25,
        color: textSecondaryOf(context),
      );

  // Button Variants
  static ButtonStyle primaryButtonStyle(BuildContext context) =>
      FilledButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(
          horizontal: spaceLg,
          vertical: spaceMd,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
        ),
        textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
      );

  static ButtonStyle secondaryButtonStyle(BuildContext context) =>
      OutlinedButton.styleFrom(
        foregroundColor: primaryAccentOf(context),
        side: BorderSide(color: borderOf(context)),
        padding: const EdgeInsets.symmetric(
          horizontal: spaceLg,
          vertical: spaceMd,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
        ),
        textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
      );

  // Navigation Styles
  static Color navBarBackgroundOf(BuildContext context) => surfaceOf(context);
  static Color navActiveColorOf(BuildContext context) => primaryAccentOf(context);
  static Color navInactiveColorOf(BuildContext context) => textSecondaryOf(context);

  /// Safe bottom scroll clearance accounting for DealOneCurvedNavBar (100dp)
  /// plus device gesture-bar/home-indicator safe area inset.
  static double bottomNavClearance(BuildContext context) {
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    return 112.0 + safeBottom;
  }

  static BoxDecoration cardDecoration(
    BuildContext context, {
    double radius = radiusLg,
  }) {
    return BoxDecoration(
      color: surfaceOf(context),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderOf(context)),
      boxShadow: AppColors.isDark(context)
          ? const []
          : [
              BoxShadow(
                color: primary.withValues(alpha: 0.05),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
    );
  }

  static BoxDecoration featuredCardDecoration(
    BuildContext context, {
    double radius = radiusXl,
  }) {
    return BoxDecoration(
      color: surfaceOf(context),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: primary.withValues(alpha: 0.14)),
      boxShadow: AppColors.isDark(context)
          ? const []
          : [
              BoxShadow(
                color: primary.withValues(alpha: 0.09),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
    );
  }
}
