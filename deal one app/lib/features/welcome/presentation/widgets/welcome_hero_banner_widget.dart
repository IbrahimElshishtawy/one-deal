import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/welcome/domain/entities/welcome_screen_config.dart';
import 'package:market_space/features/welcome/presentation/widgets/welcome_navigation_helper.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

class WelcomeHeroBannerWidget extends StatelessWidget {
  final WelcomeComponent component;
  final bool isArabic;

  const WelcomeHeroBannerWidget({
    super.key,
    required this.component,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = parseHexColor(
      component.styleConfig['backgroundColor'],
      const Color(0xFF0B1B34),
    );
    final textColor = parseHexColor(
      component.styleConfig['textColor'],
      Colors.white,
    );
    final accentColor = parseHexColor(
      component.styleConfig['accentColor'],
      const Color(0xFF4285F4),
    );
    final overlayColor = parseHexColor(
      component.styleConfig['overlayColor'],
      bgColor,
    );
    final overlayOpacity =
        (component.styleConfig['overlayOpacity'] as num?)?.toDouble() ?? 0.55;
    final radius =
        (component.styleConfig['borderRadius'] as num?)?.toDouble() ?? 20;
    final height =
        (component.contentConfig['height'] as num?)?.toDouble() ?? 220;

    final title = component.title(isArabic: isArabic);
    final subtitle = component.subtitle(isArabic: isArabic);
    final cta = component.ctaLabel(isArabic: isArabic);
    final imageUrl = component.primaryImageUrl;

    return ClipRRect(
      key: Key('welcome_component_${component.stableKey}'),
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        constraints: BoxConstraints(minHeight: height),
        color: bgColor,
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            if (imageUrl != null)
              Positioned.fill(
                child: AppNetworkImage(
                  imageUrl: imageUrl,
                  variantSize: ImageVariantSize.largeDetails,
                  fit: BoxFit.cover,
                  backgroundColor: bgColor,
                  fadeInDuration: const Duration(milliseconds: 260),
                  gaplessPlayback: true,
                  errorWidget: Container(color: bgColor),
                ),
              ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      overlayColor.withValues(alpha: overlayOpacity * 0.6),
                      overlayColor.withValues(alpha: overlayOpacity.clamp(0.3, 0.92)),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (title != null)
                    Text(
                      title,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        height: 1.3,
                      ),
                    ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: textColor.withValues(alpha: 0.9),
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                  ],
                  if (cta != null) ...[
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => handleWelcomeNavigation(
                        context,
                        navigationType: component.navigationType,
                        navigationTarget: component.navigationTarget,
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accentColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        cta,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
