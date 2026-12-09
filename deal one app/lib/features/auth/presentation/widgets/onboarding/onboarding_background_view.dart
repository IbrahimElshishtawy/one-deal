import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/auth/domain/entities/onboarding_config.dart';
import 'package:market_space/features/auth/presentation/widgets/onboarding/onboarding_illustration.dart';
import 'package:market_space/features/auth/presentation/widgets/onboarding/onboarding_slide_data.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Full-bleed onboarding background renderer supporting real backend-managed images
/// with configurable fit, alignment, and contrast-safe multi-stop gradient overlay.
/// Falls back cleanly to [OnboardingIllustration] when offline or image fails.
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
      return OnboardingIllustration(slide: fallbackSlide);
    }

    final overlay = slide.resolvedOverlayColor;
    final opacity = slide.overlayOpacity;

    return Stack(
      fit: StackFit.expand,
      children: [
        AppNetworkImage(
          key: Key('onboarding_bg_image_${slide.id}'),
          url: slide.imageUrl,
          fit: slide.resolvedBoxFit,
          alignment: slide.resolvedAlignment,
          errorWidget: OnboardingIllustration(slide: fallbackSlide),
        ),
        // Top subtle scrim for Skip button contrast
        DecoratedBox(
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
      ],
    );
  }
}
