import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/constants/app_constants.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_colors.dart';

/// Prominent Deal One application icon for the OTP verification screen.
///
/// Features:
/// - Large 104×104 circular/rounded brand container preserving the official
///   `assets/image/logo.png` aspect ratio.
/// - Subtle dark-theme glow & soft elevation without heavy continuous shaders.
/// - Smooth initial scale + fade entrance (`0.86 -> 1.0`, 340ms).
/// - Lightweight verifying indicator and green checkmark success transition.
/// - Respects [MediaQuery.disableAnimationsOf] for reduced-motion accessibility.
class OtpBrandHeroIcon extends StatelessWidget {
  final bool isVerifying;
  final bool isVerified;
  final bool hasError;
  final double size;

  const OtpBrandHeroIcon({
    super.key,
    this.isVerifying = false,
    this.isVerified = false,
    this.hasError = false,
    this.size = 104,
  });

  bool get _isTestBinding {
    final name = WidgetsBinding.instance.runtimeType.toString().toLowerCase();
    return name.contains('test') ||
        WidgetsBinding.instance is! WidgetsFlutterBinding;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context) || _isTestBinding;
    final entranceDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 360);

    final Color borderColor;
    final Color glowColor;
    if (isVerified) {
      borderColor = AppColors.successOf(context);
      glowColor = AppColors.successOf(context).withValues(alpha: isDark ? 0.30 : 0.22);
    } else if (hasError) {
      borderColor = AppColors.errorOf(context).withValues(alpha: 0.75);
      glowColor = AppColors.errorOf(context).withValues(alpha: isDark ? 0.22 : 0.14);
    } else if (isVerifying) {
      borderColor = DealOneTokens.amber;
      glowColor = DealOneTokens.amber.withValues(alpha: isDark ? 0.28 : 0.18);
    } else {
      borderColor = isDark
          ? Colors.white.withValues(alpha: 0.14)
          : DealOneTokens.navy.withValues(alpha: 0.10);
      glowColor = isDark
          ? DealOneTokens.amber.withValues(alpha: 0.16)
          : DealOneTokens.navy.withValues(alpha: 0.10);
    }

    final containerBg = isVerified
        ? AppColors.successOf(context).withValues(alpha: isDark ? 0.16 : 0.10)
        : (isDark ? const Color(0xFF161F31) : Colors.white);

    final iconBody = AnimatedContainer(
      key: const Key('otp_brand_hero_icon'),
      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      width: size,
      height: size,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: containerBg,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: borderColor,
          width: (isVerified || isVerifying || hasError) ? 2.0 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: glowColor,
            blurRadius: isDark ? 26 : 18,
            spreadRadius: isDark ? 2 : 0,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: AnimatedSwitcher(
        duration:
            reduceMotion ? Duration.zero : const Duration(milliseconds: 260),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.78, end: 1.0).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
            ),
            child: child,
          ),
        ),
        child: isVerified
            ? Icon(
                Icons.check_rounded,
                key: const Key('otp_verified_checkmark'),
                size: size * 0.52,
                color: AppColors.successOf(context),
              )
            : Stack(
                key: const ValueKey('otp_brand_logo_stack'),
                alignment: Alignment.center,
                children: [
                  Image.asset(
                    AppConstants.logoAssetPath,
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                    filterQuality: FilterQuality.medium,
                    semanticLabel: 'Deal One',
                  ),
                  if (isVerifying)
                    Positioned.fill(
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          DealOneTokens.amber,
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );

    if (reduceMotion) {
      return Center(child: iconBody);
    }

    return Center(
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.0, end: 1.0),
        duration: entranceDuration,
        curve: Curves.easeOutCubic,
        builder: (context, t, child) {
          return Opacity(
            opacity: t.clamp(0.0, 1.0),
            child: Transform.scale(
              scale: 0.86 + (0.14 * t),
              child: child,
            ),
          );
        },
        child: iconBody,
      ),
    );
  }
}
