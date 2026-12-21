import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/features/seller_center/application/providers/seller_center_providers.dart';
import 'package:market_space/features/seller_center/domain/entities/property_workspace_models.dart';

final propertyWorkspaceProvider =
    FutureProvider.autoDispose.family<PropertyWorkspaceEntity, String>(
  (ref, listingId) async {
    final repo = ref.watch(sellerCenterRepositoryProvider);
    return repo.getPropertyWorkspace(listingId);
  },
);

final propertyInterestedProvider =
    FutureProvider.autoDispose.family<PropertyInterestedEntity, String>(
  (ref, listingId) async {
    final repo = ref.watch(sellerCenterRepositoryProvider);
    return repo.getPropertyInterested(listingId);
  },
);
