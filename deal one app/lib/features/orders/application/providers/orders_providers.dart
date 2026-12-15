import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/orders/data/repositories/orders_repository.dart';
import 'package:market_space/features/orders/domain/entities/order_entity.dart';

final ordersRepositoryProvider = Provider<OrdersRepository>(
  (ref) => OrdersRepository(apiClient: ref.watch(apiClientProvider)),
);

class BuyerOrdersNotifier extends StateNotifier<AsyncValue<List<OrderEntity>>> {
  final OrdersRepository _repository;

  BuyerOrdersNotifier(this._repository) : super(const AsyncValue.loading());

  Future<void> load() async {
    state = const AsyncValue.loading();
    try {
      final orders = await _repository.getMyOrders();
      state = AsyncValue.data(orders);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<CheckoutResult> checkout({
    required String sellerAccountId,
    required String idempotencyKey,
    required String paymentMethod,
    required OrderAddressInput address,
    String shippingOwner = 'SELLER',
    String shippingStrategy = 'FIXED',
    String? notes,
  }) async {
    final result = await _repository.createCheckout(
      sellerAccountId: sellerAccountId,
      idempotencyKey: idempotencyKey,
      paymentMethod: paymentMethod,
      address: address,
      shippingOwner: shippingOwner,
      shippingStrategy: shippingStrategy,
      notes: notes,
    );
    await load();
    return result;
  }
}

final buyerOrdersNotifierProvider =
    StateNotifierProvider<BuyerOrdersNotifier, AsyncValue<List<OrderEntity>>>(
      (ref) => BuyerOrdersNotifier(ref.watch(ordersRepositoryProvider)),
    );
