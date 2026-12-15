import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/features/orders/domain/entities/order_entity.dart';

void main() {
  group('OrderEntity & CheckoutResult (Phase 9)', () {
    test('parses authoritative server checkout response with items and payment session', () {
      final result = CheckoutResult.fromJson({
        'idempotentReplay': false,
        'checkoutAttemptId': 'attempt-uuid-1',
        'order': {
          'id': 'order-uuid-1',
          'orderNumber': 'DO-123456-ABCDEF',
          'buyerUserId': 'buyer-1',
          'sellerAccountId': 'seller-1',
          'status': 'PENDING_SELLER',
          'paymentStatus': 'PENDING',
          'paymentMethod': 'BANK_TRANSFER',
          'shippingOwner': 'SELLER',
          'subtotalAmount': '1000.00',
          'shippingAmount': '50.00',
          'totalAmount': '1050.00',
          'currency': 'EGP',
          'isHeld': false,
          'items': [
            {
              'id': 'item-1',
              'listingId': 'listing-1',
              'titleSnapshot': 'Bosch Drill 18V',
              'unitPriceSnapshot': '500.00',
              'quantity': 2,
              'lineTotalAmount': '1000.00',
              'currency': 'EGP',
            },
          ],
          'payments': [
            {
              'id': 'pay-1',
              'paymentSessionId': 'session-uuid-1',
              'method': 'BANK_TRANSFER',
              'status': 'PENDING',
              'amount': '1050.00',
              'currency': 'EGP',
            },
          ],
        },
      });

      expect(result.idempotentReplay, isFalse);
      expect(result.order.orderNumber, 'DO-123456-ABCDEF');
      expect(result.order.totalAmount, '1050.00');
      expect(result.order.items.length, 1);
      expect(result.order.items.first.quantity, 2);
      expect(result.order.payments.first.paymentSessionId, 'session-uuid-1');
    });

    test('serializes OrderAddressInput trimming whitespace and omitting blanks', () {
      const address = OrderAddressInput(
        recipientName: '  Ahmed Ali  ',
        recipientPhone: ' +201001234567 ',
        governorate: 'Cairo',
        city: 'Nasr City',
        streetAddress: '10 Abbas El Akkad St',
        area: '   ',
      );

      final json = address.toJson();
      expect(json['recipientName'], 'Ahmed Ali');
      expect(json['recipientPhone'], '+201001234567');
      expect(json.containsKey('area'), isFalse);
    });
  });
}
