import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/features/orders/application/providers/orders_providers.dart';
import 'package:market_space/features/orders/data/repositories/orders_repository.dart';
import 'package:market_space/features/orders/domain/entities/order_entity.dart';
import 'package:market_space/features/orders/presentation/screens/my_orders_screen.dart';

class _FakeOrdersRepository implements OrdersRepository {
  final List<OrderEntity> _orders;
  String? lastCategorySlug;

  _FakeOrdersRepository(this._orders);

  @override
  Future<List<OrderEntity>> getMyOrders() async => _orders;

  @override
  Future<List<OrderEntity>> getScopedOrders({
    String? categorySlug,
    String? status,
  }) async {
    lastCategorySlug = categorySlug;
    return _orders;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('MyOrdersScreen renders order number, status badge, and total', (
    tester,
  ) async {
    const sampleOrder = OrderEntity(
      id: 'order-1',
      orderNumber: 'DO-2026-XYZ',
      buyerUserId: 'buyer-1',
      sellerAccountId: 'seller-1',
      status: 'PENDING_SELLER',
      paymentStatus: 'PENDING',
      paymentMethod: 'BANK_TRANSFER',
      shippingOwner: 'SELLER',
      subtotalAmount: '500.00',
      shippingAmount: '50.00',
      totalAmount: '550.00',
      currency: 'EGP',
      isHeld: false,
      items: [],
      payments: [],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ordersRepositoryProvider.overrideWithValue(
            _FakeOrdersRepository(const [sampleOrder]),
          ),
        ],
        child: const MaterialApp(home: MyOrdersScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('DO-2026-XYZ'), findsOneWidget);
    expect(find.text('550.00 EGP'), findsOneWidget);
    expect(find.text('PENDING SELLER'), findsOneWidget);
  });

  testWidgets('Fashion My Orders requests only the Fashion category', (
    tester,
  ) async {
    const sampleOrder = OrderEntity(
      id: 'fashion-order-1',
      orderNumber: 'DO-FASHION-1',
      buyerUserId: 'buyer-1',
      sellerAccountId: 'seller-1',
      status: 'PROCESSING',
      paymentStatus: 'PENDING',
      paymentMethod: 'BANK_TRANSFER',
      shippingOwner: 'SELLER',
      subtotalAmount: '500.00',
      shippingAmount: '50.00',
      totalAmount: '550.00',
      currency: 'EGP',
      isHeld: false,
      items: [],
      payments: [],
    );
    final repository = _FakeOrdersRepository(const [sampleOrder]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [ordersRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(home: MyOrdersScreen(categorySlug: 'fashion')),
      ),
    );
    await tester.pumpAndSettle();

    expect(repository.lastCategorySlug, 'fashion');
    expect(find.text('DO-FASHION-1'), findsOneWidget);
  });
}
