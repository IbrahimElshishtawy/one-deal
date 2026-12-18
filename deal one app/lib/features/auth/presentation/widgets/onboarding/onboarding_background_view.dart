import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/design_system/loading/deal_one_shimmer.dart';
import 'package:market_space/features/auth/domain/entities/onboarding_config.dart';
import 'package:market_space/features/auth/presentation/theme/auth_design_tokens.dart';
import 'package:market_space/features/auth/presentation/widgets/onboarding/onboarding_slide_data.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Full-bleed onboarding background renderer supporting real backend-managed images
/// with configurable fit, alignment, and contrast-safe multi-stop gradient overlay.
///
/// Wrapped in [RepaintBoundary] to eliminate swipe jank, and falls back cleanly
/// to the official Deal One app logo ([AuthDesignTokens.logoAssetPath]) whenever
/// an image is unavailable or fails to load.
class OnboardingBackgroundView extends StatelessWidget {
  final RemoteOnboardingSlide? remoteSlide;
  final OnboardingSlideData fallbackSlide;

  const OnboardingBackgroundView({
    super.key,
    required this.remoteSlide,
    required this.fallbackSlide,
  });

  @override
  Widget build(BuildContext context) {
    final slide = remoteSlide;
    if (slide == null || slide.imageUrl.trim().isEmpty) {
      return const RepaintBoundary(child: _OnboardingBrandLogoFallback());
    }

    final overlay = slide.resolvedOverlayColor;
    final opacity = slide.overlayOpacity;

    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          AppNetworkImage(
            key: Key('onboarding_bg_image_${slide.id}'),
            imageUrl: slide.imageUrl,
            variantSize: ImageVariantSize.largeDetails,
            fit: slide.resolvedBoxFit,
            alignment: slide.resolvedAlignment,
            fadeInDuration: const Duration(milliseconds: 280),
            gaplessPlayback: true,
            backgroundColor: AuthDesignTokens.onboardingScrimDark,
            placeholder: const _OnboardingBrandLogoFallback(isLoading: true),
            errorWidget: const _OnboardingBrandLogoFallback(),
          ),
          // Top & bottom contrast-safe gradient scrim
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.25, 0.55, 1.0],
                  colors: [
                    overlay.withValues(alpha: (opacity * 0.55).clamp(0.15, 0.55)),
                    overlay.withValues(alpha: (opacity * 0.20).clamp(0.05, 0.30)),
                    overlay.withValues(alpha: (opacity * 0.85).clamp(0.35, 0.85)),
                    overlay.withValues(alpha: (opacity + 0.35).clamp(0.70, 0.96)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Branded fallback displaying the official Deal One app icon/logo cleanly
/// over a refined dark navy gradient when onboarding images fail to load.
class _OnboardingBrandLogoFallback extends StatelessWidget {
  final bool isLoading;

  const _OnboardingBrandLogoFallback({this.isLoading = false});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      key: const Key('onboarding_logo_fallback'),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AuthDesignTokens.onboardingSkyDarkTop,
            AuthDesignTokens.navyPrimary,
            AuthDesignTokens.onboardingScrimDark,
          ],
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 110),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 148,
                height: 148,
                child: Image.asset(
                  AuthDesignTokens.logoAssetPath,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                  gaplessPlayback: true,
                ),
              ),
              if (isLoading) ...[
                const SizedBox(height: 18),
                DealOneShimmer(
                  baseColor: Colors.white.withValues(alpha: 0.14),
                  highlightColor: Colors.white.withValues(alpha: 0.36),
                  child: const DealOneShimmerBox(
                    width: 84,
                    height: 4,
                    borderRadius: BorderRadius.all(Radius.circular(999)),
                    color: Color(0x33FFFFFF),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
