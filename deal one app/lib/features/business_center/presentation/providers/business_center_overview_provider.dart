import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/business_center/data/repositories/business_center_repository.dart';
import 'package:market_space/features/business_center/domain/entities/business_center_entities.dart';

final businessCenterRepositoryProvider =
    Provider<BusinessCenterRepository>((ref) {
  final api = ref.watch(apiClientProvider);
  return BusinessCenterRepositoryImpl(api);
});

/// Selected active section filter across Business Center widgets (null = all approved sections).
final businessCenterSelectedSectionProvider =
    StateProvider<String?>((ref) => null);

final businessCenterOverviewProvider =
    FutureProvider<BusinessCenterOverviewEntity>((ref) async {
  return ref.read(businessCenterRepositoryProvider).getOverview();
});
