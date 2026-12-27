import 'package:dio/dio.dart';
import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/features/real_estate/requests/data/models/property_request_model.dart';
import 'package:market_space/features/real_estate/requests/domain/entities/property_request.dart';

class PropertyRequestsRemoteDataSource {
  final ApiClient apiClient;

  const PropertyRequestsRemoteDataSource({required this.apiClient});

  /// Merges the authenticated buyer's real-estate purchase/installment requests
  /// (`GET /purchase-requests/my`) and custom search requests
  /// (`GET /buyer-requests/mine?categorySlug=real-estate`).
  Future<PropertyRequestsPageResult> getMyRequests({
    required PropertyRequestFilterTab tab,
    int page = 1,
    int limit = 20,
  }) async {
    final results = await Future.wait<List<PropertyRequest>>([
      _fetchPurchaseRequests(),
      _fetchBuyerRequests(page: page, limit: limit),
    ]);

    final combined = <PropertyRequest>[...results[0], ...results[1]]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final counts = PropertyRequestCounts(
      all: combined.length,
      offersReceived: combined
          .where(
            (r) =>
                r.status == PropertyRequestStatus.offerReceived ||
                r.status == PropertyRequestStatus.matchedOffers,
          )
          .length,
      underReview: combined
          .where((r) => r.status == PropertyRequestStatus.underReview)
          .length,
      completed: combined
          .where((r) => r.status == PropertyRequestStatus.completed)
          .length,
    );

    final filtered = combined.where((r) {
      switch (tab) {
        case PropertyRequestFilterTab.all:
          return true;
        case PropertyRequestFilterTab.offersReceived:
          return r.status == PropertyRequestStatus.offerReceived ||
              r.status == PropertyRequestStatus.matchedOffers;
        case PropertyRequestFilterTab.underReview:
          return r.status == PropertyRequestStatus.underReview;
        case PropertyRequestFilterTab.completed:
          return r.status == PropertyRequestStatus.completed;
      }
    }).toList(growable: false);

    return PropertyRequestsPageResult(
      items: filtered,
      counts: counts,
      page: page,
      hasMore: false,
    );
  }

  Future<List<PropertyRequest>> _fetchPurchaseRequests() async {
    try {
      final response = await apiClient.get('/purchase-requests/my');
      final raw = response.data;
      final list = raw is List
          ? raw
          : (raw is Map && raw['items'] is List
                ? raw['items'] as List
                : (raw is Map && raw['data'] is List
                      ? raw['data'] as List
                      : const []));
      return list
          .whereType<Map>()
          .map(
            (m) => PropertyRequestModel.fromPurchaseRequestJson(
              Map<String, dynamic>.from(m),
            ),
          )
          .toList(growable: false);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return const [];
      rethrow;
    }
  }

  Future<List<PropertyRequest>> _fetchBuyerRequests({
    required int page,
    required int limit,
  }) async {
    try {
      final response = await apiClient.get(
        '/buyer-requests/mine',
        queryParameters: {
          'categorySlug': 'real-estate',
          'page': page,
          'limit': limit,
        },
      );
      final raw = response.data;
      final list = raw is List
          ? raw
          : (raw is Map && raw['items'] is List
                ? raw['items'] as List
                : (raw is Map && raw['data'] is List
                      ? raw['data'] as List
                      : const []));
      return list
          .whereType<Map>()
          .map(
            (m) => PropertyRequestModel.fromBuyerRequestJson(
              Map<String, dynamic>.from(m),
            ),
          )
          .toList(growable: false);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return const [];
      rethrow;
    }
  }

  Future<PropertyRequest> createCustomRequest(
    CreateCustomSearchRequestParams params,
  ) async {
    final title =
        'مطلوب ${params.propertyType}${params.bedrooms != null ? ' ${params.bedrooms} غرف' : ''} بـ${params.targetArea}';
    final response = await apiClient.post(
      '/buyer-requests',
      data: {
        'categorySlug': 'real-estate',
        'title': title,
        'description': params.notes?.trim().isNotEmpty == true
            ? params.notes!.trim()
            : 'تشطيب ${params.finishingLevel} • ${params.paymentPreference}',
        'propertyType': params.propertyType,
        'targetArea': params.targetArea,
        if (params.budgetMin != null) 'budgetMin': params.budgetMin,
        if (params.budgetMax != null) 'budgetMax': params.budgetMax,
        if (params.bedrooms != null) 'bedrooms': params.bedrooms,
        'finishingLevel': params.finishingLevel,
        'paymentPreference': params.paymentPreference,
      },
    );

    final raw = response.data;
    final map = raw is Map && raw['data'] is Map
        ? Map<String, dynamic>.from(raw['data'] as Map)
        : (raw is Map
              ? Map<String, dynamic>.from(raw)
              : <String, dynamic>{'title': title});
    return PropertyRequestModel.fromBuyerRequestJson(map);
  }

  Future<PropertyRequest> updateCustomRequest(
    UpdateCustomSearchRequestParams params,
  ) async {
    final title =
        'مطلوب ${params.propertyType}${params.bedrooms != null ? ' ${params.bedrooms} غرف' : ''} بـ${params.targetArea}';
    final response = await apiClient.patch(
      '/buyer-requests/${params.requestId}',
      data: {
        'title': title,
        'description': params.notes?.trim().isNotEmpty == true
            ? params.notes!.trim()
            : 'تشطيب ${params.finishingLevel} • ${params.paymentPreference}',
        'propertyType': params.propertyType,
        'targetArea': params.targetArea,
        if (params.budgetMin != null) 'budgetMin': params.budgetMin,
        if (params.budgetMax != null) 'budgetMax': params.budgetMax,
        if (params.bedrooms != null) 'bedrooms': params.bedrooms,
        'finishingLevel': params.finishingLevel,
        'paymentPreference': params.paymentPreference,
      },
    );

    final raw = response.data;
    final map = raw is Map && raw['data'] is Map
        ? Map<String, dynamic>.from(raw['data'] as Map)
        : (raw is Map
              ? Map<String, dynamic>.from(raw)
              : <String, dynamic>{'id': params.requestId, 'title': title});
    return PropertyRequestModel.fromBuyerRequestJson(map);
  }

  Future<void> cancelRequest({
    required String requestId,
    required bool isCustomSearch,
    String? reason,
  }) async {
    if (isCustomSearch) {
      await apiClient.post(
        '/buyer-requests/$requestId/close',
        data: {if (reason != null && reason.isNotEmpty) 'reason': reason},
      );
    } else {
      await apiClient.patch(
        '/purchase-requests/$requestId/cancel',
        data: {if (reason != null && reason.isNotEmpty) 'reason': reason},
      );
    }
  }

  Future<List<MatchedOffer>> getMatchedOffers(String requestId) async {
    try {
      final response = await apiClient.get('/buyer-requests/$requestId');
      final raw = response.data;
      final map = raw is Map && raw['data'] is Map
          ? Map<String, dynamic>.from(raw['data'] as Map)
          : (raw is Map
                ? Map<String, dynamic>.from(raw)
                : const <String, dynamic>{});
      final offersList = map['offers'] ?? map['quotes'] ?? const [];
      if (offersList is List) {
        return offersList
            .whereType<Map>()
            .map(
              (m) => PropertyRequestModel.matchedOfferFromJson(
                Map<String, dynamic>.from(m),
              ),
            )
            .toList(growable: false);
      }
      return const [];
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return const [];
      rethrow;
    }
  }
}
