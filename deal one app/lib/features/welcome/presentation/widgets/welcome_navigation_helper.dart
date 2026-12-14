import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:market_space/core/routing/route_names.dart';

Color parseHexColor(dynamic raw, Color fallback) {
  if (raw is! String || raw.trim().isEmpty) return fallback;
  final cleaned = raw.trim().replaceFirst('#', '');
  if (cleaned.length == 6) {
    final value = int.tryParse('FF$cleaned', radix: 16);
    if (value != null) return Color(value);
  } else if (cleaned.length == 8) {
    final value = int.tryParse(cleaned, radix: 16);
    if (value != null) return Color(value);
  }
  return fallback;
}

Future<void> handleWelcomeNavigation(
  BuildContext context, {
  required String navigationType,
  required String? navigationTarget,
}) async {
  final target = navigationTarget?.trim();
  if (target == null || target.isEmpty || navigationType == 'none') return;

  switch (navigationType) {
    case 'route':
      if (target.startsWith('/') && context.mounted) {
        context.go(target);
      }
      return;
    case 'action':
      if (!context.mounted) return;
      switch (target) {
        case 'login':
          context.go(RouteNames.login);
          return;
        case 'register':
        case 'sign_up':
          context.go(RouteNames.signUp);
          return;
        case 'guest':
        case 'skip':
          context.go(RouteNames.root);
          return;
        default:
          return;
      }
    case 'url':
      final uri = Uri.tryParse(target);
      if (uri != null && uri.scheme == 'https') {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
      return;
    default:
      return;
  }
}
