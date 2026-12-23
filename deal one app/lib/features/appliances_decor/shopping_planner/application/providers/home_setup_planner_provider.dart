import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import '../../data/repositories/home_setup_planner_repository.dart';

final homeSetupPlannerRepositoryProvider =
    Provider<HomeSetupPlannerRepository>((ref) {
  return HomeSetupPlannerRepository(ref.read(apiClientProvider));
});

final myHomeSetupPlansProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  return ref.read(homeSetupPlannerRepositoryProvider).listMyPlans();
});

final homeSetupPlanDetailsProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, planId) async {
  return ref.read(homeSetupPlannerRepositoryProvider).getPlanDetails(planId);
});
