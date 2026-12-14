import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/welcome/domain/entities/welcome_screen_config.dart';
import 'package:market_space/features/welcome/presentation/widgets/welcome_navigation_helper.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

class WelcomeCustomSectionWidget extends StatelessWidget {
  final WelcomeComponent component;
  final bool isArabic;

  const WelcomeCustomSectionWidget({
    super.key,
    required this.component,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = parseHexColor(
      component.styleConfig['backgroundColor'],
      const Color(0xFF16243B),
    );
    final textColor = parseHexColor(
      component.styleConfig['textColor'],
      Colors.white,
    );
    final title = component.title(isArabic: isArabic);
    final subtitle = component.subtitle(isArabic: isArabic);
    final body = component.body(isArabic: isArabic);
    final cta = component.ctaLabel(isArabic: isArabic);
    final img = component.primaryImageUrl;

    return Container(
      key: Key('welcome_component_${component.stableKey}'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (img != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AppNetworkImage(
                imageUrl: img,
                height: 140,
                width: double.infinity,
                fit: BoxFit.cover,
                errorWidget: Container(height: 140, color: Colors.white10),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (title != null)
            Text(
              title,
              style: TextStyle(
                color: textColor,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                color: textColor.withValues(alpha: 0.82),
                fontSize: 13,
              ),
            ),
          ],
          if (body != null) ...[
            const SizedBox(height: 8),
            Text(
              body,
              style: TextStyle(
                color: textColor.withValues(alpha: 0.78),
                fontSize: 12.5,
                height: 1.5,
              ),
            ),
          ],
          if (cta != null) ...[
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => handleWelcomeNavigation(
                context,
                navigationType: component.navigationType,
                navigationTarget: component.navigationTarget,
              ),
              child: Text(cta),
            ),
          ],
        ],
      ),
    );
  }
}
