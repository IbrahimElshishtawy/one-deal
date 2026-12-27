import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/widgets/cards/models/listing_card_view_data.dart';
import 'package:market_space/features/seller_profile/data/datasources/seller_profile_remote_datasource.dart';
import 'package:market_space/features/seller_profile/data/repositories/seller_profile_repository_impl.dart';
import 'package:market_space/features/seller_profile/domain/entities/seller_profile.dart';
import 'package:market_space/features/seller_profile/domain/repositories/seller_profile_repository.dart';
import 'package:market_space/features/seller_profile/domain/usecases/seller_profile_usecases.dart';

final sellerProfileRemoteDataSourceProvider =
    Provider<SellerProfileRemoteDataSource>(
      (ref) =>
          SellerProfileRemoteDataSource(apiClient: ref.watch(apiClientProvider)),
    );

final sellerProfileRepositoryProvider = Provider<SellerProfileRepository>(
  (ref) => SellerProfileRepositoryImpl(
    remoteDataSource: ref.watch(sellerProfileRemoteDataSourceProvider),
  ),
);

final getSellerProfileUseCaseProvider = Provider<GetSellerProfileUseCase>(
  (ref) => GetSellerProfileUseCase(ref.watch(sellerProfileRepositoryProvider)),
);

final getSellerListingsUseCaseProvider = Provider<GetSellerListingsUseCase>(
  (ref) => GetSellerListingsUseCase(ref.watch(sellerProfileRepositoryProvider)),
);

final getSellerReviewsUseCaseProvider = Provider<GetSellerReviewsUseCase>(
  (ref) => GetSellerReviewsUseCase(ref.watch(sellerProfileRepositoryProvider)),
);

final toggleFollowSellerUseCaseProvider = Provider<ToggleFollowSellerUseCase>(
  (ref) =>
      ToggleFollowSellerUseCase(ref.watch(sellerProfileRepositoryProvider)),
);

final reportSellerUseCaseProvider = Provider<ReportSellerUseCase>(
  (ref) => ReportSellerUseCase(ref.watch(sellerProfileRepositoryProvider)),
);

@immutable
class SellerProfileViewState {
  final SellerProfile? profile;
  final String activeSectionSlug;
  final List<ListingCardViewData> listings;
  final int listingsPage;
  final bool hasMoreListings;
  final bool isLoadingListings;
  final List<SellerReview> reviews;
  final int reviewsPage;
  final bool hasMoreReviews;
  final bool isLoadingReviews;
  final bool isLoadingProfile;
  final Object? error;

  const SellerProfileViewState({
    this.profile,
    this.activeSectionSlug = 'all',
    this.listings = const [],
    this.listingsPage = 1,
    this.hasMoreListings = false,
    this.isLoadingListings = false,
    this.reviews = const [],
    this.reviewsPage = 1,
    this.hasMoreReviews = false,
    this.isLoadingReviews = false,
    this.isLoadingProfile = false,
    this.error,
  });

  SellerProfileViewState copyWith({
    SellerProfile? profile,
    String? activeSectionSlug,
    List<ListingCardViewData>? listings,
    int? listingsPage,
    bool? hasMoreListings,
    bool? isLoadingListings,
    List<SellerReview>? reviews,
    int? reviewsPage,
    bool? hasMoreReviews,
    bool? isLoadingReviews,
    bool? isLoadingProfile,
    Object? error,
    bool clearError = false,
  }) {
    return SellerProfileViewState(
      profile: profile ?? this.profile,
      activeSectionSlug: activeSectionSlug ?? this.activeSectionSlug,
      listings: listings ?? this.listings,
      listingsPage: listingsPage ?? this.listingsPage,
      hasMoreListings: hasMoreListings ?? this.hasMoreListings,
      isLoadingListings: isLoadingListings ?? this.isLoadingListings,
      reviews: reviews ?? this.reviews,
      reviewsPage: reviewsPage ?? this.reviewsPage,
      hasMoreReviews: hasMoreReviews ?? this.hasMoreReviews,
      isLoadingReviews: isLoadingReviews ?? this.isLoadingReviews,
      isLoadingProfile: isLoadingProfile ?? this.isLoadingProfile,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class SellerProfileController extends StateNotifier<SellerProfileViewState> {
  final Ref _ref;
  final String sellerId;

  SellerProfileController(this._ref, this.sellerId)
    : super(const SellerProfileViewState()) {
    loadAll();
  }

  Future<void> loadAll() async {
    state = state.copyWith(isLoadingProfile: true, clearError: true);
    try {
      final profile = await _ref.read(getSellerProfileUseCaseProvider)(
        sellerId,
      );
      if (!mounted) return;
      state = state.copyWith(
        profile: profile,
        isLoadingProfile: false,
        clearError: true,
      );
      await Future.wait([loadListings(reset: true), loadReviews(reset: true)]);
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(isLoadingProfile: false, error: e);
    }
  }

  Future<void> loadListings({bool reset = false}) async {
    if (state.isLoadingListings) return;
    if (!reset && !state.hasMoreListings) return;
    final nextPage = reset ? 1 : state.listingsPage + 1;
    state = state.copyWith(isLoadingListings: true);
    try {
      final result = await _ref.read(getSellerListingsUseCaseProvider)(
        sellerId: sellerId,
        section: state.activeSectionSlug,
        page: nextPage,
        limit: 20,
      );
      if (!mounted) return;
      final merged = reset
          ? result.items
          : [
              ...state.listings,
              ...result.items.where(
                (i) => !state.listings.any((e) => e.id == i.id),
              ),
            ];
      state = state.copyWith(
        listings: merged,
        listingsPage: nextPage,
        hasMoreListings: result.hasMore,
        isLoadingListings: false,
      );
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(isLoadingListings: false);
    }
  }

  Future<void> loadReviews({bool reset = false}) async {
    if (state.isLoadingReviews) return;
    if (!reset && !state.hasMoreReviews) return;
    final nextPage = reset ? 1 : state.reviewsPage + 1;
    state = state.copyWith(isLoadingReviews: true);
    try {
      final result = await _ref.read(getSellerReviewsUseCaseProvider)(
        sellerId: sellerId,
        page: nextPage,
        limit: 20,
      );
      if (!mounted) return;
      state = state.copyWith(
        reviews: reset ? result.items : [...state.reviews, ...result.items],
        reviewsPage: nextPage,
        hasMoreReviews: result.hasMore,
        isLoadingReviews: false,
      );
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(isLoadingReviews: false);
    }
  }

  void selectSection(String slug) {
    if (state.activeSectionSlug == slug) return;
    state = state.copyWith(activeSectionSlug: slug, listings: const []);
    loadListings(reset: true);
  }

  Future<void> toggleFollow() async {
    final current = state.profile;
    if (current == null) return;
    final nextFollowing = !current.isFollowing;
    final nextCount =
        (current.followersCount + (nextFollowing ? 1 : -1)).clamp(0, 9999999);
    state = state.copyWith(
      profile: current.copyWith(
        isFollowing: nextFollowing,
        followersCount: nextCount,
      ),
    );
    try {
      await _ref.read(toggleFollowSellerUseCaseProvider)(
        sellerId: sellerId,
        currentlyFollowing: current.isFollowing,
      );
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(profile: current);
    }
  }

  Future<bool> reportSeller(String reason) async {
    try {
      await _ref.read(reportSellerUseCaseProvider)(
        sellerId: sellerId,
        reason: reason,
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}

final sellerProfileControllerProvider = StateNotifierProvider.autoDispose
    .family<SellerProfileController, SellerProfileViewState, String>(
      (ref, sellerId) => SellerProfileController(ref, sellerId),
    );
