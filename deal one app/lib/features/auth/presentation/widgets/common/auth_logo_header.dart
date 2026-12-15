import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/design_system/deal_one_logo.dart';
import 'package:market_space/features/auth/presentation/theme/auth_design_tokens.dart';

/// Displays the official Deal One emblem (`assets/image/logo.png`) cleanly
/// above the heading without any white card or rectangular box, paired with
/// Hero transition continuity and a subtle entrance animation.
class AuthLogoHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final double logoSize;
  final bool showLogo;

  const AuthLogoHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.logoSize = AuthDesignTokens.logoSize,
    this.showLogo = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showLogo) ...[
          Hero(
            tag: 'deal_one_auth_logo',
            flightShuttleBuilder:
                (
                  flightContext,
                  animation,
                  flightDirection,
                  fromHeroContext,
                  toHeroContext,
                ) {
                  return ScaleTransition(
                    scale: Tween<double>(begin: 0.94, end: 1.0).animate(
                      CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutCubic,
                      ),
                    ),
                    child: toHeroContext.widget,
                  );
                },
            child: Material(
              type: MaterialType.transparency,
              child: DealOneLogo(height: logoSize, showDarkModeGlow: false),
            ),
          ),
          const SizedBox(height: AuthDesignTokens.spaceSm),
        ],
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeOutCubic,
          builder: (context, value, child) {
            return Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, (1 - value) * 8),
                child: child,
              ),
            );
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: AuthDesignTokens.headingFontSize,
                  fontWeight: FontWeight.w800,
                  color: AuthDesignTokens.headingOf(context),
                  height: 1.3,
                ),
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  subtitle!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: AuthDesignTokens.subtitleFontSize,
                    fontWeight: FontWeight.w400,
                    color: AuthDesignTokens.mutedOf(context),
                    height: 1.5,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
