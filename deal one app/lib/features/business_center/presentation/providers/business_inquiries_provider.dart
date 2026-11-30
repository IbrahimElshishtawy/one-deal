import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/features/business_center/domain/entities/business_center_entities.dart';
import 'package:market_space/features/business_center/presentation/providers/business_center_overview_provider.dart';

final businessInquiriesStatusFilterProvider =
    StateProvider<String>((ref) => 'all');

final businessInquiriesProvider =
    FutureProvider<BusinessInquiriesSummaryEntity>((ref) async {
  final sectionSlug = ref.watch(businessCenterSelectedSectionProvider);
  final status = ref.watch(businessInquiriesStatusFilterProvider);
  return ref.read(businessCenterRepositoryProvider).getInquiries(
        sectionSlug: sectionSlug,
        status: status,
      );
});
