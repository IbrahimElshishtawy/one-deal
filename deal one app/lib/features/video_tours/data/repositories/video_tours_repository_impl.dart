import 'package:market_space/features/video_tours/data/datasources/video_tours_remote_datasource.dart';
import 'package:market_space/features/video_tours/domain/entities/video_tour_reel.dart';
import 'package:market_space/features/video_tours/domain/repositories/video_tours_repository.dart';

class VideoToursRepositoryImpl implements VideoToursRepository {
  final VideoToursRemoteDataSource remoteDataSource;

  const VideoToursRepositoryImpl({required this.remoteDataSource});

  @override
  Future<VideoToursFeedPage> getFeed({
    required ReelFeedTab tab,
    required ReelSectionFilter section,
    String? cursor,
    int limit = 10,
    String? locationQuery,
    String? searchQuery,
  }) {
    return remoteDataSource.getFeed(
      tab: tab,
      section: section,
      cursor: cursor,
      limit: limit,
      locationQuery: locationQuery,
      searchQuery: searchQuery,
    );
  }

  @override
  Future<VideoToursFeedPage> getSavedReels({
    required ReelSectionFilter section,
    String? cursor,
    int limit = 10,
  }) {
    return remoteDataSource.getSavedReels(
      section: section,
      cursor: cursor,
      limit: limit,
    );
  }

  @override
  Future<bool> toggleLike({
    required String reelId,
    required bool currentlyLiked,
  }) {
    return remoteDataSource.toggleLike(
      reelId: reelId,
      currentlyLiked: currentlyLiked,
    );
  }

  @override
  Future<bool> toggleBookmark({
    required String reelId,
    required String listingId,
    required bool currentlyBookmarked,
  }) {
    return remoteDataSource.toggleBookmark(
      reelId: reelId,
      listingId: listingId,
      currentlyBookmarked: currentlyBookmarked,
    );
  }

  @override
  Future<bool> followCreator({
    required String creatorId,
    required bool currentlyFollowing,
  }) {
    return remoteDataSource.followCreator(
      creatorId: creatorId,
      currentlyFollowing: currentlyFollowing,
    );
  }

  @override
  Future<void> trackView({required String reelId, int watchedSeconds = 0}) {
    return remoteDataSource.trackView(
      reelId: reelId,
      watchedSeconds: watchedSeconds,
    );
  }

  @override
  Future<void> recordShare(String reelId) {
    return remoteDataSource.recordShare(reelId);
  }

  @override
  Future<List<ReelComment>> getComments(String reelId) {
    return remoteDataSource.getComments(reelId);
  }

  @override
  Future<ReelComment> postComment({
    required String reelId,
    required String text,
  }) {
    return remoteDataSource.postComment(reelId: reelId, text: text);
  }
}
