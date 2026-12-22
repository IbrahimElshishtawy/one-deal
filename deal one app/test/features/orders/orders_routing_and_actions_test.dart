import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/core/routing/route_guards.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/orders/application/providers/orders_providers.dart';
import 'package:market_space/features/orders/data/repositories/orders_repository.dart';
import 'package:market_space/features/orders/domain/entities/order_entity.dart';
import 'package:market_space/features/orders/presentation/screens/seller_orders_screen.dart';

class _FakeSellerOrdersRepository implements OrdersRepository {
  final List<OrderEntity> _orders;
  _FakeSellerOrdersRepository(this._orders);

  @override
  Future<List<OrderEntity>> getSellerIncomingOrders({
    String? categorySlug,
    String? status,
  }) async => _orders;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Phase 17 — Routing Guards & Order Action Rules', () {
    test(
      'myOrders and sellerOrders routes are protected by SessionRouteGuard',
      () {
        expect(SessionRouteGuard.isProtectedPath(RouteNames.myOrders), isTrue);
        expect(
          SessionRouteGuard.isProtectedPath(RouteNames.sellerOrders),
          isTrue,
        );
        expect(RouteNames.myOrders, '/orders');
        expect(RouteNames.sellerOrders, '/seller/orders');
      },
    );

    test('canBuyerRequestCancellation matches Cancellation Rules 2.4', () {
      OrderEntity makeWithStatus(String status) => OrderEntity(
        id: 'o1',
        orderNumber: 'DO-1',
        buyerUserId: 'b1',
        sellerAccountId: 's1',
        status: status,
        paymentStatus: 'PENDING',
        paymentMethod: 'BANK_TRANSFER',
        shippingOwner: 'SELLER',
        subtotalAmount: '100',
        shippingAmount: '50',
        totalAmount: '150',
        currency: 'EGP',
        isHeld: false,
        items: const [],
        payments: const [],
      );

      expect(
        makeWithStatus('PENDING_SELLER').canBuyerRequestCancellation,
        isTrue,
      );
      expect(makeWithStatus('CONFIRMED').canBuyerRequestCancellation, isTrue);
      expect(makeWithStatus('PROCESSING').canBuyerRequestCancellation, isTrue);
      expect(
        makeWithStatus('READY_FOR_SHIPMENT').canBuyerRequestCancellation,
        isTrue,
      );
      expect(makeWithStatus('SHIPPED').canBuyerRequestCancellation, isFalse);
      expect(makeWithStatus('DELIVERED').canBuyerRequestCancellation, isFalse);
      expect(makeWithStatus('COMPLETED').canBuyerRequestCancellation, isFalse);
      expect(makeWithStatus('CANCELLED').canBuyerRequestCancellation, isFalse);
      expect(makeWithStatus('REJECTED').canBuyerRequestCancellation, isFalse);
    });

    testWidgets(
      'SellerOrdersScreen renders incoming order and Accept/Reject actions',
      (tester) async {
        const incomingOrder = OrderEntity(
          id: 'order-s1',
          orderNumber: 'DO-SELLER-001',
          buyerUserId: 'buyer-1',
          sellerAccountId: 'seller-1',
          status: 'PENDING_SELLER',
          paymentStatus: 'AWAITING_VERIFICATION',
          paymentMethod: 'BANK_TRANSFER',
          shippingOwner: 'SELLER',
          subtotalAmount: '800.00',
          shippingAmount: '50.00',
          totalAmount: '850.00',
          currency: 'EGP',
          isHeld: false,
          items: [],
          payments: [],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ordersRepositoryProvider.overrideWithValue(
                _FakeSellerOrdersRepository(const [incomingOrder]),
              ),
            ],
            child: const MaterialApp(home: SellerOrdersScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('DO-SELLER-001'), findsOneWidget);
        expect(find.text('850.00 EGP'), findsOneWidget);
        expect(find.text('Accept'), findsOneWidget);
        expect(find.text('Reject'), findsOneWidget);
        expect(find.text('Approve Transfer'), findsOneWidget);
      },
    );
  });
}
