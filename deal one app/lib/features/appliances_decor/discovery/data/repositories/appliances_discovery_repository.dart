import 'package:dio/dio.dart';
import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/features/appliances_decor/discovery/domain/models/appliances_discovery_models.dart';

abstract class AppliancesDiscoveryRepository {
  Future<DiscoveryFeedPage> fetchDiscoveryFeed({
    String? subcategorySlug,
    String? query,
    String? condition,
    double? minPrice,
    double? maxPrice,
    bool hasDiscount = false,
    bool hasWarranty = false,
    int? governorateId,
    int? cityId,
    List<String> preferredCategories = const [],
    String? cursor,
    int limit = 20,
    CancelToken? cancelToken,
  });

  Future<DailyHighlightsModel> fetchDailyHighlights({int limit = 6});

  Future<List<EditorialCollectionModel>> fetchEditorialCollections({
    int limit = 10,
  });

  Future<CollectionDetailsPage> fetchCollectionDetails(
    String slug, {
    String? cursor,
    int limit = 20,
  });

  Future<List<DiscoveryProductItem>> fetchSimilarProducts(
    String productId, {
    int limit = 12,
  });
}

class AppliancesDiscoveryRepositoryImpl implements AppliancesDiscoveryRepository {
  final ApiClient _apiClient;

  AppliancesDiscoveryRepositoryImpl(this._apiClient);

  @override
  Future<DiscoveryFeedPage> fetchDiscoveryFeed({
    String? subcategorySlug,
    String? query,
    String? condition,
    double? minPrice,
    double? maxPrice,
    bool hasDiscount = false,
    bool hasWarranty = false,
    int? governorateId,
    int? cityId,
    List<String> preferredCategories = const [],
    String? cursor,
    int limit = 20,
    CancelToken? cancelToken,
  }) async {
    final params = <String, dynamic>{
      'limit': limit,
      if (subcategorySlug != null && subcategorySlug.trim().isNotEmpty)
        'subcategorySlug': subcategorySlug.trim(),
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      if (condition != null && condition.trim().isNotEmpty)
        'condition': condition.trim(),
      'minPrice': ?minPrice,
      'maxPrice': ?maxPrice,
      if (hasDiscount) 'hasDiscount': 'true',
      if (hasWarranty) 'hasWarranty': 'true',
      'governorateId': ?governorateId,
      'cityId': ?cityId,
      if (preferredCategories.isNotEmpty)
        'preferredCategories': preferredCategories.join(','),
      if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
    };

    final response = await _apiClient.get(
      '/marketplace/electronics-decor/discovery',
      queryParameters: params,
      cancelToken: cancelToken,
    );
    final payload = _unwrapMap(response.data);
    return DiscoveryFeedPage.fromJson(payload);
  }

  @override
  Future<DailyHighlightsModel> fetchDailyHighlights({int limit = 6}) async {
    final response = await _apiClient.get(
      '/marketplace/electronics-decor/daily-highlights',
      queryParameters: {'limit': limit},
    );
    final payload = _unwrapMap(response.data);
    return DailyHighlightsModel.fromJson(payload);
  }

  @override
  Future<List<EditorialCollectionModel>> fetchEditorialCollections({
    int limit = 10,
  }) async {
    final response = await _apiClient.get(
      '/marketplace/electronics-decor/collections',
      queryParameters: {'limit': limit},
    );
    final list = _unwrapList(response.data);
    return list
        .whereType<Map<String, dynamic>>()
        .map(EditorialCollectionModel.fromJson)
        .toList();
  }

  @override
  Future<CollectionDetailsPage> fetchCollectionDetails(
    String slug, {
    String? cursor,
    int limit = 20,
  }) async {
    final response = await _apiClient.get(
      '/marketplace/electronics-decor/collections/$slug',
      queryParameters: {
        'limit': limit,
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );
    final payload = _unwrapMap(response.data);
    return CollectionDetailsPage.fromJson(payload);
  }

  @override
  Future<List<DiscoveryProductItem>> fetchSimilarProducts(
    String productId, {
    int limit = 12,
  }) async {
    final response = await _apiClient.get(
      '/marketplace/electronics-decor/products/$productId/similar',
      queryParameters: {'limit': limit},
    );
    final payload = _unwrapMap(response.data);
    final rawItems = (payload['items'] as List?) ?? const [];
    return rawItems
        .whereType<Map<String, dynamic>>()
        .map(DiscoveryProductItem.fromJson)
        .toList();
  }

  Map<String, dynamic> _unwrapMap(dynamic data) {
    if (data is Map<String, dynamic>) {
      if (data['data'] is Map<String, dynamic>) {
        return data['data'] as Map<String, dynamic>;
      }
      return data;
    }
    return const {};
  }

  List<dynamic> _unwrapList(dynamic data) {
    if (data is List) return data;
    if (data is Map<String, dynamic> && data['data'] is List) {
      return data['data'] as List;
    }
    return const [];
  }
}
