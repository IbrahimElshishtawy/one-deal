import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/network/api_endpoints.dart';
import 'package:market_space/features/buyer_journey/data/dto/buyer_journey_dtos.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_interest_status.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_journey_models.dart';
import 'package:market_space/features/buyer_journey/domain/repositories/buyer_journey_repository.dart';

/// Production ApiClient-backed repository for Buyer Journey Center.
/// Reuses existing Dio instance, AuthInterceptor (single-flight token refresh),
/// and ErrorMapper.
class BuyerJourneyRepositoryImpl implements BuyerJourneyRepository {
  final ApiClient apiClient;

  BuyerJourneyRepositoryImpl({required this.apiClient});

  Map<String, dynamic> _unwrapMap(dynamic body) {
    if (body is Map<String, dynamic>) {
      if (body['data'] is Map<String, dynamic> && !body.containsKey('meta')) {
        return body['data'] as Map<String, dynamic>;
      }
      return body;
    }
    return const {};
  }

  @override
  Future<BuyerFavoritesPage> getFavorites({
    int page = 1,
    int limit = 50,
    String? categorySlug,
    String? interestStatusFilter,
    String? collectionId,
    String? search,
    BuyerSortOption sortBy = BuyerSortOption.newestSaved,
    bool includeUnavailable = true,
  }) async {
    final query = <String, dynamic>{
      'page': page,
      'limit': limit,
      'sortBy': sortBy.apiValue,
      'includeUnavailable': includeUnavailable,
      if (categorySlug != null && categorySlug != 'all')
        'categorySlug': categorySlug,
      if (interestStatusFilter != null && interestStatusFilter.isNotEmpty)
        'interestStatus': interestStatusFilter,
      if (collectionId != null && collectionId.isNotEmpty)
        'collectionId': collectionId,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    };

    final response = await apiClient.get<dynamic>(
      ApiEndpoints.favorites,
      queryParameters: query,
    );
    final raw = response.data;

    List<dynamic> dataList = const [];
    Map<String, dynamic> meta = const {};

    if (raw is Map<String, dynamic>) {
      if (raw['data'] is List) {
        dataList = raw['data'] as List;
        if (raw['meta'] is Map<String, dynamic>) {
          meta = raw['meta'] as Map<String, dynamic>;
        }
      } else if (raw['data'] is Map<String, dynamic>) {
        final inner = raw['data'] as Map<String, dynamic>;
        dataList = (inner['data'] as List?) ?? const [];
        if (inner['meta'] is Map<String, dynamic>) {
          meta = inner['meta'] as Map<String, dynamic>;
        }
      }
    } else if (raw is List) {
      dataList = raw;
    }

    final items = dataList
        .whereType<Map<String, dynamic>>()
        .map(BuyerJourneyMapper.favoriteItemFromJson)
        .toList(growable: false);

    return BuyerFavoritesPage(
      items: items,
      total: (meta['total'] as num?)?.toInt() ?? items.length,
      page: (meta['page'] as num?)?.toInt() ?? page,
      limit: (meta['limit'] as num?)?.toInt() ?? limit,
      totalPages: (meta['totalPages'] as num?)?.toInt() ?? 1,
    );
  }

  @override
  Future<List<BuyerCollection>> getCollections({
    int page = 1,
    int limit = 50,
  }) async {
    final response = await apiClient.get<dynamic>(
      ApiEndpoints.favoriteCollections,
      queryParameters: {'page': page, 'limit': limit},
    );
    final raw = response.data;

    List<dynamic> dataList = const [];
    if (raw is Map<String, dynamic>) {
      if (raw['data'] is List) {
        dataList = raw['data'] as List;
      } else if (raw['data'] is Map<String, dynamic>) {
        dataList = ((raw['data'] as Map<String, dynamic>)['data'] as List?) ??
            const [];
      }
    } else if (raw is List) {
      dataList = raw;
    }

    return dataList
        .whereType<Map<String, dynamic>>()
        .map(BuyerJourneyMapper.collectionFromJson)
        .toList(growable: false);
  }

  @override
  Future<BuyerCollection> createCollection({
    required String name,
    String? description,
    String? colorHex,
  }) async {
    final response = await apiClient.post<dynamic>(
      ApiEndpoints.favoriteCollections,
      data: {
        'name': name,
        if (description != null && description.trim().isNotEmpty)
          'description': description.trim(),
        if (colorHex != null && colorHex.trim().isNotEmpty)
          'colorHex': colorHex.trim(),
      },
    );
    return BuyerJourneyMapper.collectionFromJson(_unwrapMap(response.data));
  }

  @override
  Future<BuyerCollection> updateCollection({
    required String collectionId,
    String? name,
    String? description,
    String? colorHex,
  }) async {
    final response = await apiClient.patch<dynamic>(
      ApiEndpoints.favoriteCollectionById(collectionId),
      data: {
        'name': ?name,
        'description': ?description,
        'colorHex': ?colorHex,
      },
    );
    return BuyerJourneyMapper.collectionFromJson(_unwrapMap(response.data));
  }

  @override
  Future<void> deleteCollection(String collectionId) async {
    await apiClient.delete<dynamic>(
      ApiEndpoints.favoriteCollectionById(collectionId),
    );
  }

  @override
  Future<void> addListingToCollection({
    required String collectionId,
    required String listingId,
  }) async {
    await apiClient.post<dynamic>(
      ApiEndpoints.favoriteCollectionItems(collectionId),
      data: {'listingId': listingId},
    );
  }

  @override
  Future<void> removeListingFromCollection({
    required String collectionId,
    required String listingId,
  }) async {
    await apiClient.delete<dynamic>(
      ApiEndpoints.favoriteCollectionItem(collectionId, listingId),
    );
  }

  @override
  Future<BuyerInterestStatus?> updateInterestStatus({
    required String listingId,
    required BuyerInterestStatus? interestStatus,
  }) async {
    final response = await apiClient.patch<dynamic>(
      ApiEndpoints.favoriteInterest(listingId),
      data: {'interestStatus': interestStatus?.apiValue},
    );
    final map = _unwrapMap(response.data);
    return BuyerInterestStatus.fromApi(map['interestStatus'] as String?);
  }

  @override
  Future<String> upsertPrivateNote({
    required String listingId,
    required String? note,
  }) async {
    final response = await apiClient.patch<dynamic>(
      ApiEndpoints.favoriteNote(listingId),
      data: {'note': note},
    );
    final map = _unwrapMap(response.data);
    return (map['privateNote'] as String?) ?? '';
  }

  @override
  Future<void> removeFavorite(String listingId) async {
    await apiClient.delete<dynamic>(ApiEndpoints.favoriteItem(listingId));
  }

  @override
  Future<BuyerComparisonResult> compareListings(List<String> listingIds) async {
    final response = await apiClient.post<dynamic>(
      ApiEndpoints.favoritesCompare,
      data: {'listingIds': listingIds},
    );
    return BuyerJourneyMapper.comparisonResultFromJson(
      _unwrapMap(response.data),
    );
  }
}
