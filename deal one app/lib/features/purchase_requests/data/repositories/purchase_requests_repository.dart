import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/network/api_endpoints.dart';
import 'package:market_space/features/purchase_requests/domain/entities/purchase_request_entity.dart';

class PurchaseRequestsRepository {
  final ApiClient apiClient;

  PurchaseRequestsRepository({required this.apiClient});

  List<dynamic> _unwrapList(dynamic raw) {
    if (raw is List) return raw;
    if (raw is Map) {
      if (raw['data'] is List) return raw['data'] as List;
      if (raw['items'] is List) return raw['items'] as List;
    }
    return const [];
  }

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

  Future<PurchaseRequestEntity> createRequest({
    required String listingId,
    required String idempotencyKey,
    int quantity = 1,
    String? buyerNotes,
  }) async {
    final response = await apiClient.post(
      ApiEndpoints.purchaseRequests,
      data: {
        'listingId': listingId,
        'quantity': quantity,
        'idempotencyKey': idempotencyKey,
        if (buyerNotes != null && buyerNotes.trim().isNotEmpty)
          'buyerNotes': buyerNotes.trim(),
      },
    );
    return PurchaseRequestEntity.fromJson(_unwrapObject(response.data));
  }

  Future<List<PurchaseRequestEntity>> getMyRequests({
    String? categorySlug,
  }) async {
    final response = await apiClient.get(
      ApiEndpoints.myPurchaseRequests,
      queryParameters: {
        if (categorySlug != null && categorySlug.trim().isNotEmpty)
          'categorySlug': categorySlug.trim(),
      },
    );
    return _unwrapList(response.data)
        .whereType<Map>()
        .map(
          (item) => PurchaseRequestEntity.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList();
  }

  Future<List<PurchaseRequestEntity>> getSellerRequests({
    int? page,
    int? limit,
  }) async {
    final response = await apiClient.get(
      ApiEndpoints.sellerPurchaseRequests,
      queryParameters: {
        if (page != null) 'page': page,
        if (limit != null) 'limit': limit,
      },
    );
    return _unwrapList(response.data)
        .whereType<Map>()
        .map(
          (item) => PurchaseRequestEntity.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList();
  }

  Future<PurchaseRequestEntity> respondToRequest({
    required String requestId,
    required String action, // CONFIRM | COMPLETE | REJECT
    String? sellerNotes,
    String? rejectionReason,
  }) async {
    final response = await apiClient.patch(
      ApiEndpoints.respondPurchaseRequest(requestId),
      data: {
        'action': action,
        if (sellerNotes != null && sellerNotes.trim().isNotEmpty)
          'sellerNotes': sellerNotes.trim(),
        if (rejectionReason != null && rejectionReason.trim().isNotEmpty)
          'rejectionReason': rejectionReason.trim(),
      },
    );
    return PurchaseRequestEntity.fromJson(_unwrapObject(response.data));
  }

  Future<PurchaseRequestEntity> cancelRequest({
    required String requestId,
    String? reason,
  }) async {
    final response = await apiClient.patch(
      ApiEndpoints.cancelPurchaseRequest(requestId),
      data: {
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
    );
    return PurchaseRequestEntity.fromJson(_unwrapObject(response.data));
  }
}
