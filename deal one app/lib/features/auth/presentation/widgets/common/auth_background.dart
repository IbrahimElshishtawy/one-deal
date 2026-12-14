import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/auth/presentation/theme/auth_design_tokens.dart';

/// Full-screen subtle brand watermark background for authentication screens.
///
/// Renders the official transparent Deal One logo (`assets/image/logo.png`)
/// without any enclosing frame or card, preserving its original aspect ratio
/// (`BoxFit.contain`) with a low-contrast treatment so all foreground form
/// controls remain crisp and legible in both Light and Dark themes.
class AuthBackground extends StatelessWidget {
  final Widget child;

  const AuthBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = AuthDesignTokens.isDark(context);
    final baseColor = AuthDesignTokens.backgroundOf(context);

    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: baseColor),
        Positioned.fill(
          child: IgnorePointer(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final shortestSide = constraints.biggest.shortestSide;
                final watermarkSize = (shortestSide * 0.88).clamp(240.0, 520.0);

                return Center(
                  child: Opacity(
                    opacity: isDark ? 0.07 : 0.055,
                    child: SizedBox(
                      width: watermarkSize,
                      height: watermarkSize,
                      child: Image.asset(
                        AuthDesignTokens.logoAssetPath,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.medium,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    baseColor.withValues(alpha: isDark ? 0.25 : 0.35),
                    baseColor.withValues(alpha: 0.0),
                    baseColor.withValues(alpha: isDark ? 0.30 : 0.40),
                  ],
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
