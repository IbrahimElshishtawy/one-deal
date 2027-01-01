import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/orders/data/repositories/orders_repository.dart';
import 'package:market_space/features/orders/domain/entities/order_entity.dart';

final ordersRepositoryProvider = Provider<OrdersRepository>(
  (ref) => OrdersRepository(apiClient: ref.watch(apiClientProvider)),
);

class BuyerOrdersNotifier extends StateNotifier<AsyncValue<List<OrderEntity>>> {
  final OrdersRepository _repository;
  final String? categorySlug;

  BuyerOrdersNotifier(this._repository, {this.categorySlug})
    : super(const AsyncValue.loading());

  Future<void> load({String? categorySlug}) async {
    state = const AsyncValue.loading();
    try {
      final scope = categorySlug ?? this.categorySlug;
      final orders = scope == null
          ? await _repository.getMyOrders()
          : await _repository.getScopedOrders(categorySlug: scope);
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

final buyerOrdersByCategoryProvider = StateNotifierProvider.autoDispose
    .family<BuyerOrdersNotifier, AsyncValue<List<OrderEntity>>, String>(
      (ref, categorySlug) => BuyerOrdersNotifier(
        ref.watch(ordersRepositoryProvider),
        categorySlug: categorySlug,
      ),
    );

class SellerOrdersNotifier
    extends StateNotifier<AsyncValue<List<OrderEntity>>> {
  final OrdersRepository _repository;
  String? _lastCategorySlug;

  SellerOrdersNotifier(this._repository) : super(const AsyncValue.loading());

  Future<void> load({String? categorySlug}) async {
    if (categorySlug != null) {
      _lastCategorySlug = categorySlug;
    }
    state = const AsyncValue.loading();
    try {
      final orders = await _repository.getSellerIncomingOrders(
        categorySlug: _lastCategorySlug,
      );
      state = AsyncValue.data(orders);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> transition(
    String orderId,
    String toStatus, {
    String? reason,
  }) async {
    await _repository.transitionBySeller(
      orderId: orderId,
      toStatus: toStatus,
      reason: reason,
    );
    await load();
  }

  Future<void> reviewTransfer(
    String orderId,
    String decision, {
    String? note,
  }) async {
    await _repository.reviewTransferBySeller(
      orderId: orderId,
      decision: decision,
      note: note,
    );
    await load();
  }
}

final sellerOrdersNotifierProvider =
    StateNotifierProvider<SellerOrdersNotifier, AsyncValue<List<OrderEntity>>>(
      (ref) => SellerOrdersNotifier(ref.watch(ordersRepositoryProvider)),
    );

/// Department-isolated order counters (never mixes departments).
class DepartmentOrderStats {
  final int total;
  final int inProgress;
  final int inTransit;
  final int completed;
  final int cancelledOrReturned;

  const DepartmentOrderStats({
    this.total = 0,
    this.inProgress = 0,
    this.inTransit = 0,
    this.completed = 0,
    this.cancelledOrReturned = 0,
  });

  factory DepartmentOrderStats.fromJson(Map<String, dynamic> json) {
    return DepartmentOrderStats(
      total: (json['total'] as num?)?.toInt() ?? 0,
      inProgress: (json['inProgress'] as num?)?.toInt() ?? 0,
      inTransit: (json['inTransit'] as num?)?.toInt() ?? 0,
      completed: (json['completed'] as num?)?.toInt() ?? 0,
      cancelledOrReturned: (json['cancelledOrReturned'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Strictly department-isolated buyer orders provider (keyed by departmentSlug + userId).
final departmentBuyerOrdersProvider = FutureProvider.autoDispose
    .family<List<OrderEntity>, ({String departmentSlug, String? status})>((
      ref,
      args,
    ) async {
      ref.watch(sessionProvider.select((s) => (s.isAuthenticated, s.userId)));
      return ref
          .watch(ordersRepositoryProvider)
          .getScopedOrders(
            categorySlug: args.departmentSlug,
            status: args.status,
          );
    });

/// Strictly department-isolated buyer order counters.
final departmentBuyerOrderStatsProvider = FutureProvider.autoDispose
    .family<DepartmentOrderStats, String>((ref, departmentSlug) async {
      ref.watch(sessionProvider.select((s) => (s.isAuthenticated, s.userId)));
      final raw = await ref
          .watch(ordersRepositoryProvider)
          .getMyOrderStats(categorySlug: departmentSlug);
      return DepartmentOrderStats.fromJson(raw);
    });

/// Strictly department-isolated seller incoming orders provider.
final departmentSellerOrdersProvider = FutureProvider.autoDispose
    .family<List<OrderEntity>, ({String departmentSlug, String? status})>((
      ref,
      args,
    ) async {
      ref.watch(sessionProvider.select((s) => (s.isAuthenticated, s.userId)));
      return ref
          .watch(ordersRepositoryProvider)
          .getSellerIncomingOrders(
            categorySlug: args.departmentSlug,
            status: args.status,
          );
    });

/// Strictly department-isolated seller order counters.
final departmentSellerOrderStatsProvider = FutureProvider.autoDispose
    .family<DepartmentOrderStats, String>((ref, departmentSlug) async {
      ref.watch(sessionProvider.select((s) => (s.isAuthenticated, s.userId)));
      final raw = await ref
          .watch(ordersRepositoryProvider)
          .getSellerOrderStats(categorySlug: departmentSlug);
      return DepartmentOrderStats.fromJson(raw);
    });
