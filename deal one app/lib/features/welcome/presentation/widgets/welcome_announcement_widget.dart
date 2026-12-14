import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/welcome/domain/entities/welcome_screen_config.dart';
import 'package:market_space/features/welcome/presentation/widgets/welcome_navigation_helper.dart';

class WelcomeAnnouncementWidget extends StatefulWidget {
  final WelcomeComponent component;
  final bool isArabic;

  const WelcomeAnnouncementWidget({
    super.key,
    required this.component,
    required this.isArabic,
  });

  @override
  State<WelcomeAnnouncementWidget> createState() =>
      _WelcomeAnnouncementWidgetState();
}

class _WelcomeAnnouncementWidgetState extends State<WelcomeAnnouncementWidget> {
  bool _dismissed = false;

  @override
  Widget build(BuildContext context) {
    if (_dismissed) return const SizedBox.shrink();

    final c = widget.component;
    final bgColor = parseHexColor(
      c.styleConfig['backgroundColor'],
      const Color(0xFF132744),
    );
    final textColor = parseHexColor(
      c.styleConfig['textColor'],
      const Color(0xFFE2ECFF),
    );
    final accentColor = parseHexColor(
      c.styleConfig['accentColor'],
      const Color(0xFF38BDF8),
    );
    final dismissible = c.contentConfig['dismissible'] as bool? ?? false;
    final title = c.title(isArabic: widget.isArabic);
    final subtitle = c.subtitle(isArabic: widget.isArabic);

    return InkWell(
      key: Key('welcome_component_${c.stableKey}'),
      borderRadius: BorderRadius.circular(14),
      onTap: c.navigationTarget != null
          ? () => handleWelcomeNavigation(
                context,
                navigationType: c.navigationType,
                navigationTarget: c.navigationTarget,
              )
          : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accentColor.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Icon(Icons.campaign_rounded, color: accentColor, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title != null)
                    Text(
                      title,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: textColor.withValues(alpha: 0.85),
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
            if (dismissible)
              IconButton(
                icon: Icon(Icons.close, size: 18, color: textColor),
                onPressed: () => setState(() => _dismissed = true),
              ),
          ],
        ),
      ),
    );
  }
}
