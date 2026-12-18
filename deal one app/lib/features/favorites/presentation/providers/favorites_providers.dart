import 'package:flutter_riverpod/flutter_riverpod.dart';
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
