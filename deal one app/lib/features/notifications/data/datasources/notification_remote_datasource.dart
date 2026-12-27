import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/network/api_endpoints.dart';

/// Remote data source for FCM device tokens, soft-delete, unread count,
/// and notification preferences. Reuses the existing authenticated Dio ApiClient.
class NotificationRemoteDataSource {
  final ApiClient apiClient;

  const NotificationRemoteDataSource({required this.apiClient});

  Future<void> registerDeviceToken({
    required String token,
    required String platform,
    String? deviceId,
    String? appVersion,
    String locale = 'ar',
  }) async {
    await apiClient.post(
      ApiEndpoints.deviceToken,
      data: {
        'token': token,
        'platform': platform,
        if (deviceId != null && deviceId.isNotEmpty) 'deviceId': deviceId,
        if (appVersion != null && appVersion.isNotEmpty)
          'appVersion': appVersion,
        'locale': locale,
      },
    );
  }

  Future<void> unregisterDeviceToken({required String token}) async {
    await apiClient.delete(
      ApiEndpoints.deviceToken,
      data: {'token': token},
    );
  }

  Future<void> deleteNotification(String notificationId) async {
    await apiClient.delete('${ApiEndpoints.notifications}/$notificationId');
  }

  Future<int> getUnreadCount() async {
    final response = await apiClient.get(
      '${ApiEndpoints.notifications}/unread-count',
    );
    final raw = response.data;
    if (raw is Map) {
      final data = raw['data'] is Map ? raw['data'] as Map : raw;
      return (data['unreadCount'] as num?)?.toInt() ?? 0;
    }
    return 0;
  }

  Future<Map<String, dynamic>> getPreferences() async {
    final response = await apiClient.get(ApiEndpoints.userNotificationPreferences);
    final raw = response.data;
    if (raw is Map) {
      final data = raw['data'] is Map ? raw['data'] as Map : raw;
      return Map<String, dynamic>.from(data);
    }
    return const {};
  }

  Future<Map<String, dynamic>> updatePreferences(
    Map<String, dynamic> patch,
  ) async {
    // Enforce mandatory backend policy client-side as well:
    // security alerts & critical payment alerts cannot be disabled.
    final sanitized = Map<String, dynamic>.from(patch)
      ..remove('securityAlerts')
      ..remove('paymentsUpdates');

    final response = await apiClient.patch(
      ApiEndpoints.userNotificationPreferences,
      data: sanitized,
    );
    final raw = response.data;
    if (raw is Map) {
      final data = raw['data'] is Map ? raw['data'] as Map : raw;
      return Map<String, dynamic>.from(data);
    }
    return sanitized;
  }
}
