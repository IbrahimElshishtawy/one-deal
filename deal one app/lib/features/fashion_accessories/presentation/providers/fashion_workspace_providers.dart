import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/fashion_accessories/data/datasources/fashion_workspace_datasource.dart';

final fashionWorkspaceDataSourceProvider = Provider<FashionWorkspaceDataSource>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return FashionWorkspaceDataSource(apiClient);
});

final fashionDrawerRoleModeProvider = StateProvider<String>((ref) => 'buyer');

final fashionWorkspaceDrawerProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  return ref.watch(fashionWorkspaceDataSourceProvider).fetchWorkspaceDrawer();
});

final fashionWishlistsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  return ref.watch(fashionWorkspaceDataSourceProvider).fetchWishlists();
});

final fashionViewedHistoryProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  return ref.watch(fashionWorkspaceDataSourceProvider).fetchViewedHistory();
});

final fashionFollowedStoresProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  return ref.watch(fashionWorkspaceDataSourceProvider).fetchFollowedStores();
});

final fashionMySizesProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  return ref.watch(fashionWorkspaceDataSourceProvider).fetchMySizes();
});

final fashionPreferencesProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  return ref.watch(fashionWorkspaceDataSourceProvider).fetchPreferences();
});

final fashionCouponsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  return ref.watch(fashionWorkspaceDataSourceProvider).fetchAvailableCoupons();
});

final fashionBuyerReturnsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  return ref.watch(fashionWorkspaceDataSourceProvider).fetchBuyerReturns();
});
