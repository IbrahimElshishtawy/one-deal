import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/features/appliances_decor/buyer_center/data/repositories/appliances_buyer_quick_actions_repository.dart';
import 'package:market_space/features/appliances_decor/buyer_center/domain/models/saved_design_model.dart';

class SavedDesignsNotifier extends AsyncNotifier<List<SavedDesignModel>> {
  @override
  Future<List<SavedDesignModel>> build() async {
    return ref
        .read(appliancesBuyerQuickActionsRepositoryProvider)
        .listSavedDesigns();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref
          .read(appliancesBuyerQuickActionsRepositoryProvider)
          .listSavedDesigns(),
    );
  }

  Future<void> deleteDesign(String id) async {
    await ref
        .read(appliancesBuyerQuickActionsRepositoryProvider)
        .deleteSavedDesign(id);
    await refresh();
  }

  Future<void> duplicateDesign(String id) async {
    await ref
        .read(appliancesBuyerQuickActionsRepositoryProvider)
        .duplicateSavedDesign(id);
    await refresh();
  }

  Future<Map<String, dynamic>> toggleShare(String id, bool isPublic) async {
    final result = await ref
        .read(appliancesBuyerQuickActionsRepositoryProvider)
        .toggleShareDesign(id, isPublic);
    await refresh();
    return result;
  }

  Future<Map<String, dynamic>> addToCart(String id) async {
    return ref
        .read(appliancesBuyerQuickActionsRepositoryProvider)
        .addDesignItemsToCart(id);
  }
}

final savedDesignsProvider =
    AsyncNotifierProvider<SavedDesignsNotifier, List<SavedDesignModel>>(
  SavedDesignsNotifier.new,
);
