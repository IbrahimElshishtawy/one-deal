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
    final title = component.title(isArabic: isArabic) ?? 'Deal One';
    final subtitle = component.subtitle(isArabic: isArabic);
    final cta = component.ctaLabel(isArabic: isArabic);
    final showLogo = component.contentConfig['showLogo'] as bool? ?? true;
    final showSkip = component.contentConfig['showSkip'] as bool? ?? true;
    final logoUrl = component.primaryImageUrl;

    return Container(
      key: Key('welcome_component_${component.stableKey}'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          if (showLogo)
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: logoUrl != null
                  ? AppNetworkImage(
                      imageUrl: logoUrl,
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                      errorWidget: _FallbackLogo(accentColor: accentColor),
                    )
                  : _FallbackLogo(accentColor: accentColor),
            ),
          if (showLogo) const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (subtitle != null)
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
          if (showSkip && cta != null)
            TextButton(
              onPressed: () => handleWelcomeNavigation(
                context,
                navigationType: component.navigationType,
                navigationTarget:
                    component.contentConfig['skipTarget']?.toString() ??
                        component.navigationTarget ??
                        '/',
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

class _FallbackLogo extends StatelessWidget {
  final Color accentColor;
  const _FallbackLogo({required this.accentColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      color: accentColor,
      alignment: Alignment.center,
      child: const Text(
        'D1',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: 16,
        ),
      ),
    );
  }
}
