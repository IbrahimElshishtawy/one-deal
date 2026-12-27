import 'package:dio/dio.dart';
import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/features/video_tours/data/models/video_tour_reel_model.dart';
import 'package:market_space/features/video_tours/domain/entities/video_tour_reel.dart';

class VideoToursRemoteDataSource {
  final ApiClient apiClient;

  const VideoToursRemoteDataSource({required this.apiClient});

  Future<VideoToursFeedPage> getFeed({
    required ReelFeedTab tab,
    required ReelSectionFilter section,
    String? cursor,
    int limit = 10,
    String? locationQuery,
    String? searchQuery,
  }) async {
    final queryParams = <String, dynamic>{
      'limit': limit,
      'tab': tab.apiValue,
      if (section.categorySlug.isNotEmpty) 'categorySlug': section.categorySlug,
      if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      if (locationQuery != null && locationQuery.isNotEmpty)
        'location': locationQuery,
      if (searchQuery != null && searchQuery.isNotEmpty) 'q': searchQuery,
    };

    final response = await apiClient.get(
      '/video-feed',
      queryParameters: queryParams,
    );

    final raw = response.data;
    final data = raw is Map && raw['data'] is Map
        ? Map<String, dynamic>.from(raw['data'] as Map)
        : (raw is Map ? Map<String, dynamic>.from(raw) : const <String, dynamic>{});

    final rawItems = data['items'];
    final items = rawItems is List
        ? rawItems
              .whereType<Map>()
              .map(
                (item) => VideoTourReelModel.fromJson(
                  Map<String, dynamic>.from(item),
                ).toEntity(),
              )
              .toList(growable: false)
        : const <VideoTourReel>[];

    final nextCursor = data['nextCursor']?.toString();
    return VideoToursFeedPage(
      items: items,
      nextCursor: nextCursor,
      hasMore: nextCursor != null && nextCursor.isNotEmpty,
    );
  }

  /// Toggles reel like. Falls back gracefully if the Reels engagement endpoint
  /// is not yet deployed on the backend.
  Future<bool> toggleLike({
    required String reelId,
    required bool currentlyLiked,
  }) async {
    final desired = !currentlyLiked;
    try {
      if (desired) {
        await apiClient.post('/video-feed/$reelId/like');
      } else {
        await apiClient.delete('/video-feed/$reelId/like');
      }
      return desired;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404 || e.response?.statusCode == 501) {
        return desired;
      }
      rethrow;
    }
  }

  /// Wires bookmark directly to Deal One's existing `/favorites` API.
  Future<bool> toggleBookmark({
    required String reelId,
    required String listingId,
    required bool currentlyBookmarked,
  }) async {
    final desired = !currentlyBookmarked;
    try {
      if (desired) {
        await apiClient.post('/favorites', data: {'listingId': listingId});
      } else {
        await apiClient.delete('/favorites/$listingId');
      }
      return desired;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404 || e.response?.statusCode == 501) {
        return desired;
      }
      rethrow;
    }
  }

  /// Toggles creator follow with graceful 404/501 fallback.
  Future<bool> followCreator({
    required String creatorId,
    required bool currentlyFollowing,
  }) async {
    final desired = !currentlyFollowing;
    if (creatorId.isEmpty) return desired;
    try {
      if (desired) {
        await apiClient.post('/accounts/$creatorId/follow');
      } else {
        await apiClient.delete('/accounts/$creatorId/follow');
      }
      return desired;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404 || e.response?.statusCode == 501) {
        return desired;
      }
      rethrow;
    }
  }

  /// Fire-and-forget view tracking.
  Future<void> trackView({
    required String reelId,
    int watchedSeconds = 0,
  }) async {
    try {
      await apiClient.post(
        '/video-feed/$reelId/view',
        data: {'watchedSeconds': watchedSeconds},
      );
    } catch (_) {
      // Non-blocking telemetry
    }
  }

  Future<List<ReelComment>> getComments(String reelId) async {
    try {
      final response = await apiClient.get('/video-feed/$reelId/comments');
      final raw = response.data;
      final list = raw is Map && raw['items'] is List
          ? raw['items'] as List
          : (raw is List ? raw : const []);
      return list
          .whereType<Map>()
          .map((m) {
            final map = Map<String, dynamic>.from(m);
            return ReelComment(
              id: (map['id'] ?? '').toString(),
              authorName: (map['authorName'] ?? 'مستخدم').toString(),
              authorAvatarUrl: map['authorAvatarUrl']?.toString(),
              text: (map['text'] ?? '').toString(),
              createdAtLabel: (map['createdAtLabel'] ?? 'منذ قليل').toString(),
              likesCount: (map['likesCount'] as num?)?.toInt() ?? 0,
            );
          })
          .toList(growable: false);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404 || e.response?.statusCode == 501) {
        return const [];
      }
      rethrow;
    }
  }

  Future<ReelComment> postComment({
    required String reelId,
    required String text,
  }) async {
    try {
      final response = await apiClient.post(
        '/video-feed/$reelId/comments',
        data: {'text': text},
      );
      final raw = response.data;
      if (raw is Map) {
        final map = Map<String, dynamic>.from(raw);
        return ReelComment(
          id: (map['id'] ?? DateTime.now().millisecondsSinceEpoch.toString())
              .toString(),
          authorName: (map['authorName'] ?? 'أنت').toString(),
          authorAvatarUrl: map['authorAvatarUrl']?.toString(),
          text: (map['text'] ?? text).toString(),
          createdAtLabel: 'الآن',
          likesCount: 0,
        );
      }
    } on DioException catch (e) {
      if (e.response?.statusCode != 404 && e.response?.statusCode != 501) {
        rethrow;
      }
    }
    return ReelComment(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      authorName: 'أنت',
      text: text,
      createdAtLabel: 'الآن',
      likesCount: 0,
    );
  }
}
