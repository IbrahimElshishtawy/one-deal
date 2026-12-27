import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:market_space/core/storage/preferences_service.dart';

/// Requests OS push notification permissions (iOS & Android 13+) without
/// prompting repeatedly if the user has already been asked.
class NotificationPermissionService {
  static const String _promptedKey = 'notification_permission_prompted_v1';

  final PreferencesService preferencesService;

  const NotificationPermissionService({required this.preferencesService});

  Future<bool> requestPermissionIfNeeded({bool force = false}) async {
    if (!force) {
      final alreadyPrompted =
          await preferencesService.getBool(_promptedKey) ?? false;
      if (alreadyPrompted) {
        final settings =
            await FirebaseMessaging.instance.getNotificationSettings();
        return settings.authorizationStatus ==
                AuthorizationStatus.authorized ||
            settings.authorizationStatus == AuthorizationStatus.provisional;
      }
    }

    await preferencesService.setBool(_promptedKey, true);
    final settings = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }
}
