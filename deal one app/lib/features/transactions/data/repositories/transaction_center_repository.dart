import 'package:dio/dio.dart';
import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/features/transactions/domain/entities/transaction_center_entities.dart';

class TransactionCenterRepository {
  final ApiClient apiClient;

  TransactionCenterRepository({required this.apiClient});

  List<dynamic> _unwrapList(dynamic raw) {
    if (raw is List) return raw;
    if (raw is Map && raw['data'] is List) return raw['data'] as List;
    return const [];
  }

  Map<String, dynamic> _unwrapObject(dynamic raw) {
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      if (map['data'] is Map) return Map<String, dynamic>.from(map['data'] as Map);
      return map;
    }
    return const <String, dynamic>{};
  }

  Future<WorkflowVersionEntity> getActiveWorkflow({
    required String sectionSlug,
    String? transactionType,
  }) async {
    final res = await apiClient.get(
      '/workflows/active',
      queryParameters: {
        'sectionSlug': sectionSlug,
        if (transactionType != null) 'transactionType': transactionType,
      },
    );
    return WorkflowVersionEntity.fromJson(_unwrapObject(res.data));
  }

  Future<BuyerRequestEntity> createBuyerRequest({
    required String sectionSlug,
    required String title,
    required String description,
    required String idempotencyKey,
    double? budgetMin,
    double? budgetMax,
    String acceptanceMode = 'EXCLUSIVE',
    String? listingId,
  }) async {
    final res = await apiClient.post(
      '/buyer-requests',
      data: {
        'sectionSlug': sectionSlug,
        'title': title.trim(),
        'description': description.trim(),
        'acceptanceMode': acceptanceMode,
        if (budgetMin != null) 'budgetMin': budgetMin,
        if (budgetMax != null) 'budgetMax': budgetMax,
        if (listingId != null) 'listingId': listingId,
      },
      options: Options(headers: {'idempotency-key': idempotencyKey}),
    );
    return BuyerRequestEntity.fromJson(_unwrapObject(res.data));
  }

  Future<List<BuyerRequestEntity>> getMyBuyerRequests({
    String? sectionSlug,
    int limit = 20,
  }) async {
    final res = await apiClient.get(
      '/buyer-requests/mine',
      queryParameters: {
        'limit': limit,
        if (sectionSlug != null && sectionSlug.isNotEmpty)
          'sectionSlug': sectionSlug,
      },
    );
    return _unwrapList(res.data)
        .whereType<Map>()
        .map((e) => BuyerRequestEntity.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<BuyerRequestEntity>> getSellerIncomingRequests({
    String? sectionSlug,
    String? accountId,
    int limit = 20,
  }) async {
    final res = await apiClient.get(
      '/seller/buyer-requests',
      queryParameters: {
        'limit': limit,
        if (sectionSlug != null && sectionSlug.isNotEmpty)
          'sectionSlug': sectionSlug,
      },
      options: accountId != null
          ? Options(headers: {'x-account-id': accountId})
          : null,
    );
    return _unwrapList(res.data)
        .whereType<Map>()
        .map((e) => BuyerRequestEntity.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<OfferEntity> submitSellerOffer({
    required String buyerRequestId,
    required double subtotalAmount,
    required String idempotencyKey,
    double deliveryFee = 0,
    int? estimatedDays,
    String? notes,
    String? accountId,
  }) async {
    final res = await apiClient.post(
      '/seller/buyer-requests/$buyerRequestId/offers',
      data: {
        'subtotalAmount': subtotalAmount,
        'deliveryFee': deliveryFee,
        if (estimatedDays != null) 'estimatedDays': estimatedDays,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
      options: Options(
        headers: {
          'idempotency-key': idempotencyKey,
          if (accountId != null) 'x-account-id': accountId,
        },
      ),
    );
    return OfferEntity.fromJson(_unwrapObject(res.data));
  }

  Future<List<OfferEntity>> getOffersForRequest(String buyerRequestId) async {
    final res = await apiClient.get('/buyer-requests/$buyerRequestId/offers');
    return _unwrapList(res.data)
        .whereType<Map>()
        .map((e) => OfferEntity.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<Map<String, dynamic>> acceptOffer(String offerId) async {
    final res = await apiClient.post('/offers/$offerId/accept');
    return _unwrapObject(res.data);
  }

  Future<OfferEntity> counterOffer({
    required String offerId,
    required double subtotalAmount,
    required String idempotencyKey,
    String? notes,
  }) async {
    final res = await apiClient.post(
      '/offers/$offerId/counter',
      data: {
        'subtotalAmount': subtotalAmount,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
      options: Options(headers: {'idempotency-key': idempotencyKey}),
    );
    return OfferEntity.fromJson(_unwrapObject(res.data));
  }

  Future<Map<String, dynamic>> startTransactionFromChat({
    required String conversationId,
    required String sectionSlug,
    required String idempotencyKey,
  }) async {
    final res = await apiClient.post(
      '/conversations/$conversationId/start-transaction',
      data: {'sectionSlug': sectionSlug},
      options: Options(headers: {'idempotency-key': idempotencyKey}),
    );
    return _unwrapObject(res.data);
  }

  Future<Map<String, dynamic>> confirmDelivery(String fulfillmentId) async {
    final res = await apiClient.post('/fulfillments/$fulfillmentId/confirm-delivery');
    return _unwrapObject(res.data);
  }
}
