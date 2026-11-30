import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/features/business_center/domain/entities/business_center_entities.dart';
import 'package:market_space/features/business_center/presentation/providers/business_center_overview_provider.dart';

final businessListingsStatusFilterProvider =
    StateProvider<String>((ref) => 'all');

final businessListingsProvider =
    FutureProvider<BusinessListingsSummaryEntity>((ref) async {
  final sectionSlug = ref.watch(businessCenterSelectedSectionProvider);
  final status = ref.watch(businessListingsStatusFilterProvider);
  return ref.read(businessCenterRepositoryProvider).getListings(
        sectionSlug: sectionSlug,
        status: status,
      );
});
