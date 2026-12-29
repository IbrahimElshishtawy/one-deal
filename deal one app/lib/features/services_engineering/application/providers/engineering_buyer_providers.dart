import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/services_engineering/data/datasources/engineering_buyer_remote_datasource.dart';
import 'package:market_space/features/services_engineering/data/repositories/engineering_buyer_repository_impl.dart';
import 'package:market_space/features/services_engineering/domain/entities/engineering_buyer_entities.dart';
import 'package:market_space/features/services_engineering/domain/repositories/engineering_buyer_repository.dart';

final engineeringBuyerRemoteDataSourceProvider =
    Provider<EngineeringBuyerRemoteDataSource>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return EngineeringBuyerRemoteDataSource(apiClient);
});

final engineeringBuyerRepositoryProvider =
    Provider<EngineeringBuyerRepository>((ref) {
  final remote = ref.watch(engineeringBuyerRemoteDataSourceProvider);
  return EngineeringBuyerRepositoryImpl(remote);
});

final engineeringSavedLocationsProvider =
    FutureProvider.autoDispose<List<EngineeringSavedLocationEntity>>((ref) {
  return ref.watch(engineeringBuyerRepositoryProvider).listSavedLocations();
});

final engineeringFavoritesProvider = FutureProvider.autoDispose
    .family<List<EngineeringFavoriteItemEntity>, EngineeringFavoritesTab>(
  (ref, tab) {
    return ref.watch(engineeringBuyerRepositoryProvider).listFavorites(
          tab: tab,
        );
  },
);

final engineeringTransactionsProvider = FutureProvider.autoDispose
    .family<List<EngineeringTransactionSummaryEntity>, String>(
  (ref, statusBucket) {
    return ref.watch(engineeringBuyerRepositoryProvider).listTransactions(
          statusBucket: statusBucket,
        );
  },
);

final engineeringDocumentsProvider = FutureProvider.autoDispose
    .family<List<EngineeringDocumentEntity>, String>(
  (ref, category) {
    return ref.watch(engineeringBuyerRepositoryProvider).listDocuments(
          category: category,
        );
  },
);

final engineeringReviewsProvider =
    FutureProvider.autoDispose<EngineeringReviewsBundle>((ref) {
  return ref.watch(engineeringBuyerRepositoryProvider).listReviews();
});

final engineeringProjectsProvider =
    FutureProvider.autoDispose<List<EngineeringProjectSummaryEntity>>((ref) {
  return ref.watch(engineeringBuyerRepositoryProvider).listProjects();
});

final engineeringProjectDetailProvider = FutureProvider.autoDispose
    .family<EngineeringProjectDetailEntity, String>((ref, projectId) {
  return ref
      .watch(engineeringBuyerRepositoryProvider)
      .getProjectDetail(projectId);
});

final engineeringProjectBudgetProvider = FutureProvider.autoDispose
    .family<EngineeringBudgetSummaryEntity, String>((ref, projectId) {
  return ref
      .watch(engineeringBuyerRepositoryProvider)
      .getBudgetSummary(projectId);
});

final engineeringProjectLibraryProvider = FutureProvider.autoDispose
    .family<List<EngineeringProjectFileEntity>, ({String projectId, String category})>(
  (ref, args) {
    return ref.watch(engineeringBuyerRepositoryProvider).listProjectFiles(
          projectId: args.projectId,
          category: args.category,
        );
  },
);

final engineeringAppointmentsProvider = FutureProvider.autoDispose
    .family<List<EngineeringAppointmentEntity>, String>((ref, status) {
  return ref.watch(engineeringBuyerRepositoryProvider).listAppointments(
        status: status,
      );
});

final engineeringPreferencesProvider =
    FutureProvider.autoDispose<EngineeringPreferencesEntity>((ref) {
  return ref.watch(engineeringBuyerRepositoryProvider).getPreferences();
});

final engineeringDisputesProvider =
    FutureProvider.autoDispose<List<EngineeringDisputeEntity>>((ref) {
  return ref.watch(engineeringBuyerRepositoryProvider).listDisputes();
});
