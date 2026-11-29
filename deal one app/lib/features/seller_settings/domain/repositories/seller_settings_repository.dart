import 'package:market_space/features/seller_settings/domain/entities/seller_settings_entities.dart';

abstract class SellerSettingsRepository {
  Future<BusinessProfileEntity> getBusinessProfile();
  Future<BusinessProfileEntity> updateBusinessProfile(
    Map<String, dynamic> payload,
  );
  Future<void> updateCategorySettings(
    String categorySlug,
    Map<String, dynamic> settings,
  );

  Future<NotificationPreferencesEntity> getNotificationPreferences();
  Future<NotificationPreferencesEntity> updateNotificationPreferences(
    NotificationPreferencesEntity prefs,
  );

  Future<CommunicationSettingsEntity> getCommunicationSettings();
  Future<CommunicationSettingsEntity> updateCommunicationSettings(
    CommunicationSettingsEntity settings,
  );

  Future<List<ActiveSessionEntity>> getActiveSessions();
  Future<void> revokeSession(String sessionId);
  Future<void> terminateAllSessions();
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  Future<AccountClosureStatusEntity> getAccountClosureStatus();
  Future<AccountClosureStatusEntity> requestAccountClosure({
    String? reason,
    required bool confirmUnderstood,
  });
  Future<AccountClosureStatusEntity> cancelAccountClosure();
}
