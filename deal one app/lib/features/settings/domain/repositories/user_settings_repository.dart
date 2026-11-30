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

  // Security & Sessions
  Future<void> setPassword({required String newPassword});

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  Future<List<UserActiveSessionEntity>> getActiveSessions();

  Future<void> revokeSession(String sessionId);

  Future<int> terminateOtherSessions();

  Future<int> terminateAllSessions();

  // Email verification
  Future<void> requestEmailVerification(String email);

  Future<void> resendEmailVerification();

  Future<void> verifyEmailToken(String token);

  // Support & FAQ
  Future<List<FaqItemEntity>> getFaq({String? query, String? category});

  Future<List<SupportTicketEntity>> getSupportTickets({
    String? status,
    String? category,
    int page = 1,
    int limit = 20,
  });

  Future<SupportTicketsPageEntity> getSupportTicketsPage({
    String? status,
    String? category,
    int page = 1,
    int limit = 20,
  });

  Future<SupportTicketEntity> getSupportTicketById(String id);

  Future<SupportTicketEntity> createSupportTicket({
    required String subject,
    required String description,
    required String category,
    String? subCategory,
    String? relatedListingId,
    String? relatedUserId,
    String? relatedConversationId,
    String? stepsToReproduce,
    String? expectedBehavior,
    String? actualBehavior,
    Map<String, dynamic>? deviceInfo,
    List<String>? attachments,
  });

  Future<SupportTicketEntity> replyToSupportTicket({
    required String ticketId,
    required String message,
    List<String>? attachments,
  });

  Future<SupportTicketEntity> closeSupportTicket(String ticketId);

  // Legal
  Future<LegalDocumentEntity> getLegalDocument(String type);
}
