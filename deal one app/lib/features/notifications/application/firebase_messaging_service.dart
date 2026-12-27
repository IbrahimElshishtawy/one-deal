import 'dart:async';
import 'dart:collection';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:market_space/core/logging/app_logger.dart';
import 'package:market_space/features/notifications/application/notification_navigation_service.dart';
import 'package:market_space/features/notifications/application/notification_permission_service.dart';
import 'package:market_space/features/notifications/data/datasources/notification_remote_datasource.dart';

/// Top-level background FCM handler.
/// Runs in a separate background isolate — NEVER perform UI navigation here.
@pragma('vm:entry-point')
Future<void> dealOneFirebaseBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {
    // Gracefully ignore when Firebase native config files are not yet present.
  }
}

/// Manages Firebase Cloud Messaging initialization, Android channels,
/// foreground/background/terminated message lifecycle, and authenticated
/// FCM device token synchronization.
class FirebaseMessagingService {
  static const String transactionalChannelId = 'dealone_transactional_high';
  static const String standardChannelId = 'dealone_standard';

  final NotificationRemoteDataSource remoteDataSource;
  final NotificationPermissionService permissionService;
  final NotificationNavigationService navigationService;
  final AppLogger logger;
  final bool Function() isAuthenticated;
  final void Function(String route)? onNavigate;
  final void Function()? onForegroundNotification;

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final Queue<String> _recentMessageIds = Queue<String>();
  static const int _maxDedupIds = 100;

  bool _initialized = false;
  bool _firebaseAvailable = false;
  String? _lastRegisteredToken;
  StreamSubscription<RemoteMessage>? _onMessageSub;
  StreamSubscription<RemoteMessage>? _onOpenedAppSub;
  StreamSubscription<String>? _onTokenRefreshSub;

  FirebaseMessagingService({
    required this.remoteDataSource,
    required this.permissionService,
    required this.navigationService,
    required this.logger,
    required this.isAuthenticated,
    this.onNavigate,
    this.onForegroundNotification,
  });

  bool get isFirebaseAvailable => _firebaseAvailable;
  String? get lastRegisteredToken => _lastRegisteredToken;

  /// Safely initializes Firebase, local notification channels, and listeners.
  /// Never crashes the app if `google-services.json` or `GoogleService-Info.plist`
  /// is not yet configured in local development.
  Future<bool> initialize() async {
    if (_initialized) return _firebaseAvailable;
    _initialized = true;

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _firebaseAvailable = true;
    } catch (e) {
      _firebaseAvailable = false;
      logger.warning(
        'Firebase not initialized (missing native config?): $e',
      );
      return false;
    }

    FirebaseMessaging.onBackgroundMessage(dealOneFirebaseBackgroundHandler);

    await _initLocalNotifications();

    if (!kIsWeb && Platform.isIOS) {
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
    }

    _onMessageSub = FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    _onOpenedAppSub =
        FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);
    _onTokenRefreshSub =
        FirebaseMessaging.instance.onTokenRefresh.listen(_handleTokenRefresh);

    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      _handleNotificationTap(initialMessage);
    }

    if (isAuthenticated()) {
      await syncTokenForAuthenticatedUser();
    }

    return true;
  }

  Future<void> _initLocalNotifications() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings();
    await _localNotifications.initialize(
      settings: const InitializationSettings(
        android: androidInit,
        iOS: iosInit,
      ),
    );

    if (!kIsWeb && Platform.isAndroid) {
      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          transactionalChannelId,
          'إشعارات المعاملات والأمان',
          description: 'إشعارات الطلبات والمدفوعات وأمان الحساب',
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
        ),
      );
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          standardChannelId,
          'الإشعارات العامة',
          description: 'إشعارات المحادثات والعروض والتحديثات',
          importance: Importance.defaultImportance,
        ),
      );
    }
  }

  /// Deduplicates incoming notification IDs to prevent duplicate alerts/navigation.
  bool isDuplicateMessage(String? id) {
    if (id == null || id.isEmpty) return false;
    if (_recentMessageIds.contains(id)) return true;
    _recentMessageIds.addLast(id);
    while (_recentMessageIds.length > _maxDedupIds) {
      _recentMessageIds.removeFirst();
    }
    return false;
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    final dedupId =
        message.data['notificationId']?.toString() ?? message.messageId;
    if (isDuplicateMessage(dedupId)) return;

    onForegroundNotification?.call();

    final notification = message.notification;
    if (notification == null) return;

    final isHighPriority =
        message.data['priority'] == 'CRITICAL' ||
        message.data['priority'] == 'HIGH' ||
        message.data['category'] == 'SECURITY' ||
        message.data['category'] == 'TRANSACTIONAL';

    final channelId =
        isHighPriority ? transactionalChannelId : standardChannelId;

    await _localNotifications.show(
      id: (dedupId ?? DateTime.now().millisecondsSinceEpoch.toString())
          .hashCode,
      title: notification.title ?? 'Deal One',
      body: notification.body ?? '',
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          isHighPriority ? 'إشعارات المعاملات والأمان' : 'الإشعارات العامة',
          importance: isHighPriority ? Importance.high : Importance.defaultImportance,
          priority: isHighPriority ? Priority.high : Priority.defaultPriority,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }

  void _handleNotificationTap(RemoteMessage message) {
    final route = navigationService.resolveRoute(
      message.data,
      isAuthenticated: isAuthenticated(),
    );
    if (route != null) {
      onNavigate?.call(route);
    }
  }

  Future<void> _handleTokenRefresh(String newToken) async {
    // Security: NEVER register a refreshed token when logged out.
    if (!isAuthenticated()) {
      _lastRegisteredToken = null;
      return;
    }
    await registerTokenWithBackend(newToken);
  }

  /// Acquires FCM token and registers it for the currently authenticated user.
  Future<void> syncTokenForAuthenticatedUser({
    String? deviceId,
    String? appVersion,
    String locale = 'ar',
  }) async {
    if (!_firebaseAvailable || !isAuthenticated()) return;
    try {
      await permissionService.requestPermissionIfNeeded();
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) return;
      await registerTokenWithBackend(
        token,
        deviceId: deviceId,
        appVersion: appVersion,
        locale: locale,
      );
    } catch (e) {
      logger.warning('FCM token sync failed (non-blocking): $e');
    }
  }

  Future<void> registerTokenWithBackend(
    String token, {
    String? deviceId,
    String? appVersion,
    String locale = 'ar',
  }) async {
    if (!isAuthenticated()) return;
    final platform = (!kIsWeb && Platform.isIOS) ? 'ios' : 'android';
    try {
      await remoteDataSource.registerDeviceToken(
        token: token,
        platform: platform,
        deviceId: deviceId,
        appVersion: appVersion,
        locale: locale,
      );
      _lastRegisteredToken = token;
    } catch (e) {
      logger.warning('Backend device token registration failed: $e');
    }
  }

  /// Revokes the active FCM token on logout so the previous user stops receiving pushes.
  Future<void> clearTokenOnLogout() async {
    final tokenToRevoke = _lastRegisteredToken ??
        (_firebaseAvailable
            ? await FirebaseMessaging.instance.getToken().catchError((_) => null)
            : null);
    _lastRegisteredToken = null;

    if (tokenToRevoke == null || tokenToRevoke.isEmpty) return;
    try {
      await remoteDataSource.unregisterDeviceToken(token: tokenToRevoke);
    } catch (e) {
      logger.warning('Backend device token revocation failed (non-blocking): $e');
    }
  }

  Future<void> dispose() async {
    await _onMessageSub?.cancel();
    await _onOpenedAppSub?.cancel();
    await _onTokenRefreshSub?.cancel();
  }
}
