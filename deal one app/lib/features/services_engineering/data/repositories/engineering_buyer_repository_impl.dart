import 'package:market_space/features/services_engineering/data/datasources/engineering_buyer_remote_datasource.dart';
import 'package:market_space/features/services_engineering/domain/entities/engineering_buyer_entities.dart';
import 'package:market_space/features/services_engineering/domain/repositories/engineering_buyer_repository.dart';

class EngineeringBuyerRepositoryImpl implements EngineeringBuyerRepository {
  final EngineeringBuyerRemoteDataSource _remote;

  const EngineeringBuyerRepositoryImpl(this._remote);

  @override
  Future<List<EngineeringSavedLocationEntity>> listSavedLocations({
    int page = 1,
    int limit = 20,
  }) =>
      _remote.listSavedLocations(page: page, limit: limit);

  @override
  Future<EngineeringSavedLocationEntity> createSavedLocation(
    EngineeringLocationInput input,
  ) =>
      _remote.createSavedLocation(input);

  @override
  Future<EngineeringSavedLocationEntity> updateSavedLocation(
    String id,
    EngineeringLocationInput input,
  ) =>
      _remote.updateSavedLocation(id, input);

  @override
  Future<EngineeringSavedLocationEntity> setDefaultLocation(String id) =>
      _remote.setDefaultLocation(id);

  @override
  Future<void> deleteSavedLocation(String id) =>
      _remote.deleteSavedLocation(id);

  @override
  Future<List<EngineeringFavoriteItemEntity>> listFavorites({
    required EngineeringFavoritesTab tab,
    String? search,
    int page = 1,
    int limit = 20,
  }) =>
      _remote.listFavorites(tab: tab, search: search, page: page, limit: limit);

  @override
  Future<void> addServiceFavorite(String listingId) =>
      _remote.addServiceFavorite(listingId);

  @override
  Future<void> removeServiceFavorite(String listingId) =>
      _remote.removeServiceFavorite(listingId);

  @override
  Future<void> addProviderFavorite(String accountId) =>
      _remote.addProviderFavorite(accountId);

  @override
  Future<void> removeProviderFavorite(String accountId) =>
      _remote.removeProviderFavorite(accountId);

  @override
  Future<List<EngineeringTransactionSummaryEntity>> listTransactions({
    String statusBucket = 'all',
    int page = 1,
    int limit = 20,
  }) =>
      _remote.listTransactions(
        statusBucket: statusBucket,
        page: page,
        limit: limit,
      );

  @override
  Future<List<EngineeringDocumentEntity>> listDocuments({
    String category = 'all',
    String? search,
    int page = 1,
    int limit = 20,
  }) =>
      _remote.listDocuments(
        category: category,
        search: search,
        page: page,
        limit: limit,
      );

  @override
  Future<EngineeringReviewsBundle> listReviews() => _remote.listReviews();

  @override
  Future<void> submitReview({
    required String transactionId,
    required int rating,
    String? comment,
  }) =>
      _remote.submitReview(
        transactionId: transactionId,
        rating: rating,
        comment: comment,
      );

  @override
  Future<List<EngineeringComparisonItemEntity>> compareItems({
    required String targetType,
    required List<String> ids,
  }) =>
      _remote.compareItems(targetType: targetType, ids: ids);

  @override
  Future<List<EngineeringProjectSummaryEntity>> listProjects({
    int page = 1,
    int limit = 20,
  }) =>
      _remote.listProjects(page: page, limit: limit);

  @override
  Future<EngineeringProjectSummaryEntity> createProject({
    required String name,
    required String projectTypeKey,
    String? description,
    String? address,
    double? estimatedBudget,
  }) =>
      _remote.createProject(
        name: name,
        projectTypeKey: projectTypeKey,
        description: description,
        address: address,
        estimatedBudget: estimatedBudget,
      );

  @override
  Future<EngineeringProjectDetailEntity> getProjectDetail(String projectId) =>
      _remote.getProjectDetail(projectId);

  @override
  Future<void> createMilestone({
    required String projectId,
    required String title,
    String? description,
  }) =>
      _remote.createMilestone(
        projectId: projectId,
        title: title,
        description: description,
      );

  @override
  Future<void> reviewMilestone({
    required String projectId,
    required String milestoneId,
    required String decision,
    String? reason,
    int? expectedVersion,
  }) =>
      _remote.reviewMilestone(
        projectId: projectId,
        milestoneId: milestoneId,
        decision: decision,
        reason: reason,
        expectedVersion: expectedVersion,
      );

  @override
  Future<EngineeringBudgetSummaryEntity> getBudgetSummary(String projectId) =>
      _remote.getBudgetSummary(projectId);

  @override
  Future<void> decideChangeOrder({
    required String projectId,
    required String changeOrderId,
    required String decision,
    String? reason,
    int? expectedVersion,
  }) =>
      _remote.decideChangeOrder(
        projectId: projectId,
        changeOrderId: changeOrderId,
        decision: decision,
        reason: reason,
        expectedVersion: expectedVersion,
      );

  @override
  Future<List<EngineeringProjectFileEntity>> listProjectFiles({
    required String projectId,
    String? category,
    String? search,
  }) =>
      _remote.listProjectFiles(
        projectId: projectId,
        category: category,
        search: search,
      );

  @override
  Future<List<EngineeringAppointmentEntity>> listAppointments({
    String? status,
  }) =>
      _remote.listAppointments(status: status);

  @override
  Future<void> cancelAppointment({
    required String appointmentId,
    required String reason,
  }) =>
      _remote.cancelAppointment(appointmentId: appointmentId, reason: reason);

  @override
  Future<EngineeringPreferencesEntity> getPreferences() =>
      _remote.getPreferences();

  @override
  Future<EngineeringPreferencesEntity> updatePreferences(
    EngineeringPreferencesEntity prefs,
  ) =>
      _remote.updatePreferences(prefs);

  @override
  Future<List<EngineeringDisputeEntity>> listDisputes() =>
      _remote.listDisputes();
}
