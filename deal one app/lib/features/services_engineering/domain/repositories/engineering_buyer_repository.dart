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

  Future<List<EngineeringComparisonItemEntity>> compareItems({
    required String targetType,
    required List<String> ids,
  });

  Future<List<EngineeringProjectSummaryEntity>> listProjects({
    int page = 1,
    int limit = 20,
  });

  Future<EngineeringProjectSummaryEntity> createProject({
    required String name,
    required String projectTypeKey,
    String? description,
    String? address,
    double? estimatedBudget,
  });

  Future<EngineeringProjectDetailEntity> getProjectDetail(String projectId);

  Future<void> createMilestone({
    required String projectId,
    required String title,
    String? description,
  });

  Future<void> reviewMilestone({
    required String projectId,
    required String milestoneId,
    required String decision,
    String? reason,
    int? expectedVersion,
  });

  Future<EngineeringBudgetSummaryEntity> getBudgetSummary(String projectId);

  Future<void> decideChangeOrder({
    required String projectId,
    required String changeOrderId,
    required String decision,
    String? reason,
    int? expectedVersion,
  });

  Future<List<EngineeringProjectFileEntity>> listProjectFiles({
    required String projectId,
    String? category,
    String? search,
  });

  Future<List<EngineeringAppointmentEntity>> listAppointments({
    String? status,
  });

  Future<void> cancelAppointment({
    required String appointmentId,
    required String reason,
  });

  Future<EngineeringPreferencesEntity> getPreferences();
  Future<EngineeringPreferencesEntity> updatePreferences(
    EngineeringPreferencesEntity prefs,
  );
  Future<List<EngineeringDisputeEntity>> listDisputes();
}
