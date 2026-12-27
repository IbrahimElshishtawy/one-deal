import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/notifications/application/firebase_messaging_service.dart';
import 'package:market_space/features/notifications/application/notification_navigation_service.dart';
import 'package:market_space/features/notifications/application/notification_permission_service.dart';
import 'package:market_space/features/notifications/data/datasources/notification_remote_datasource.dart';
import 'package:market_space/features/notifications/presentation/providers/user_notifications_providers.dart';

final notificationRemoteDataSourceProvider =
    Provider<NotificationRemoteDataSource>((ref) {
      final apiClient = ref.watch(apiClientProvider);
      return NotificationRemoteDataSource(apiClient: apiClient);
    });

final notificationNavigationServiceProvider =
    Provider<NotificationNavigationService>((ref) {
      return NotificationNavigationService();
    });

final notificationPermissionServiceProvider =
    Provider<NotificationPermissionService>((ref) {
      final prefs = ref.watch(preferencesServiceProvider);
      return NotificationPermissionService(preferencesService: prefs);
    });

final firebaseMessagingServiceProvider = Provider<FirebaseMessagingService>((
  ref,
) {
  final service = FirebaseMessagingService(
    remoteDataSource: ref.watch(notificationRemoteDataSourceProvider),
    permissionService: ref.watch(notificationPermissionServiceProvider),
    navigationService: ref.watch(notificationNavigationServiceProvider),
    logger: ref.watch(appLoggerProvider),
    isAuthenticated: () => ref.read(sessionProvider).isAuthenticated,
    onForegroundNotification: () {
      ref.read(userNotificationsProvider.notifier).loadInitial();
    },
  );
  ref.onDispose(() {
    service.dispose();
  });
  return service;
});
