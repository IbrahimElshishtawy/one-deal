import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/features/orders/domain/entities/order_entity.dart';

class OrdersRepository {
  final ApiClient apiClient;

  OrdersRepository({required this.apiClient});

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

  /// Server-side shipping quote calculation (never fabricates zero shipping).
  Future<Map<String, dynamic>> calculateShippingQuote({
    required String shippingOwner,
    required String pricingStrategy,
    required String governorate,
    double? weightKg,
  }) async {
    final response = await apiClient.post(
      '/orders/shipping/quote',
      data: {
        'shippingOwner': shippingOwner,
        'pricingStrategy': pricingStrategy,
        'governorate': governorate.trim(),
        'weightKg': ?weightKg,
      },
    );
    return _unwrapObject(response.data);
  }

  Future<Map<String, dynamic>> decideCancellationBySeller({
    required String orderId,
    required String requestId,
    required String decision, // APPROVE | REJECT
    String? note,
  }) async {
    final response = await apiClient.post(
      '/orders/$orderId/cancellations/$requestId/seller/decision',
      data: {
        'decision': decision,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
    );
    return _unwrapObject(response.data);
  }

  /// Single-seller atomic checkout with mandatory idempotencyKey.
  Future<CheckoutResult> createCheckout({
    required String sellerAccountId,
    required String idempotencyKey,
    required String paymentMethod,
    required OrderAddressInput address,
    String shippingOwner = 'SELLER',
    String shippingStrategy = 'FIXED',
    String? notes,
  }) async {
    final response = await apiClient.post(
      '/orders/checkout',
      data: {
        'sellerAccountId': sellerAccountId,
        'idempotencyKey': idempotencyKey,
        'paymentMethod': paymentMethod,
        'shippingOwner': shippingOwner,
        'shippingStrategy': shippingStrategy,
        'address': address.toJson(),
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );
    return CheckoutResult.fromJson(_unwrapObject(response.data));
  }

  Future<List<OrderEntity>> getMyOrders() => getScopedOrders();

  Future<List<OrderEntity>> getScopedOrders({
    String? categorySlug,
    String? status,
  }) async {
    final response = await apiClient.get(
      '/orders/my',
      queryParameters: {
        if (categorySlug != null && categorySlug.trim().isNotEmpty)
          'categorySlug': categorySlug.trim(),
        if (status != null && status.trim().isNotEmpty) 'status': status.trim(),
      },
    );
    return _unwrapList(response.data)
        .whereType<Map>()
        .map((e) => OrderEntity.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<Map<String, dynamic>> getMyOrderStats({String? categorySlug}) async {
    final response = await apiClient.get(
      '/orders/my/stats',
      queryParameters: {
        if (categorySlug != null && categorySlug.trim().isNotEmpty)
          'categorySlug': categorySlug.trim(),
      },
    );
    return _unwrapObject(response.data);
  }

  Future<OrderEntity> getBuyerOrderById(
    String orderId, {
    String? categorySlug,
  }) async {
    final response = await apiClient.get(
      '/orders/$orderId',
      queryParameters: {
        if (categorySlug != null && categorySlug.trim().isNotEmpty)
          'categorySlug': categorySlug.trim(),
      },
    );
    return OrderEntity.fromJson(_unwrapObject(response.data));
  }

  Future<List<OrderEntity>> getSellerIncomingOrders({
    String? categorySlug,
    String? status,
  }) async {
    final response = await apiClient.get(
      '/orders/seller/incoming',
      queryParameters: {
        if (categorySlug != null && categorySlug.trim().isNotEmpty)
          'categorySlug': categorySlug.trim(),
        if (status != null && status.trim().isNotEmpty) 'status': status.trim(),
      },
    );
    return _unwrapList(response.data)
        .whereType<Map>()
        .map((e) => OrderEntity.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<Map<String, dynamic>> getSellerOrderStats({
    String? categorySlug,
  }) async {
    final response = await apiClient.get(
      '/orders/seller/stats',
      queryParameters: {
        if (categorySlug != null && categorySlug.trim().isNotEmpty)
          'categorySlug': categorySlug.trim(),
      },
    );
    return _unwrapObject(response.data);
  }

  Future<OrderEntity> getSellerOrderById(
    String orderId, {
    String? categorySlug,
  }) async {
    final response = await apiClient.get(
      '/orders/seller/$orderId',
      queryParameters: {
        if (categorySlug != null && categorySlug.trim().isNotEmpty)
          'categorySlug': categorySlug.trim(),
      },
    );
    return OrderEntity.fromJson(_unwrapObject(response.data));
  }

  Future<OrderEntity> getOrderById(String orderId) async {
    final response = await apiClient.get('/orders/$orderId');
    return OrderEntity.fromJson(_unwrapObject(response.data));
  }

  Future<OrderPaymentEntity> submitTransferProof({
    required String orderId,
    required String transferProofStorageKey,
    String? transferReference,
  }) async {
    final response = await apiClient.post(
      '/orders/$orderId/payment/transfer-proof',
      data: {
        'transferProofStorageKey': transferProofStorageKey,
        if (transferReference != null && transferReference.trim().isNotEmpty)
          'transferReference': transferReference.trim(),
      },
    );
    return OrderPaymentEntity.fromJson(_unwrapObject(response.data));
  }

  Future<Map<String, dynamic>> requestCancellation({
    required String orderId,
    required String reason,
  }) async {
    final response = await apiClient.post(
      '/orders/$orderId/cancel',
      data: {'reason': reason.trim()},
    );
    return _unwrapObject(response.data);
  }

  Future<OrderEntity> transitionBySeller({
    required String orderId,
    required String toStatus,
    String? reason,
  }) async {
    final response = await apiClient.post(
      '/orders/$orderId/seller/transition',
      data: {
        'toStatus': toStatus,
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
    );
    return OrderEntity.fromJson(_unwrapObject(response.data));
  }

  Future<OrderPaymentEntity> reviewTransferBySeller({
    required String orderId,
    required String decision, // APPROVE | REJECT
    String? note,
  }) async {
    final response = await apiClient.post(
      '/orders/$orderId/seller/payment/review',
      data: {
        'decision': decision,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
    );
    return OrderPaymentEntity.fromJson(_unwrapObject(response.data));
  }

  Future<Map<String, dynamic>> addShipmentEvent({
    required String orderId,
    required String status,
    required String description,
    String? location,
    String? carrierName,
    String? trackingNumber,
  }) async {
    final response = await apiClient.post(
      '/orders/$orderId/shipment/events',
      data: {
        'status': status,
        'description': description.trim(),
        if (location != null && location.trim().isNotEmpty)
          'location': location.trim(),
        if (carrierName != null && carrierName.trim().isNotEmpty)
          'carrierName': carrierName.trim(),
        if (trackingNumber != null && trackingNumber.trim().isNotEmpty)
          'trackingNumber': trackingNumber.trim(),
      },
    );
    return _unwrapObject(response.data);
  }
}
