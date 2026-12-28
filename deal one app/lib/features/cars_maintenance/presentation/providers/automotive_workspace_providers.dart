import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/cars_maintenance/data/datasources/automotive_garage_maintenance_datasource.dart';

final automotiveGarageMaintenanceDataSourceProvider =
    Provider<AutomotiveGarageMaintenanceDataSource>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return AutomotiveGarageMaintenanceDataSource(apiClient);
});

/// Active drawer role mode inside Cars & Maintenance (`buyer` or `seller`).
final carsDrawerRoleModeProvider = StateProvider<String>((ref) => 'buyer');

final carsWorkspaceDrawerProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final ds = ref.watch(automotiveGarageMaintenanceDataSourceProvider);
  return ds.fetchWorkspaceDrawer();
});

final myGarageDashboardProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final ds = ref.watch(automotiveGarageMaintenanceDataSourceProvider);
  return ds.fetchMyGarage();
});

final vehicleProfileProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, vehicleId) async {
  final ds = ref.watch(automotiveGarageMaintenanceDataSourceProvider);
  return ds.fetchVehicleProfile(vehicleId);
});

final vehicleHistoryProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, vehicleId) async {
  final ds = ref.watch(automotiveGarageMaintenanceDataSourceProvider);
  return ds.fetchVehicleHistory(vehicleId);
});

final buyerMaintenanceRequestsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final ds = ref.watch(automotiveGarageMaintenanceDataSourceProvider);
  return ds.fetchBuyerMaintenanceRequests();
});

final buyerWorkOrdersProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final ds = ref.watch(automotiveGarageMaintenanceDataSourceProvider);
  return ds.fetchBuyerWorkOrders();
});
