import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/welcome/domain/entities/welcome_screen_config.dart';
import 'package:market_space/features/welcome/presentation/widgets/welcome_navigation_helper.dart';

class WelcomeCtaButtonsWidget extends StatelessWidget {
  final WelcomeComponent component;
  final bool isArabic;

  const WelcomeCtaButtonsWidget({
    super.key,
    required this.component,
    required this.isArabic,
  });

  String? _pickLocalized(Map<String, dynamic> content, String arKey, String enKey) {
    final first = (isArabic ? content[arKey] : content[enKey])?.toString().trim();
    if (first != null && first.isNotEmpty) return first;
    final second = (isArabic ? content[enKey] : content[arKey])?.toString().trim();
    if (second != null && second.isNotEmpty) return second;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final content = component.contentConfig;
    final accentColor = parseHexColor(
      component.styleConfig['accentColor'],
      const Color(0xFF4285F4),
    );
    final title = component.title(isArabic: isArabic);
    final subtitle = component.subtitle(isArabic: isArabic);

    final showRegister = content['showRegister'] as bool? ?? true;
    final showLogin = content['showLogin'] as bool? ?? true;
    final showGuest = content['showGuest'] as bool? ?? true;

    final registerLabel = _pickLocalized(content, 'registerLabelAr', 'registerLabelEn');
    final loginLabel = _pickLocalized(content, 'loginLabelAr', 'loginLabelEn');
    final guestLabel = _pickLocalized(content, 'guestLabelAr', 'guestLabelEn');

    final registerRoute =
        content['registerRoute']?.toString() ?? RouteNames.signUp;
    final loginRoute = content['loginRoute']?.toString() ?? RouteNames.login;
    final guestRoute = content['guestRoute']?.toString() ?? RouteNames.root;

    final hasRegister = showRegister && registerLabel != null;
    final hasLogin = showLogin && loginLabel != null;
    final hasGuest = showGuest && guestLabel != null;

    return Container(
      key: Key('welcome_component_${component.stableKey}'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Text(
              title,
              textAlign: TextAlign.center,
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
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.78),
                fontSize: 13,
              ),
            ),
          ],
          if (hasRegister || hasLogin || hasGuest) const SizedBox(height: 14),
          if (hasRegister)
            ElevatedButton(
              key: const Key('welcome_cta_register'),
              onPressed: () => handleWelcomeNavigation(
                context,
                navigationType: 'route',
                navigationTarget: registerRoute,
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: accentColor,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                registerLabel,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          if (hasLogin) ...[
            if (hasRegister) const SizedBox(height: 10),
            OutlinedButton(
              key: const Key('welcome_cta_login'),
              onPressed: () => handleWelcomeNavigation(
                context,
                navigationType: 'route',
                navigationTarget: loginRoute,
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                loginLabel,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
          if (hasGuest) ...[
            if (hasRegister || hasLogin) const SizedBox(height: 8),
            TextButton(
              key: const Key('welcome_cta_guest'),
              onPressed: () => handleWelcomeNavigation(
                context,
                navigationType: 'route',
                navigationTarget: guestRoute,
              ),
              child: Text(
                guestLabel,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
