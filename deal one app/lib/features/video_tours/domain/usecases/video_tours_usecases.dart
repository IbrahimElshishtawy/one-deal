import 'package:market_space/features/video_tours/domain/entities/video_tour_reel.dart';
import 'package:market_space/features/video_tours/domain/repositories/video_tours_repository.dart';

class GetVideoToursFeedUseCase {
  final VideoToursRepository _repository;

  const GetVideoToursFeedUseCase(this._repository);

  Future<VideoToursFeedPage> call({
    required ReelFeedTab tab,
    required ReelSectionFilter section,
    String? cursor,
    int limit = 10,
    String? locationQuery,
    String? searchQuery,
  }) {
    return _repository.getFeed(
      tab: tab,
      section: section,
      cursor: cursor,
      limit: limit,
      locationQuery: locationQuery,
      searchQuery: searchQuery,
    );
  }
}

class ToggleReelLikeUseCase {
  final VideoToursRepository _repository;

  const ToggleReelLikeUseCase(this._repository);

  Future<bool> call({
    required String reelId,
    required bool currentlyLiked,
  }) {
    return _repository.toggleLike(
      reelId: reelId,
      currentlyLiked: currentlyLiked,
    );
  }
}

class ToggleReelBookmarkUseCase {
  final VideoToursRepository _repository;

  const ToggleReelBookmarkUseCase(this._repository);

  Future<bool> call({
    required String reelId,
    required String listingId,
    required bool currentlyBookmarked,
  }) {
    return _repository.toggleBookmark(
      reelId: reelId,
      listingId: listingId,
      currentlyBookmarked: currentlyBookmarked,
    );
  }
}

class TrackReelViewUseCase {
  final VideoToursRepository _repository;

  const TrackReelViewUseCase(this._repository);

  Future<void> call({
    required String reelId,
    int watchedSeconds = 0,
  }) {
    return _repository.trackView(
      reelId: reelId,
      watchedSeconds: watchedSeconds,
    );
  }
}

class FollowCreatorUseCase {
  final VideoToursRepository _repository;

  const FollowCreatorUseCase(this._repository);

  Future<bool> call({
    required String creatorId,
    required bool currentlyFollowing,
  }) {
    return _repository.followCreator(
      creatorId: creatorId,
      currentlyFollowing: currentlyFollowing,
    );
  }
}
