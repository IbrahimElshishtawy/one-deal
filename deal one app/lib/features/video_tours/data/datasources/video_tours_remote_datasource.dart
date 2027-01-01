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
      if (tab == ReelFeedTab.following) 'following': 'true',
      if (section.categorySlug.isNotEmpty) 'sectionSlug': section.categorySlug,
      if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
    };

    final response = await apiClient.get(
      '/reels/feed',
      queryParameters: queryParams,
    );

    return _parseFeedPage(response.data);
  }

  Future<VideoToursFeedPage> getSavedReels({
    required ReelSectionFilter section,
    String? cursor,
    int limit = 10,
  }) async {
    final response = await apiClient.get(
      '/reels/saved',
      queryParameters: {
        'limit': limit,
        if (section.categorySlug.isNotEmpty)
          'sectionSlug': section.categorySlug,
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );
    return _parseFeedPage(response.data);
  }

  VideoToursFeedPage _parseFeedPage(dynamic raw) {
    final data = raw is Map && raw['data'] is Map
        ? Map<String, dynamic>.from(raw['data'] as Map)
        : (raw is Map
              ? Map<String, dynamic>.from(raw)
              : const <String, dynamic>{});

    final rawItems = data['items'];
    final items = rawItems is List
        ? rawItems
              .whereType<Map>()
              .map(
                (item) =>
                    VideoTourReelModel.fromJson(Map<String, dynamic>.from(item))
                        .toEntity(),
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

  /// Toggles reel like via canonical `POST /api/v1/reels/:id/like`.
  Future<bool> toggleLike({
    required String reelId,
    required bool currentlyLiked,
  }) async {
    final desired = !currentlyLiked;
    final response = await apiClient.post('/reels/$reelId/like');
    final data = _unwrapDataMap(response.data);
    if (data['liked'] is bool) return data['liked'] as bool;
    return desired;
  }

  /// Toggles reel save via canonical `POST /api/v1/reels/:id/save`.
  Future<bool> toggleBookmark({
    required String reelId,
    required String listingId,
    required bool currentlyBookmarked,
  }) async {
    final desired = !currentlyBookmarked;
    final targetId = reelId.isNotEmpty ? reelId : listingId;
    if (targetId.isEmpty) return desired;
    final response = await apiClient.post('/reels/$targetId/save');
    final data = _unwrapDataMap(response.data);
    if (data['saved'] is bool) return data['saved'] as bool;
    return desired;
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

  /// Fire-and-forget view tracking via canonical `POST /api/v1/reels/:id/view`.
  Future<void> trackView({
    required String reelId,
    int watchedSeconds = 0,
    bool completed = false,
  }) async {
    try {
      await apiClient.post(
        '/reels/$reelId/view',
        data: {
          'watchDurationMs': watchedSeconds * 1000,
          'completed': completed,
        },
      );
    } catch (_) {
      // Non-blocking telemetry
    }
  }

  /// Records a reel share via canonical `POST /api/v1/reels/:id/share`.
  Future<void> recordShare(String reelId) async {
    try {
      await apiClient.post('/reels/$reelId/share');
    } catch (_) {
      // Non-blocking telemetry
    }
  }

  Future<List<ReelComment>> getComments(String reelId) async {
    final response = await apiClient.get('/reels/$reelId/comments');
    final data = _unwrapDataMap(response.data);
    final list = data['items'] is List
        ? data['items'] as List
        : (response.data is List ? response.data as List : const []);
    return list
        .whereType<Map>()
        .map((m) {
          final map = Map<String, dynamic>.from(m);
          final user = map['user'] is Map
              ? Map<String, dynamic>.from(map['user'] as Map)
              : const <String, dynamic>{};
          return ReelComment(
            id: (map['id'] ?? '').toString(),
            authorName: (user['fullName'] ?? map['authorName'] ?? 'مستخدم')
                .toString(),
            authorAvatarUrl: (user['avatarUrl'] ?? map['authorAvatarUrl'])
                ?.toString(),
            text: (map['body'] ?? map['text'] ?? '').toString(),
            createdAtLabel: (map['createdAtLabel'] ?? 'منذ قليل').toString(),
            likesCount: (map['likesCount'] as num?)?.toInt() ?? 0,
          );
        })
        .toList(growable: false);
  }

  Future<ReelComment> postComment({
    required String reelId,
    required String text,
  }) async {
    final response = await apiClient.post(
      '/reels/$reelId/comments',
      data: {'body': text},
    );
    final map = _unwrapDataMap(response.data);
    final user = map['user'] is Map
        ? Map<String, dynamic>.from(map['user'] as Map)
        : const <String, dynamic>{};
    return ReelComment(
      id: (map['id'] ?? '').toString(),
      authorName: (user['fullName'] ?? map['authorName'] ?? 'أنت').toString(),
      authorAvatarUrl: (user['avatarUrl'] ?? map['authorAvatarUrl'])
          ?.toString(),
      text: (map['body'] ?? map['text'] ?? text).toString(),
      createdAtLabel: 'الآن',
      likesCount: 0,
    );
  }

  Map<String, dynamic> _unwrapDataMap(dynamic raw) {
    if (raw is Map && raw['data'] is Map) {
      return Map<String, dynamic>.from(raw['data'] as Map);
    }
    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }
    return const <String, dynamic>{};
  }
}
