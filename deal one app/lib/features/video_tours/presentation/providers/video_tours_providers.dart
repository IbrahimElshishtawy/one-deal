import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/video_tours/data/datasources/video_tours_remote_datasource.dart';
import 'package:market_space/features/video_tours/data/repositories/video_tours_repository_impl.dart';
import 'package:market_space/features/video_tours/domain/entities/video_tour_reel.dart';
import 'package:market_space/features/video_tours/domain/repositories/video_tours_repository.dart';
import 'package:market_space/features/video_tours/domain/usecases/video_tours_usecases.dart';

final videoToursRemoteDataSourceProvider = Provider<VideoToursRemoteDataSource>(
  (ref) => VideoToursRemoteDataSource(apiClient: ref.watch(apiClientProvider)),
);

final videoToursRepositoryProvider = Provider<VideoToursRepository>(
  (ref) => VideoToursRepositoryImpl(
    remoteDataSource: ref.watch(videoToursRemoteDataSourceProvider),
  ),
);

final getVideoToursFeedUseCaseProvider = Provider<GetVideoToursFeedUseCase>(
  (ref) => GetVideoToursFeedUseCase(ref.watch(videoToursRepositoryProvider)),
);

final toggleReelLikeUseCaseProvider = Provider<ToggleReelLikeUseCase>(
  (ref) => ToggleReelLikeUseCase(ref.watch(videoToursRepositoryProvider)),
);

final toggleReelBookmarkUseCaseProvider = Provider<ToggleReelBookmarkUseCase>(
  (ref) => ToggleReelBookmarkUseCase(ref.watch(videoToursRepositoryProvider)),
);

final trackReelViewUseCaseProvider = Provider<TrackReelViewUseCase>(
  (ref) => TrackReelViewUseCase(ref.watch(videoToursRepositoryProvider)),
);

final followCreatorUseCaseProvider = Provider<FollowCreatorUseCase>(
  (ref) => FollowCreatorUseCase(ref.watch(videoToursRepositoryProvider)),
);

@immutable
class VideoToursFeedState {
  final ReelFeedTab tab;
  final ReelSectionFilter section;
  final String locationLabel;
  final String searchQuery;
  final List<VideoTourReel> items;
  final String? nextCursor;
  final bool hasMore;
  final bool isLoading;
  final bool isLoadingMore;
  final Object? error;

  const VideoToursFeedState({
    this.tab = ReelFeedTab.forYou,
    this.section = ReelSectionFilter.realEstate,
    this.locationLabel = 'القاهرة • التجمع',
    this.searchQuery = '',
    this.items = const [],
    this.nextCursor,
    this.hasMore = false,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
  });

  VideoToursFeedState copyWith({
    ReelFeedTab? tab,
    ReelSectionFilter? section,
    String? locationLabel,
    String? searchQuery,
    List<VideoTourReel>? items,
    String? nextCursor,
    bool clearCursor = false,
    bool? hasMore,
    bool? isLoading,
    bool? isLoadingMore,
    Object? error,
    bool clearError = false,
  }) {
    return VideoToursFeedState(
      tab: tab ?? this.tab,
      section: section ?? this.section,
      locationLabel: locationLabel ?? this.locationLabel,
      searchQuery: searchQuery ?? this.searchQuery,
      items: items ?? this.items,
      nextCursor: clearCursor ? null : (nextCursor ?? this.nextCursor),
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class VideoToursFeedController extends StateNotifier<VideoToursFeedState> {
  final Ref _ref;

  VideoToursFeedController(this._ref) : super(const VideoToursFeedState()) {
    loadInitial();
  }

  Future<void> loadInitial() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final page = await _ref.read(getVideoToursFeedUseCaseProvider)(
        tab: state.tab,
        section: state.section,
        limit: 10,
        locationQuery: state.locationLabel,
        searchQuery: state.searchQuery.isEmpty ? null : state.searchQuery,
      );
      if (!mounted) return;
      state = state.copyWith(
        items: page.items,
        nextCursor: page.nextCursor,
        clearCursor: page.nextCursor == null,
        hasMore: page.hasMore,
        isLoading: false,
        clearError: true,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(isLoading: false, error: e);
    }
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore || state.nextCursor == null) {
      return;
    }
    state = state.copyWith(isLoadingMore: true);
    try {
      final page = await _ref.read(getVideoToursFeedUseCaseProvider)(
        tab: state.tab,
        section: state.section,
        cursor: state.nextCursor,
        limit: 10,
        locationQuery: state.locationLabel,
        searchQuery: state.searchQuery.isEmpty ? null : state.searchQuery,
      );
      if (!mounted) return;
      final existingIds = state.items.map((e) => e.id).toSet();
      state = state.copyWith(
        items: [
          ...state.items,
          ...page.items.where((e) => !existingIds.contains(e.id)),
        ],
        nextCursor: page.nextCursor,
        clearCursor: page.nextCursor == null,
        hasMore: page.hasMore,
        isLoadingMore: false,
      );
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(isLoadingMore: false);
    }
  }

  void selectTab(ReelFeedTab tab) {
    if (state.tab == tab) return;
    state = state.copyWith(
      tab: tab,
      items: const [],
      clearCursor: true,
      hasMore: false,
    );
    loadInitial();
  }

  void selectSection(ReelSectionFilter section) {
    if (state.section == section) return;
    state = state.copyWith(
      section: section,
      items: const [],
      clearCursor: true,
      hasMore: false,
    );
    loadInitial();
  }

  void applyRouteScope({String? scope, String? sectionSlug}) {
    final targetSection = switch (scope) {
      'global' || 'explore' => ReelSectionFilter.all,
      'section' when sectionSlug != null && sectionSlug.isNotEmpty =>
        ReelSectionFilter.values.firstWhere(
          (s) => s.categorySlug == sectionSlug,
          orElse: () => ReelSectionFilter.all,
        ),
      _ when sectionSlug != null && sectionSlug.isNotEmpty =>
        ReelSectionFilter.values.firstWhere(
          (s) => s.categorySlug == sectionSlug,
          orElse: () => state.section,
        ),
      _ => state.section,
    };

    if (targetSection != state.section) {
      state = state.copyWith(
        section: targetSection,
        items: const [],
        clearCursor: true,
        hasMore: false,
      );
      loadInitial();
    }
  }

  void setLocation(String locationLabel) {
    if (state.locationLabel == locationLabel) return;
    state = state.copyWith(locationLabel: locationLabel);
    loadInitial();
  }

  void setSearchQuery(String query) {
    final trimmed = query.trim();
    if (state.searchQuery == trimmed) return;
    state = state.copyWith(searchQuery: trimmed);
    loadInitial();
  }

  Future<void> toggleLike(String reelId, {bool forceLikeOnly = false}) async {
    final idx = state.items.indexWhere((r) => r.id == reelId);
    if (idx < 0) return;
    final reel = state.items[idx];
    if (forceLikeOnly && reel.isLiked) return;

    final nextLiked = !reel.isLiked;
    final nextCount = (reel.likesCount + (nextLiked ? 1 : -1)).clamp(0, 9999999);
    _replaceItem(idx, reel.copyWith(isLiked: nextLiked, likesCount: nextCount));

    try {
      await _ref.read(toggleReelLikeUseCaseProvider)(
        reelId: reelId,
        currentlyLiked: reel.isLiked,
      );
    } catch (_) {
      if (!mounted) return;
      _replaceItem(idx, reel);
    }
  }

  Future<void> toggleBookmark(String reelId) async {
    final idx = state.items.indexWhere((r) => r.id == reelId);
    if (idx < 0) return;
    final reel = state.items[idx];
    final nextSaved = !reel.isBookmarked;
    final nextCount = (reel.bookmarksCount + (nextSaved ? 1 : -1)).clamp(
      0,
      9999999,
    );
    _replaceItem(
      idx,
      reel.copyWith(isBookmarked: nextSaved, bookmarksCount: nextCount),
    );

    try {
      await _ref.read(toggleReelBookmarkUseCaseProvider)(
        reelId: reelId,
        listingId: reel.listingId,
        currentlyBookmarked: reel.isBookmarked,
      );
    } catch (_) {
      if (!mounted) return;
      _replaceItem(idx, reel);
    }
  }

  Future<void> toggleFollowCreator(String creatorId) async {
    if (creatorId.isEmpty) return;
    final previous = state.items;
    final target = previous.where((r) => r.creator.id == creatorId).firstOrNull;
    if (target == null) return;

    final nextFollowing = !target.creator.isFollowing;
    state = state.copyWith(
      items: previous
          .map(
            (r) => r.creator.id == creatorId
                ? r.copyWith(
                    creator: r.creator.copyWith(isFollowing: nextFollowing),
                  )
                : r,
          )
          .toList(growable: false),
    );

    try {
      await _ref.read(followCreatorUseCaseProvider)(
        creatorId: creatorId,
        currentlyFollowing: target.creator.isFollowing,
      );
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(items: previous);
    }
  }

  void incrementShareCount(String reelId) {
    final idx = state.items.indexWhere((r) => r.id == reelId);
    if (idx < 0) return;
    final reel = state.items[idx];
    _replaceItem(idx, reel.copyWith(sharesCount: reel.sharesCount + 1));
  }

  void incrementCommentCount(String reelId) {
    final idx = state.items.indexWhere((r) => r.id == reelId);
    if (idx < 0) return;
    final reel = state.items[idx];
    _replaceItem(idx, reel.copyWith(commentsCount: reel.commentsCount + 1));
  }

  void trackView(String reelId, {int watchedSeconds = 0}) {
    _ref.read(trackReelViewUseCaseProvider)(
      reelId: reelId,
      watchedSeconds: watchedSeconds,
    );
  }

  void _replaceItem(int index, VideoTourReel updated) {
    if (!mounted || index < 0 || index >= state.items.length) return;
    final copy = List<VideoTourReel>.from(state.items);
    copy[index] = updated;
    state = state.copyWith(items: copy);
  }
}

final videoToursFeedProvider =
    StateNotifierProvider.autoDispose<
      VideoToursFeedController,
      VideoToursFeedState
    >((ref) => VideoToursFeedController(ref));

final reelCommentsProvider = FutureProvider.autoDispose
    .family<List<ReelComment>, String>((ref, reelId) {
      return ref.watch(videoToursRepositoryProvider).getComments(reelId);
    });
