import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/features/services_engineering/domain/entities/engineering_buyer_entities.dart';

class EngineeringBuyerRemoteDataSource {
  final ApiClient _apiClient;

  const EngineeringBuyerRemoteDataSource(this._apiClient);

  static const String _basePath = '/engineering-services';

  Map<String, dynamic> _unwrapObject(dynamic raw) {
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      if (map['data'] is Map) {
        return Map<String, dynamic>.from(map['data'] as Map);
      }
      return map;
    }
    return const <String, dynamic>{};
  }

  List<Map<String, dynamic>> _unwrapItems(dynamic raw) {
    final obj = _unwrapObject(raw);
    final items = obj['items'];
    if (items is List) {
      return items
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return const [];
  }

  Future<List<EngineeringSavedLocationEntity>> listSavedLocations({
    int page = 1,
    int limit = 20,
  }) async {
    final response = await _apiClient.get(
      '$_basePath/locations',
      queryParameters: {'page': page, 'limit': limit},
    );
    return _unwrapItems(response.data)
        .map(EngineeringSavedLocationEntity.fromJson)
        .toList();
  }

  Future<EngineeringSavedLocationEntity> createSavedLocation(
    EngineeringLocationInput input,
  ) async {
    final response = await _apiClient.post(
      '$_basePath/locations',
      data: input.toJson(),
    );
    return EngineeringSavedLocationEntity.fromJson(
      _unwrapObject(response.data),
    );
  }

  Future<EngineeringSavedLocationEntity> updateSavedLocation(
    String id,
    EngineeringLocationInput input,
  ) async {
    final response = await _apiClient.patch(
      '$_basePath/locations/$id',
      data: input.toJson(),
    );
    return EngineeringSavedLocationEntity.fromJson(
      _unwrapObject(response.data),
    );
  }

  Future<EngineeringSavedLocationEntity> setDefaultLocation(String id) async {
    final response = await _apiClient.post(
      '$_basePath/locations/$id/set-default',
    );
    return EngineeringSavedLocationEntity.fromJson(
      _unwrapObject(response.data),
    );
  }

  Future<void> deleteSavedLocation(String id) async {
    await _apiClient.delete('$_basePath/locations/$id');
  }

  Future<List<EngineeringFavoriteItemEntity>> listFavorites({
    required EngineeringFavoritesTab tab,
    String? search,
    int page = 1,
    int limit = 20,
  }) async {
    final response = await _apiClient.get(
      '$_basePath/favorites',
      queryParameters: {
        'tab': tab.apiValue,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        'page': page,
        'limit': limit,
      },
    );
    return _unwrapItems(response.data)
        .map((e) => EngineeringFavoriteItemEntity.fromJson(e, tab))
        .toList();
  }

  Future<void> addServiceFavorite(String listingId) async {
    await _apiClient.post('$_basePath/favorites/services/$listingId');
  }

  Future<void> removeServiceFavorite(String listingId) async {
    await _apiClient.delete('$_basePath/favorites/services/$listingId');
  }

  Future<void> addProviderFavorite(String accountId) async {
    await _apiClient.post('$_basePath/favorites/providers/$accountId');
  }

  Future<void> removeProviderFavorite(String accountId) async {
    await _apiClient.delete('$_basePath/favorites/providers/$accountId');
  }

  Future<List<EngineeringTransactionSummaryEntity>> listTransactions({
    String statusBucket = 'all',
    int page = 1,
    int limit = 20,
  }) async {
    final response = await _apiClient.get(
      '$_basePath/transactions',
      queryParameters: {
        'statusBucket': statusBucket,
        'page': page,
        'limit': limit,
      },
    );
    return _unwrapItems(response.data)
        .map(EngineeringTransactionSummaryEntity.fromJson)
        .toList();
  }

  Future<List<EngineeringDocumentEntity>> listDocuments({
    String category = 'all',
    String? search,
    int page = 1,
    int limit = 20,
  }) async {
    final response = await _apiClient.get(
      '$_basePath/documents',
      queryParameters: {
        'category': category,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        'page': page,
        'limit': limit,
      },
    );
    return _unwrapItems(response.data)
        .map(EngineeringDocumentEntity.fromJson)
        .toList();
  }

  Future<EngineeringReviewsBundle> listReviews() async {
    final response = await _apiClient.get('$_basePath/reviews');
    final obj = _unwrapObject(response.data);
    final submittedRaw = obj['submitted'] is List
        ? (obj['submitted'] as List).whereType<Map>()
        : const <Map>[];
    final pendingRaw = obj['pending'] is List
        ? (obj['pending'] as List).whereType<Map>()
        : const <Map>[];
    return EngineeringReviewsBundle(
      submitted: submittedRaw
          .map(
            (e) =>
                EngineeringReviewEntity.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
      pending: pendingRaw
          .map(
            (e) => PendingEngineeringReviewEntity.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList(),
    );
  }

  Future<void> submitReview({
    required String transactionId,
    required int rating,
    String? comment,
  }) async {
    await _apiClient.post(
      '$_basePath/reviews',
      data: {
        'transactionId': transactionId,
        'rating': rating,
        if (comment != null && comment.trim().isNotEmpty)
          'comment': comment.trim(),
      },
    );
  }

  Future<List<EngineeringComparisonItemEntity>> compareItems({
    required String targetType,
    required List<String> ids,
  }) async {
    final response = await _apiClient.post(
      '$_basePath/comparisons',
      data: {'targetType': targetType, 'ids': ids},
    );
    return _unwrapItems(response.data)
        .map(EngineeringComparisonItemEntity.fromJson)
        .toList();
  }

  Future<List<EngineeringProjectSummaryEntity>> listProjects({
    int page = 1,
    int limit = 20,
  }) async {
    final response = await _apiClient.get(
      '$_basePath/projects',
      queryParameters: {'page': page, 'limit': limit},
    );
    return _unwrapItems(response.data)
        .map(EngineeringProjectSummaryEntity.fromJson)
        .toList();
  }

  Future<EngineeringProjectSummaryEntity> createProject({
    required String name,
    required String projectTypeKey,
    String? description,
    String? address,
    double? estimatedBudget,
  }) async {
    final response = await _apiClient.post(
      '$_basePath/projects',
      data: {
        'name': name.trim(),
        'projectTypeKey': projectTypeKey.trim(),
        if (description != null && description.trim().isNotEmpty)
          'description': description.trim(),
        if (address != null && address.trim().isNotEmpty)
          'address': address.trim(),
        'estimatedBudget': ?estimatedBudget,
      },
    );
    return EngineeringProjectSummaryEntity.fromJson(
      _unwrapObject(response.data),
    );
  }

  Future<EngineeringProjectDetailEntity> getProjectDetail(
    String projectId,
  ) async {
    final response = await _apiClient.get('$_basePath/projects/$projectId');
    return EngineeringProjectDetailEntity.fromJson(
      _unwrapObject(response.data),
    );
  }

  Future<void> createMilestone({
    required String projectId,
    required String title,
    String? description,
  }) async {
    await _apiClient.post(
      '$_basePath/projects/$projectId/milestones',
      data: {
        'title': title.trim(),
        if (description != null && description.trim().isNotEmpty)
          'description': description.trim(),
      },
    );
  }

  Future<void> reviewMilestone({
    required String projectId,
    required String milestoneId,
    required String decision,
    String? reason,
    int? expectedVersion,
  }) async {
    await _apiClient.post(
      '$_basePath/projects/$projectId/milestones/$milestoneId/review',
      data: {
        'decision': decision,
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
        'expectedVersion': ?expectedVersion,
      },
    );
  }

  Future<EngineeringBudgetSummaryEntity> getBudgetSummary(
    String projectId,
  ) async {
    final response = await _apiClient.get(
      '$_basePath/projects/$projectId/budget/summary',
    );
    return EngineeringBudgetSummaryEntity.fromJson(
      _unwrapObject(response.data),
    );
  }

  Future<void> decideChangeOrder({
    required String projectId,
    required String changeOrderId,
    required String decision,
    String? reason,
    int? expectedVersion,
  }) async {
    await _apiClient.post(
      '$_basePath/projects/$projectId/budget/change-orders/$changeOrderId/decide',
      data: {
        'decision': decision,
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
        'expectedVersion': ?expectedVersion,
      },
    );
  }

  Future<List<EngineeringProjectFileEntity>> listProjectFiles({
    required String projectId,
    String? category,
    String? search,
  }) async {
    final response = await _apiClient.get(
      '$_basePath/projects/$projectId/files',
      queryParameters: {
        if (category != null && category != 'ALL') 'category': category,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
    );
    return _unwrapItems(response.data)
        .map(EngineeringProjectFileEntity.fromJson)
        .toList();
  }

  Future<List<EngineeringAppointmentEntity>> listAppointments({
    String? status,
  }) async {
    final response = await _apiClient.get(
      '$_basePath/appointments',
      queryParameters: {
        if (status != null && status != 'ALL') 'status': status,
      },
    );
    return _unwrapItems(response.data)
        .map(EngineeringAppointmentEntity.fromJson)
        .toList();
  }

  Future<void> cancelAppointment({
    required String appointmentId,
    required String reason,
  }) async {
    await _apiClient.post(
      '$_basePath/appointments/$appointmentId/cancel',
      data: {'reason': reason.trim()},
    );
  }

  Future<EngineeringPreferencesEntity> getPreferences() async {
    final response = await _apiClient.get('$_basePath/preferences');
    return EngineeringPreferencesEntity.fromJson(_unwrapObject(response.data));
  }

  Future<EngineeringPreferencesEntity> updatePreferences(
    EngineeringPreferencesEntity prefs,
  ) async {
    final response = await _apiClient.patch(
      '$_basePath/preferences',
      data: prefs.toUpdateJson(),
    );
    return EngineeringPreferencesEntity.fromJson(_unwrapObject(response.data));
  }

  Future<List<EngineeringDisputeEntity>> listDisputes() async {
    final response = await _apiClient.get('$_basePath/disputes');
    return _unwrapItems(response.data)
        .map(EngineeringDisputeEntity.fromJson)
        .toList();
  }
}
