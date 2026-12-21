import { ForbiddenException } from '@nestjs/common';
import { GUARDS_METADATA } from '@nestjs/common/constants';
import { SellerCapability } from '../../core/enums/domain.enums';
import { OrdersController } from './orders.controller';
import { SellerAuthorizationGuard } from '../accounts/guards/seller-authorization.guard';
import { SELLER_CAPABILITY_KEY } from '../accounts/decorators/require-seller-capability.decorator';

describe('OrdersController (P0-02 Seller Orders Authorization)', () => {
  let controller: OrdersController;
  let ordersService: Record<string, jest.Mock>;
  let shippingQuoteService: Record<string, jest.Mock>;

  beforeEach(() => {
    ordersService = {
      createCheckout: jest.fn(),
      listBuyerOrders: jest.fn(),
      listSellerIncomingOrders: jest.fn(),
      getBuyerOrderById: jest.fn(),
      submitTransferProof: jest.fn(),
      requestCancellationByBuyer: jest.fn(),
      transitionOrderBySeller: jest.fn(),
      reviewTransferPaymentBySeller: jest.fn(),
      addShipmentEventBySeller: jest.fn(),
      decideCancellationRequestBySeller: jest.fn(),
    };
    shippingQuoteService = { calculateQuote: jest.fn() };
    controller = new OrdersController(
      ordersService as any,
      shippingQuoteService as any,
    );
  });

  it('protects all seller-only endpoints with SellerAuthorizationGuard and CAN_ACCESS_SELLER_DASHBOARD', () => {
    const sellerHandlers = [
      OrdersController.prototype.listSellerIncomingOrders,
      OrdersController.prototype.transitionBySeller,
      OrdersController.prototype.reviewTransferBySeller,
      OrdersController.prototype.addShipmentEvent,
      OrdersController.prototype.decideCancellationBySeller,
    ];

    for (const handler of sellerHandlers) {
      const guards = Reflect.getMetadata(GUARDS_METADATA, handler);
      expect(guards).toEqual(
        expect.arrayContaining([SellerAuthorizationGuard]),
      );
      const capability = Reflect.getMetadata(SELLER_CAPABILITY_KEY, handler);
      expect(capability).toBe(SellerCapability.CAN_ACCESS_SELLER_DASHBOARD);
    }
  });

  it('keeps buyer endpoints accessible without SellerAuthorizationGuard', () => {
    const buyerHandlers = [
      OrdersController.prototype.createCheckout,
      OrdersController.prototype.listMyOrders,
      OrdersController.prototype.getMyOrder,
      OrdersController.prototype.submitTransferProof,
      OrdersController.prototype.requestCancellation,
    ];

    for (const handler of buyerHandlers) {
      const guards = Reflect.getMetadata(GUARDS_METADATA, handler) ?? [];
      expect(guards).not.toContain(SellerAuthorizationGuard);
    }
  });

  it('derives seller identity strictly from req.user.userId and blocks cross-seller access', async () => {
    ordersService.transitionOrderBySeller.mockRejectedValueOnce(
      new ForbiddenException('Not authorized for this order'),
    );

    const payload = {
      toStatus: 'CONFIRMED',
      sellerId: 'attacker-spoofed-id',
    } as any;

    await expect(
      controller.transitionBySeller(
        { user: { userId: 'seller-a' } },
        'order-owned-by-seller-b',
        payload,
      ),
    ).rejects.toThrow(ForbiddenException);

    expect(ordersService.transitionOrderBySeller).toHaveBeenCalledWith(
      'seller-a',
      'order-owned-by-seller-b',
      payload,
    );
  });
});
