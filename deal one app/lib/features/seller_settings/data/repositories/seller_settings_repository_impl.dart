import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/network/api_endpoints.dart';
import 'package:market_space/features/seller_settings/domain/entities/seller_settings_entities.dart';
import 'package:market_space/features/seller_settings/domain/repositories/seller_settings_repository.dart';

class SellerSettingsRepositoryImpl implements SellerSettingsRepository {
  final ApiClient apiClient;

  const SellerSettingsRepositoryImpl({required this.apiClient});

  Map<String, dynamic> _unwrapMap(dynamic raw) {
    if (raw is Map) {
      final inner = raw['data'] is Map ? raw['data'] as Map : raw;
      return Map<String, dynamic>.from(inner);
    }
    return const {};
  }

  List<dynamic> _unwrapList(dynamic raw) {
    if (raw is List) return raw;
    if (raw is Map) {
      if (raw['data'] is List) return raw['data'] as List;
      if (raw['sessions'] is List) return raw['sessions'] as List;
    }
    return const [];
  }

  @override
  Future<BusinessProfileEntity> getBusinessProfile() async {
    final res = await apiClient.get(ApiEndpoints.sellerSettingsBusinessProfile);
    return BusinessProfileEntity.fromJson(_unwrapMap(res.data));
  }

  @override
  Future<BusinessProfileEntity> updateBusinessProfile(
    Map<String, dynamic> payload,
  ) async {
    final res = await apiClient.put(
      ApiEndpoints.sellerSettingsBusinessProfile,
      data: payload,
    );
    return BusinessProfileEntity.fromJson(_unwrapMap(res.data));
  }

  @override
  Future<void> updateCategorySettings(
    String categorySlug,
    Map<String, dynamic> settings,
  ) async {
    await apiClient.patch(
      ApiEndpoints.sellerSettingsCategorySettings,
      data: {
        'categorySlug': categorySlug,
        'settings': settings,
      },
    );
  }

  @override
  Future<NotificationPreferencesEntity> getNotificationPreferences() async {
    final res = await apiClient.get(ApiEndpoints.sellerSettingsNotifications);
    return NotificationPreferencesEntity.fromJson(_unwrapMap(res.data));
  }

  @override
  Future<NotificationPreferencesEntity> updateNotificationPreferences(
    NotificationPreferencesEntity prefs,
  ) async {
    final res = await apiClient.patch(
      ApiEndpoints.sellerSettingsNotifications,
      data: prefs.toUpdateJson(),
    );
    return NotificationPreferencesEntity.fromJson(_unwrapMap(res.data));
  }

  @override
  Future<CommunicationSettingsEntity> getCommunicationSettings() async {
    final res = await apiClient.get(ApiEndpoints.sellerSettingsCommunication);
    return CommunicationSettingsEntity.fromJson(_unwrapMap(res.data));
  }

  @override
  Future<CommunicationSettingsEntity> updateCommunicationSettings(
    CommunicationSettingsEntity settings,
  ) async {
    final res = await apiClient.patch(
      ApiEndpoints.sellerSettingsCommunication,
      data: settings.toUpdateJson(),
    );
    return CommunicationSettingsEntity.fromJson(_unwrapMap(res.data));
  }

  @override
  Future<List<ActiveSessionEntity>> getActiveSessions() async {
    final res = await apiClient.get(ApiEndpoints.authSessions);
    return _unwrapList(res.data)
        .whereType<Map>()
        .map((m) => ActiveSessionEntity.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  @override
  Future<void> revokeSession(String sessionId) async {
    await apiClient.delete(ApiEndpoints.authSessionById(sessionId));
  }

  @override
  Future<void> terminateAllSessions() async {
    await apiClient.post(ApiEndpoints.authTerminateAllSessions);
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await apiClient.post(
      ApiEndpoints.authChangePassword,
      data: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
    );
  }

  @override
  Future<AccountClosureStatusEntity> getAccountClosureStatus() async {
    final res = await apiClient.get(ApiEndpoints.sellerSettingsAccountClosure);
    return AccountClosureStatusEntity.fromJson(_unwrapMap(res.data));
  }

  @override
  Future<AccountClosureStatusEntity> requestAccountClosure({
    String? reason,
    required bool confirmUnderstood,
  }) async {
    final res = await apiClient.post(
      ApiEndpoints.sellerSettingsAccountClosure,
      data: {
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
        'confirmUnderstood': confirmUnderstood,
      },
    );
    return AccountClosureStatusEntity.fromJson(_unwrapMap(res.data));
  }

  @override
  Future<AccountClosureStatusEntity> cancelAccountClosure() async {
    final res =
        await apiClient.delete(ApiEndpoints.sellerSettingsAccountClosure);
    return AccountClosureStatusEntity.fromJson(_unwrapMap(res.data));
  }
}
