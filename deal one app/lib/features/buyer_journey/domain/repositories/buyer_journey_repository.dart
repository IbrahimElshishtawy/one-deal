import 'package:market_space/features/buyer_journey/domain/entities/buyer_interest_status.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_journey_models.dart';

/// Contract for real Buyer Journey backend integration.
abstract class BuyerJourneyRepository {
  Future<BuyerFavoritesPage> getFavorites({
    int page = 1,
    int limit = 50,
    String? categorySlug,
    String? interestStatusFilter,
    String? collectionId,
    String? search,
    BuyerSortOption sortBy = BuyerSortOption.newestSaved,
    bool includeUnavailable = true,
  });

  Future<List<BuyerCollection>> getCollections({int page = 1, int limit = 50});

  Future<BuyerCollection> createCollection({
    required String name,
    String? description,
    String? colorHex,
  });

  Future<BuyerCollection> updateCollection({
    required String collectionId,
    String? name,
    String? description,
    String? colorHex,
  });

  Future<void> deleteCollection(String collectionId);

  Future<void> addListingToCollection({
    required String collectionId,
    required String listingId,
  });

  Future<void> removeListingFromCollection({
    required String collectionId,
    required String listingId,
  });

  Future<BuyerInterestStatus?> updateInterestStatus({
    required String listingId,
    required BuyerInterestStatus? interestStatus,
  });

  Future<String> upsertPrivateNote({
    required String listingId,
    required String? note,
  });

  Future<void> removeFavorite(String listingId);

  Future<BuyerComparisonResult> compareListings(List<String> listingIds);
}
