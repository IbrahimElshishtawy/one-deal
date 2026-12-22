import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/appliances_decor/pre_owned/data/repositories/pre_owned_repository.dart';
import 'package:market_space/features/appliances_decor/pre_owned/domain/models/pre_owned_product_model.dart';

final preOwnedRepositoryProvider = Provider<PreOwnedRepository>((ref) {
  return PreOwnedRepository(ref.read(apiClientProvider));
});

final preOwnedProductsProvider =
    FutureProvider.autoDispose<List<PreOwnedProductModel>>((ref) async {
      try {
        return await ref
            .read(preOwnedRepositoryProvider)
            .fetchPreOwnedProducts();
      } catch (_) {
        return const [];
      }
    });
