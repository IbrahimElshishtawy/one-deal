import 'package:market_space/features/services_engineering/domain/entities/engineering_buyer_entities.dart';

abstract class EngineeringBuyerRepository {
  Future<List<EngineeringSavedLocationEntity>> listSavedLocations({
    int page = 1,
    int limit = 20,
  });

  Future<EngineeringSavedLocationEntity> createSavedLocation(
    EngineeringLocationInput input,
  );

  Future<EngineeringSavedLocationEntity> updateSavedLocation(
    String id,
    EngineeringLocationInput input,
  );

  Future<EngineeringSavedLocationEntity> setDefaultLocation(String id);

  Future<void> deleteSavedLocation(String id);

  Future<List<EngineeringFavoriteItemEntity>> listFavorites({
    required EngineeringFavoritesTab tab,
    String? search,
    int page = 1,
    int limit = 20,
  });

  Future<void> addServiceFavorite(String listingId);
  Future<void> removeServiceFavorite(String listingId);
  Future<void> addProviderFavorite(String accountId);
  Future<void> removeProviderFavorite(String accountId);

  Future<List<EngineeringTransactionSummaryEntity>> listTransactions({
    String statusBucket = 'all',
    int page = 1,
    int limit = 20,
  });

  Future<List<EngineeringDocumentEntity>> listDocuments({
    String category = 'all',
    String? search,
    int page = 1,
    int limit = 20,
  });

  Future<EngineeringReviewsBundle> listReviews();

  Future<void> submitReview({
    required String transactionId,
    required int rating,
    String? comment,
  });
}
