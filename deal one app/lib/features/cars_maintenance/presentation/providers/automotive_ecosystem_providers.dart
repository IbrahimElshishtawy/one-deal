import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/core_providers.dart';
import '../../data/datasources/automotive_ecosystem_datasource.dart';

final automotiveEcosystemDatasourceProvider =
    Provider<AutomotiveEcosystemDatasource>((ref) {
  return AutomotiveEcosystemDatasource(ref.watch(apiClientProvider));
});

final automotiveFavoritesProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, itemType) {
  return ref
      .watch(automotiveEcosystemDatasourceProvider)
      .getFavorites(itemType: itemType);
});

final automotiveComparisonProvider =
    FutureProvider<Map<String, dynamic>>((ref) {
  return ref.watch(automotiveEcosystemDatasourceProvider).getComparison();
});

final automotiveSearchHistoryProvider =
    FutureProvider<Map<String, dynamic>>((ref) {
  return ref.watch(automotiveEcosystemDatasourceProvider).getSearchHistory();
});

final automotiveViewHistoryProvider =
    FutureProvider<Map<String, dynamic>>((ref) {
  return ref.watch(automotiveEcosystemDatasourceProvider).getViewHistory();
});

final automotiveConversationsProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, contextType) {
  return ref
      .watch(automotiveEcosystemDatasourceProvider)
      .getAutomotiveConversations(contextType: contextType);
});

final automotiveInquiriesProvider =
    FutureProvider.family<Map<String, dynamic>, String?>((ref, status) {
  return ref
      .watch(automotiveEcosystemDatasourceProvider)
      .getInquiries(status: status);
});

final automotiveInspectionsProvider =
    FutureProvider.family<Map<String, dynamic>, String?>((ref, status) {
  return ref
      .watch(automotiveEcosystemDatasourceProvider)
      .getInspections(status: status);
});

final automotiveAppointmentsProvider =
    FutureProvider.family<Map<String, dynamic>, String?>((ref, status) {
  return ref
      .watch(automotiveEcosystemDatasourceProvider)
      .getAppointments(status: status);
});

final automotiveVaultDocumentsProvider =
    FutureProvider.family<Map<String, dynamic>, String?>((ref, documentType) {
  return ref
      .watch(automotiveEcosystemDatasourceProvider)
      .getVaultDocuments(documentType: documentType);
});

final automotiveInvoicesProvider =
    FutureProvider.family<Map<String, dynamic>, String?>((ref, status) {
  return ref
      .watch(automotiveEcosystemDatasourceProvider)
      .getInvoices(status: status);
});

final automotiveWarrantiesProvider =
    FutureProvider<Map<String, dynamic>>((ref) {
  return ref.watch(automotiveEcosystemDatasourceProvider).getWarranties();
});

final automotiveWarrantyClaimsProvider =
    FutureProvider<Map<String, dynamic>>((ref) {
  return ref.watch(automotiveEcosystemDatasourceProvider).getWarrantyClaims();
});

final automotiveRepairHistoryProvider =
    FutureProvider<Map<String, dynamic>>((ref) {
  return ref.watch(automotiveEcosystemDatasourceProvider).getRepairHistory();
});
