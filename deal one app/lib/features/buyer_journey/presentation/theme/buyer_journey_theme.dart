import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_colors.dart';

/// Refined Deal One visual tokens for the Buyer Journey Center.
///
/// Built directly on top of [DealOneTokens] and [AppColors] with dark-first
/// surface hierarchy, subtle 1px borders, and restrained brand accents.
class BuyerJourneyTheme {
  BuyerJourneyTheme._();

  static const Color navyPrimary = DealOneTokens.navy; // #1B2B48
  static const Color navyDeep = DealOneTokens.navyDeep; // #132038
  static const Color copperAmber = DealOneTokens.amber; // #D97706
  static const Color copperWarm = DealOneTokens.amberWarm; // #E08B20

  static bool isDark(BuildContext context) => AppColors.isDark(context);

  static Color canvasBg(BuildContext context) =>
      isDark(context) ? const Color(0xFF0F141E) : DealOneTokens.pageBg;

  static Color surface(BuildContext context) =>
      isDark(context) ? const Color(0xFF171E2C) : DealOneTokens.cardSurface;

  static Color surfaceElevated(BuildContext context) =>
      isDark(context) ? const Color(0xFF1F283A) : DealOneTokens.softTileBg;

  static Color border(BuildContext context) =>
      isDark(context) ? const Color(0xFF2B364B) : DealOneTokens.cardBorder;

  static Color textPrimary(BuildContext context) =>
      isDark(context) ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);

  static Color textSecondary(BuildContext context) =>
      isDark(context) ? const Color(0xFFB4C0D3) : const Color(0xFF475569);

  static Color textMuted(BuildContext context) =>
      isDark(context) ? const Color(0xFF7D8CA6) : const Color(0xFF64748B);

  static Color accentBlue(BuildContext context) =>
      isDark(context) ? const Color(0xFF60A5FA) : DealOneTokens.navy;

  static Color priceColor(BuildContext context) =>
      isDark(context) ? const Color(0xFFFBBF24) : DealOneTokens.amber;

  static BoxDecoration cardDecoration(
    BuildContext context, {
    bool elevated = false,
    Color? borderColor,
    double radius = 16,
  }) {
    return BoxDecoration(
      color: elevated ? surfaceElevated(context) : surface(context),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor ?? border(context), width: 1),
      boxShadow: isDark(context)
          ? const []
          : [
              BoxShadow(
                color: navyPrimary.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
    );
  }
}
