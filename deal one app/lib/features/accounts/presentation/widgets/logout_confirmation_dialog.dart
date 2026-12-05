import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';

/// Blurred-backdrop Logout Confirmation Dialog matching `Logout Confirmation.png`.
class LogoutConfirmationDialog extends StatelessWidget {
  const LogoutConfirmationDialog({super.key});

  static Future<bool?> show(BuildContext context) {
    final textDirection = Directionality.of(context);
    return showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: const Color(0xFF0F172A).withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (ctx, _, _) => Directionality(
        textDirection: textDirection,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
          child: const Center(child: LogoutConfirmationDialog()),
        ),
      ),
      transitionBuilder: (_, anim, _, child) {
        final curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = AppColors.isDark(context);

    return Material(
      color: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.xxl,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          decoration: BoxDecoration(
            color: DealOneTokens.cardSurfaceOf(context),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: DealOneTokens.cardBorderOf(context)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.48 : 0.16),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Concentric Soft Red Logout Badge
              Center(
                child: Container(
                  width: 74,
                  height: 74,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: DealOneTokens.dangerRed.withValues(alpha: 0.10),
                  ),
                  child: Center(
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: DealOneTokens.dangerRed.withValues(alpha: 0.14),
                      ),
                      child: const Icon(
                        Icons.logout_rounded,
                        color: DealOneTokens.dangerRed,
                        size: 26,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Title
              Text(
                isArabic ? 'تسجيل الخروج' : 'Sign Out',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: DealOneTokens.textPrimaryOf(context),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),

              // Subtitle
              Text(
                isArabic
                    ? 'هل أنت متأكد من أنك تريد تسجيل الخروج من حسابك في Deal One؟'
                    : 'Are you sure you want to sign out of your Deal One account?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.5,
                  color: DealOneTokens.textSecondaryOf(context),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Destructive Primary CTA
              ElevatedButton.icon(
                key: const Key('logout_confirm_yes_btn'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: DealOneTokens.dangerRed,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadii.md,
                  ),
                ),
                onPressed: () => Navigator.of(context).pop(true),
                icon: const Icon(Icons.logout_rounded, size: 19),
                label: Text(
                  isArabic ? 'نعم، تسجيل الخروج' : 'Yes, Sign Out',
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),

              // Secondary Cancel CTA
              TextButton(
                key: const Key('logout_confirm_cancel_btn'),
                style: TextButton.styleFrom(
                  backgroundColor: DealOneTokens.softTileBgOf(context),
                  foregroundColor: DealOneTokens.textPrimaryOf(context),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadii.md,
                  ),
                ),
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(
                  isArabic ? 'إلغاء والعودة' : 'Cancel & Go Back',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Security Footer
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 14,
                    color: DealOneTokens.textSecondaryOf(context),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      isArabic
                          ? 'بياناتك وعقودك الاستثمارية محفوظة بأمان'
                          : 'Your data and contracts remain securely saved',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: DealOneTokens.textSecondaryOf(context),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
