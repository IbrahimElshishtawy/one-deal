import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/buyer_journey/data/mock/buyer_journey_mock_data.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_interest_status.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_journey_models.dart';

/// Aggregated summary metrics for the Buyer Overview screen.
@immutable
class BuyerJourneySummary {
  final int totalSaved;
  final int interestedCount;
  final int contactedCount;
  final int shortlistedCount;
  final int reviewingCount;
  final int purchasedCount;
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
  final BuyerInterestStatus? selectedStatusFilter;
  final String? selectedCollectionId;
  final String searchQuery;
  final BuyerSortOption sortOption;
  final List<String> comparedIds;
  final BuyerViewStateMode viewStateMode;

  const BuyerJourneyState({
    required this.listings,
    required this.collections,
    this.activeSection = BuyerJourneySection.overview,
    this.selectedCategorySlug = 'all',
    this.selectedStatusFilter,
    this.selectedCollectionId,
    this.searchQuery = '',
    this.sortOption = BuyerSortOption.newestSaved,
    this.comparedIds = const ['bj-101', 'bj-102'],
    this.viewStateMode = BuyerViewStateMode.normal,
  });

  factory BuyerJourneyState.initial() {
    return BuyerJourneyState(
      listings: BuyerJourneyMockRepository.initialSavedListings(),
      collections: BuyerJourneyMockRepository.initialCollections(),
    );
  }

  bool get hasActiveFilters =>
      selectedCategorySlug != 'all' ||
      selectedStatusFilter != null ||
      selectedCollectionId != null ||
      searchQuery.trim().isNotEmpty;

  List<BuyerSavedListing> get activeListings =>
      viewStateMode == BuyerViewStateMode.empty ? const [] : listings;

  List<BuyerSavedListing> get filteredListings {
    final query = searchQuery.trim().toLowerCase();
    final filtered = activeListings.where((item) {
      if (selectedCategorySlug != 'all' &&
          item.categorySlug != selectedCategorySlug) {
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
      case BuyerSortOption.priceLowToHigh:
        filtered.sort((a, b) => a.price.compareTo(b.price));
      case BuyerSortOption.priceHighToLow:
        filtered.sort((a, b) => b.price.compareTo(a.price));
      case BuyerSortOption.statusPriority:
        filtered.sort(
          (a, b) => a.interestStatus.priority.compareTo(
            b.interestStatus.priority,
          ),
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
      for (final c in BuyerJourneyMockRepository.categories) c.slug: 0,
    };
    int interested = 0;
    int contacted = 0;
    int shortlisted = 0;
    int reviewing = 0;
    int purchased = 0;
    int notes = 0;
    int progressed = 0;

    for (final item in items) {
      counts[item.categorySlug] = (counts[item.categorySlug] ?? 0) + 1;
      if (item.privateNote.trim().isNotEmpty) notes++;
      switch (item.interestStatus) {
        case BuyerInterestStatus.contacted:
          contacted++;
          progressed++;
        case BuyerInterestStatus.shortlisted:
          shortlisted++;
          progressed++;
        case BuyerInterestStatus.reviewing:
          reviewing++;
        case BuyerInterestStatus.purchased:
          purchased++;
          progressed++;
        case BuyerInterestStatus.interested:
          interested++;
        case BuyerInterestStatus.notInterested:
          break;
      }
    }

    final activeConsiderations = items
        .where((i) => i.interestStatus != BuyerInterestStatus.notInterested)
        .length;
    final progress = activeConsiderations == 0
        ? 0.0
        : (progressed / activeConsiderations).clamp(0.0, 1.0);

    return BuyerJourneySummary(
      totalSaved: items.length,
      interestedCount: interested,
      contactedCount: contacted,
      shortlistedCount: shortlisted,
      reviewingCount: reviewing,
      purchasedCount: purchased,
      comparedCount: comparedListings.length,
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
    BuyerInterestStatus? selectedStatusFilter,
    bool clearStatusFilter = false,
    String? selectedCollectionId,
    bool clearCollectionFilter = false,
    String? searchQuery,
    BuyerSortOption? sortOption,
    List<String>? comparedIds,
    BuyerViewStateMode? viewStateMode,
  }) {
    return BuyerJourneyState(
      listings: listings ?? this.listings,
      collections: collections ?? this.collections,
      activeSection: activeSection ?? this.activeSection,
      selectedCategorySlug: selectedCategorySlug ?? this.selectedCategorySlug,
      selectedStatusFilter: clearStatusFilter
          ? null
          : (selectedStatusFilter ?? this.selectedStatusFilter),
      selectedCollectionId: clearCollectionFilter
          ? null
          : (selectedCollectionId ?? this.selectedCollectionId),
      searchQuery: searchQuery ?? this.searchQuery,
      sortOption: sortOption ?? this.sortOption,
      comparedIds: comparedIds ?? this.comparedIds,
      viewStateMode: viewStateMode ?? this.viewStateMode,
    );
  }
}

/// App-scoped persistent Riverpod controller for the Buyer Journey Center.
///
/// Kept completely independent of Seller mode so switching between buyer and
/// seller modes never deletes or resets saved listings, notes, or collections.
class BuyerJourneyNotifier extends StateNotifier<BuyerJourneyState> {
  BuyerJourneyNotifier() : super(BuyerJourneyState.initial());

  void setSection(BuyerJourneySection section) {
    state = state.copyWith(activeSection: section);
  }

  void setCategoryFilter(String slug) {
    state = state.copyWith(selectedCategorySlug: slug);
  }

  void setStatusFilter(BuyerInterestStatus? status) {
    if (status == null) {
      state = state.copyWith(clearStatusFilter: true);
    } else {
      state = state.copyWith(selectedStatusFilter: status);
    }
  }

  void setCollectionFilter(String? collectionId) {
    if (collectionId == null) {
      state = state.copyWith(clearCollectionFilter: true);
    } else {
      state = state.copyWith(
        selectedCollectionId: collectionId,
        activeSection: BuyerJourneySection.saved,
      );
    }
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setSortOption(BuyerSortOption option) {
    state = state.copyWith(sortOption: option);
  }

  void clearFilters() {
    state = state.copyWith(
      selectedCategorySlug: 'all',
      clearStatusFilter: true,
      clearCollectionFilter: true,
      searchQuery: '',
    );
  }

  void updateInterestStatus(String listingId, BuyerInterestStatus status) {
    final now = DateTime.now();
    state = state.copyWith(
      listings: state.listings
          .map(
            (item) => item.id == listingId
                ? item.copyWith(interestStatus: status, lastUpdatedAt: now)
                : item,
          )
          .toList(growable: false),
    );
  }

  void updatePrivateNote(String listingId, String note) {
    final now = DateTime.now();
    state = state.copyWith(
      listings: state.listings
          .map(
            (item) => item.id == listingId
                ? item.copyWith(
                    privateNote: note.trim(),
                    lastUpdatedAt: now,
                  )
                : item,
          )
          .toList(growable: false),
    );
  }

  /// Toggles comparison membership (supports up to 3 listings simultaneously).
  /// Returns `false` if the user tried to add a 4th item.
  bool toggleCompare(String listingId) {
    final current = [...state.comparedIds];
    if (current.contains(listingId)) {
      current.remove(listingId);
      state = state.copyWith(comparedIds: current);
      return true;
    }
    if (current.length >= 3) {
      return false;
    }
    current.add(listingId);
    state = state.copyWith(comparedIds: current);
    return true;
  }

  void clearComparison() {
    state = state.copyWith(comparedIds: const []);
  }

  void toggleCollectionMembership(String listingId, String collectionId) {
    final now = DateTime.now();
    state = state.copyWith(
      listings: state.listings
          .map((item) {
            if (item.id != listingId) return item;
            final next = [...item.collectionIds];
            if (next.contains(collectionId)) {
              next.remove(collectionId);
            } else {
              next.add(collectionId);
            }
            return item.copyWith(collectionIds: next, lastUpdatedAt: now);
          })
          .toList(growable: false),
    );
  }

  void createCollection({
    required String nameAr,
    required String descriptionAr,
  }) {
    final trimmed = nameAr.trim();
    if (trimmed.isEmpty) return;
    final id = 'col_${DateTime.now().millisecondsSinceEpoch}';
    final newCol = BuyerCollection(
      id: id,
      nameAr: trimmed,
      nameEn: trimmed,
      descriptionAr: descriptionAr.trim().isEmpty
          ? 'مجموعة مخصصة لإعلاناتك المحفوظة'
          : descriptionAr.trim(),
      icon: Icons.folder_special_rounded,
      accentColor: const Color(0xFF3B82F6),
    );
    state = state.copyWith(collections: [newCol, ...state.collections]);
  }

  void removeSavedListing(String listingId) {
    state = state.copyWith(
      listings: state.listings
          .where((item) => item.id != listingId)
          .toList(growable: false),
      comparedIds: state.comparedIds
          .where((id) => id != listingId)
          .toList(growable: false),
    );
  }

  void setViewStateMode(BuyerViewStateMode mode) {
    state = state.copyWith(viewStateMode: mode);
  }

  void restoreDemoData() {
    state = BuyerJourneyState.initial();
  }
}

final buyerJourneyProvider =
    StateNotifierProvider<BuyerJourneyNotifier, BuyerJourneyState>((ref) {
      return BuyerJourneyNotifier();
    });
