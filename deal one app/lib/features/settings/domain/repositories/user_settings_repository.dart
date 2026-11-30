import 'package:market_space/features/settings/domain/entities/user_settings_entities.dart';

abstract class UserSettingsRepository {
  Future<UserSettingsEntity> getUserSettings();

  Future<UserSettingsEntity> updateUserSettings({
    String? preferredLanguage,
    String? preferredTheme,
  });

  Future<UserNotificationPreferencesEntity> getNotificationPreferences();

  Future<UserNotificationPreferencesEntity> updateNotificationPreferences(
    Map<String, dynamic> patch,
  );

  Future<DeletionEligibilityEntity> getDeletionEligibility();

  Future<void> deleteAccountSecurely({
    required bool confirmUnderstood,
    String? password,
    String? confirmationPhrase,
    String? reason,
    bool acknowledgeActiveListings = false,
  });

  Future<List<FaqItemEntity>> getFaq();

  Future<List<SupportTicketEntity>> getSupportTickets({
    String? status,
    String? category,
  });

  Future<SupportTicketEntity> createSupportTicket({
    required String subject,
    required String description,
    required String category,
    String? relatedListingId,
    List<String>? attachments,
  });

  Future<LegalDocumentEntity> getLegalDocument(String type);
}
