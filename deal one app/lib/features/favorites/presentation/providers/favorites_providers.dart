import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/navigation/domain/category_scope.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/favorites/data/repositories/favorites_repository_impl.dart';
import 'package:market_space/features/favorites/domain/entities/favorite_entity.dart';
import 'package:market_space/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:market_space/features/listings/domain/entities/listing_entity.dart';

/// Result of an optimistic favorite toggle mutation.
class FavoriteMutationResult {
  final bool succeeded;
  final bool isFavorite;
  final bool rolledBack;
  final Object? error;

  const FavoriteMutationResult({
    required this.succeeded,
    required this.isFavorite,
    this.rolledBack = false,
    this.error,
  });
}

/// Preserves an intended favorite listing ID when a guest user is redirected to login.
final pendingFavoriteListingIdProvider = StateProvider<String?>((ref) => null);

/// Authoritative O(1) reactive set of favorited listing IDs shared across all cards and screens.
final _favoriteIdsStateProvider = StateProvider<Set<String>>((ref) => const {});

final favoritesRepositoryProvider = Provider<FavoritesRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return FavoritesRepositoryImpl(apiClient: apiClient);
});

class FavoritesNotifier extends StateNotifier<AsyncValue<List<FavoriteItem>>> {
  final FavoritesRepository _repository;
  final void Function(Set<String> ids)? onIdsChanged;
  final Set<String> _inFlightIds = <String>{};
  Set<String> _currentIds = const <String>{};

  FavoritesNotifier(
    this._repository, {
    bool autoLoad = true,
    this.onIdsChanged,
    String? pendingListingId,
    void Function()? onPendingConsumed,
  }) : super(
         autoLoad
             ? const AsyncValue.loading()
             : const AsyncValue.data(<FavoriteItem>[]),
       ) {
    if (autoLoad) {
      _initialize(
        pendingListingId: pendingListingId,
        onPendingConsumed: onPendingConsumed,
      );
    } else {
      _publishIds(const <String>{});
    }
  }

  Future<void> _initialize({
    String? pendingListingId,
    void Function()? onPendingConsumed,
  }) async {
    await loadFavorites();
    if (pendingListingId != null && pendingListingId.isNotEmpty) {
      onPendingConsumed?.call();
      if (!isFavorited(pendingListingId)) {
        await toggleFavoriteWithResult(pendingListingId);
      }
    }
  }

  void _publishIds(Set<String> ids) {
    _currentIds = Set<String>.unmodifiable(ids);
    onIdsChanged?.call(_currentIds);
  }

  Set<String> get currentIds => _currentIds;

  bool isInFlight(String listingId) => _inFlightIds.contains(listingId);

  Future<void> loadFavorites({bool silent = false}) async {
    if (!silent) {
      state = const AsyncValue.loading();
    }
    try {
      final items = await _repository.getMyFavorites();
      if (!mounted) return;
      state = AsyncValue.data(items);
      _publishIds(items.map((f) => f.listing.id).toSet());
    } catch (e, st) {
      if (!mounted) return;
      if (!silent) {
        state = AsyncValue.error(e, st);
      }
    }
  }

  /// Optimistically toggles favorite state for [listingId], syncs with backend via
  /// idempotent `POST`/`DELETE`, and rolls back cleanly if the request fails.
  Future<FavoriteMutationResult> toggleFavoriteWithResult(
    String listingId, {
    ListingItem? listing,
  }) async {
    if (listingId.trim().isEmpty) {
      return const FavoriteMutationResult(succeeded: false, isFavorite: false);
    }
    // Prevent duplicate concurrent mutations for the same listing.
    if (_inFlightIds.contains(listingId)) {
      return FavoriteMutationResult(
        succeeded: true,
        isFavorite: isFavorited(listingId),
      );
    }

    _inFlightIds.add(listingId);
    final previousState = state;
    final previousItems = state.valueOrNull ?? const <FavoriteItem>[];
    final previousIds = Set<String>.from(_currentIds);
    final wasFavorited = previousIds.contains(listingId);
    final targetIsFavorite = !wasFavorited;

    // 1. Immediate optimistic update (IDs + list)
    final optimisticIds = Set<String>.from(previousIds);
    List<FavoriteItem> optimisticItems;
    if (targetIsFavorite) {
      optimisticIds.add(listingId);
      if (listing != null && !previousItems.any((f) => f.listing.id == listingId)) {
        optimisticItems = [
          FavoriteItem(
            favoriteId: 'optimistic-$listingId',
            savedAt: DateTime.now(),
            listing: listing,
          ),
          ...previousItems,
        ];
      } else {
        optimisticItems = previousItems;
      }
    } else {
      optimisticIds.remove(listingId);
      optimisticItems = previousItems
          .where((f) => f.listing.id != listingId)
          .toList(growable: false);
    }

    _publishIds(optimisticIds);
    state = AsyncValue.data(optimisticItems);

    try {
      // 2. Deterministic idempotent API mutation (prevents duplicate records)
      if (targetIsFavorite) {
        await _repository.addFavorite(listingId);
      } else {
        await _repository.removeFavorite(listingId);
      }
      if (!mounted) {
        return FavoriteMutationResult(
          succeeded: true,
          isFavorite: targetIsFavorite,
        );
      }

      // 3. Background silent refresh to pull full server metadata without UI flicker
      await loadFavorites(silent: true);
      return FavoriteMutationResult(
        succeeded: true,
        isFavorite: targetIsFavorite,
      );
    } catch (err) {
      // 4. Rollback UI state on API failure
      if (mounted) {
        _publishIds(previousIds);
        state = previousState;
      }
      return FavoriteMutationResult(
        succeeded: false,
        isFavorite: wasFavorited,
        rolledBack: true,
        error: err,
      );
    } finally {
      _inFlightIds.remove(listingId);
    }
  }

  /// Backward-compatible boolean toggle API used by existing callers.
  Future<bool> toggleFavorite(String listingId, {ListingItem? listing}) async {
    final result = await toggleFavoriteWithResult(listingId, listing: listing);
    return result.isFavorite;
  }

  /// Synchronizes an external removal (e.g. from Buyer Journey Center) without extra flicker.
  void syncRemovedLocally(String listingId) {
    final nextIds = Set<String>.from(_currentIds)..remove(listingId);
    _publishIds(nextIds);
    final currentItems = state.valueOrNull;
    if (currentItems != null) {
      state = AsyncValue.data(
        currentItems.where((f) => f.listing.id != listingId).toList(growable: false),
      );
    }
  }

  bool isFavorited(String listingId) {
    if (_currentIds.contains(listingId)) return true;
    return state.valueOrNull?.any((f) => f.listing.id == listingId) ?? false;
  }
}

final favoritesProvider =
    StateNotifierProvider<FavoritesNotifier, AsyncValue<List<FavoriteItem>>>((ref) {
  final repository = ref.watch(favoritesRepositoryProvider);
  final sessionKey = ref.watch(
    sessionProvider.select((s) => (s.isAuthenticated, s.userId)),
  );
  final isAuthenticated = sessionKey.$1;
  final pendingId = isAuthenticated
      ? ref.read(pendingFavoriteListingIdProvider)
      : null;

  var disposed = false;
  ref.onDispose(() => disposed = true);

  return FavoritesNotifier(
    repository,
    autoLoad: isAuthenticated,
    pendingListingId: pendingId,
    onPendingConsumed: () {
      Future.microtask(() {
        if (disposed) return;
        ref.read(pendingFavoriteListingIdProvider.notifier).state = null;
      });
    },
    onIdsChanged: (ids) {
      Future.microtask(() {
        if (disposed) return;
        ref.read(_favoriteIdsStateProvider.notifier).state = ids;
      });
    },
  );
});

/// Alias for controller access across feature modules.
final favoritesControllerProvider = favoritesProvider;

/// Reactive set of favorited listing IDs for O(1) lookup in product cards.
final favoriteIdsProvider = Provider<Set<String>>((ref) {
  try {
    // Ensure favoritesProvider is initialized & watched.
    final favAsync = ref.watch(favoritesProvider);
    final optimisticIds = ref.watch(_favoriteIdsStateProvider);
    if (optimisticIds.isNotEmpty) return optimisticIds;
    final favs = favAsync.valueOrNull ?? const <FavoriteItem>[];
    return favs.map((f) => f.listing.id).toSet();
  } catch (_) {
    return const <String>{};
  }
});

/// State for Category-Scoped (or Global) paginated Favorites.
class ScopedFavoritesState {
  final CategoryScope scope;
  final List<FavoriteItem> items;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final int currentPage;
  final String searchQuery;
  final Object? error;

  const ScopedFavoritesState({
    required this.scope,
    this.items = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasMore = false,
    this.currentPage = 1,
    this.searchQuery = '',
    this.error,
  });

  ScopedFavoritesState copyWith({
    List<FavoriteItem>? items,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    int? currentPage,
    String? searchQuery,
    Object? error,
    bool clearError = false,
  }) {
    return ScopedFavoritesState(
      scope: scope,
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      currentPage: currentPage ?? this.currentPage,
      searchQuery: searchQuery ?? this.searchQuery,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Manages Category-Scoped Favorites backed by `GET /favorites?categorySlug=...`
/// while staying strictly synchronized with the global [favoritesProvider]
/// single source of truth.
class ScopedFavoritesNotifier extends StateNotifier<ScopedFavoritesState> {
  static const int _pageSize = 20;

  final Ref _ref;
  final FavoritesRepository _repository;
  final CategoryScope scope;

  ScopedFavoritesNotifier(
    this._ref,
    this._repository,
    this.scope, {
    required bool autoLoad,
  }) : super(ScopedFavoritesState(scope: scope, isLoading: autoLoad)) {
    // Sync external add/remove mutations from the global single source of truth.
    _ref.listen<AsyncValue<List<FavoriteItem>>>(favoritesProvider, (prev, next) {
      final globalItems = next.valueOrNull;
      if (globalItems == null || !mounted) return;
      final globalIds = globalItems.map((e) => e.listing.id).toSet();
      final filteredExisting = state.items
          .where((item) => globalIds.contains(item.listing.id))
          .toList();

      // If a matching scoped item was newly added globally (e.g. from Details),
      // include it without duplicating or re-fetching unnecessarily.
      final existingIds = filteredExisting.map((e) => e.listing.id).toSet();
      final newlyAdded = globalItems.where(
        (item) =>
            !existingIds.contains(item.listing.id) &&
            scope.matchesCategorySlug(item.listing.categorySlug),
      );

      final merged = [...newlyAdded, ...filteredExisting];
      if (merged.length != state.items.length) {
        state = state.copyWith(items: merged);
      }
    });

    if (autoLoad) {
      loadInitial();
    }
  }

  List<FavoriteItem> _filterAndDedupe(List<FavoriteItem> raw) {
    final seen = <String>{};
    return raw
        .where(
          (item) =>
              scope.matchesCategorySlug(item.listing.categorySlug) &&
              seen.add(item.listing.id),
        )
        .toList(growable: false);
  }

  Future<void> loadInitial({bool silent = false}) async {
    if (!silent) {
      state = state.copyWith(isLoading: true, clearError: true);
    }
    try {
      final repo = _repository;
      final fetched = repo is FavoritesRepositoryImpl
          ? await repo.getScopedFavorites(
              categorySlug: scope.categorySlug,
              page: 1,
              limit: _pageSize,
              search: state.searchQuery,
            )
          : await repo.getMyFavorites();
      if (!mounted) return;
      final scoped = _filterAndDedupe(fetched);
      state = state.copyWith(
        items: scoped,
        isLoading: false,
        currentPage: 1,
        hasMore: fetched.length >= _pageSize,
        clearError: true,
      );
    } catch (err) {
      if (!mounted) return;
      state = state.copyWith(isLoading: false, error: err);
    }
  }

  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;
    state = state.copyWith(isLoadingMore: true);
    final nextPage = state.currentPage + 1;
    try {
      final repo = _repository;
      final fetched = repo is FavoritesRepositoryImpl
          ? await repo.getScopedFavorites(
              categorySlug: scope.categorySlug,
              page: nextPage,
              limit: _pageSize,
              search: state.searchQuery,
            )
          : const <FavoriteItem>[];
      if (!mounted) return;
      final merged = _filterAndDedupe([...state.items, ...fetched]);
      state = state.copyWith(
        items: merged,
        isLoadingMore: false,
        currentPage: nextPage,
        hasMore: fetched.length >= _pageSize,
      );
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(isLoadingMore: false);
    }
  }

  Future<void> setSearchQuery(String query) async {
    final normalized = query.trim();
    if (normalized == state.searchQuery) return;
    state = state.copyWith(searchQuery: normalized);
    await loadInitial();
  }

  /// Removes a listing via the single-source-of-truth [favoritesProvider]
  /// so both scoped and global favorites stay 100% consistent.
  Future<FavoriteMutationResult> removeFavorite(String listingId) async {
    final previous = state.items;
    state = state.copyWith(
      items: previous.where((e) => e.listing.id != listingId).toList(),
    );
    final result = await _ref
        .read(favoritesProvider.notifier)
        .toggleFavoriteWithResult(listingId);
    if (!result.succeeded && mounted) {
      state = state.copyWith(items: previous);
    }
    return result;
  }
}

/// Isolated per-category Favorites provider (zero cache mixing across sections).
final scopedFavoritesProvider = StateNotifierProvider.family<
    ScopedFavoritesNotifier, ScopedFavoritesState, CategoryScope>((ref, scope) {
  final repository = ref.watch(favoritesRepositoryProvider);
  final sessionKey = ref.watch(
    sessionProvider.select((s) => (s.isAuthenticated, s.userId)),
  );
  return ScopedFavoritesNotifier(
    ref,
    repository,
    scope,
    autoLoad: sessionKey.$1,
  );
});
