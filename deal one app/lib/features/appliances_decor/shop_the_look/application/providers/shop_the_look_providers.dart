import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/appliances_decor/shop_the_look/data/repositories/shop_the_look_repository.dart';
import 'package:market_space/features/appliances_decor/shop_the_look/domain/models/look_design_model.dart';

final shopTheLookRepositoryProvider = Provider<ShopTheLookRepository>((ref) {
  return ShopTheLookRepository(ref.read(apiClientProvider));
});

final publishedLooksProvider = FutureProvider.autoDispose
    .family<List<LookDesignModel>, String?>((ref, roomSlug) async {
      try {
        return await ref
            .read(shopTheLookRepositoryProvider)
            .fetchPublishedLooks(roomSlug: roomSlug, limit: 6);
      } catch (_) {
        return const [];
      }
    });
