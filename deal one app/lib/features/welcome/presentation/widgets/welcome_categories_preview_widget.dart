import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/welcome/domain/entities/welcome_screen_config.dart';
import 'package:market_space/features/welcome/presentation/widgets/welcome_navigation_helper.dart';

class WelcomeCategoriesPreviewWidget extends StatelessWidget {
  final WelcomeComponent component;
  final bool isArabic;

  const WelcomeCategoriesPreviewWidget({
    super.key,
    required this.component,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final title = component.title(isArabic: isArabic);
    final subtitle = component.subtitle(isArabic: isArabic);
    final rawItems = component.contentConfig['items'];
    final items = rawItems is List
        ? rawItems.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList()
        : const <Map<String, dynamic>>[];

    return Container(
      key: Key('welcome_component_${component.stableKey}'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.72),
                fontSize: 12.5,
              ),
            ),
          ],
          if (items.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: items.map((item) {
                final label = (isArabic ? item['labelAr'] : item['labelEn'])
                        ?.toString() ??
                    item['slug']?.toString() ??
                    '';
                final route = item['route']?.toString() ?? '/';
                return ActionChip(
                  label: Text(
                    label,
                    style: const TextStyle(color: Colors.white, fontSize: 12.5),
                  ),
                  backgroundColor: Colors.white.withValues(alpha: 0.12),
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                  onPressed: () => handleWelcomeNavigation(
                    context,
                    navigationType: 'route',
                    navigationTarget: route,
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}
