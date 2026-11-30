import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/features/business_center/domain/entities/business_center_entities.dart';
import 'package:market_space/features/business_center/presentation/providers/business_center_overview_provider.dart';

final businessConversationsProvider =
    FutureProvider<BusinessConversationsSummaryEntity>((ref) async {
  final sectionSlug = ref.watch(businessCenterSelectedSectionProvider);
  return ref.read(businessCenterRepositoryProvider).getConversations(
        sectionSlug: sectionSlug,
      );
});
