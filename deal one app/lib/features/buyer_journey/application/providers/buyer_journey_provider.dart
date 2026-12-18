import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/buyer_journey/data/dto/buyer_journey_dtos.dart';
import 'package:market_space/features/buyer_journey/data/repositories/buyer_journey_repository_impl.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_interest_status.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_journey_models.dart';
import 'package:market_space/features/buyer_journey/domain/repositories/buyer_journey_repository.dart';
import 'package:market_space/features/favorites/presentation/providers/favorites_providers.dart';

/// Aggregated summary metrics for the Buyer Overview screen.
@immutable
class BuyerJourneySummary {
  final int totalSaved;
  final int interestedCount;
  final int contactedCount;
  final int shortlistedCount;
  final int reviewingCount;
  final int purchasedCount;
  final int unclassifiedCount;
  final int comparedCount;
  final int notesCount;
  final double journeyProgress; // 0.0 .. 1.0
  final Map<String, int> categoryCounts;

  const BuyerJourneySummary({
    required this.totalSaved,
    required this.interestedCount,
    required this.contactedCount,
    required this.shortlistedCount,
    required this.reviewingCount,
    required this.purchasedCount,
    required this.unclassifiedCount,
    required this.comparedCount,
    required this.notesCount,
    required this.journeyProgress,
    required this.categoryCounts,
  });
}

@immutable
class BuyerJourneyState {
  final List<BuyerSavedListing> listings;
  final List<BuyerCollection> collections;
  final BuyerJourneySection activeSection;
  final String selectedCategorySlug; // 'all' or canonical category slug
  final BuyerAvailabilityFilter availabilityFilter;
  final BuyerInterestStatus? selectedStatusFilter;
  final bool filterUnclassifiedOnly;
  final String? selectedCollectionId;
  final String searchQuery;
  final BuyerSortOption sortOption;
  final List<String> comparedIds;
  final BuyerComparisonResult? comparisonResult;
  final bool isComparing;
  final String? comparisonError;
  final BuyerViewStateMode viewStateMode;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final int currentPage;
  final String? errorMessage;

  const BuyerJourneyState({
    this.listings = const [],
    this.collections = const [],
    this.activeSection = BuyerJourneySection.overview,
    this.selectedCategorySlug = 'all',
    this.availabilityFilter = BuyerAvailabilityFilter.all,
    this.selectedStatusFilter,
    this.filterUnclassifiedOnly = false,
    this.selectedCollectionId,
    this.searchQuery = '',
    this.sortOption = BuyerSortOption.newestSaved,
    this.comparedIds = const [],
    this.comparisonResult,
    this.isComparing = false,
    this.comparisonError,
    this.viewStateMode = BuyerViewStateMode.normal,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasMore = false,
    this.currentPage = 1,
    this.errorMessage,
  });

  /// Counts the number of active filter dimensions (excludes search query).
  int get activeFilterCount {
    var count = 0;
    if (selectedCategorySlug != 'all') count++;
    if (availabilityFilter != BuyerAvailabilityFilter.all) count++;
    if (selectedStatusFilter != null || filterUnclassifiedOnly) count++;
    if (sortOption != BuyerSortOption.newestSaved) count++;
    if (selectedCollectionId != null) count++;
    return count;
  }

  bool get hasActiveFilters => activeFilterCount > 0;

  List<BuyerSavedListing> get activeListings {
    if (viewStateMode == BuyerViewStateMode.empty) return const [];
    // Deduplicate by listing ID to prevent double-counting in stats or lists.
    final seen = <String>{};
    return listings.where((l) => seen.add(l.id)).toList(growable: false);
  }

  List<BuyerSavedListing> get filteredListings {
    final query = searchQuery.trim().toLowerCase();
    final filtered = activeListings.where((item) {
      if (selectedCategorySlug != 'all') {
        final canonical = BuyerCategoryCatalog.resolveHierarchy(
          categoryId: item.categoryId,
          parentCategoryId: item.parentCategoryId,
          parentSlug: item.parentCategorySlug,
          slug: item.categorySlug,
        ).slug;
        if (canonical != selectedCategorySlug &&
            item.rawCategorySlug != selectedCategorySlug) {
          return false;
        }
      }
      if (availabilityFilter == BuyerAvailabilityFilter.available &&
          !item.isAvailable) {
        return false;
      }
      if (availabilityFilter == BuyerAvailabilityFilter.unavailable &&
          item.isAvailable) {
        return false;
      }
      if (filterUnclassifiedOnly && item.interestStatus != null) {
        return false;
      }
      if (selectedStatusFilter != null &&
          item.interestStatus != selectedStatusFilter) {
        return false;
      }
      if (selectedCollectionId != null &&
          !item.collectionIds.contains(selectedCollectionId)) {
        return false;
      }
      if (query.isNotEmpty) {
        final haystack =
            '${item.title} ${item.subtitle} ${item.cityAr} ${item.governorateAr} '
                    '${item.categoryNameAr} ${item.sellerName} ${item.privateNote}'
                .toLowerCase();
        if (!haystack.contains(query)) return false;
      }
      return true;
    }).toList();

    switch (sortOption) {
      case BuyerSortOption.newestSaved:
        filtered.sort((a, b) => b.savedAt.compareTo(a.savedAt));
      case BuyerSortOption.oldestSaved:
        filtered.sort((a, b) => a.savedAt.compareTo(b.savedAt));
      case BuyerSortOption.priceLowToHigh:
        filtered.sort((a, b) => a.price.compareTo(b.price));
      case BuyerSortOption.priceHighToLow:
        filtered.sort((a, b) => b.price.compareTo(a.price));
      case BuyerSortOption.statusPriority:
        filtered.sort(
          (a, b) => a.statusPriorityRank.compareTo(b.statusPriorityRank),
        );
      case BuyerSortOption.recentlyUpdated:
        filtered.sort((a, b) => b.lastUpdatedAt.compareTo(a.lastUpdatedAt));
    }
    return filtered;
  }

  List<BuyerSavedListing> get recentlySaved {
    final sorted = [...activeListings]
      ..sort((a, b) => b.savedAt.compareTo(a.savedAt));
    return sorted.take(4).toList(growable: false);
  }

  List<BuyerSavedListing> get comparedListings {
    if (comparisonResult != null && comparisonResult!.items.isNotEmpty) {
      return comparisonResult!.items;
    }
    final byId = {for (final l in activeListings) l.id: l};
    return comparedIds
        .map((id) => byId[id])
        .whereType<BuyerSavedListing>()
        .toList(growable: false);
  }

  List<BuyerSavedListing> listingsInCollection(String collectionId) {
    return activeListings
        .where((item) => item.collectionIds.contains(collectionId))
        .toList(growable: false);
  }

  BuyerJourneySummary get summary {
    final items = activeListings;
    final counts = <String, int>{
      for (final c in BuyerCategoryCatalog.canonical) c.slug: 0,
    };
    int interested = 0;
    int contacted = 0;
    int shortlisted = 0;
    int reviewing = 0;
    int purchased = 0;
    int unclassified = 0;
    int notes = 0;
    double weightedProgressSum = 0.0;

    for (final item in items) {
      final canonicalSlug = BuyerCategoryCatalog.resolveHierarchy(
        categoryId: item.categoryId,
        parentCategoryId: item.parentCategoryId,
        parentSlug: item.parentCategorySlug,
        slug: item.categorySlug,
      ).slug;
      if (counts.containsKey(canonicalSlug)) {
        counts[canonicalSlug] = (counts[canonicalSlug] ?? 0) + 1;
      }
      if (item.privateNote.trim().isNotEmpty) notes++;
      weightedProgressSum += BuyerInterestStatus.progressWeight(
        item.interestStatus,
      );
      switch (item.interestStatus) {
        case null:
          unclassified++;
        case BuyerInterestStatus.contacted:
          contacted++;
        case BuyerInterestStatus.shortlisted:
          shortlisted++;
        case BuyerInterestStatus.reviewing:
          reviewing++;
        case BuyerInterestStatus.purchased:
          purchased++;
        case BuyerInterestStatus.interested:
          interested++;
        case BuyerInterestStatus.notInterested:
          break;
      }
    }

    final progress = items.isEmpty
        ? 0.0
        : (weightedProgressSum / items.length).clamp(0.0, 1.0);

    return BuyerJourneySummary(
      totalSaved: items.length,
      interestedCount: interested,
      contactedCount: contacted,
      shortlistedCount: shortlisted,
      reviewingCount: reviewing,
      purchasedCount: purchased,
      unclassifiedCount: unclassified,
      comparedCount: comparedIds.length,
      notesCount: notes,
      journeyProgress: progress,
      categoryCounts: counts,
    );
  }

  BuyerJourneyState copyWith({
    List<BuyerSavedListing>? listings,
    List<BuyerCollection>? collections,
    BuyerJourneySection? activeSection,
    String? selectedCategorySlug,
    BuyerAvailabilityFilter? availabilityFilter,
    BuyerInterestStatus? selectedStatusFilter,
    bool clearStatusFilter = false,
    bool? filterUnclassifiedOnly,
    String? selectedCollectionId,
    bool clearCollectionFilter = false,
    String? searchQuery,
    BuyerSortOption? sortOption,
    List<String>? comparedIds,
    BuyerComparisonResult? comparisonResult,
    bool clearComparisonResult = false,
    bool? isComparing,
    String? comparisonError,
    bool clearComparisonError = false,
    BuyerViewStateMode? viewStateMode,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    int? currentPage,
    String? errorMessage,
    bool clearError = false,
  }) {
    return BuyerJourneyState(
      listings: listings ?? this.listings,
      collections: collections ?? this.collections,
      activeSection: activeSection ?? this.activeSection,
      selectedCategorySlug: selectedCategorySlug ?? this.selectedCategorySlug,
      availabilityFilter: availabilityFilter ?? this.availabilityFilter,
      selectedStatusFilter: clearStatusFilter
          ? null
          : (selectedStatusFilter ?? this.selectedStatusFilter),
      filterUnclassifiedOnly:
          filterUnclassifiedOnly ?? this.filterUnclassifiedOnly,
      selectedCollectionId: clearCollectionFilter
          ? null
          : (selectedCollectionId ?? this.selectedCollectionId),
      searchQuery: searchQuery ?? this.searchQuery,
      sortOption: sortOption ?? this.sortOption,
      comparedIds: comparedIds ?? this.comparedIds,
      comparisonResult: clearComparisonResult
          ? null
          : (comparisonResult ?? this.comparisonResult),
      isComparing: isComparing ?? this.isComparing,
      comparisonError: clearComparisonError
          ? null
          : (comparisonError ?? this.comparisonError),
      viewStateMode: viewStateMode ?? this.viewStateMode,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      currentPage: currentPage ?? this.currentPage,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class BuyerJourneyNotifier extends StateNotifier<BuyerJourneyState> {
  final BuyerJourneyRepository _repository;
  final Future<void> Function()? onFavoritesMutated;
  bool _isSyncingFromSelf = false;

  BuyerJourneyNotifier(
    this._repository, {
    this.onFavoritesMutated,
    bool autoLoad = true,
  }) : super(
          BuyerJourneyState(
            isLoading: autoLoad,
            viewStateMode:
                autoLoad ? BuyerViewStateMode.loading : BuyerViewStateMode.normal,
          ),
        ) {
    if (autoLoad) {
      loadInitial();
    }
  }

  Future<void> loadInitial() async {
    state = state.copyWith(
      isLoading: true,
      viewStateMode: BuyerViewStateMode.loading,
      clearError: true,
    );
    try {
      final results = await Future.wait([
        _repository.getFavorites(page: 1, limit: 50, includeUnavailable: true),
        _repository.getCollections(page: 1, limit: 50),
      ]);
      final favPage = results[0] as BuyerFavoritesPage;
      final collections = results[1] as List<BuyerCollection>;

      final validIds = favPage.items.map((e) => e.id).toSet();
      final prunedCompared = state.comparedIds
          .where(validIds.contains)
          .toList(growable: false);

      state = state.copyWith(
        listings: favPage.items,
        collections: collections,
        comparedIds: prunedCompared,
        hasMore: favPage.hasMore,
        currentPage: favPage.page,
        isLoading: false,
        viewStateMode: BuyerViewStateMode.normal,
        clearError: true,
      );
    } catch (err) {
      state = state.copyWith(
        isLoading: false,
        viewStateMode: BuyerViewStateMode.error,
        errorMessage: err.toString(),
      );
    }
  }

  Future<void> refresh() => loadInitial();

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore) return;
    state = state.copyWith(isLoadingMore: true);
    try {
      final nextPage = state.currentPage + 1;
      final favPage = await _repository.getFavorites(
        page: nextPage,
        limit: 50,
        includeUnavailable: true,
      );
      final existingIds = state.listings.map((e) => e.id).toSet();
      final merged = [
        ...state.listings,
        ...favPage.items.where((e) => !existingIds.contains(e.id)),
      ];
      state = state.copyWith(
        listings: merged,
        hasMore: favPage.hasMore,
        currentPage: favPage.page,
        isLoadingMore: false,
      );
    } catch (_) {
      state = state.copyWith(isLoadingMore: false);
    }
  }

  void setSection(BuyerJourneySection section) {
    state = state.copyWith(activeSection: section);
    if (section == BuyerJourneySection.compare &&
        state.comparedIds.length >= 2) {
      loadComparison();
    }
  }

  void setCategoryFilter(String slug) {
    state = state.copyWith(selectedCategorySlug: slug);
  }

  void setAvailabilityFilter(BuyerAvailabilityFilter filter) {
    state = state.copyWith(availabilityFilter: filter);
  }

  void setStatusFilter(BuyerInterestStatus? status) {
    state = state.copyWith(
      selectedStatusFilter: status,
      clearStatusFilter: status == null,
      filterUnclassifiedOnly: false,
    );
  }

  void setUnclassifiedFilter(bool enabled) {
    state = state.copyWith(
      filterUnclassifiedOnly: enabled,
      clearStatusFilter: enabled,
    );
  }

  void setCollectionFilter(String? collectionId) {
    state = state.copyWith(
      selectedCollectionId: collectionId,
      clearCollectionFilter: collectionId == null,
    );
  }

  void openCollectionInSaved(String collectionId) {
    state = state.copyWith(
      activeSection: BuyerJourneySection.saved,
      selectedCollectionId: collectionId,
      selectedCategorySlug: 'all',
      clearStatusFilter: true,
      filterUnclassifiedOnly: false,
    );
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setSortOption(BuyerSortOption sort) {
    state = state.copyWith(sortOption: sort);
  }

  /// Atomically applies filter selections from the Unified Smart Filter Bottom Sheet.
  void applyFilters({
    required String categorySlug,
    required BuyerAvailabilityFilter availability,
    required BuyerSortOption sort,
    BuyerInterestStatus? status,
    bool savedOnly = false,
  }) {
    state = state.copyWith(
      selectedCategorySlug: categorySlug,
      availabilityFilter: availability,
      sortOption: sort,
      selectedStatusFilter: savedOnly ? null : status,
      clearStatusFilter: savedOnly || status == null,
      filterUnclassifiedOnly: savedOnly,
    );
  }

  void clearFilters({bool clearSearch = false}) {
    state = state.copyWith(
      selectedCategorySlug: 'all',
      availabilityFilter: BuyerAvailabilityFilter.all,
      sortOption: BuyerSortOption.newestSaved,
      clearStatusFilter: true,
      filterUnclassifiedOnly: false,
      clearCollectionFilter: true,
      searchQuery: clearSearch ? '' : state.searchQuery,
    );
  }

  void setViewStateMode(BuyerViewStateMode mode) {
    state = state.copyWith(viewStateMode: mode);
  }

  /// Updates or resets (`null` = UNCLASSIFIED) buyer interest status via real API
  /// with optimistic update and rollback on failure.
  Future<bool> updateInterestStatus(
    String listingId,
    BuyerInterestStatus? status,
  ) async {
    final previous = state.listings;
    final now = DateTime.now();
    final updated = previous
        .map(
          (item) => item.id == listingId
              ? item.copyWith(
                  interestStatus: status,
                  clearInterestStatus: status == null,
                  lastUpdatedAt: now,
                )
              : item,
        )
        .toList(growable: false);
    state = state.copyWith(listings: updated);

    try {
      await _repository.updateInterestStatus(
        listingId: listingId,
        interestStatus: status,
      );
      return true;
    } catch (_) {
      state = state.copyWith(listings: previous);
      return false;
    }
  }

  /// Creates, updates, or clears buyer private note in dedicated `buyer_listing_notes`
  /// via real API with rollback on failure.
  Future<bool> updatePrivateNote(String listingId, String note) async {
    final trimmed = note.trim();
    final previous = state.listings;
    final now = DateTime.now();
    final updated = previous
        .map(
          (item) => item.id == listingId
              ? item.copyWith(privateNote: trimmed, lastUpdatedAt: now)
              : item,
        )
        .toList(growable: false);
    state = state.copyWith(listings: updated);

    try {
      await _repository.upsertPrivateNote(
        listingId: listingId,
        note: trimmed.isEmpty ? null : trimmed,
      );
      return true;
    } catch (_) {
      state = state.copyWith(listings: previous);
      return false;
    }
  }

  /// Toggles listing inclusion in side-by-side comparison (2..4 listings).
  /// Returns true if added/removed, false if the 4-item limit was reached.
  bool toggleCompare(String listingId) {
    final current = [...state.comparedIds];
    if (current.contains(listingId)) {
      current.remove(listingId);
      state = state.copyWith(
        comparedIds: current,
        clearComparisonResult: current.length < 2,
      );
      if (state.activeSection == BuyerJourneySection.compare &&
          current.length >= 2) {
        loadComparison();
      }
      return true;
    }
    if (current.length >= 4) {
      return false;
    }
    current.add(listingId);
    state = state.copyWith(comparedIds: current);
    if (state.activeSection == BuyerJourneySection.compare &&
        current.length >= 2) {
      loadComparison();
    }
    return true;
  }

  Future<void> loadComparison() async {
    if (state.comparedIds.length < 2) {
      state = state.copyWith(
        clearComparisonResult: true,
        clearComparisonError: true,
      );
      return;
    }
    state = state.copyWith(isComparing: true, clearComparisonError: true);
    try {
      final result = await _repository.compareListings(state.comparedIds);
      state = state.copyWith(
        comparisonResult: result,
        isComparing: false,
        clearComparisonError: true,
      );
    } catch (err) {
      state = state.copyWith(
        isComparing: false,
        comparisonError: err.toString(),
      );
    }
  }

  void clearComparison() {
    state = state.copyWith(
      comparedIds: const [],
      clearComparisonResult: true,
      clearComparisonError: true,
    );
  }

  Future<bool> toggleCollectionMembership(
    String listingId,
    String collectionId,
  ) async {
    final previousListings = state.listings;
    final target = previousListings.where((l) => l.id == listingId).firstOrNull;
    if (target == null) return false;

    final isMember = target.collectionIds.contains(collectionId);
    final updatedListings = previousListings.map((item) {
      if (item.id != listingId) return item;
      final ids = [...item.collectionIds];
      if (isMember) {
        ids.remove(collectionId);
      } else {
        ids.add(collectionId);
      }
      return item.copyWith(collectionIds: ids, lastUpdatedAt: DateTime.now());
    }).toList(growable: false);
    state = state.copyWith(listings: updatedListings);

    try {
      if (isMember) {
        await _repository.removeListingFromCollection(
          collectionId: collectionId,
          listingId: listingId,
        );
      } else {
        await _repository.addListingToCollection(
          collectionId: collectionId,
          listingId: listingId,
        );
      }
      return true;
    } catch (_) {
      state = state.copyWith(listings: previousListings);
      return false;
    }
  }

  Future<BuyerCollection?> createCollection({
    required String nameAr,
    String descriptionAr = '',
    Color accentColor = const Color(0xFF3B82F6),
  }) async {
    final trimmed = nameAr.trim();
    if (trimmed.isEmpty) return null;
    final hex =
        '#${accentColor.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
    try {
      final created = await _repository.createCollection(
        name: trimmed,
        description: descriptionAr.trim().isEmpty ? null : descriptionAr.trim(),
        colorHex: hex,
      );
      state = state.copyWith(collections: [created, ...state.collections]);
      return created;
    } catch (_) {
      return null;
    }
  }

  Future<bool> renameCollection({
    required String collectionId,
    required String name,
    String? description,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return false;
    try {
      final updated = await _repository.updateCollection(
        collectionId: collectionId,
        name: trimmed,
        description: description?.trim(),
      );
      state = state.copyWith(
        collections: state.collections
            .map((c) => c.id == collectionId ? updated : c)
            .toList(growable: false),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteCollection(String collectionId) async {
    final prevCollections = state.collections;
    final prevListings = state.listings;

    state = state.copyWith(
      collections: prevCollections
          .where((c) => c.id != collectionId)
          .toList(growable: false),
      listings: prevListings
          .map(
            (l) => l.copyWith(
              collectionIds: l.collectionIds
                  .where((id) => id != collectionId)
                  .toList(growable: false),
            ),
          )
          .toList(growable: false),
      clearCollectionFilter: state.selectedCollectionId == collectionId,
    );

    try {
      await _repository.deleteCollection(collectionId);
      return true;
    } catch (_) {
      state = state.copyWith(
        collections: prevCollections,
        listings: prevListings,
      );
      return false;
    }
  }

  /// Removes a saved listing via real API and synchronizes [favoritesProvider]
  /// so Home, Search, Listing Details, Reels, Profile, and Activity Hub stay consistent.
  Future<bool> removeSavedListing(String listingId) async {
    final previousListings = state.listings;
    final previousCompared = state.comparedIds;

    state = state.copyWith(
      listings: previousListings
          .where((item) => item.id != listingId)
          .toList(growable: false),
      comparedIds: previousCompared
          .where((id) => id != listingId)
          .toList(growable: false),
    );

    try {
      await _repository.removeFavorite(listingId);
      _isSyncingFromSelf = true;
      try {
        await onFavoritesMutated?.call();
      } finally {
        _isSyncingFromSelf = false;
      }
      return true;
    } catch (_) {
      state = state.copyWith(
        listings: previousListings,
        comparedIds: previousCompared,
      );
      return false;
    }
  }
}

final buyerJourneyRepositoryProvider = Provider<BuyerJourneyRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return BuyerJourneyRepositoryImpl(apiClient: apiClient);
});

/// Production Riverpod provider for Buyer Journey Center.
/// - Watches session `(isAuthenticated, userId)` so logout/user switch clears cached state.
/// - Independent of Buyer/Seller capability mode so switching modes preserves buyer state.
/// - Bidirectionally synchronized with `favoritesProvider`.
final buyerJourneyProvider =
    StateNotifierProvider<BuyerJourneyNotifier, BuyerJourneyState>((ref) {
  final repository = ref.watch(buyerJourneyRepositoryProvider);
  final sessionKey = ref.watch(
    sessionProvider.select((s) => (s.isAuthenticated, s.userId)),
  );
  final isAuthenticated = sessionKey.$1;

  final notifier = BuyerJourneyNotifier(
    repository,
    autoLoad: isAuthenticated,
    onFavoritesMutated: () => ref.read(favoritesProvider.notifier).loadFavorites(),
  );

  // Sync inbound favorites changes from Home/Search/Details/Reels/ActivityHub
  if (isAuthenticated) {
    ref.listen<Set<String>>(favoriteIdsProvider, (prev, next) {
      if (notifier._isSyncingFromSelf) return;
      if (prev != null &&
          (prev.length != next.length || !prev.containsAll(next))) {
        notifier.loadInitial();
      }
    });
  }

  return notifier;
});
