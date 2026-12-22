import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/appliances_decor/bundles/data/repositories/smart_bundles_repository.dart';
import 'package:market_space/features/appliances_decor/bundles/domain/models/smart_bundle_model.dart';

final smartBundlesRepositoryProvider = Provider<SmartBundlesRepository>((ref) {
  return SmartBundlesRepository(ref.read(apiClientProvider));
});

final publishedBundlesProvider = FutureProvider.autoDispose
    .family<List<SmartBundleModel>, String?>((ref, roomSlug) async {
      try {
        return await ref
            .read(smartBundlesRepositoryProvider)
            .fetchPublishedBundles(roomSlug: roomSlug, limit: 6);
      } catch (_) {
        return const [];
      }
    });
