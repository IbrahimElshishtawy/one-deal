import 'package:dio/dio.dart';
import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/widgets/cards/models/listing_card_view_data.dart';
import 'package:market_space/features/seller_profile/data/models/seller_profile_model.dart';
import 'package:market_space/features/seller_profile/domain/entities/seller_profile.dart';

class SellerProfileRemoteDataSource {
  final ApiClient apiClient;

  const SellerProfileRemoteDataSource({required this.apiClient});

  Future<SellerProfile> getProfile(String sellerId) async {
    final response = await apiClient.get('/accounts/$sellerId');
    final raw = response.data;
    final map = raw is Map && raw['data'] is Map
        ? Map<String, dynamic>.from(raw['data'] as Map)
        : (raw is Map
              ? Map<String, dynamic>.from(raw)
              : <String, dynamic>{'id': sellerId});
    return SellerProfileModel.fromJson(map);
  }

  Future<SellerListingsPageResult> getListings({
    required String sellerId,
    String section = 'all',
    int page = 1,
    int limit = 20,
  }) async {
    final response = await apiClient.get(
      '/listings',
      queryParameters: {
        'accountId': sellerId,
        if (section != 'all' && section.isNotEmpty) 'categorySlug': section,
        'page': page,
        'limit': limit,
      },
    );
    final raw = response.data;
    final map = raw is Map && raw['data'] is Map
        ? Map<String, dynamic>.from(raw['data'] as Map)
        : (raw is Map
              ? Map<String, dynamic>.from(raw)
              : const <String, dynamic>{});
    final list = map['items'] ?? map['data'] ?? (raw is List ? raw : const []);
    final items = list is List
        ? list
              .whereType<Map>()
              .map(
                (m) => SellerProfileModel.listingToCardViewData(
                  Map<String, dynamic>.from(m),
                ),
              )
              .toList(growable: false)
        : const <ListingCardViewData>[];

    final totalPages = (map['totalPages'] as num?)?.toInt();
    final hasMore = totalPages != null
        ? page < totalPages
        : items.length >= limit;

    return SellerListingsPageResult(items: items, page: page, hasMore: hasMore);
  }

  Future<SellerReviewsPageResult> getReviews({
    required String sellerId,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final response = await apiClient.get(
        '/sellers/$sellerId/reviews',
        queryParameters: {'page': page, 'limit': limit},
      );
      final raw = response.data;
      final map = raw is Map && raw['data'] is Map
          ? Map<String, dynamic>.from(raw['data'] as Map)
          : (raw is Map
                ? Map<String, dynamic>.from(raw)
                : const <String, dynamic>{});
      final list =
          map['items'] ?? map['data'] ?? (raw is List ? raw : const []);
      final items = list is List
          ? list
                .whereType<Map>()
                .map(
                  (m) => SellerProfileModel.reviewFromJson(
                    Map<String, dynamic>.from(m),
                  ),
                )
                .toList(growable: false)
          : const <SellerReview>[];
      return SellerReviewsPageResult(
        items: items,
        page: page,
        hasMore: items.length >= limit,
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404 || e.response?.statusCode == 501) {
        return SellerReviewsPageResult(
          items: const [],
          page: page,
          hasMore: false,
        );
      }
      rethrow;
    }
  }

  Future<bool> toggleFollow({
    required String sellerId,
    required bool currentlyFollowing,
  }) async {
    final desired = !currentlyFollowing;
    try {
      if (desired) {
        await apiClient.post('/accounts/$sellerId/follow');
      } else {
        await apiClient.delete('/accounts/$sellerId/follow');
      }
      return desired;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404 || e.response?.statusCode == 501) {
        return desired;
      }
      rethrow;
    }
  }

  Future<void> reportSeller({
    required String sellerId,
    required String reason,
  }) async {
    try {
      await apiClient.post(
        '/moderation/reports',
        data: {
          'targetType': 'ACCOUNT',
          'targetId': sellerId,
          'reason': reason,
        },
      );
    } on DioException catch (e) {
      if (e.response?.statusCode != 404 && e.response?.statusCode != 501) {
        rethrow;
      }
    }
  }
}
