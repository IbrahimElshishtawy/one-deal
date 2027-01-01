import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/purchase_requests/data/repositories/purchase_requests_repository.dart';
import 'package:market_space/features/purchase_requests/domain/entities/purchase_request_entity.dart';

final purchaseRequestsRepositoryProvider = Provider<PurchaseRequestsRepository>(
  (ref) => PurchaseRequestsRepository(apiClient: ref.watch(apiClientProvider)),
);

class BuyerPurchaseRequestsNotifier
    extends StateNotifier<AsyncValue<List<PurchaseRequestEntity>>> {
  final PurchaseRequestsRepository? _repository;

  BuyerPurchaseRequestsNotifier(this._repository)
    : super(
        _repository == null
            ? const AsyncValue.data([])
            : const AsyncValue.loading(),
      );

  void setEmpty() {
    if (!mounted) return;
    state = const AsyncValue.data([]);
  }

  Future<void> load() async {
    if (!mounted) return;
    final repo = _repository;
    if (repo == null) {
      state = const AsyncValue.data([]);
      return;
    }
    state = const AsyncValue.loading();
    try {
      final items = await repo.getMyRequests();
      if (!mounted) return;
      state = AsyncValue.data(items);
    } catch (e, st) {
      if (!mounted) return;
      state = AsyncValue.error(e, st);
    }
  }

  Future<PurchaseRequestEntity> createRequest({
    required String listingId,
    int quantity = 1,
    String? buyerNotes,
  }) async {
    final repo = _repository;
    if (repo == null) {
      throw StateError('Authentication required to create purchase requests.');
    }
    final idempotencyKey =
        'pr-${listingId.substring(0, listingId.length.clamp(0, 8))}-${DateTime.now().microsecondsSinceEpoch}';
    final created = await repo.createRequest(
      listingId: listingId,
      quantity: quantity,
      idempotencyKey: idempotencyKey,
      buyerNotes: buyerNotes,
    );
    if (mounted) {
      await load();
    }
    return created;
  }

  Future<PurchaseRequestEntity> cancelRequest({
    required String requestId,
    String? reason,
  }) async {
    final repo = _repository;
    if (repo == null) {
      throw StateError('Authentication required to cancel purchase requests.');
    }
    final updated = await repo.cancelRequest(
      requestId: requestId,
      reason: reason,
    );
    if (mounted) {
      await load();
    }
    return updated;
  }
}

final buyerPurchaseRequestsProvider =
    StateNotifierProvider.autoDispose<
      BuyerPurchaseRequestsNotifier,
      AsyncValue<List<PurchaseRequestEntity>>
    >((ref) {
      final session = ref.watch(sessionProvider);
      if (!session.isAuthenticated) {
        return BuyerPurchaseRequestsNotifier(null);
      }
      final repo = ref.watch(purchaseRequestsRepositoryProvider);
      final notifier = BuyerPurchaseRequestsNotifier(repo);
      notifier.load();
      return notifier;
    });

final buyerPurchaseRequestsByCategoryProvider = FutureProvider.autoDispose
    .family<List<PurchaseRequestEntity>, String>((ref, categorySlug) async {
      final session = ref.watch(sessionProvider);
      if (!session.isAuthenticated) return const [];
      return ref
          .watch(purchaseRequestsRepositoryProvider)
          .getMyRequests(categorySlug: categorySlug);
    });

class SellerPurchaseRequestsNotifier
    extends StateNotifier<AsyncValue<List<PurchaseRequestEntity>>> {
  final PurchaseRequestsRepository? _repository;

  SellerPurchaseRequestsNotifier(this._repository)
    : super(
        _repository == null
            ? const AsyncValue.data([])
            : const AsyncValue.loading(),
      );

  void setEmpty() {
    if (!mounted) return;
    state = const AsyncValue.data([]);
  }

  Future<void> load() async {
    if (!mounted) return;
    final repo = _repository;
    if (repo == null) {
      state = const AsyncValue.data([]);
      return;
    }
    state = const AsyncValue.loading();
    try {
      final items = await repo.getSellerRequests();
      if (!mounted) return;
      state = AsyncValue.data(items);
    } catch (e, st) {
      if (!mounted) return;
      state = AsyncValue.error(e, st);
    }
  }

  Future<PurchaseRequestEntity> respond({
    required String requestId,
    required String action,
    String? sellerNotes,
    String? rejectionReason,
  }) async {
    final repo = _repository;
    if (repo == null) {
      throw StateError('Authentication required to respond to requests.');
    }
    final updated = await repo.respondToRequest(
      requestId: requestId,
      action: action,
      sellerNotes: sellerNotes,
      rejectionReason: rejectionReason,
    );
    if (mounted) {
      await load();
    }
    return updated;
  }
}

final sellerPurchaseRequestsProvider =
    StateNotifierProvider.autoDispose<
      SellerPurchaseRequestsNotifier,
      AsyncValue<List<PurchaseRequestEntity>>
    >((ref) {
      final session = ref.watch(sessionProvider);
      if (!session.isAuthenticated) {
        return SellerPurchaseRequestsNotifier(null);
      }
      final repo = ref.watch(purchaseRequestsRepositoryProvider);
      final notifier = SellerPurchaseRequestsNotifier(repo);
      notifier.load();
      return notifier;
    });

class SellerCenterPurchaseRequestsState {
  final List<PurchaseRequestEntity> items;
  final bool isLoadingInitial;
  final bool isLoadingMore;
  final bool hasMore;
  final Object? error;

  const SellerCenterPurchaseRequestsState({
    this.items = const [],
    this.isLoadingInitial = true,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.error,
  });

  SellerCenterPurchaseRequestsState copyWith({
    List<PurchaseRequestEntity>? items,
    bool? isLoadingInitial,
    bool? isLoadingMore,
    bool? hasMore,
    Object? error,
    bool clearError = false,
  }) {
    return SellerCenterPurchaseRequestsState(
      items: items ?? this.items,
      isLoadingInitial: isLoadingInitial ?? this.isLoadingInitial,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class SellerCenterPurchaseRequestsNotifier
    extends StateNotifier<SellerCenterPurchaseRequestsState> {
  static const int _pageSize = 20;

  final PurchaseRequestsRepository? _repository;
  int _page = 1;
  int _loadEpoch = 0;

  SellerCenterPurchaseRequestsNotifier(this._repository)
    : super(
        SellerCenterPurchaseRequestsState(
          isLoadingInitial: _repository != null,
          hasMore: _repository != null,
        ),
      );

  Future<void> loadInitial({bool isRefresh = false}) async {
    final repo = _repository;
    if (repo == null) {
      state = const SellerCenterPurchaseRequestsState(
        isLoadingInitial: false,
        hasMore: false,
      );
      return;
    }

    final epoch = ++_loadEpoch;
    state = state.copyWith(
      isLoadingInitial: !isRefresh && state.items.isEmpty,
      isLoadingMore: false,
      clearError: true,
    );
    try {
      final items = await repo.getSellerRequests(page: 1, limit: _pageSize);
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
    final repo = _repository;
    if (repo == null ||
        state.isLoadingInitial ||
        state.isLoadingMore ||
        !state.hasMore) {
      return;
    }

    final epoch = _loadEpoch;
    final nextPage = _page + 1;
    state = state.copyWith(isLoadingMore: true, clearError: true);
    try {
      final items = await repo.getSellerRequests(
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

  Future<PurchaseRequestEntity> respond({
    required String requestId,
    required String action,
    String? sellerNotes,
    String? rejectionReason,
  }) async {
    final repo = _repository;
    if (repo == null) {
      throw StateError('Authentication required to respond to requests.');
    }
    final updated = await repo.respondToRequest(
      requestId: requestId,
      action: action,
      sellerNotes: sellerNotes,
      rejectionReason: rejectionReason,
    );
    await loadInitial(isRefresh: true);
    return updated;
  }
}

final sellerCenterPurchaseRequestsProvider =
    StateNotifierProvider.autoDispose<
      SellerCenterPurchaseRequestsNotifier,
      SellerCenterPurchaseRequestsState
    >((ref) {
      final session = ref.watch(
        sessionProvider.select((s) => (s.isAuthenticated, s.userId)),
      );
      final notifier = SellerCenterPurchaseRequestsNotifier(
        session.$1 ? ref.watch(purchaseRequestsRepositoryProvider) : null,
      );
      notifier.loadInitial();
      return notifier;
    });
