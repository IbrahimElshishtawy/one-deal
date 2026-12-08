import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/purchase_requests/data/repositories/purchase_requests_repository.dart';
import 'package:market_space/features/purchase_requests/domain/entities/purchase_request_entity.dart';

final purchaseRequestsRepositoryProvider = Provider<PurchaseRequestsRepository>(
  (ref) => PurchaseRequestsRepository(apiClient: ref.watch(apiClientProvider)),
);

class BuyerPurchaseRequestsNotifier
    extends StateNotifier<AsyncValue<List<PurchaseRequestEntity>>> {
  final PurchaseRequestsRepository _repository;

  BuyerPurchaseRequestsNotifier(this._repository)
    : super(const AsyncValue.loading());

  void setEmpty() {
    state = const AsyncValue.data([]);
  }

  Future<void> load() async {
    state = const AsyncValue.loading();
    try {
      final items = await _repository.getMyRequests();
      state = AsyncValue.data(items);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<PurchaseRequestEntity> createRequest({
    required String listingId,
    int quantity = 1,
    String? buyerNotes,
  }) async {
    final idempotencyKey =
        'pr-${listingId.substring(0, listingId.length.clamp(0, 8))}-${DateTime.now().microsecondsSinceEpoch}';
    final created = await _repository.createRequest(
      listingId: listingId,
      quantity: quantity,
      idempotencyKey: idempotencyKey,
      buyerNotes: buyerNotes,
    );
    await load();
    return created;
  }

  Future<PurchaseRequestEntity> cancelRequest({
    required String requestId,
    String? reason,
  }) async {
    final updated = await _repository.cancelRequest(
      requestId: requestId,
      reason: reason,
    );
    await load();
    return updated;
  }
}

final buyerPurchaseRequestsProvider =
    StateNotifierProvider.autoDispose<
      BuyerPurchaseRequestsNotifier,
      AsyncValue<List<PurchaseRequestEntity>>
    >((ref) {
      final session = ref.watch(sessionProvider);
      final repo = ref.watch(purchaseRequestsRepositoryProvider);
      final notifier = BuyerPurchaseRequestsNotifier(repo);
      if (session.isAuthenticated) {
        notifier.load();
      } else {
        notifier.setEmpty();
      }
      return notifier;
    });

class SellerPurchaseRequestsNotifier
    extends StateNotifier<AsyncValue<List<PurchaseRequestEntity>>> {
  final PurchaseRequestsRepository _repository;

  SellerPurchaseRequestsNotifier(this._repository)
    : super(const AsyncValue.loading());

  void setEmpty() {
    state = const AsyncValue.data([]);
  }

  Future<void> load() async {
    state = const AsyncValue.loading();
    try {
      final items = await _repository.getSellerRequests();
      state = AsyncValue.data(items);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<PurchaseRequestEntity> respond({
    required String requestId,
    required String action,
    String? sellerNotes,
    String? rejectionReason,
  }) async {
    final updated = await _repository.respondToRequest(
      requestId: requestId,
      action: action,
      sellerNotes: sellerNotes,
      rejectionReason: rejectionReason,
    );
    await load();
    return updated;
  }
}

final sellerPurchaseRequestsProvider =
    StateNotifierProvider.autoDispose<
      SellerPurchaseRequestsNotifier,
      AsyncValue<List<PurchaseRequestEntity>>
    >((ref) {
      final session = ref.watch(sessionProvider);
      final repo = ref.watch(purchaseRequestsRepositoryProvider);
      final notifier = SellerPurchaseRequestsNotifier(repo);
      if (session.isAuthenticated) {
        notifier.load();
      } else {
        notifier.setEmpty();
      }
      return notifier;
    });
