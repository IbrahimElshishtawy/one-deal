import 'dart:async';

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
  final bool savedOnly;
  final String locationLabel;
  final String searchQuery;
  final List<VideoTourReel> items;
  final String? nextCursor;
  final bool hasMore;
  final bool isLoading;
  final bool isLoadingMore;
  final Object? error;
  final Object? loadMoreError;

  const VideoToursFeedState({
    this.tab = ReelFeedTab.forYou,
    this.section = ReelSectionFilter.realEstate,
    this.savedOnly = false,
    this.locationLabel = 'القاهرة • التجمع',
    this.searchQuery = '',
    this.items = const [],
    this.nextCursor,
    this.hasMore = false,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
    this.loadMoreError,
  });

  VideoToursFeedState copyWith({
    ReelFeedTab? tab,
    ReelSectionFilter? section,
    bool? savedOnly,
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
    Object? loadMoreError,
    bool clearLoadMoreError = false,
  }) {
    return VideoToursFeedState(
      tab: tab ?? this.tab,
      section: section ?? this.section,
      savedOnly: savedOnly ?? this.savedOnly,
      locationLabel: locationLabel ?? this.locationLabel,
      searchQuery: searchQuery ?? this.searchQuery,
      items: items ?? this.items,
      nextCursor: clearCursor ? null : (nextCursor ?? this.nextCursor),
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: clearError ? null : (error ?? this.error),
      loadMoreError: clearLoadMoreError
          ? null
          : (loadMoreError ?? this.loadMoreError),
    );
  }
}

class VideoToursFeedController extends StateNotifier<VideoToursFeedState> {
  final Ref _ref;
  int _loadGeneration = 0;

  VideoToursFeedController(this._ref) : super(const VideoToursFeedState()) {
    loadInitial();
  }

  Future<void> loadInitial() async {
    final generation = ++_loadGeneration;
    state = state.copyWith(
      isLoading: true,
      isLoadingMore: false,
      clearError: true,
      clearLoadMoreError: true,
    );
    try {
      final page = state.savedOnly
          ? await _ref
                .read(videoToursRepositoryProvider)
                .getSavedReels(section: state.section, limit: 10)
          : await _ref.read(getVideoToursFeedUseCaseProvider)(
              tab: state.tab,
              section: state.section,
              limit: 10,
              locationQuery: state.locationLabel,
              searchQuery: state.searchQuery.isEmpty ? null : state.searchQuery,
            );
      if (!mounted || generation != _loadGeneration) return;
      state = state.copyWith(
        items: page.items,
        nextCursor: page.nextCursor,
        clearCursor: page.nextCursor == null,
        hasMore: page.hasMore,
        isLoading: false,
        clearError: true,
      );
    } catch (e) {
      if (!mounted || generation != _loadGeneration) return;
      state = state.copyWith(isLoading: false, error: e);
    }
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore || state.nextCursor == null) {
      return;
    }
    final generation = _loadGeneration;
    state = state.copyWith(isLoadingMore: true, clearLoadMoreError: true);
    try {
      final page = state.savedOnly
          ? await _ref
                .read(videoToursRepositoryProvider)
                .getSavedReels(
                  section: state.section,
                  cursor: state.nextCursor,
                  limit: 10,
                )
          : await _ref.read(getVideoToursFeedUseCaseProvider)(
              tab: state.tab,
              section: state.section,
              cursor: state.nextCursor,
              limit: 10,
              locationQuery: state.locationLabel,
              searchQuery: state.searchQuery.isEmpty ? null : state.searchQuery,
            );
      if (!mounted || generation != _loadGeneration) return;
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
    } catch (error) {
      if (!mounted || generation != _loadGeneration) return;
      state = state.copyWith(isLoadingMore: false, loadMoreError: error);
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
    final savedOnly = scope == 'saved';
    final targetSection = switch (scope) {
      'global' || 'explore' => ReelSectionFilter.all,
      'saved' when sectionSlug != null && sectionSlug.isNotEmpty =>
        ReelSectionFilter.values.firstWhere(
          (s) => s.categorySlug == sectionSlug,
          orElse: () => ReelSectionFilter.all,
        ),
      'saved' => ReelSectionFilter.all,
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

    if (targetSection != state.section || savedOnly != state.savedOnly) {
      state = state.copyWith(
        section: targetSection,
        savedOnly: savedOnly,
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
    final nextCount = (reel.likesCount + (nextLiked ? 1 : -1)).clamp(
      0,
      9999999,
    );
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
      final saved = await _ref.read(toggleReelBookmarkUseCaseProvider)(
        reelId: reelId,
        listingId: reel.listingId,
        currentlyBookmarked: reel.isBookmarked,
      );
      if (!mounted) return;
      if (state.savedOnly && !saved) {
        state = state.copyWith(
          items: state.items.where((item) => item.id != reelId).toList(),
        );
        if (state.items.isEmpty && state.hasMore) {
          unawaited(loadMore());
        }
      } else {
        _replaceItemById(
          reelId,
          reel.copyWith(
            isBookmarked: saved,
            bookmarksCount:
                (reel.bookmarksCount +
                        (saved == reel.isBookmarked ? 0 : (saved ? 1 : -1)))
                    .clamp(0, 9999999),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      _replaceItemById(reelId, reel);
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
    unawaited(_ref.read(videoToursRepositoryProvider).recordShare(reelId));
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

  void _replaceItemById(String reelId, VideoTourReel updated) {
    final index = state.items.indexWhere((item) => item.id == reelId);
    if (index >= 0) _replaceItem(index, updated);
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
