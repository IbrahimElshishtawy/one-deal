import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/universal_listing/data/repositories/universal_listing_repository_impl.dart';
import 'package:market_space/features/universal_listing/domain/entities/ule_attribute_data_type.dart';
import 'package:market_space/features/universal_listing/domain/entities/universal_listing_details.dart';
import 'package:market_space/features/universal_listing/domain/repositories/universal_listing_repository.dart';

final universalListingRepositoryProvider =
    Provider<UniversalListingRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return UniversalListingRepositoryImpl(apiClient: apiClient);
});

final uleSectionsProvider =
    FutureProvider.autoDispose<List<UleSectionDescriptor>>((ref) async {
  final repo = ref.watch(universalListingRepositoryProvider);
  return repo.getSections();
});

final uleSectionConfigProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, sectionSlug) async {
  final repo = ref.watch(universalListingRepositoryProvider);
  return repo.getSectionConfig(sectionSlug);
});

final uleListingDetailsProvider = FutureProvider.autoDispose
    .family<UniversalListingDetails, String>((ref, listingId) async {
  final repo = ref.watch(universalListingRepositoryProvider);
  return repo.getListingDetails(listingId);
});

final uleListingActionsProvider = FutureProvider.autoDispose
    .family<List<UleEvaluatedAction>, String>((ref, listingId) async {
  final repo = ref.watch(universalListingRepositoryProvider);
  return repo.getListingActions(listingId);
});

class UleActionExecutionController
    extends StateNotifier<AsyncValue<UleActionExecutionResult?>> {
  final UniversalListingRepository _repo;

  UleActionExecutionController(this._repo) : super(const AsyncValue.data(null));

  Future<UleActionExecutionResult?> execute({
    required String listingId,
    required UleActionType actionType,
    required String idempotencyKey,
    int? quantity,
    String? notes,
  }) async {
    state = const AsyncValue.loading();
    try {
      final result = await _repo.executeAction(
        listingId: listingId,
        actionType: actionType,
        idempotencyKey: idempotencyKey,
        quantity: quantity,
        notes: notes,
      );
      state = AsyncValue.data(result);
      return result;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return null;
    }
  }
}

final uleActionExecutionControllerProvider = StateNotifierProvider.autoDispose<
    UleActionExecutionController, AsyncValue<UleActionExecutionResult?>>((ref) {
  final repo = ref.watch(universalListingRepositoryProvider);
  return UleActionExecutionController(repo);
});
