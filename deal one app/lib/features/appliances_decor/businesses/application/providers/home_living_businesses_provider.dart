import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import '../../data/repositories/home_living_businesses_repository.dart';
import '../../domain/models/home_living_business.dart';

final homeLivingBusinessesRepositoryProvider =
    Provider<HomeLivingBusinessesRepository>((ref) {
  return HomeLivingBusinessesRepository(ref.read(apiClientProvider));
});

final homeLivingBusinessesProvider =
    FutureProvider.autoDispose<List<HomeLivingBusinessSummary>>((ref) async {
  return ref.read(homeLivingBusinessesRepositoryProvider).listBusinesses();
});

final homeLivingBusinessDetailProvider = FutureProvider.autoDispose
    .family<HomeLivingBusinessDetail, String>((ref, businessId) async {
  return ref
      .read(homeLivingBusinessesRepositoryProvider)
      .getBusinessProfile(businessId);
});
