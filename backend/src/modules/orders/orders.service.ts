import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
  Optional,
} from '@nestjs/common';
import * as crypto from 'crypto';
import {
  CancellationRequestStatus,
  OrderPaymentMethod,
  OrderPaymentStatus,
  OrderStatus,
  Prisma,
  ShippingOwner,
  ShippingPricingStrategy,
} from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import { ShippingQuoteService } from './shipping-quote.service';
import { OrderOutboxService } from './services/order-outbox.service';
import { OrderPaymentsService } from './services/order-payments.service';
import {
  AddShipmentEventDto,
  AdminCancelOrderDto,
  AdminHoldOrderDto,
  AdminRefundPaymentDto,
  ConfirmCodCollectionDto,
  CreateCheckoutDto,
  DecideCancellationRequestDto,
  InitiateOrderGatewayPaymentDto,
  RequestOrderCancellationDto,
  ReviewTransferPaymentDto,
  SubmitTransferProofDto,
  TransitionOrderStatusDto,
} from './dto/orders.dto';
import {
  canTransitionCancellationStatus,
  canTransitionOrderStatus,
  canTransitionPaymentStatus,
  getCancellationEligibility,
} from './order-state-machine';

@Injectable()
export class OrdersService {
  private readonly shippingQuoteService: ShippingQuoteService;
  private readonly orderOutboxService: OrderOutboxService;
  private readonly orderPaymentsService: OrderPaymentsService;

  constructor(
    private readonly prisma: PrismaService,
    @Optional() shippingQuoteService?: ShippingQuoteService,
    @Optional() orderOutboxService?: OrderOutboxService,
    @Optional() orderPaymentsService?: OrderPaymentsService,
  ) {
    this.shippingQuoteService =
      shippingQuoteService ?? new ShippingQuoteService();
    this.orderOutboxService = orderOutboxService ?? new OrderOutboxService();
    this.orderPaymentsService =
      orderPaymentsService ??
      new OrderPaymentsService(this.prisma, this.orderOutboxService);
  }

  private computeRequestHash(dto: CreateCheckoutDto): string {
    const canonical = JSON.stringify({
      sellerAccountId: dto.sellerAccountId,
      paymentMethod: dto.paymentMethod,
      shippingOwner: dto.shippingOwner ?? ShippingOwner.SELLER,
      shippingStrategy: dto.shippingStrategy ?? ShippingPricingStrategy.FIXED,
      address: dto.address,
    });
    return crypto.createHash('sha256').update(canonical).digest('hex');
  }

  private generateOrderNumber(): string {
    const ts = Date.now().toString(36).toUpperCase();
    const rand = crypto.randomBytes(3).toString('hex').toUpperCase();
    return `DO-${ts}-${rand}`;
  }

  private async emitOutboxEvent(
    tx: Prisma.TransactionClient,
    aggregateType: 'order' | 'order_payment' | 'shipment',
    aggregateId: string,
    eventType: string,
    payload: Record<string, unknown>,
  ) {
    await this.orderOutboxService.emit(
      tx,
      aggregateType,
      aggregateId,
      eventType,
      payload,
    );
  }

  /**
   * F-01: Single-source, atomic, idempotent inventory restoration.
   * Uses a conditional DB update on (inventoryReserved = true AND inventoryRestoredAt IS NULL)
   * so concurrent or repeated cancellations/rejections can NEVER double-restore stock.
   */
  private async restoreOrderInventoryOnce(
    tx: Prisma.TransactionClient,
    orderId: string,
  ): Promise<boolean> {
    const claimed = await tx.order.updateMany({
      where: {
        id: orderId,
        inventoryReserved: true,
        inventoryRestoredAt: null,
      },
      data: {
        inventoryRestoredAt: new Date(),
      },
    });
    if (claimed.count === 0) {
      return false;
    }

    const items = await tx.orderItem.findMany({
      where: { orderId },
      select: { listingId: true, quantity: true },
    });

    // Aggregate quantities per listingId to handle multiple order items referencing the same listing
    const qtyByListing = new Map<string, number>();
    for (const item of items) {
      if (item.quantity > 0) {
        qtyByListing.set(
          item.listingId,
          (qtyByListing.get(item.listingId) ?? 0) + item.quantity,
        );
      }
    }

    for (const [listingId, totalQty] of qtyByListing.entries()) {
      await tx.listing.update({
        where: { id: listingId },
        data: {
          availableQuantity: { increment: totalQty },
        },
      });
    }
    return true;
  }

  /**
   * Single-seller atomic checkout matching system desigen/mermaid-diagram.png
   */
  async createCheckout(buyerUserId: string, dto: CreateCheckoutDto) {
    const requestHash = this.computeRequestHash(dto);

    // 1. Idempotency check (safe retry vs conflicting payload)
    const existingAttempt = await this.prisma.checkoutAttempt.findUnique({
      where: {
        uq_checkout_attempt_buyer_idempotency: {
          buyerUserId,
          idempotencyKey: dto.idempotencyKey,
        },
      },
      include: {
        order: {
          include: {
            items: true,
            address: true,
            payments: true,
            shipments: true,
          },
        },
      },
    });

    if (existingAttempt) {
      if (existingAttempt.requestHash !== requestHash) {
        throw new ConflictException({
          code: 'IDEMPOTENCY_KEY_CONFLICT',
          message:
            'Idempotency key was already used with a different checkout payload.',
        });
      }
      if (existingAttempt.order) {
        return {
          idempotentReplay: true,
          checkoutAttemptId: existingAttempt.id,
          order: existingAttempt.order,
        };
      }
    }

    // 2. Validate seller approval
    const sellerAccount = await this.prisma.account.findUnique({
      where: { id: dto.sellerAccountId },
      select: { id: true, verificationStatus: true, ownerUserId: true },
    });
    if (!sellerAccount || sellerAccount.verificationStatus !== 'approved') {
      throw new BadRequestException({
        code: 'SELLER_NOT_APPROVED',
        message: 'Selected seller is not approved to accept orders.',
      });
    }
    if (sellerAccount.ownerUserId === buyerUserId) {
      throw new BadRequestException({
        code: 'SELF_PURCHASE_NOT_ALLOWED',
        message: 'You cannot place an order with your own seller account.',
      });
    }

    // 3. Load buyer's cart items strictly for this single seller
    const cartItems = await this.prisma.cartItem.findMany({
      where: {
        userId: buyerUserId,
        listing: { accountId: dto.sellerAccountId },
      },
      include: {
        listing: {
          select: {
            id: true,
            title: true,
            price: true,
            currency: true,
            publicationStatus: true,
            availabilityStatus: true,
            availableQuantity: true,
            accountId: true,
            category: {
              select: {
                slug: true,
                parent: {
                  select: {
                    slug: true,
                    parent: { select: { slug: true } },
                  },
                },
              },
            },
          },
        },
      },
    });

    if (cartItems.length === 0) {
      throw new BadRequestException({
        code: 'EMPTY_SELLER_CART',
        message: 'No cart items found for the selected seller.',
      });
    }

    // 3b. Enforce single-department checkout isolation (reject mixed-department carts)
    const cartDepartments = new Set<string>();
    for (const item of cartItems) {
      const cat = (item.listing as any)?.category;
      const rootSlug = cat?.parent?.parent?.slug ?? cat?.parent?.slug ?? cat?.slug;
      if (rootSlug) {
        cartDepartments.add(rootSlug);
      }
    }
    if (cartDepartments.size > 1) {
      throw new BadRequestException({
        code: 'MIXED_DEPARTMENT_CART',
        message:
          'Cannot checkout products from multiple marketplace departments in a single order.',
      });
    }

    // 4. Validate products, stock, and recalculate authoritative server-side prices
    let subtotal = new Prisma.Decimal(0);
    const currency = cartItems[0].listing.currency || 'EGP';

    for (const ci of cartItems) {
      if (
        ci.listing.publicationStatus !== 'published' ||
        ci.listing.availabilityStatus !== 'available'
      ) {
        throw new BadRequestException({
          code: 'LISTING_UNAVAILABLE',
          message: `Listing "${ci.listing.title}" is no longer available.`,
        });
      }
      if (ci.quantity <= 0) {
        throw new BadRequestException({
          code: 'INVALID_QUANTITY',
          message: `Invalid quantity for "${ci.listing.title}".`,
        });
      }
      if (ci.listing.availableQuantity < ci.quantity) {
        throw new ConflictException({
          code: 'INSUFFICIENT_STOCK',
          message: `Insufficient stock for "${ci.listing.title}".`,
        });
      }
      subtotal = subtotal.add(
        new Prisma.Decimal(ci.listing.price).mul(ci.quantity),
      );
    }

    const shippingOwner = dto.shippingOwner ?? ShippingOwner.SELLER;
    const shippingStrategy =
      dto.shippingStrategy ?? ShippingPricingStrategy.FIXED;

    // Derive total weight from cart item variantAttributes (if present) for WEIGHT strategy
    let totalWeightKg = 0;
    for (const ci of cartItems) {
      const attrs =
        ci.variantAttributes && typeof ci.variantAttributes === 'object'
          ? (ci.variantAttributes as Record<string, unknown>)
          : {};
      const itemWeight = Number(attrs.weightKg ?? 0);
      if (Number.isFinite(itemWeight) && itemWeight > 0) {
        totalWeightKg += itemWeight * ci.quantity;
      }
    }

    // F-02: Calculate authoritative server-side shipping quote BEFORE opening DB transaction.
    // Any failure (invalid zone, missing weight, unavailable provider quote) aborts checkout
    // before any stock is reserved or order is created.
    const shippingQuote = this.shippingQuoteService.calculateQuote({
      shippingOwner,
      pricingStrategy: shippingStrategy,
      governorate: dto.address.governorate,
      weightKg: totalWeightKg > 0 ? totalWeightKg : undefined,
      currency,
    });

    const shippingAmount = shippingQuote.quotedAmount;
    const discountAmount = new Prisma.Decimal(0);
    const totalAmount = subtotal.add(shippingAmount).sub(discountAmount);
    const expiresAt = shippingQuote.expiresAt;

    // 5. Atomic DB Transaction: Reserve Stock -> Create Order -> Items -> Payment -> Shipment -> Remove Cart Items
    const result = await this.prisma.$transaction(async (tx) => {
      for (const ci of cartItems) {
        const updated = await tx.listing.updateMany({
          where: {
            id: ci.listing.id,
            availableQuantity: { gte: ci.quantity },
          },
          data: {
            availableQuantity: { decrement: ci.quantity },
          },
        });
        if (updated.count === 0) {
          throw new ConflictException({
            code: 'STOCK_RESERVATION_FAILED',
            message: `Concurrent stock exhaustion for "${ci.listing.title}".`,
          });
        }
      }

      const attempt = await tx.checkoutAttempt.create({
        data: {
          buyerUserId,
          sellerAccountId: dto.sellerAccountId,
          idempotencyKey: dto.idempotencyKey,
          requestHash,
          paymentMethod: dto.paymentMethod,
          shippingOwner,
          shippingStrategy,
          subtotalAmount: subtotal,
          shippingAmount,
          discountAmount,
          totalAmount,
          currency,
          status: 'COMPLETED',
          expiresAt,
        },
      });

      const order = await tx.order.create({
        data: {
          orderNumber: this.generateOrderNumber(),
          buyerUserId,
          sellerAccountId: dto.sellerAccountId,
          checkoutAttemptId: attempt.id,
          status: OrderStatus.PENDING_SELLER,
          paymentStatus: OrderPaymentStatus.PENDING,
          paymentMethod: dto.paymentMethod,
          shippingOwner,
          subtotalAmount: subtotal,
          shippingAmount,
          discountAmount,
          totalAmount,
          currency,
          inventoryReserved: true,
          notes: dto.notes,
          items: {
            create: cartItems.map((ci) => {
              const unitPrice = new Prisma.Decimal(ci.listing.price);
              return {
                listingId: ci.listing.id,
                titleSnapshot: ci.listing.title,
                variantKey: ci.variantKey,
                variantAttributes: ci.variantAttributes as Prisma.InputJsonValue,
                unitPriceSnapshot: unitPrice,
                quantity: ci.quantity,
                lineTotalAmount: unitPrice.mul(ci.quantity),
                currency,
              };
            }),
          },
          address: {
            create: {
              recipientName: dto.address.recipientName,
              recipientPhone: dto.address.recipientPhone,
              governorate: dto.address.governorate,
              city: dto.address.city,
              area: dto.address.area,
              streetAddress: dto.address.streetAddress,
              building: dto.address.building,
              floor: dto.address.floor,
              apartment: dto.address.apartment,
              postalCode: dto.address.postalCode,
              notes: dto.address.notes,
            },
          },
          payments: {
            create: {
              buyerUserId,
              sellerAccountId: dto.sellerAccountId,
              method: dto.paymentMethod,
              status: OrderPaymentStatus.PENDING,
              amount: totalAmount,
              currency,
              expiresAt,
            },
          },
          shipments: {
            create: {
              shippingOwner,
              pricingStrategy: shippingStrategy,
              quotedAmount: shippingAmount,
              currency,
              quoteSnapshot:
                shippingQuote.quoteSnapshot as Prisma.InputJsonValue,
            },
          },
          statusHistory: {
            create: {
              fromStatus: null,
              toStatus: OrderStatus.PENDING_SELLER,
              actorType: 'buyer',
              actorId: buyerUserId,
              reason: 'Order created from checkout',
            },
          },
        },
        include: {
          items: true,
          address: true,
          payments: true,
          shipments: true,
        },
      });

      await tx.cartItem.deleteMany({
        where: {
          id: { in: cartItems.map((c) => c.id) },
          userId: buyerUserId,
        },
      });

      await this.emitOutboxEvent(tx, 'order', order.id, 'ORDER_CREATED', {
        orderId: order.id,
        orderNumber: order.orderNumber,
        buyerUserId,
        sellerAccountId: dto.sellerAccountId,
        totalAmount: totalAmount.toString(),
        currency,
        paymentMethod: dto.paymentMethod,
      });

      return { attemptId: attempt.id, order };
    });

    return {
      idempotentReplay: false,
      checkoutAttemptId: result.attemptId,
      order: result.order,
    };
  }

  /**
   * Delegated to authoritative OrderPaymentsService (F-05).
   */
  async submitTransferProof(
    buyerUserId: string,
    orderId: string,
    dto: SubmitTransferProofDto,
  ) {
    return this.orderPaymentsService.submitTransferProof(
      buyerUserId,
      orderId,
      dto,
    );
  }

  async initiateOnlineGatewayPayment(
    buyerUserId: string,
    orderId: string,
    dto: InitiateOrderGatewayPaymentDto,
    idempotencyKey?: string,
  ) {
    return this.orderPaymentsService.initiateOnlineGatewayPayment(
      buyerUserId,
      orderId,
      dto,
      idempotencyKey,
    );
  }

  private normalizeDepartmentSlug(rawDepartment?: string): string | null {
    const trimmed = rawDepartment?.trim().toLowerCase();
    if (!trimmed) return null;
    const aliases: Record<string, string> = {
      'real-estate': 'real-estate',
      real_estate: 'real-estate',
      'building-materials': 'building-materials',
      building_materials: 'building-materials',
      services: 'services',
      'home-appliances': 'home-appliances',
      home_appliances: 'home-appliances',
      appliances: 'home-appliances',
      decor: 'home-appliances',
      cars: 'cars',
      fashion: 'fashion',
    };
    const normalized = aliases[trimmed];
    if (!normalized) {
      throw new BadRequestException({
        code: 'INVALID_DEPARTMENT_SECTION',
        message: `Unsupported marketplace department: '${trimmed}'.`,
      });
    }
    return normalized;
  }

  private async resolveDepartmentListingIds(
    sectionSlug: string,
    accountIds?: string[],
  ): Promise<string[]> {
    const deptListings = await this.prisma.listing.findMany({
      where: {
        ...(accountIds ? { accountId: { in: accountIds } } : {}),
        deletedAt: null,
        category: {
          OR: [
            { slug: sectionSlug },
            { parent: { slug: sectionSlug } },
            { parent: { parent: { slug: sectionSlug } } },
          ],
        },
      },
      select: { id: true },
    });
    return deptListings.map((l) => l.id);
  }

  private buildOrderStatsSummary(
    orders: Array<{ status: OrderStatus; cancellationRequests?: Array<{ status: string }> }>,
  ) {
    const byStatus: Record<string, number> = {};
    let inProgress = 0;
    let inTransit = 0;
    let completed = 0;
    let cancelledOrReturned = 0;

    for (const o of orders) {
      byStatus[o.status] = (byStatus[o.status] || 0) + 1;
      if (
        o.status === OrderStatus.PENDING_SELLER ||
        o.status === OrderStatus.CONFIRMED ||
        o.status === OrderStatus.PROCESSING ||
        o.status === OrderStatus.READY_FOR_SHIPMENT
      ) {
        inProgress++;
      } else if (o.status === OrderStatus.SHIPPED) {
        inTransit++;
      } else if (
        o.status === OrderStatus.DELIVERED ||
        o.status === OrderStatus.COMPLETED
      ) {
        completed++;
      } else if (
        o.status === OrderStatus.CANCELLED ||
        o.status === OrderStatus.REJECTED ||
        o.status === OrderStatus.DISPUTED
      ) {
        cancelledOrReturned++;
      }
    }

    return {
      total: orders.length,
      inProgress,
      inTransit,
      completed,
      cancelledOrReturned,
      byStatus,
    };
  }

  async listBuyerOrders(
    buyerUserId: string,
    params?: { categorySlug?: string; status?: OrderStatus },
  ) {
    const sectionSlug = this.normalizeDepartmentSlug(params?.categorySlug);
    let departmentFilter: Prisma.OrderWhereInput = {};
    if (sectionSlug) {
      const deptListingIds = await this.resolveDepartmentListingIds(sectionSlug);
      if (deptListingIds.length === 0) return [];
      departmentFilter = {
        items: { some: { listingId: { in: deptListingIds } } },
      };
    }

    return this.prisma.order.findMany({
      where: {
        buyerUserId,
        ...(params?.status ? { status: params.status } : {}),
        ...departmentFilter,
      },
      include: {
        items: true,
        payments: true,
        shipments: true,
        cancellationRequests: true,
      },
      orderBy: { createdAt: 'desc' },
      take: 50,
    });
  }

  async getBuyerOrderStats(buyerUserId: string, rawDepartment?: string) {
    const sectionSlug = this.normalizeDepartmentSlug(rawDepartment);
    let departmentFilter: Prisma.OrderWhereInput = {};
    if (sectionSlug) {
      const deptListingIds = await this.resolveDepartmentListingIds(sectionSlug);
      if (deptListingIds.length === 0) {
        return this.buildOrderStatsSummary([]);
      }
      departmentFilter = {
        items: { some: { listingId: { in: deptListingIds } } },
      };
    }

    const orders = await this.prisma.order.findMany({
      where: { buyerUserId, ...departmentFilter },
      select: { status: true },
    });
    return this.buildOrderStatsSummary(orders);
  }

  async listSellerIncomingOrders(
    sellerUserId: string,
    rawDepartment?: string,
    status?: OrderStatus,
  ) {
    const accounts = await this.prisma.account.findMany({
      where: {
        OR: [
          { ownerUserId: sellerUserId },
          { members: { some: { userId: sellerUserId } } },
        ],
      },
      select: { id: true },
    });
    const accountIds = accounts.map((a) => a.id);
    if (accountIds.length === 0) return [];

    let departmentFilter: Prisma.OrderWhereInput = {};
    const sectionSlug = this.normalizeDepartmentSlug(rawDepartment);
    if (sectionSlug) {
      const permissionDelegate = (this.prisma as any).sellerCategoryPermission;
      if (permissionDelegate?.findFirst) {
        const approved = await permissionDelegate.findFirst({
          where: {
            accountId: { in: accountIds },
            categorySlug: sectionSlug,
            status: 'APPROVED',
          },
          select: { id: true },
        });
        if (!approved) {
          throw new ForbiddenException({
            code: 'DEPARTMENT_SELLER_ACCESS_DENIED',
            message: `You do not have approved seller access for department '${sectionSlug}'.`,
          });
        }
      }

      const deptListingIds = await this.resolveDepartmentListingIds(
        sectionSlug,
        accountIds,
      );
      if (deptListingIds.length === 0) return [];

      departmentFilter = {
        items: {
          some: {
            listingId: { in: deptListingIds },
          },
        },
      };
    }

    return this.prisma.order.findMany({
      where: {
        sellerAccountId: { in: accountIds },
        ...(status ? { status } : {}),
        ...departmentFilter,
      },
      include: {
        items: true,
        payments: true,
        shipments: true,
        address: true,
        cancellationRequests: true,
      },
      orderBy: { createdAt: 'desc' },
      take: 50,
    });
  }

  async getSellerOrderStats(sellerUserId: string, rawDepartment?: string) {
    const orders = await this.listSellerIncomingOrders(
      sellerUserId,
      rawDepartment,
    );
    return this.buildOrderStatsSummary(orders);
  }

  async getSellerOrderById(
    sellerUserId: string,
    orderId: string,
    rawDepartment?: string,
  ) {
    const accounts = await this.prisma.account.findMany({
      where: {
        OR: [
          { ownerUserId: sellerUserId },
          { members: { some: { userId: sellerUserId } } },
        ],
      },
      select: { id: true },
    });
    const accountIds = accounts.map((a) => a.id);
    if (accountIds.length === 0) {
      throw new ForbiddenException('Seller account required.');
    }

    const sectionSlug = this.normalizeDepartmentSlug(rawDepartment);
    let departmentFilter: Prisma.OrderWhereInput = {};
    if (sectionSlug) {
      const deptListingIds = await this.resolveDepartmentListingIds(
        sectionSlug,
        accountIds,
      );
      if (deptListingIds.length === 0) {
        throw new NotFoundException('Order not found in this department.');
      }
      departmentFilter = {
        items: { some: { listingId: { in: deptListingIds } } },
      };
    }

    const order = await this.prisma.order.findFirst({
      where: {
        id: orderId,
        sellerAccountId: { in: accountIds },
        ...departmentFilter,
      },
      include: {
        items: true,
        address: true,
        payments: true,
        shipments: { include: { events: true } },
        statusHistory: { orderBy: { createdAt: 'asc' } },
        cancellationRequests: true,
      },
    });
    if (!order) {
      throw new NotFoundException('Order not found.');
    }
    return order;
  }

  async getBuyerOrderById(
    buyerUserId: string,
    orderId: string,
    rawDepartment?: string,
  ) {
    const sectionSlug = this.normalizeDepartmentSlug(rawDepartment);
    let departmentFilter: Prisma.OrderWhereInput = {};
    if (sectionSlug) {
      const deptListingIds = await this.resolveDepartmentListingIds(sectionSlug);
      if (deptListingIds.length === 0) {
        throw new NotFoundException('Order not found in this department.');
      }
      departmentFilter = {
        items: { some: { listingId: { in: deptListingIds } } },
      };
    }

    const order = await this.prisma.order.findFirst({
      where: { id: orderId, buyerUserId, ...departmentFilter },
      include: {
        items: true,
        address: true,
        payments: true,
        shipments: { include: { events: true } },
        statusHistory: { orderBy: { createdAt: 'asc' } },
        cancellationRequests: true,
      },
    });
    if (!order) {
      throw new NotFoundException('Order not found.');
    }
    return order;
  }

  async transitionOrderBySeller(
    sellerUserId: string,
    orderId: string,
    dto: TransitionOrderStatusDto,
  ) {
    const order = await this.prisma.order.findUnique({
      where: { id: orderId },
    });
    if (!order) {
      throw new NotFoundException('Order not found.');
    }

    // Verify seller account ownership/membership on backend
    const account = await this.prisma.account.findFirst({
      where: {
        id: order.sellerAccountId,
        OR: [
          { ownerUserId: sellerUserId },
          { members: { some: { userId: sellerUserId } } },
        ],
      },
      select: { id: true },
    });
    if (!account) {
      throw new ForbiddenException(
        'You do not have permission to manage orders for this seller account.',
      );
    }

    if (order.isHeld) {
      throw new ConflictException(
        'Order is currently under administrative hold and cannot be transitioned.',
      );
    }

    if (!canTransitionOrderStatus(order.status, dto.toStatus)) {
      throw new BadRequestException(
        `Invalid order transition from ${order.status} to ${dto.toStatus}.`,
      );
    }

    return this.prisma.$transaction(async (tx) => {
      const updated = await tx.order.updateMany({
        where: { id: order.id, version: order.version },
        data: {
          status: dto.toStatus,
          version: { increment: 1 },
        },
      });
      if (updated.count === 0) {
        throw new ConflictException('Concurrent order update detected.');
      }

      if (
        dto.toStatus === OrderStatus.REJECTED ||
        dto.toStatus === OrderStatus.CANCELLED
      ) {
        await this.restoreOrderInventoryOnce(tx, order.id);
      }

      await tx.orderStatusHistory.create({
        data: {
          orderId: order.id,
          fromStatus: order.status,
          toStatus: dto.toStatus,
          actorType: 'seller',
          actorId: sellerUserId,
          reason: dto.reason,
        },
      });

      await this.emitOutboxEvent(
        tx,
        'order',
        order.id,
        'ORDER_STATUS_CHANGED',
        {
          orderId: order.id,
          buyerUserId: order.buyerUserId,
          sellerAccountId: order.sellerAccountId,
          fromStatus: order.status,
          toStatus: dto.toStatus,
          actorType: 'seller',
        },
      );

      return tx.order.findUnique({
        where: { id: order.id },
        include: { statusHistory: { orderBy: { createdAt: 'asc' } } },
      });
    });
  }

  async requestCancellationByBuyer(
    buyerUserId: string,
    orderId: string,
    dto: RequestOrderCancellationDto,
  ) {
    const order = await this.prisma.order.findFirst({
      where: { id: orderId, buyerUserId },
    });
    if (!order) {
      throw new NotFoundException('Order not found.');
    }

    const eligibility = getCancellationEligibility(order.status);
    if (eligibility === 'NOT_ALLOWED') {
      throw new BadRequestException(
        `Order in status ${order.status} cannot be cancelled.`,
      );
    }
    if (eligibility === 'RETURN_OR_DISPUTE_ONLY') {
      throw new BadRequestException(
        `Order in status ${order.status} requires a return or dispute request instead of standard cancellation.`,
      );
    }

    if (eligibility === 'DIRECT_ALLOWED') {
      return this.prisma.$transaction(async (tx) => {
        const updated = await tx.order.updateMany({
          where: { id: order.id, version: order.version },
          data: {
            status: OrderStatus.CANCELLED,
            version: { increment: 1 },
          },
        });
        if (updated.count === 0) {
          throw new ConflictException('Concurrent order cancellation detected.');
        }

        const inventoryRestored = await this.restoreOrderInventoryOnce(
          tx,
          order.id,
        );

        await tx.orderStatusHistory.create({
          data: {
            orderId: order.id,
            fromStatus: order.status,
            toStatus: OrderStatus.CANCELLED,
            actorType: 'buyer',
            actorId: buyerUserId,
            reason: dto.reason,
          },
        });

        await this.emitOutboxEvent(
          tx,
          'order',
          order.id,
          'ORDER_STATUS_CHANGED',
          {
            orderId: order.id,
            buyerUserId: order.buyerUserId,
            sellerAccountId: order.sellerAccountId,
            fromStatus: order.status,
            toStatus: OrderStatus.CANCELLED,
            actorType: 'buyer',
            inventoryRestored,
          },
        );

        return {
          mode: 'DIRECT_CANCELLED',
          orderId: order.id,
          status: OrderStatus.CANCELLED,
          inventoryRestored,
        };
      });
    }

    const request = await this.prisma.orderCancellationRequest.create({
      data: {
        orderId: order.id,
        requestedByActorType: 'buyer',
        requestedByActorId: buyerUserId,
        reason: dto.reason,
      },
    });
    return {
      mode: eligibility,
      request,
    };
  }

  /**
   * Delegated to authoritative OrderPaymentsService (F-05).
   */
  async reviewTransferPaymentBySeller(
    sellerUserId: string,
    orderId: string,
    dto: ReviewTransferPaymentDto,
  ) {
    return this.orderPaymentsService.reviewTransferBySeller(
      sellerUserId,
      orderId,
      dto,
    );
  }

  async listAdminOrders(params: {
    status?: OrderStatus;
    paymentStatus?: OrderPaymentStatus;
    categorySlug?: string;
    q?: string;
    page?: number;
    limit?: number;
  }) {
    const page = Math.max(1, Number(params.page) || 1);
    const limit = Math.min(100, Math.max(1, Number(params.limit) || 20));
    const sectionSlug = this.normalizeDepartmentSlug(params.categorySlug);
    let departmentFilter: Prisma.OrderWhereInput = {};
    if (sectionSlug) {
      const deptListingIds = await this.resolveDepartmentListingIds(sectionSlug);
      if (deptListingIds.length === 0) {
        return {
          items: [],
          meta: { page, limit, total: 0, totalPages: 0 },
        };
      }
      departmentFilter = {
        items: { some: { listingId: { in: deptListingIds } } },
      };
    }

    const q = params.q?.trim();
    const where: Prisma.OrderWhereInput = {
      ...(params.status ? { status: params.status } : {}),
      ...(params.paymentStatus ? { paymentStatus: params.paymentStatus } : {}),
      ...(q
        ? { orderNumber: { contains: q, mode: 'insensitive' } }
        : {}),
      ...departmentFilter,
    };

    const [items, total] = await Promise.all([
      this.prisma.order.findMany({
        where,
        include: {
          items: true,
          payments: { orderBy: { createdAt: 'desc' }, take: 1 },
          shipments: { take: 1 },
        },
        orderBy: { createdAt: 'desc' },
        skip: (page - 1) * limit,
        take: limit,
      }),
      this.prisma.order.count({ where }),
    ]);

    return {
      items,
      meta: { page, limit, total, totalPages: Math.ceil(total / limit) },
    };
  }

  async getAdminOrderById(orderId: string) {
    const order = await this.prisma.order.findUnique({
      where: { id: orderId },
      include: {
        items: true,
        address: true,
        payments: { orderBy: { createdAt: 'desc' } },
        shipments: { include: { events: { orderBy: { occurredAt: 'asc' } } } },
        statusHistory: { orderBy: { createdAt: 'asc' } },
        adminActions: { orderBy: { createdAt: 'desc' } },
        cancellationRequests: { orderBy: { createdAt: 'desc' } },
      },
    });
    if (!order) {
      throw new NotFoundException('Order not found.');
    }
    return order;
  }

  async holdOrderByAdmin(
    staffUserId: string,
    orderId: string,
    dto: AdminHoldOrderDto,
  ) {
    const order = await this.prisma.order.findUnique({
      where: { id: orderId },
    });
    if (!order) {
      throw new NotFoundException('Order not found.');
    }

    return this.prisma.$transaction(async (tx) => {
      const updated = await tx.order.update({
        where: { id: order.id },
        data: {
          isHeld: Boolean(dto.isHeld),
          holdReason: dto.isHeld ? dto.reason : null,
          version: { increment: 1 },
        },
      });

      await tx.adminOrderAction.create({
        data: {
          orderId: order.id,
          staffUserId,
          actionType: dto.isHeld ? 'ORDER_HOLD' : 'ORDER_UNHOLD',
          reason: dto.reason,
          previousState: { isHeld: order.isHeld, holdReason: order.holdReason },
          newState: { isHeld: updated.isHeld, holdReason: updated.holdReason },
        },
      });

      return updated;
    });
  }

  async cancelOrderByAdmin(
    staffUserId: string,
    orderId: string,
    dto: AdminCancelOrderDto,
  ) {
    const order = await this.prisma.order.findUnique({
      where: { id: orderId },
    });
    if (!order) {
      throw new NotFoundException('Order not found.');
    }
    if (!canTransitionOrderStatus(order.status, OrderStatus.CANCELLED)) {
      throw new BadRequestException(
        `Order in status ${order.status} cannot be administratively cancelled.`,
      );
    }

    return this.prisma.$transaction(async (tx) => {
      const claimed = await tx.order.updateMany({
        where: { id: order.id, version: order.version },
        data: {
          status: OrderStatus.CANCELLED,
          version: { increment: 1 },
        },
      });
      if (claimed.count === 0) {
        throw new ConflictException('Concurrent order update detected.');
      }

      const inventoryRestored = await this.restoreOrderInventoryOnce(
        tx,
        order.id,
      );

      await tx.orderStatusHistory.create({
        data: {
          orderId: order.id,
          fromStatus: order.status,
          toStatus: OrderStatus.CANCELLED,
          actorType: 'staff',
          actorId: staffUserId,
          reason: dto.reason,
        },
      });

      await tx.adminOrderAction.create({
        data: {
          orderId: order.id,
          staffUserId,
          actionType: 'ADMIN_CANCEL',
          reason: dto.reason,
          previousState: { status: order.status },
          newState: { status: OrderStatus.CANCELLED, inventoryRestored },
        },
      });

      await this.emitOutboxEvent(tx, 'order', order.id, 'ORDER_STATUS_CHANGED', {
        orderId: order.id,
        buyerUserId: order.buyerUserId,
        sellerAccountId: order.sellerAccountId,
        fromStatus: order.status,
        toStatus: OrderStatus.CANCELLED,
        actorType: 'staff',
        inventoryRestored,
      });

      return tx.order.findUnique({ where: { id: order.id } });
    });
  }

  /**
   * F-07: Seller approves or rejects a pending cancellation request for their own order.
   */
  async decideCancellationRequestBySeller(
    sellerUserId: string,
    orderId: string,
    requestId: string,
    dto: DecideCancellationRequestDto,
  ) {
    const order = await this.prisma.order.findUnique({
      where: { id: orderId },
    });
    if (!order) {
      throw new NotFoundException('Order not found.');
    }

    const account = await this.prisma.account.findFirst({
      where: {
        id: order.sellerAccountId,
        OR: [
          { ownerUserId: sellerUserId },
          { members: { some: { userId: sellerUserId } } },
        ],
      },
      select: { id: true },
    });
    if (!account) {
      throw new ForbiddenException(
        'You do not have permission to decide cancellation requests for this seller account.',
      );
    }

    return this.executeCancellationDecision(
      order,
      requestId,
      'seller',
      sellerUserId,
      dto,
    );
  }

  /**
   * F-07: Admin with orders.cancel approves or rejects a pending cancellation request.
   */
  async decideCancellationRequestByAdmin(
    staffUserId: string,
    orderId: string,
    requestId: string,
    dto: DecideCancellationRequestDto,
  ) {
    const order = await this.prisma.order.findUnique({
      where: { id: orderId },
    });
    if (!order) {
      throw new NotFoundException('Order not found.');
    }

    return this.executeCancellationDecision(
      order,
      requestId,
      'staff',
      staffUserId,
      dto,
    );
  }

  private async executeCancellationDecision(
    order: {
      id: string;
      buyerUserId: string;
      sellerAccountId: string;
      status: OrderStatus;
      version: number;
    },
    requestId: string,
    actorType: 'seller' | 'staff',
    actorId: string,
    dto: DecideCancellationRequestDto,
  ) {
    const reqRecord = await this.prisma.orderCancellationRequest.findFirst({
      where: { id: requestId, orderId: order.id },
    });
    if (!reqRecord) {
      throw new NotFoundException('Cancellation request not found.');
    }

    const decisionTarget =
      dto.decision === 'APPROVE'
        ? CancellationRequestStatus.APPROVED
        : CancellationRequestStatus.REJECTED;

    if (!canTransitionCancellationStatus(reqRecord.status, decisionTarget)) {
      throw new ConflictException(
        `Cannot ${dto.decision.toLowerCase()} cancellation request in status ${reqRecord.status}.`,
      );
    }

    if (
      dto.decision === 'APPROVE' &&
      !canTransitionOrderStatus(order.status, OrderStatus.CANCELLED)
    ) {
      throw new BadRequestException(
        `Order in status ${order.status} cannot be cancelled.`,
      );
    }

    const now = new Date();
    return this.prisma.$transaction(async (tx) => {
      // Optimistically claim the REQUESTED cancellation row to prevent concurrent double-execution
      const claimedReq = await tx.orderCancellationRequest.updateMany({
        where: { id: reqRecord.id, status: CancellationRequestStatus.REQUESTED },
        data: {
          status:
            dto.decision === 'APPROVE'
              ? CancellationRequestStatus.EXECUTED
              : CancellationRequestStatus.REJECTED,
          decisionByActorType: actorType,
          decisionByActorId: actorId,
          decisionNote: dto.note,
          decidedAt: now,
          ...(dto.decision === 'APPROVE' ? { executedAt: now } : {}),
        },
      });
      if (claimedReq.count === 0) {
        throw new ConflictException(
          'Cancellation request was already decided concurrently.',
        );
      }

      let inventoryRestored = false;
      if (dto.decision === 'APPROVE') {
        const claimedOrder = await tx.order.updateMany({
          where: { id: order.id, version: order.version },
          data: {
            status: OrderStatus.CANCELLED,
            version: { increment: 1 },
          },
        });
        if (claimedOrder.count === 0) {
          throw new ConflictException('Concurrent order update detected.');
        }

        inventoryRestored = await this.restoreOrderInventoryOnce(tx, order.id);

        await tx.orderStatusHistory.create({
          data: {
            orderId: order.id,
            fromStatus: order.status,
            toStatus: OrderStatus.CANCELLED,
            actorType,
            actorId,
            reason: dto.note || reqRecord.reason,
          },
        });
      }

      if (actorType === 'staff') {
        await tx.adminOrderAction.create({
          data: {
            orderId: order.id,
            staffUserId: actorId,
            actionType: `CANCELLATION_${dto.decision}`,
            reason: dto.note || reqRecord.reason,
            previousState: {
              orderStatus: order.status,
              requestStatus: reqRecord.status,
            },
            newState: {
              orderStatus:
                dto.decision === 'APPROVE' ? OrderStatus.CANCELLED : order.status,
              requestStatus:
                dto.decision === 'APPROVE'
                  ? CancellationRequestStatus.EXECUTED
                  : CancellationRequestStatus.REJECTED,
              inventoryRestored,
            },
          },
        });
      }

      await this.emitOutboxEvent(
        tx,
        'order',
        order.id,
        'ORDER_CANCELLATION_DECIDED',
        {
          orderId: order.id,
          requestId: reqRecord.id,
          decision: dto.decision,
          actorType,
          inventoryRestored,
        },
      );

      return {
        requestId: reqRecord.id,
        orderId: order.id,
        status:
          dto.decision === 'APPROVE'
            ? CancellationRequestStatus.EXECUTED
            : CancellationRequestStatus.REJECTED,
        inventoryRestored,
      };
    });
  }

  async reviewPaymentByAdmin(
    staffUserId: string,
    orderId: string,
    dto: ReviewTransferPaymentDto,
  ) {
    return this.orderPaymentsService.reviewPaymentByAdmin(
      staffUserId,
      orderId,
      dto,
    );
  }

  async confirmCodCollectionByAdmin(
    staffUserId: string,
    orderId: string,
    dto: ConfirmCodCollectionDto,
  ) {
    return this.orderPaymentsService.confirmCodCollectionByAdmin(
      staffUserId,
      orderId,
      dto,
    );
  }

  /**
   * Seller adds an authenticated shipment tracking event for their own order.
   */
  async addShipmentEventBySeller(
    sellerUserId: string,
    orderId: string,
    dto: AddShipmentEventDto,
  ) {
    const order = await this.prisma.order.findUnique({
      where: { id: orderId },
      include: { shipments: { orderBy: { createdAt: 'desc' }, take: 1 } },
    });
    if (!order || order.shipments.length === 0) {
      throw new NotFoundException('Order or shipment not found.');
    }

    const account = await this.prisma.account.findFirst({
      where: {
        id: order.sellerAccountId,
        OR: [
          { ownerUserId: sellerUserId },
          { members: { some: { userId: sellerUserId } } },
        ],
      },
      select: { id: true },
    });
    if (!account) {
      throw new ForbiddenException(
        'You do not have permission to update shipments for this seller account.',
      );
    }

    const shipment = order.shipments[0];
    return this.prisma.$transaction(async (tx) => {
      await tx.shipment.update({
        where: { id: shipment.id },
        data: {
          status: dto.status,
          ...(dto.carrierName ? { carrierName: dto.carrierName } : {}),
          ...(dto.trackingNumber ? { trackingNumber: dto.trackingNumber } : {}),
          ...(dto.status === 'IN_TRANSIT' || dto.status === 'PICKED_UP'
            ? { shippedAt: shipment.shippedAt ?? new Date() }
            : {}),
          ...(dto.status === 'DELIVERED' ? { deliveredAt: new Date() } : {}),
        },
      });

      const event = await tx.shipmentEvent.create({
        data: {
          shipmentId: shipment.id,
          status: dto.status,
          description: dto.description,
          location: dto.location,
          actorType: 'seller',
          actorId: sellerUserId,
        },
      });

      await this.emitOutboxEvent(
        tx,
        'shipment',
        shipment.id,
        'ORDER_SHIPMENT_UPDATED',
        {
          orderId,
          shipmentId: shipment.id,
          buyerUserId: order.buyerUserId,
          status: dto.status,
          trackingNumber: dto.trackingNumber ?? shipment.trackingNumber,
        },
      );

      return event;
    });
  }

  /**
   * Delegated to authoritative OrderPaymentsService (F-05 + F-06).
   */
  async refundPaymentByAdmin(
    staffUserId: string,
    orderId: string,
    dto: AdminRefundPaymentDto,
  ) {
    return this.orderPaymentsService.refundPaymentByAdmin(
      staffUserId,
      orderId,
      dto,
    );
  }
}
