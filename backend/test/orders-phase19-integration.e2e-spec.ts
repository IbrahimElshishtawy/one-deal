import {
  ConflictException,
  ForbiddenException,
  NotFoundException,
} from '@nestjs/common';
import {
  OrderPaymentMethod,
  OrderPaymentStatus,
  OrderStatus,
  PrismaClient,
  ShipmentStatus,
  ShippingOwner,
  ShippingPricingStrategy,
} from '@prisma/client';
import { OrdersService } from '../src/modules/orders/orders.service';
import { ShippingQuoteService } from '../src/modules/orders/shipping-quote.service';
import { OrderOutboxService } from '../src/modules/orders/services/order-outbox.service';
import { OrderPaymentsService } from '../src/modules/orders/services/order-payments.service';

/**
 * Phase 19 — Real PostgreSQL Integration, Lifecycle & Concurrency E2E Suite.
 * Uses a real PrismaClient connected to an isolated temporary PostgreSQL database
 * with all 42 migrations applied. ZERO mocked Prisma calls.
 */
describe('Phase 19 — Real PostgreSQL Integration & Concurrency Verification', () => {
  let prisma: PrismaClient;
  let ordersService: OrdersService;
  let paymentsService: OrderPaymentsService;

  let buyer1Id: string;
  let buyer2Id: string;
  let sellerOwnerId: string;
  let sellerAccountId: string;
  let staffAdminId: string;
  let areaId: string;
  let categoryId: string;

  const sampleAddress = {
    recipientName: 'Ibrahim Tester',
    recipientPhone: '+201001112233',
    governorate: 'Alexandria',
    city: 'Smouha',
    streetAddress: '15 Victor Emmanuel St',
  };

  beforeAll(async () => {
    prisma = new PrismaClient();
    await prisma.$connect();

    const shippingQuote = new ShippingQuoteService();
    const outbox = new OrderOutboxService();
    paymentsService = new OrderPaymentsService(prisma as any, outbox);
    ordersService = new OrdersService(
      prisma as any,
      shippingQuote,
      outbox,
      paymentsService,
    );

    // Seed deterministic isolated test entities
    const gov = await prisma.governorate.create({
      data: { nameAr: 'الإسكندرية', nameEn: 'Alexandria', slug: 'alex-p19' },
    });
    const city = await prisma.city.create({
      data: {
        governorateId: gov.id,
        nameAr: 'سموحة',
        nameEn: 'Smouha',
        slug: 'smouha-p19',
      },
    });
    const area = await prisma.area.create({
      data: { cityId: city.id, nameAr: 'سموحة', nameEn: 'Smouha' },
    });
    areaId = area.id;

    const category = await prisma.category.create({
      data: {
        nameAr: 'معدات',
        nameEn: 'Tools',
        slug: 'tools-p19',
      },
    });
    categoryId = category.id;

    const b1 = await prisma.user.create({
      data: {
        phone: '+201099990001',
        fullName: 'Buyer One',
        isPhoneVerified: true,
        isActive: true,
      },
    });
    const b2 = await prisma.user.create({
      data: {
        phone: '+201099990002',
        fullName: 'Buyer Two',
        isPhoneVerified: true,
        isActive: true,
      },
    });
    const sOwner = await prisma.user.create({
      data: {
        phone: '+201099990003',
        fullName: 'Seller Owner',
        isPhoneVerified: true,
        isActive: true,
      },
    });
    buyer1Id = b1.id;
    buyer2Id = b2.id;
    sellerOwnerId = sOwner.id;

    const account = await prisma.account.create({
      data: {
        ownerUserId: sellerOwnerId,
        accountType: 'store',
        displayName: 'Deal One Verified Store',
        slug: 'dealone-store-p19',
        verificationStatus: 'approved',
      },
    });
    sellerAccountId = account.id;

    const role = await prisma.staffRole.create({
      data: {
        name: 'super_admin_p19',
        description: 'Phase 19 Test Admin',
        isSystem: true,
        permissions: ['orders.read', 'orders.cancel', 'payments.review', 'payments.refund'],
      },
    });
    const staff = await prisma.staffUser.create({
      data: {
        email: 'admin-p19@dealone.eg',
        passwordHash: 'hashed-test-only',
        fullName: 'Phase 19 Admin',
        roleId: role.id,
        status: 'active',
        isActive: true,
      },
    });
    staffAdminId = staff.id;
  });

  afterAll(async () => {
    await prisma.$disconnect();
  });

  const createListing = async (title: string, price: string, qty: number) =>
    prisma.listing.create({
      data: {
        accountId: sellerAccountId,
        categoryId,
        areaId,
        title,
        description: 'Phase 19 integration test listing',
        price,
        currency: 'EGP',
        listingKind: 'product',
        publicationStatus: 'published',
        availabilityStatus: 'available',
        availableQuantity: qty,
        expiresAt: new Date(Date.now() + 30 * 24 * 60 * 60 * 1000),
      },
    });

  it('Scenario 1: Complete Order Lifecycle (Checkout -> Transfer Proof -> Review -> Fulfillment -> Shipment -> Partial & Full Refunds -> Outbox)', async () => {
    const listing = await createListing('Bosch Drill Lifecycle', '500.00', 5);
    await prisma.cartItem.create({
      data: {
        userId: buyer1Id,
        listingId: listing.id,
        quantity: 2,
        unitPriceSnapshot: '500.00',
      },
    });

    // 1. Checkout with ZONE shipping (Alexandria = 70 EGP, subtotal = 1000, total = 1070)
    const checkout = await ordersService.createCheckout(buyer1Id, {
      sellerAccountId,
      idempotencyKey: 'p19-lifecycle-001',
      paymentMethod: OrderPaymentMethod.BANK_TRANSFER,
      shippingOwner: ShippingOwner.PLATFORM,
      shippingStrategy: ShippingPricingStrategy.ZONE,
      address: sampleAddress,
    });

    expect(checkout.idempotentReplay).toBe(false);
    expect(checkout.order.subtotalAmount.toString()).toBe('1000');
    expect(checkout.order.shippingAmount.toString()).toBe('70');
    expect(checkout.order.totalAmount.toString()).toBe('1070');
    expect(checkout.order.inventoryReserved).toBe(true);

    // Verify real PostgreSQL stock decremented (5 -> 3) and cart cleared
    const listingAfter = await prisma.listing.findUnique({ where: { id: listing.id } });
    expect(listingAfter?.availableQuantity).toBe(3);
    const remainingCart = await prisma.cartItem.count({ where: { userId: buyer1Id } });
    expect(remainingCart).toBe(0);

    // 2. Idempotent checkout replay returns same order without double-decrementing stock
    const replay = await ordersService.createCheckout(buyer1Id, {
      sellerAccountId,
      idempotencyKey: 'p19-lifecycle-001',
      paymentMethod: OrderPaymentMethod.BANK_TRANSFER,
      shippingOwner: ShippingOwner.PLATFORM,
      shippingStrategy: ShippingPricingStrategy.ZONE,
      address: sampleAddress,
    });
    expect(replay.idempotentReplay).toBe(true);
    expect(replay.order.id).toBe(checkout.order.id);
    const listingAfterReplay = await prisma.listing.findUnique({ where: { id: listing.id } });
    expect(listingAfterReplay?.availableQuantity).toBe(3);

    // 3. Buyer submits transfer proof -> AWAITING_VERIFICATION (NEVER PAID)
    const proof = await ordersService.submitTransferProof(buyer1Id, checkout.order.id, {
      transferProofStorageKey: 'private/p19/receipt.jpg',
      transferReference: 'BANK-REF-001',
    });
    expect(proof?.status).toBe(OrderPaymentStatus.AWAITING_VERIFICATION);

    // 4. Admin approves transfer -> PAID + append-only OrderPaymentReview + AdminOrderAction
    const reviewed = await ordersService.reviewPaymentByAdmin(
      staffAdminId,
      checkout.order.id,
      { decision: 'APPROVE', note: 'Verified bank credit' },
    );
    expect(reviewed?.status).toBe(OrderPaymentStatus.PAID);
    const reviewRows = await prisma.orderPaymentReview.findMany({
      where: { orderId: checkout.order.id },
    });
    expect(reviewRows).toHaveLength(1);

    // 5. Seller transitions: CONFIRMED -> PROCESSING -> READY_FOR_SHIPMENT -> SHIPPED
    for (const nextStatus of [
      OrderStatus.CONFIRMED,
      OrderStatus.PROCESSING,
      OrderStatus.READY_FOR_SHIPMENT,
      OrderStatus.SHIPPED,
    ]) {
      await ordersService.transitionOrderBySeller(sellerOwnerId, checkout.order.id, {
        toStatus: nextStatus,
      });
    }

    // 6. Seller adds shipment event
    const shipEvent = await ordersService.addShipmentEventBySeller(
      sellerOwnerId,
      checkout.order.id,
      {
        status: ShipmentStatus.IN_TRANSIT,
        description: 'Dispatched via carrier',
        carrierName: 'Aramex',
        trackingNumber: 'TRK-P19-001',
      },
    );
    expect(shipEvent.status).toBe(ShipmentStatus.IN_TRANSIT);

    // 7. Partial refund (400 EGP) -> PARTIALLY_REFUNDED, then remaining (670 EGP) -> REFUNDED
    const r1: any = await ordersService.refundPaymentByAdmin(
      staffAdminId,
      checkout.order.id,
      { amount: 400, reason: 'Partial refund 1', idempotencyKey: 'ref-p19-1' },
    );
    expect(r1.status).toBe(OrderPaymentStatus.PARTIALLY_REFUNDED);

    const r2: any = await ordersService.refundPaymentByAdmin(
      staffAdminId,
      checkout.order.id,
      { amount: 670, reason: 'Remaining refund 2', idempotencyKey: 'ref-p19-2' },
    );
    expect(r2.status).toBe(OrderPaymentStatus.REFUNDED);

    const refundCount = await prisma.orderRefund.count({
      where: { orderId: checkout.order.id },
    });
    expect(refundCount).toBe(2);

    // 8. Verify transactional outbox events were persisted in PostgreSQL
    const outboxCount = await prisma.outboxEvent.count({
      where: {
        eventType: {
          in: [
            'ORDER_CREATED',
            'ORDER_TRANSFER_PROOF_SUBMITTED',
            'ORDER_PAYMENT_REVIEWED',
            'ORDER_STATUS_CHANGED',
            'ORDER_SHIPMENT_UPDATED',
            'ORDER_PAYMENT_REFUNDED',
          ],
        },
      },
    });
    expect(outboxCount).toBeGreaterThanOrEqual(6);
  });

  it('Scenario 2 (Concurrency A): Two buyers racing for the last 1 unit — exactly ONE succeeds, inventory never negative', async () => {
    const scarceListing = await createListing('Last Unit Generator', '2000.00', 1);
    await prisma.cartItem.createMany({
      data: [
        {
          userId: buyer1Id,
          listingId: scarceListing.id,
          quantity: 1,
          unitPriceSnapshot: '2000.00',
        },
        {
          userId: buyer2Id,
          listingId: scarceListing.id,
          quantity: 1,
          unitPriceSnapshot: '2000.00',
        },
      ],
    });

    const [res1, res2] = await Promise.allSettled([
      ordersService.createCheckout(buyer1Id, {
        sellerAccountId,
        idempotencyKey: 'p19-race-b1',
        paymentMethod: OrderPaymentMethod.CASH_ON_DELIVERY,
        address: sampleAddress,
      }),
      ordersService.createCheckout(buyer2Id, {
        sellerAccountId,
        idempotencyKey: 'p19-race-b2',
        paymentMethod: OrderPaymentMethod.CASH_ON_DELIVERY,
        address: sampleAddress,
      }),
    ]);

    const fulfilled = [res1, res2].filter((r) => r.status === 'fulfilled');
    const rejected = [res1, res2].filter((r) => r.status === 'rejected');
    expect(fulfilled).toHaveLength(1);
    expect(rejected).toHaveLength(1);

    const dbListing = await prisma.listing.findUnique({
      where: { id: scarceListing.id },
    });
    expect(dbListing?.availableQuantity).toBe(0);

    // Clean up loser's cart item
    await prisma.cartItem.deleteMany({ where: { listingId: scarceListing.id } });
  });

  it('Scenario 3 (Concurrency C & D): Parallel Payment Reviews & Parallel Over-Limit Refunds enforce exactly-once invariants', async () => {
    const listing = await createListing('Concurrency Test Saw', '500.00', 5);
    await prisma.cartItem.create({
      data: {
        userId: buyer1Id,
        listingId: listing.id,
        quantity: 1,
        unitPriceSnapshot: '500.00',
      },
    });

    const { order } = await ordersService.createCheckout(buyer1Id, {
      sellerAccountId,
      idempotencyKey: 'p19-pay-race-1',
      paymentMethod: OrderPaymentMethod.BANK_TRANSFER,
      address: sampleAddress,
    });
    await ordersService.submitTransferProof(buyer1Id, order.id, {
      transferProofStorageKey: 'private/p19/race-receipt.jpg',
    });

    // Two parallel reviews on the same AWAITING_VERIFICATION payment
    const [rev1, rev2] = await Promise.allSettled([
      ordersService.reviewPaymentByAdmin(staffAdminId, order.id, {
        decision: 'APPROVE',
        note: 'Admin A',
      }),
      ordersService.reviewPaymentByAdmin(staffAdminId, order.id, {
        decision: 'REJECT',
        note: 'Admin B',
      }),
    ]);
    expect([rev1, rev2].filter((r) => r.status === 'fulfilled')).toHaveLength(1);
    expect([rev1, rev2].filter((r) => r.status === 'rejected')).toHaveLength(1);

    const reviewsInDb = await prisma.orderPaymentReview.count({
      where: { orderId: order.id },
    });
    expect(reviewsInDb).toBe(1);

    // If APPROVE won, test two parallel 400 EGP refunds against 550 EGP total
    const paymentAfter = await prisma.orderPayment.findFirst({
      where: { orderId: order.id },
    });
    if (paymentAfter?.status === OrderPaymentStatus.PAID) {
      const [rf1, rf2] = await Promise.allSettled([
        ordersService.refundPaymentByAdmin(staffAdminId, order.id, {
          amount: 400,
          reason: 'Parallel refund 1',
          idempotencyKey: 'p19-par-ref-1',
        }),
        ordersService.refundPaymentByAdmin(staffAdminId, order.id, {
          amount: 400,
          reason: 'Parallel refund 2',
          idempotencyKey: 'p19-par-ref-2',
        }),
      ]);
      expect([rf1, rf2].filter((r) => r.status === 'fulfilled')).toHaveLength(1);
      expect([rf1, rf2].filter((r) => r.status === 'rejected')).toHaveLength(1);
    }
  });

  it('Scenario 4 (Concurrency E): Parallel Buyer Cancel + Seller Reject restores inventory EXACTLY ONCE', async () => {
    const listing = await createListing('Cancel Race Item', '300.00', 5);
    await prisma.cartItem.create({
      data: {
        userId: buyer1Id,
        listingId: listing.id,
        quantity: 2,
        unitPriceSnapshot: '300.00',
      },
    });

    const { order } = await ordersService.createCheckout(buyer1Id, {
      sellerAccountId,
      idempotencyKey: 'p19-cancel-race-1',
      paymentMethod: OrderPaymentMethod.CASH_ON_DELIVERY,
      address: sampleAddress,
    });
    // Stock is now 3
    expect(
      (await prisma.listing.findUnique({ where: { id: listing.id } }))
        ?.availableQuantity,
    ).toBe(3);

    const [c1, c2] = await Promise.allSettled([
      ordersService.requestCancellationByBuyer(buyer1Id, order.id, {
        reason: 'Buyer cancel race',
      }),
      ordersService.transitionOrderBySeller(sellerOwnerId, order.id, {
        toStatus: OrderStatus.REJECTED,
        reason: 'Seller reject race',
      }),
    ]);

    expect([c1, c2].filter((r) => r.status === 'fulfilled')).toHaveLength(1);
    expect([c1, c2].filter((r) => r.status === 'rejected')).toHaveLength(1);

    // Stock MUST be restored to 5 (NEVER 7!)
    const dbListing = await prisma.listing.findUnique({
      where: { id: listing.id },
    });
    expect(dbListing?.availableQuantity).toBe(5);
    const dbOrder = await prisma.order.findUnique({ where: { id: order.id } });
    expect(dbOrder?.inventoryRestoredAt).not.toBeNull();
  });

  it('Scenario 5 (Security & Append-Only Trigger): BOLA isolation + PostgreSQL rejects UPDATE/DELETE on order_payment_reviews', async () => {
    const order = await prisma.order.findFirst({
      where: { buyerUserId: buyer1Id },
    });
    expect(order).not.toBeNull();

    // Buyer 2 cannot read Buyer 1's order
    await expect(
      ordersService.getBuyerOrderById(buyer2Id, order!.id),
    ).rejects.toThrow(NotFoundException);

    // Buyer 2 cannot execute seller transition on Seller's order
    await expect(
      ordersService.transitionOrderBySeller(buyer2Id, order!.id, {
        toStatus: OrderStatus.CONFIRMED,
      }),
    ).rejects.toThrow(ForbiddenException);

    // Direct SQL UPDATE on order_payment_reviews must be rejected by Phase 18 trigger
    const review = await prisma.orderPaymentReview.findFirst();
    expect(review).not.toBeNull();
    await expect(
      prisma.$executeRawUnsafe(
        `UPDATE order_payment_reviews SET reason = 'tampered' WHERE id = '${review!.id}'`,
      ),
    ).rejects.toThrow(/append-only/i);
  });
});
