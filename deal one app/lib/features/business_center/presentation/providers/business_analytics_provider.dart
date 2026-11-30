import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/features/business_center/domain/entities/business_center_entities.dart';
import 'package:market_space/features/business_center/presentation/providers/business_center_overview_provider.dart';

final businessAnalyticsRangeProvider = StateProvider<String>((ref) => '30d');

final businessAnalyticsProvider =
    FutureProvider<BusinessAnalyticsEntity>((ref) async {
  final sectionSlug = ref.watch(businessCenterSelectedSectionProvider);
  final range = ref.watch(businessAnalyticsRangeProvider);
  return ref.read(businessCenterRepositoryProvider).getAnalytics(
        dateRange: range,
        sectionSlug: sectionSlug,
      );
});
