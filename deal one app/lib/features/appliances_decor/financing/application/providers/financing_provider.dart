import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import '../../data/repositories/financing_repository.dart';

final homeLivingFinancingRepositoryProvider =
    Provider<HomeLivingFinancingRepository>((ref) {
  return HomeLivingFinancingRepository(ref.read(apiClientProvider));
});

final myFinancingRequestsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  return ref.read(homeLivingFinancingRepositoryProvider).listMyRequests();
});
