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

  @override
  Future<List<FaqItemEntity>> getFaq() async {
    final response = await apiClient.get<dynamic>(ApiEndpoints.supportFaq);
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
  }) async {
    final response = await apiClient.get<dynamic>(
      ApiEndpoints.supportTickets,
      queryParameters: {
        if (status != null && status.isNotEmpty) 'status': status,
        if (category != null && category.isNotEmpty) 'category': category,
      },
    );
    final map = _unwrapMap(response.data);
    final rawItems = map['items'];
    if (rawItems is List) {
      return rawItems
          .whereType<Map>()
          .map(
            (e) => SupportTicketEntity.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList();
    }
    return const [];
  }

  @override
  Future<SupportTicketEntity> createSupportTicket({
    required String subject,
    required String description,
    required String category,
    String? relatedListingId,
    List<String>? attachments,
  }) async {
    final response = await apiClient.post<dynamic>(
      ApiEndpoints.supportTickets,
      data: {
        'subject': subject.trim(),
        'description': description.trim(),
        'category': category,
        if (relatedListingId != null && relatedListingId.trim().isNotEmpty)
          'relatedListingId': relatedListingId.trim(),
        if (attachments != null && attachments.isNotEmpty)
          'attachments': attachments,
      },
    );
    return SupportTicketEntity.fromJson(_unwrapMap(response.data));
  }

  @override
  Future<LegalDocumentEntity> getLegalDocument(String type) async {
    final endpoint = type == 'privacy'
        ? ApiEndpoints.legalPrivacy
        : ApiEndpoints.legalTerms;
    final response = await apiClient.get<dynamic>(endpoint);
    return LegalDocumentEntity.fromJson(_unwrapMap(response.data));
  }
}
