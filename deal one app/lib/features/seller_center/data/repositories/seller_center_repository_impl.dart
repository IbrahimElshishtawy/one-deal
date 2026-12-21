import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/network/api_endpoints.dart';
import 'package:market_space/features/seller_center/domain/entities/my_ads_models.dart';
import 'package:market_space/features/seller_center/domain/entities/property_workspace_models.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';
import 'package:market_space/features/seller_center/domain/repositories/seller_center_repository.dart';

class SellerCenterRepositoryImpl implements SellerCenterRepository {
  final ApiClient apiClient;

  const SellerCenterRepositoryImpl({required this.apiClient});

  Map<String, dynamic> _unwrapMap(dynamic raw) {
    if (raw is Map) {
      final inner = raw['data'] is Map ? raw['data'] as Map : raw;
      return Map<String, dynamic>.from(inner);
    }
    return const {};
  }

  @override
  Future<SellerDashboardEntity> getDashboard({String? categorySlug}) async {
    final res = await apiClient.get(
      ApiEndpoints.sellerCenterDashboard,
      queryParameters: {
        if (categorySlug != null && categorySlug.isNotEmpty)
          'categorySlug': categorySlug,
      },
    );
    return SellerDashboardEntity.fromJson(_unwrapMap(res.data));
  }

  @override
  Future<({List<SellerListingItemEntity> items, int total, int totalPages})>
      getSellerListings({
    String? status,
    String? availability,
    String? categoryId,
    String? categorySlug,
    String? subcategoryId,
    double? minPrice,
    double? maxPrice,
    String? createdFrom,
    String? createdTo,
    String? expiresBefore,
    String? search,
    String? sort,
    int page = 1,
    int limit = 20,
  }) async {
    final res = await apiClient.get(
      ApiEndpoints.sellerCenterListings,
      queryParameters: {
        'page': page,
        'limit': limit,
        if (status != null && status.isNotEmpty && status != 'all')
          'status': status,
        if (availability != null &&
            availability.isNotEmpty &&
            availability != 'all')
          'availability': availability,
        if (categoryId != null && categoryId.isNotEmpty)
          'categoryId': categoryId,
        if (categorySlug != null && categorySlug.isNotEmpty)
          'categorySlug': categorySlug,
        if (subcategoryId != null && subcategoryId.isNotEmpty)
          'subcategoryId': subcategoryId,
        'minPrice': ?minPrice,
        'maxPrice': ?maxPrice,
        if (createdFrom != null && createdFrom.isNotEmpty)
          'createdFrom': createdFrom,
        if (createdTo != null && createdTo.isNotEmpty) 'createdTo': createdTo,
        if (expiresBefore != null && expiresBefore.isNotEmpty)
          'expiresBefore': expiresBefore,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (sort != null && sort.isNotEmpty) 'sort': sort,
      },
    );
    final data = _unwrapMap(res.data);
    final rawItems = data['items'] is List ? data['items'] as List : const [];
    final items = rawItems
        .whereType<Map>()
        .map((m) =>
            SellerListingItemEntity.fromJson(Map<String, dynamic>.from(m)))
        .toList();
    final meta = data['meta'] is Map
        ? Map<String, dynamic>.from(data['meta'] as Map)
        : const <String, dynamic>{};
    return (
      items: items,
      total: (meta['total'] is num) ? (meta['total'] as num).toInt() : items.length,
      totalPages:
          (meta['totalPages'] is num) ? (meta['totalPages'] as num).toInt() : 1,
    );
  }

  @override
  Future<SellerListingDetailEntity> getSellerListingDetail(
    String listingId,
  ) async {
    final res = await apiClient.get(
      ApiEndpoints.sellerCenterListingDetail(listingId),
    );
    return SellerListingDetailEntity.fromJson(_unwrapMap(res.data));
  }

  @override
  Future<PropertyWorkspaceEntity> getPropertyWorkspace(String listingId) async {
    final res = await apiClient.get(
      ApiEndpoints.sellerCenterListingWorkspace(listingId),
    );
    return PropertyWorkspaceEntity.fromJson(_unwrapMap(res.data));
  }

  @override
  Future<PropertyInterestedEntity> getPropertyInterested(
    String listingId, {
    String section = 'all',
    int limit = 20,
  }) async {
    final res = await apiClient.get(
      ApiEndpoints.sellerCenterListingInterested(listingId),
      queryParameters: {'section': section, 'limit': limit},
    );
    return PropertyInterestedEntity.fromJson(_unwrapMap(res.data));
  }

  @override
  Future<String> initiatePropertyOutreach(
    String listingId, {
    required String buyerUserId,
    required String message,
    double? offerPrice,
    String? idempotencyKey,
  }) async {
    final res = await apiClient.post(
      ApiEndpoints.sellerCenterListingOutreach(listingId),
      data: {
        'buyerUserId': buyerUserId,
        'message': message,
        'offerPrice': ?offerPrice,
        'idempotencyKey': ?idempotencyKey,
      },
    );
    final data = _unwrapMap(res.data);
    return data['conversationId']?.toString() ?? '';
  }

  @override
  Future<CloseDealResultEntity> closePropertyDeal(
    String listingId, {
    required String dealType,
    required bool viaDealOne,
    required double finalPrice,
    String? buyerUserId,
    String? buyerName,
    String? notes,
    String? idempotencyKey,
  }) async {
    final res = await apiClient.post(
      ApiEndpoints.sellerCenterListingCloseDeal(listingId),
      data: {
        'dealType': dealType,
        'viaDealOne': viaDealOne,
        'finalPrice': finalPrice,
        'buyerUserId': ?buyerUserId,
        if (buyerName != null && buyerName.trim().isNotEmpty)
          'buyerName': buyerName.trim(),
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        'idempotencyKey': ?idempotencyKey,
      },
    );
    return CloseDealResultEntity.fromJson(_unwrapMap(res.data));
  }

  @override
  Future<MyAdsStatusCounts> getSellerListingsStats({
    String? categorySlug,
  }) async {
    final res = await apiClient.get(
      ApiEndpoints.sellerCenterListingsStats,
      queryParameters: {
        if (categorySlug != null && categorySlug.isNotEmpty)
          'categorySlug': categorySlug,
      },
    );
    return MyAdsStatusCounts.fromJson(_unwrapMap(res.data));
  }

  @override
  Future<ListingAnalyticsEntity> getListingAnalytics(String listingId) async {
    final res = await apiClient.get(
      ApiEndpoints.sellerCenterListingAnalytics(listingId),
    );
    return ListingAnalyticsEntity.fromJson(_unwrapMap(res.data));
  }

  @override
  Future<String> duplicateListingAsDraft(String listingId) async {
    final res = await apiClient.post(
      ApiEndpoints.sellerCenterListingDuplicate(listingId),
    );
    final data = _unwrapMap(res.data);
    return data['id']?.toString() ?? '';
  }

  @override
  Future<void> renewListing(String listingId) async {
    await apiClient.post(ApiEndpoints.sellerCenterListingRenew(listingId));
  }

  @override
  Future<({int succeeded, int failed})> bulkListingAction({
    required String action,
    required List<String> listingIds,
  }) async {
    final res = await apiClient.post(
      ApiEndpoints.sellerCenterListingsBulk,
      data: {'action': action, 'listingIds': listingIds},
    );
    final data = _unwrapMap(res.data);
    return (
      succeeded: (data['succeeded'] is num)
          ? (data['succeeded'] as num).toInt()
          : 0,
      failed: (data['failed'] is num) ? (data['failed'] as num).toInt() : 0,
    );
  }

  @override
  Future<void> updateListingPublicationStatus(
    String listingId,
    String status,
  ) async {
    await apiClient.patch(
      '${ApiEndpoints.listings}/$listingId/status',
      data: {'status': status},
    );
  }

  @override
  Future<void> updateListingAvailability(
    String listingId,
    String availability,
  ) async {
    await apiClient.patch(
      '${ApiEndpoints.listings}/$listingId/availability',
      data: {'availabilityStatus': availability},
    );
  }

  @override
  Future<void> submitListingForModeration(String listingId) async {
    await apiClient.post('${ApiEndpoints.listings}/$listingId/submit');
  }

  @override
  Future<void> updateListingDetails(
    String listingId, {
    String? title,
    String? description,
    double? price,
    List<String>? mediaKeys,
    String? city,
    String? governorate,
    String? district,
    String? fullAddress,
    int? availableQuantity,
    Map<String, dynamic>? attributes,
  }) async {
    final payload = <String, dynamic>{};
    if (title != null && title.trim().isNotEmpty) {
      payload['title'] = title.trim();
    }
    if (description != null && description.trim().isNotEmpty) {
      payload['description'] = description.trim();
    }
    if (price != null) {
      payload['price'] = price;
    }
    if (mediaKeys != null) {
      payload['mediaKeys'] = mediaKeys;
    }
    if (city != null) {
      payload['city'] = city.trim();
    }
    if (governorate != null) {
      payload['governorate'] = governorate.trim();
    }
    if (district != null) {
      payload['district'] = district.trim();
    }
    if (fullAddress != null) {
      payload['fullAddress'] = fullAddress.trim();
    }
    if (availableQuantity != null) {
      payload['availableQuantity'] = availableQuantity;
    }
    if (attributes != null) {
      payload['attributes'] = attributes;
    }
    if (payload.isEmpty) return;
    await apiClient.patch(
      '${ApiEndpoints.listings}/$listingId',
      data: payload,
    );
  }

  @override
  Future<void> deleteListing(String listingId) async {
    await apiClient.delete('${ApiEndpoints.listings}/$listingId');
  }

  @override
  Future<SellerInteractionsResultEntity> getInteractions({
    String? listingId,
    String? categorySlug,
    String? type,
    int page = 1,
    int limit = 20,
  }) async {
    final res = await apiClient.get(
      ApiEndpoints.sellerCenterInteractions,
      queryParameters: {
        'page': page,
        'limit': limit,
        if (listingId != null && listingId.isNotEmpty) 'listingId': listingId,
        if (categorySlug != null && categorySlug.isNotEmpty)
          'categorySlug': categorySlug,
        if (type != null && type.isNotEmpty && type != 'all') 'type': type,
      },
    );
    return SellerInteractionsResultEntity.fromJson(_unwrapMap(res.data));
  }

  @override
  Future<List<SellerInboxConversationEntity>> getSellerConversations({
    String? listingId,
    String? categorySlug,
    String? search,
    bool unreadOnly = false,
    int page = 1,
    int limit = 20,
  }) async {
    final res = await apiClient.get(
      ApiEndpoints.sellerCenterConversations,
      queryParameters: {
        'page': page,
        'limit': limit,
        if (listingId != null && listingId.isNotEmpty) 'listingId': listingId,
        if (categorySlug != null && categorySlug.isNotEmpty)
          'categorySlug': categorySlug,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (unreadOnly) 'unreadOnly': 'true',
      },
    );
    final data = _unwrapMap(res.data);
    final rawItems = data['items'] is List ? data['items'] as List : const [];
    return rawItems
        .whereType<Map>()
        .map((m) => SellerInboxConversationEntity.fromJson(
              Map<String, dynamic>.from(m),
            ))
        .toList();
  }

  @override
  Future<List<SellerDealEntity>> getDeals({
    SellerDealStatus? status,
    String? categorySlug,
    String? search,
    int page = 1,
    int limit = 20,
  }) async {
    final res = await apiClient.get(
      ApiEndpoints.sellerCenterDeals,
      queryParameters: {
        'page': page,
        'limit': limit,
        if (status != null) 'status': status.apiValue,
        if (categorySlug != null && categorySlug.isNotEmpty)
          'categorySlug': categorySlug,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
    );
    final data = _unwrapMap(res.data);
    final rawItems = data['items'] is List ? data['items'] as List : const [];
    return rawItems
        .whereType<Map>()
        .map((m) => SellerDealEntity.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  @override
  Future<SellerDealEntity> createDeal({
    required String listingId,
    required String customerName,
    String? customerReference,
    double? agreedPrice,
    SellerDealStatus status = SellerDealStatus.newInquiry,
    String? notes,
  }) async {
    final res = await apiClient.post(
      ApiEndpoints.sellerCenterDeals,
      data: {
        'listingId': listingId,
        'customerName': customerName.trim(),
        if (customerReference != null && customerReference.trim().isNotEmpty)
          'customerReference': customerReference.trim(),
        'agreedPrice': ?agreedPrice,
        'status': status.apiValue,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );
    return SellerDealEntity.fromJson(_unwrapMap(res.data));
  }

  @override
  Future<SellerDealEntity> updateDeal(
    String dealId, {
    SellerDealStatus? status,
    double? agreedPrice,
    String? notes,
  }) async {
    final res = await apiClient.patch(
      ApiEndpoints.sellerCenterDealById(dealId),
      data: {
        if (status != null) 'status': status.apiValue,
        'agreedPrice': ?agreedPrice,
        'notes': ?notes,
      },
    );
    return SellerDealEntity.fromJson(_unwrapMap(res.data));
  }

  @override
  Future<void> deleteDeal(String dealId) async {
    await apiClient.delete(ApiEndpoints.sellerCenterDealById(dealId));
  }

  @override
  Future<SellerAnalyticsEntity> getAnalytics({
    String range = '30d',
    String? categorySlug,
  }) async {
    final res = await apiClient.get(
      ApiEndpoints.sellerCenterAnalytics,
      queryParameters: {
        'range': range,
        if (categorySlug != null && categorySlug.isNotEmpty)
          'categorySlug': categorySlug,
      },
    );
    return SellerAnalyticsEntity.fromJson(_unwrapMap(res.data));
  }
}
