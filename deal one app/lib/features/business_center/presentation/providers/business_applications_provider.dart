import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/features/business_center/presentation/providers/business_center_overview_provider.dart';
import 'package:market_space/features/membership/domain/entities/membership_entities.dart';

final businessApplicationsProvider =
    FutureProvider<List<MembershipApplicationEntity>>((ref) async {
  return ref.read(businessCenterRepositoryProvider).getApplications();
});
