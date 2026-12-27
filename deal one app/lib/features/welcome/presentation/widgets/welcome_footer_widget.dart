import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/welcome/domain/entities/welcome_screen_config.dart';
import 'package:market_space/features/welcome/presentation/widgets/welcome_navigation_helper.dart';

class WelcomeFooterWidget extends StatelessWidget {
  final WelcomeComponent component;
  final bool isArabic;

  const WelcomeFooterWidget({
    super.key,
    required this.component,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final content = component.contentConfig;
    final textColor = parseHexColor(
      component.styleConfig['textColor'],
      const Color(0xFF94A3B8),
    );
    final primaryCopyright =
        (isArabic ? content['copyrightAr'] : content['copyrightEn'])
            ?.toString()
            .trim();
    final secondaryCopyright =
        (isArabic ? content['copyrightEn'] : content['copyrightAr'])
            ?.toString()
            .trim();
    final copyright = (primaryCopyright != null && primaryCopyright.isNotEmpty)
        ? primaryCopyright
        : (secondaryCopyright != null && secondaryCopyright.isNotEmpty)
            ? secondaryCopyright
            : null;
    final email = content['contactEmail']?.toString().trim();
    final phone = content['contactPhone']?.toString().trim();
    final rawLegal = content['legalLinks'];
    final legalLinks = rawLegal is List
        ? rawLegal
            .whereType<Map>()
            .map((m) => Map<String, dynamic>.from(m))
            .where((link) {
              final label =
                  (isArabic ? link['labelAr'] : link['labelEn'])?.toString().trim();
              return label != null && label.isNotEmpty;
            })
            .toList()
        : const <Map<String, dynamic>>[];

    final hasContact =
        (email != null && email.isNotEmpty) || (phone != null && phone.isNotEmpty);
    if (legalLinks.isEmpty && !hasContact && copyright == null) {
      return const SizedBox.shrink();
    }

    return Container(
      key: Key('welcome_component_${component.stableKey}'),
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
        ),
      ),
      child: Column(
        children: [
          if (legalLinks.isNotEmpty)
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 16,
              children: legalLinks.map((link) {
                final label = (isArabic ? link['labelAr'] : link['labelEn'])!
                    .toString()
                    .trim();
                final route = link['route']?.toString();
                return InkWell(
                  onTap: route != null && route.isNotEmpty
                      ? () => handleWelcomeNavigation(
                            context,
                            navigationType: 'route',
                            navigationTarget: route,
                          )
                      : null,
                  child: Text(
                    label,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 12,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                );
              }).toList(),
            ),
          if (hasContact) ...[
            const SizedBox(height: 8),
            Text(
              [
                if (email != null && email.isNotEmpty) email,
                if (phone != null && phone.isNotEmpty) phone,
              ].join(' · '),
              style: TextStyle(color: textColor, fontSize: 11.5),
            ),
          ],
          if (copyright != null) ...[
            const SizedBox(height: 6),
            Text(
              copyright,
              textAlign: TextAlign.center,
              style: TextStyle(color: textColor, fontSize: 11.5),
            ),
          ],
        ],
      ),
    );
  }
}
