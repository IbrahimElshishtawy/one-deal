import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/welcome/domain/entities/welcome_screen_config.dart';
import 'package:market_space/features/welcome/presentation/widgets/welcome_navigation_helper.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

class WelcomeHeaderWidget extends StatelessWidget {
  final WelcomeComponent component;
  final bool isArabic;

  const WelcomeHeaderWidget({
    super.key,
    required this.component,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = parseHexColor(
      component.styleConfig['backgroundColor'],
      const Color(0xFF0A1628),
    );
    final textColor = parseHexColor(
      component.styleConfig['textColor'],
      Colors.white,
    );
    final accentColor = parseHexColor(
      component.styleConfig['accentColor'],
      const Color(0xFF4285F4),
    );
    final title = component.title(isArabic: isArabic);
    final subtitle = component.subtitle(isArabic: isArabic);
    final cta = component.ctaLabel(isArabic: isArabic);
    final showLogo = component.contentConfig['showLogo'] as bool? ?? true;
    final showSkip = component.contentConfig['showSkip'] as bool? ?? true;
    final logoUrl = component.primaryImageUrl;
    final skipTarget =
        component.contentConfig['skipTarget']?.toString() ??
        component.navigationTarget;

    return Container(
      key: Key('welcome_component_${component.stableKey}'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          if (showLogo && logoUrl != null && logoUrl.isNotEmpty) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: AppNetworkImage(
                imageUrl: logoUrl,
                width: 40,
                height: 40,
                fit: BoxFit.cover,
                errorWidget: Container(
                  width: 40,
                  height: 40,
                  color: accentColor.withValues(alpha: 0.2),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.image_not_supported_outlined,
                    color: textColor.withValues(alpha: 0.7),
                    size: 20,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (title != null && title.isNotEmpty)
                  Text(
                    title,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                if (subtitle != null && subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: textColor.withValues(alpha: 0.78),
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
          if (showSkip &&
              cta != null &&
              cta.isNotEmpty &&
              skipTarget != null &&
              skipTarget.isNotEmpty)
            TextButton(
              onPressed: () => handleWelcomeNavigation(
                context,
                navigationType: component.navigationType,
                navigationTarget: skipTarget,
              ),
              style: TextButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.14),
                foregroundColor: textColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: Text(cta, style: const TextStyle(fontSize: 13)),
            ),
        ],
      ),
    );
  }
}
