import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/network/api_endpoints.dart';
import 'package:market_space/features/settings/domain/entities/user_settings_entities.dart';
import 'package:market_space/features/settings/domain/repositories/user_settings_repository.dart';

class UserSettingsRepositoryImpl implements UserSettingsRepository {
  final ApiClient apiClient;

  const UserSettingsRepositoryImpl({required this.apiClient});

  Map<String, dynamic> _unwrapMap(dynamic raw) {
    if (raw is Map<String, dynamic>) {
      final data = raw['data'];
      if (data is Map<String, dynamic>) return data;
      return raw;
    }
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      if (map['data'] is Map) {
        return Map<String, dynamic>.from(map['data'] as Map);
      }
      return map;
    }
    return const <String, dynamic>{};
  }

  List<dynamic> _unwrapList(dynamic raw) {
    if (raw is List) return raw;
    if (raw is Map) {
      final data = raw['data'];
      if (data is List) return data;
      if (data is Map && data['items'] is List) {
        return data['items'] as List;
      }
      if (raw['items'] is List) return raw['items'] as List;
    }
    return const [];
  }

  @override
  Future<UserSettingsEntity> getUserSettings() async {
    final response = await apiClient.get<dynamic>(ApiEndpoints.userSettings);
    return UserSettingsEntity.fromJson(_unwrapMap(response.data));
  }

  @override
  Future<UserSettingsEntity> updateUserSettings({
    String? preferredLanguage,
    String? preferredTheme,
  }) async {
    final payload = <String, dynamic>{
      'preferredLanguage': ?preferredLanguage,
      'preferredTheme': ?preferredTheme,
    };
    final response = await apiClient.patch<dynamic>(
      ApiEndpoints.userSettings,
      data: payload,
    );
    return UserSettingsEntity.fromJson(_unwrapMap(response.data));
  }

  @override
  Future<UserNotificationPreferencesEntity> getNotificationPreferences() async {
    final response = await apiClient.get<dynamic>(
      ApiEndpoints.userNotificationPreferences,
    );
    return UserNotificationPreferencesEntity.fromJson(
      _unwrapMap(response.data),
    );
  }

  @override
  Future<UserNotificationPreferencesEntity> updateNotificationPreferences(
    Map<String, dynamic> patch,
  ) async {
    final response = await apiClient.patch<dynamic>(
      ApiEndpoints.userNotificationPreferences,
      data: patch,
    );
    return UserNotificationPreferencesEntity.fromJson(
      _unwrapMap(response.data),
    );
  }

  @override
  Future<DeletionEligibilityEntity> getDeletionEligibility() async {
    final response = await apiClient.get<dynamic>(
      ApiEndpoints.userDeletionEligibility,
    );
    return DeletionEligibilityEntity.fromJson(_unwrapMap(response.data));
  }

  @override
  Future<void> deleteAccountSecurely({
    required bool confirmUnderstood,
    String? password,
    String? confirmationPhrase,
    String? reason,
    bool acknowledgeActiveListings = false,
  }) async {
    await apiClient.post<dynamic>(
      ApiEndpoints.userDeleteAccount,
      data: {
        'confirmUnderstood': confirmUnderstood,
        if (password != null && password.isNotEmpty) 'password': password,
        if (confirmationPhrase != null && confirmationPhrase.isNotEmpty)
          'confirmationPhrase': confirmationPhrase,
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
        'acknowledgeActiveListings': acknowledgeActiveListings,
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Security & Sessions
  // ---------------------------------------------------------------------------

  @override
  Future<void> setPassword({required String newPassword}) async {
    await apiClient.post<dynamic>(
      ApiEndpoints.setPassword,
      data: {'newPassword': newPassword},
    );
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await apiClient.post<dynamic>(
      ApiEndpoints.changePassword,
      data: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
    );
  }

  @override
  Future<List<UserActiveSessionEntity>> getActiveSessions() async {
    final response = await apiClient.get<dynamic>(ApiEndpoints.activeSessions);
    final rawList = _unwrapList(response.data);
    return rawList
        .whereType<Map>()
        .map(
          (e) =>
              UserActiveSessionEntity.fromJson(Map<String, dynamic>.from(e)),
        )
        .toList();
  }

  @override
  Future<void> revokeSession(String sessionId) async {
    await apiClient.delete<dynamic>(ApiEndpoints.sessionById(sessionId));
  }

  @override
  Future<int> terminateOtherSessions() async {
    final response = await apiClient.post<dynamic>(
      ApiEndpoints.terminateOtherSessions,
    );
    final map = _unwrapMap(response.data);
    return (map['revokedCount'] as num?)?.toInt() ?? 0;
  }

  @override
  Future<int> terminateAllSessions() async {
    final response = await apiClient.post<dynamic>(
      ApiEndpoints.terminateAllSessions,
    );
    final map = _unwrapMap(response.data);
    return (map['revokedCount'] as num?)?.toInt() ?? 0;
  }

  // ---------------------------------------------------------------------------
  // Email verification
  // ---------------------------------------------------------------------------

  @override
  Future<void> requestEmailVerification(String email) async {
    await apiClient.post<dynamic>(
      ApiEndpoints.requestEmailVerification,
      data: {'email': email.trim()},
    );
  }

  @override
  Future<void> resendEmailVerification() async {
    await apiClient.post<dynamic>(ApiEndpoints.resendEmailVerification);
  }

  @override
  Future<void> verifyEmailToken(String token) async {
    await apiClient.post<dynamic>(
      ApiEndpoints.verifyEmail,
      data: {'token': token.trim()},
    );
  }

  // ---------------------------------------------------------------------------
  // Support & FAQ
  // ---------------------------------------------------------------------------

  @override
  Future<List<FaqItemEntity>> getFaq({String? query, String? category}) async {
    final response = await apiClient.get<dynamic>(
      ApiEndpoints.supportFaq,
      queryParameters: {
        if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
        if (category != null && category.isNotEmpty && category != 'all')
          'category': category,
      },
    );
    final map = _unwrapMap(response.data);
    final rawItems = map['items'];
    if (rawItems is List) {
      return rawItems
          .whereType<Map>()
          .map((e) => FaqItemEntity.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return const [];
  }

  @override
  Future<List<SupportTicketEntity>> getSupportTickets({
    String? status,
    String? category,
    int page = 1,
    int limit = 20,
  }) async {
    final result = await getSupportTicketsPage(
      status: status,
      category: category,
      page: page,
      limit: limit,
    );
    return result.items;
  }

  @override
  Future<SupportTicketsPageEntity> getSupportTicketsPage({
    String? status,
    String? category,
    int page = 1,
    int limit = 20,
  }) async {
    final response = await apiClient.get<dynamic>(
      ApiEndpoints.supportTickets,
      queryParameters: {
        if (status != null && status.isNotEmpty) 'status': status,
        if (category != null && category.isNotEmpty) 'category': category,
        'page': page,
        'limit': limit,
      },
    );
    final map = _unwrapMap(response.data);
    final rawItems = map['items'];
    final items = rawItems is List
        ? rawItems
            .whereType<Map>()
            .map(
              (e) =>
                  SupportTicketEntity.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList()
        : const <SupportTicketEntity>[];

    final pagination = map['pagination'] is Map
        ? Map<String, dynamic>.from(map['pagination'] as Map)
        : const <String, dynamic>{};

    return SupportTicketsPageEntity(
      items: items,
      page: (pagination['page'] as num?)?.toInt() ?? page,
      limit: (pagination['limit'] as num?)?.toInt() ?? limit,
      total: (pagination['total'] as num?)?.toInt() ?? items.length,
      totalPages: (pagination['totalPages'] as num?)?.toInt() ?? 1,
    );
  }

  @override
  Future<SupportTicketEntity> getSupportTicketById(String id) async {
    final response = await apiClient.get<dynamic>(
      ApiEndpoints.supportTicketById(id),
    );
    return SupportTicketEntity.fromJson(_unwrapMap(response.data));
  }

  @override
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
  }) async {
    final response = await apiClient.post<dynamic>(
      ApiEndpoints.supportTickets,
      data: {
        'subject': subject.trim(),
        'description': description.trim(),
        'category': category,
        if (subCategory != null && subCategory.trim().isNotEmpty)
          'subCategory': subCategory.trim(),
        if (relatedListingId != null && relatedListingId.trim().isNotEmpty)
          'relatedListingId': relatedListingId.trim(),
        if (relatedUserId != null && relatedUserId.trim().isNotEmpty)
          'relatedUserId': relatedUserId.trim(),
        if (relatedConversationId != null &&
            relatedConversationId.trim().isNotEmpty)
          'relatedConversationId': relatedConversationId.trim(),
        if (stepsToReproduce != null && stepsToReproduce.trim().isNotEmpty)
          'stepsToReproduce': stepsToReproduce.trim(),
        if (expectedBehavior != null && expectedBehavior.trim().isNotEmpty)
          'expectedBehavior': expectedBehavior.trim(),
        if (actualBehavior != null && actualBehavior.trim().isNotEmpty)
          'actualBehavior': actualBehavior.trim(),
        if (deviceInfo != null && deviceInfo.isNotEmpty)
          'deviceInfo': deviceInfo,
        if (attachments != null && attachments.isNotEmpty)
          'attachments': attachments,
      },
    );
    return SupportTicketEntity.fromJson(_unwrapMap(response.data));
  }

  @override
  Future<SupportTicketEntity> replyToSupportTicket({
    required String ticketId,
    required String message,
    List<String>? attachments,
  }) async {
    final response = await apiClient.post<dynamic>(
      ApiEndpoints.supportTicketMessages(ticketId),
      data: {
        'message': message.trim(),
        if (attachments != null && attachments.isNotEmpty)
          'attachments': attachments,
      },
    );
    return SupportTicketEntity.fromJson(_unwrapMap(response.data));
  }

  @override
  Future<SupportTicketEntity> closeSupportTicket(String ticketId) async {
    final response = await apiClient.post<dynamic>(
      ApiEndpoints.supportTicketClose(ticketId),
    );
    return SupportTicketEntity.fromJson(_unwrapMap(response.data));
  }

  // ---------------------------------------------------------------------------
  // Legal
  // ---------------------------------------------------------------------------

  @override
  Future<LegalDocumentEntity> getLegalDocument(String type) async {
    final endpoint = type == 'privacy'
        ? ApiEndpoints.legalPrivacy
        : ApiEndpoints.legalTerms;
    final response = await apiClient.get<dynamic>(endpoint);
    return LegalDocumentEntity.fromJson(_unwrapMap(response.data));
  }
}
