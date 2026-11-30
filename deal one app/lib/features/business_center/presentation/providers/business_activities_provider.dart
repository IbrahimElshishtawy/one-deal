import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/features/business_center/domain/entities/business_center_entities.dart';
import 'package:market_space/features/business_center/presentation/providers/business_center_overview_provider.dart';

final businessActivitiesProvider =
    FutureProvider<List<BusinessActivityEntity>>((ref) async {
  return ref.read(businessCenterRepositoryProvider).getActivities();
});

final businessActivityDetailsProvider =
    FutureProvider.family<BusinessActivityEntity, String>((ref, id) async {
  return ref.read(businessCenterRepositoryProvider).getActivityDetails(id);
});
