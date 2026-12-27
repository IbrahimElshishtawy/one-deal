import 'package:market_space/features/video_tours/domain/entities/video_tour_reel.dart';

abstract class VideoToursRepository {
  Future<VideoToursFeedPage> getFeed({
    required ReelFeedTab tab,
    required ReelSectionFilter section,
    String? cursor,
    int limit = 10,
    String? locationQuery,
    String? searchQuery,
  });

  Future<bool> toggleLike({
    required String reelId,
    required bool currentlyLiked,
  });

  Future<bool> toggleBookmark({
    required String reelId,
    required String listingId,
    required bool currentlyBookmarked,
  });

  Future<bool> followCreator({
    required String creatorId,
    required bool currentlyFollowing,
  });

  Future<void> trackView({
    required String reelId,
    int watchedSeconds = 0,
  });

  Future<List<ReelComment>> getComments(String reelId);

  Future<ReelComment> postComment({
    required String reelId,
    required String text,
  });
}
