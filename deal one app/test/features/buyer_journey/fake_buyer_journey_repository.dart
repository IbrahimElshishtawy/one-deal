import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/buyer_journey/data/mock/buyer_journey_mock_data.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_interest_status.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_journey_models.dart';
import 'package:market_space/features/buyer_journey/domain/repositories/buyer_journey_repository.dart';

/// Deterministic in-memory test fake for BuyerJourneyRepository (used in widget & provider tests).
class FakeBuyerJourneyRepository implements BuyerJourneyRepository {
  List<BuyerSavedListing> listings;
  List<BuyerCollection> collections;
  bool shouldFailNext = false;
  int compareCalls = 0;
  int removeFavoriteCalls = 0;

  FakeBuyerJourneyRepository({
    List<BuyerSavedListing>? initialListings,
    List<BuyerCollection>? initialCollections,
  })  : listings =
            initialListings ?? BuyerJourneyMockRepository.initialSavedListings(),
        collections =
            initialCollections ?? BuyerJourneyMockRepository.initialCollections();

  void _checkFailure() {
    if (shouldFailNext) {
      shouldFailNext = false;
      throw Exception('Simulated API error');
    }
  }

  @override
  Future<BuyerFavoritesPage> getFavorites({
    int page = 1,
    int limit = 50,
    String? categorySlug,
    String? interestStatusFilter,
    String? collectionId,
    String? search,
    BuyerSortOption sortBy = BuyerSortOption.newestSaved,
    bool includeUnavailable = true,
  }) async {
    _checkFailure();
    return BuyerFavoritesPage(
      items: List<BuyerSavedListing>.from(listings),
      total: listings.length,
      page: page,
      limit: limit,
      totalPages: 1,
    );
  }

  @override
  Future<List<BuyerCollection>> getCollections({
    int page = 1,
    int limit = 50,
  }) async {
    _checkFailure();
    return List<BuyerCollection>.from(collections);
  }

  @override
  Future<BuyerCollection> createCollection({
    required String name,
    String? description,
    String? colorHex,
  }) async {
    _checkFailure();
    final created = BuyerCollection(
      id: 'col-test-${collections.length + 1}',
      nameAr: name,
      nameEn: name,
      descriptionAr: description ?? '',
      icon: Icons.folder_special_rounded,
      accentColor: const Color(0xFF3B82F6),
    );
    collections = [created, ...collections];
    return created;
  }

  @override
  Future<BuyerCollection> updateCollection({
    required String collectionId,
    String? name,
    String? description,
    String? colorHex,
  }) async {
    _checkFailure();
    final existing = collections.firstWhere((c) => c.id == collectionId);
    final updated = existing.copyWith(
      nameAr: name ?? existing.nameAr,
      nameEn: name ?? existing.nameEn,
      descriptionAr: description ?? existing.descriptionAr,
    );
    collections = collections
        .map((c) => c.id == collectionId ? updated : c)
        .toList();
    return updated;
  }

  @override
  Future<void> deleteCollection(String collectionId) async {
    _checkFailure();
    collections = collections.where((c) => c.id != collectionId).toList();
  }

  @override
  Future<void> addListingToCollection({
    required String collectionId,
    required String listingId,
  }) async {
    _checkFailure();
  }

  @override
  Future<void> removeListingFromCollection({
    required String collectionId,
    required String listingId,
  }) async {
    _checkFailure();
  }

  @override
  Future<BuyerInterestStatus?> updateInterestStatus({
    required String listingId,
    required BuyerInterestStatus? interestStatus,
  }) async {
    _checkFailure();
    listings = listings
        .map(
          (l) => l.id == listingId
              ? l.copyWith(
                  interestStatus: interestStatus,
                  clearInterestStatus: interestStatus == null,
                )
              : l,
        )
        .toList();
    return interestStatus;
  }

  @override
  Future<String> upsertPrivateNote({
    required String listingId,
    required String? note,
  }) async {
    _checkFailure();
    final cleaned = note?.trim() ?? '';
    listings = listings
        .map((l) => l.id == listingId ? l.copyWith(privateNote: cleaned) : l)
        .toList();
    return cleaned;
  }

  @override
  Future<void> removeFavorite(String listingId) async {
    _checkFailure();
    removeFavoriteCalls++;
    listings = listings.where((l) => l.id != listingId).toList();
  }

  @override
  Future<BuyerComparisonResult> compareListings(List<String> listingIds) async {
    _checkFailure();
    compareCalls++;
    final matched = listings
        .where((l) => listingIds.contains(l.id))
        .toList(growable: false);
    final foundIds = matched.map((e) => e.id).toSet();
    final missing = listingIds
        .where((id) => !foundIds.contains(id))
        .toList(growable: false);
    return BuyerComparisonResult(items: matched, unavailableIds: missing);
  }
}
