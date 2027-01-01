import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/features/video_tours/domain/entities/video_tour_reel.dart';
import 'package:market_space/features/video_tours/domain/repositories/video_tours_repository.dart';
import 'package:market_space/features/video_tours/presentation/providers/video_tours_providers.dart';

class _FakeVideoToursRepository implements VideoToursRepository {
  final List<ReelSectionFilter> requestedSections = [];
  bool shouldFailLike = false;
  int savedReelsRequests = 0;

  VideoTourReel _makeReel(String id, String sectionSlug) {
    return VideoTourReel(
      id: id,
      listingId: 'listing-$id',
      caption: 'Reel $id',
      createdAtLabel: 'now',
      durationSeconds: 30,
      creator: const ReelCreator(
        id: 'acc-1',
        displayName: 'Creator',
        handle: '@creator',
        isVerified: true,
        badgeSubtitle: 'Verified',
      ),
      linkedListing: LinkedListingCardData(
        listingId: 'listing-$id',
        title: 'Item $id',
        specsSummary: '',
        price: 100,
        currency: 'EGP',
        categorySlug: sectionSlug,
        locationLabel: 'Cairo',
      ),
      likesCount: 5,
      commentsCount: 0,
      bookmarksCount: 2,
      sharesCount: 0,
      sectionSlug: sectionSlug,
      locationLabel: 'Cairo',
    );
  }

  @override
  Future<VideoToursFeedPage> getFeed({
    required ReelFeedTab tab,
    required ReelSectionFilter section,
    String? cursor,
    int limit = 10,
    String? locationQuery,
    String? searchQuery,
  }) async {
    requestedSections.add(section);
    if (cursor == 'page-2') {
      // Return one duplicate (r1) and one new item (r2) to verify deduplication.
      return VideoToursFeedPage(
        items: [
          _makeReel('r1', section.categorySlug),
          _makeReel('r2', section.categorySlug),
        ],
        nextCursor: null,
        hasMore: false,
      );
    }
    return VideoToursFeedPage(
      items: [_makeReel('r1', section.categorySlug)],
      nextCursor: 'page-2',
      hasMore: true,
    );
  }

  @override
  Future<bool> toggleLike({
    required String reelId,
    required bool currentlyLiked,
  }) async {
    if (shouldFailLike) throw Exception('network');
    return !currentlyLiked;
  }

  @override
  Future<VideoToursFeedPage> getSavedReels({
    required ReelSectionFilter section,
    String? cursor,
    int limit = 10,
  }) async {
    savedReelsRequests++;
    requestedSections.add(section);
    return VideoToursFeedPage(
      items: [
        _makeReel('saved-1', section.categorySlug).copyWith(isBookmarked: true),
      ],
      hasMore: false,
    );
  }

  @override
  Future<bool> toggleBookmark({
    required String reelId,
    required String listingId,
    required bool currentlyBookmarked,
  }) async => !currentlyBookmarked;

  @override
  Future<bool> followCreator({
    required String creatorId,
    required bool currentlyFollowing,
  }) async => !currentlyFollowing;

  @override
  Future<void> trackView({
    required String reelId,
    int watchedSeconds = 0,
  }) async {}

  @override
  Future<void> recordShare(String reelId) async {}

  @override
  Future<List<ReelComment>> getComments(String reelId) async => const [];

  @override
  Future<ReelComment> postComment({
    required String reelId,
    required String text,
  }) async => ReelComment(
    id: 'c1',
    authorName: 'Me',
    text: text,
    createdAtLabel: 'now',
  );
}

void main() {
  test('deduplicates paginated items, isolates sections, and rolls back failed like', () async {
    final repo = _FakeVideoToursRepository();
    final container = ProviderContainer(
      overrides: [videoToursRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    final notifier = container.read(videoToursFeedProvider.notifier);
    await notifier.loadInitial();

    expect(container.read(videoToursFeedProvider).items.map((e) => e.id), [
      'r1',
    ]);

    await notifier.loadMore();
    expect(container.read(videoToursFeedProvider).items.map((e) => e.id), [
      'r1',
      'r2',
    ]);

    // Fashion is a canonical isolated section and must be requested by slug.
    notifier.applyRouteScope(scope: 'section', sectionSlug: 'fashion');
    await notifier.loadInitial();
    expect(
      container.read(videoToursFeedProvider).section,
      ReelSectionFilter.fashion,
    );
    expect(repo.requestedSections.last, ReelSectionFilter.fashion);
    notifier.applyRouteScope(scope: 'section', sectionSlug: 'cars');
    await notifier.loadInitial();
    expect(
      container.read(videoToursFeedProvider).section,
      ReelSectionFilter.cars,
    );
    expect(repo.requestedSections.last, ReelSectionFilter.cars);

    // Failed like must roll back optimistic state.
    repo.shouldFailLike = true;
    final before = container.read(videoToursFeedProvider).items.first;
    await notifier.toggleLike(before.id);
    final after = container.read(videoToursFeedProvider).items.first;
    expect(after.isLiked, before.isLiked);
    expect(after.likesCount, before.likesCount);
  });

  test(
    'saved scope uses saved source and removes an item after unsaving',
    () async {
      final repo = _FakeVideoToursRepository();
      final container = ProviderContainer(
        overrides: [videoToursRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final notifier = container.read(videoToursFeedProvider.notifier);
      notifier.applyRouteScope(scope: 'saved');
      await notifier.loadInitial();

      var state = container.read(videoToursFeedProvider);
      expect(state.savedOnly, isTrue);
      expect(state.section, ReelSectionFilter.all);
      expect(repo.savedReelsRequests, greaterThan(0));
      expect(repo.requestedSections.last, ReelSectionFilter.all);
      expect(state.items.single.isBookmarked, isTrue);

      await notifier.toggleBookmark('saved-1');
      state = container.read(videoToursFeedProvider);
      expect(state.items, isEmpty);
      expect(state.savedOnly, isTrue);
    },
  );
}
