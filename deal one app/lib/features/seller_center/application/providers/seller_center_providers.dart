import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/seller_center/data/repositories/seller_center_repository_impl.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';
import 'package:market_space/features/seller_center/domain/repositories/seller_center_repository.dart';
import 'package:market_space/features/seller_verification/application/providers/seller_verification_providers.dart';
import 'package:market_space/features/seller_verification/domain/enums/seller_verification_enums.dart';

final sellerCenterRepositoryProvider = Provider<SellerCenterRepository>((ref) {
  return SellerCenterRepositoryImpl(apiClient: ref.watch(apiClientProvider));
});

/// Authoritative backend-derived seller center access flag.
/// Never relies on a local boolean — derives strictly from `GET /seller-applications/me/status`.
final hasSellerCenterAccessProvider = Provider<bool>((ref) {
  final session = ref.watch(sessionProvider);
  if (!session.isAuthenticated) return false;
  final verification = ref.watch(sellerVerificationBadgeProvider).valueOrNull;
  if (verification == null) return false;
  return verification.sellerStatus == VerificationStatus.approved &&
      verification.capabilities.canAccessSellerDashboard;
});

final sellerDashboardProvider =
    FutureProvider.autoDispose<SellerDashboardEntity>((ref) async {
  ref.watch(sessionProvider.select((s) => (s.isAuthenticated, s.userId)));
  return ref.watch(sellerCenterRepositoryProvider).getDashboard();
});

final sellerAnalyticsRangeProvider = StateProvider<String>((ref) => '30d');

final sellerAnalyticsProvider =
    FutureProvider.autoDispose<SellerAnalyticsEntity>((ref) async {
  ref.watch(sessionProvider.select((s) => (s.isAuthenticated, s.userId)));
  final range = ref.watch(sellerAnalyticsRangeProvider);
  return ref.watch(sellerCenterRepositoryProvider).getAnalytics(range: range);
});

final sellerInteractionsTypeFilterProvider =
    StateProvider<String>((ref) => 'all');

final sellerInteractionsProvider =
    FutureProvider.autoDispose<SellerInteractionsResultEntity>((ref) async {
  ref.watch(sessionProvider.select((s) => (s.isAuthenticated, s.userId)));
  final type = ref.watch(sellerInteractionsTypeFilterProvider);
  return ref.watch(sellerCenterRepositoryProvider).getInteractions(type: type);
});

final sellerInboxUnreadOnlyProvider = StateProvider<bool>((ref) => false);
final sellerInboxSearchProvider = StateProvider<String>((ref) => '');
final sellerInboxSearchDraftProvider = StateProvider<String>((ref) => '');

class SellerInboxState {
  final List<SellerInboxConversationEntity> items;
  final bool isLoadingInitial;
  final bool isLoadingMore;
  final bool hasMore;
  final Object? error;

  const SellerInboxState({
    this.items = const [],
    this.isLoadingInitial = true,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.error,
  });

  SellerInboxState copyWith({
    List<SellerInboxConversationEntity>? items,
    bool? isLoadingInitial,
    bool? isLoadingMore,
    bool? hasMore,
    Object? error,
    bool clearError = false,
  }) {
    return SellerInboxState(
      items: items ?? this.items,
      isLoadingInitial: isLoadingInitial ?? this.isLoadingInitial,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class SellerInboxController extends StateNotifier<SellerInboxState> {
  static const int _pageSize = 20;

  final SellerCenterRepository repository;
  final bool unreadOnly;
  final String search;
  int _page = 1;
  int _loadEpoch = 0;

  SellerInboxController({
    required this.repository,
    required this.unreadOnly,
    required this.search,
  }) : super(const SellerInboxState());

  Future<void> loadInitial({bool isRefresh = false}) async {
    final epoch = ++_loadEpoch;
    state = state.copyWith(
      isLoadingInitial: !isRefresh && state.items.isEmpty,
      isLoadingMore: false,
      clearError: true,
    );
    try {
      final items = await repository.getSellerConversations(
        unreadOnly: unreadOnly,
        search: search,
        page: 1,
        limit: _pageSize,
      );
      if (!mounted || epoch != _loadEpoch) return;
      _page = 1;
      state = state.copyWith(
        items: items,
        isLoadingInitial: false,
        isLoadingMore: false,
        hasMore: items.length == _pageSize,
        clearError: true,
      );
    } catch (error) {
      if (!mounted || epoch != _loadEpoch) return;
      state = state.copyWith(
        isLoadingInitial: false,
        isLoadingMore: false,
        error: error,
      );
    }
  }

  Future<void> loadMore() async {
    if (state.isLoadingInitial || state.isLoadingMore || !state.hasMore) {
      return;
    }

    final epoch = _loadEpoch;
    final nextPage = _page + 1;
    state = state.copyWith(isLoadingMore: true, clearError: true);
    try {
      final items = await repository.getSellerConversations(
        unreadOnly: unreadOnly,
        search: search,
        page: nextPage,
        limit: _pageSize,
      );
      if (!mounted || epoch != _loadEpoch) return;
      final existingIds = state.items.map((item) => item.id).toSet();
      state = state.copyWith(
        items: [
          ...state.items,
          ...items.where((item) => !existingIds.contains(item.id)),
        ],
        isLoadingMore: false,
        hasMore: items.length == _pageSize,
        clearError: true,
      );
      _page = nextPage;
    } catch (error) {
      if (!mounted || epoch != _loadEpoch) return;
      state = state.copyWith(isLoadingMore: false, error: error);
    }
  }
}

final sellerInboxConversationsProvider =
    StateNotifierProvider.autoDispose<SellerInboxController, SellerInboxState>(
  (ref) {
    ref.watch(sessionProvider.select((s) => (s.isAuthenticated, s.userId)));
    final unreadOnly = ref.watch(sellerInboxUnreadOnlyProvider);
    final search = ref.watch(sellerInboxSearchProvider);
    final controller = SellerInboxController(
      repository: ref.watch(sellerCenterRepositoryProvider),
      unreadOnly: unreadOnly,
      search: search,
    );
    controller.loadInitial();
    return controller;
  },
);

final sellerDealsStatusFilterProvider =
    StateProvider<SellerDealStatus?>((ref) => null);

final sellerDealsProvider =
    FutureProvider.autoDispose<List<SellerDealEntity>>((ref) async {
  ref.watch(sessionProvider.select((s) => (s.isAuthenticated, s.userId)));
  final status = ref.watch(sellerDealsStatusFilterProvider);
  return ref.watch(sellerCenterRepositoryProvider).getDeals(status: status);
});

final sellerAdsStatusFilterProvider = StateProvider<String>((ref) => 'all');
final sellerAdsSearchProvider = StateProvider<String>((ref) => '');

final sellerCenterListingsProvider = FutureProvider.autoDispose<
    ({List<SellerListingItemEntity> items, int total, int totalPages})>(
  (ref) async {
    ref.watch(sessionProvider.select((s) => (s.isAuthenticated, s.userId)));
    final status = ref.watch(sellerAdsStatusFilterProvider);
    final search = ref.watch(sellerAdsSearchProvider);
    return ref.watch(sellerCenterRepositoryProvider).getSellerListings(
          status: status,
          search: search,
        );
  },
);
