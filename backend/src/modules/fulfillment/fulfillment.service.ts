import {
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import {
  Prisma,
  TransactionFulfillmentStatus,
  UnifiedTransactionStatus,
} from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import {
  CreateFulfillmentDto,
  CreateShipmentDto,
  UpdateShipmentStatusDto,
} from './dto/fulfillment.dto';

const ALLOWED_FULFILLMENT_TRANSITIONS: Record<
  TransactionFulfillmentStatus,
  TransactionFulfillmentStatus[]
> = {
  PENDING: ['PREPARING', 'READY_FOR_PICKUP', 'DELIVERED', 'CANCELLED'],
  PREPARING: ['READY_FOR_PICKUP', 'SHIPPED', 'DELIVERED', 'FAILED', 'CANCELLED'],
  READY_FOR_PICKUP: ['DELIVERED', 'FAILED', 'CANCELLED'],
  SHIPPED: ['IN_TRANSIT', 'OUT_FOR_DELIVERY', 'DELIVERED', 'FAILED', 'RETURNED'],
  IN_TRANSIT: ['OUT_FOR_DELIVERY', 'DELIVERED', 'FAILED', 'RETURNED'],
  OUT_FOR_DELIVERY: ['DELIVERED', 'FAILED', 'RETURNED'],
  DELIVERED: ['RETURNED'],
  FAILED: ['PREPARING', 'CANCELLED'],
  CANCELLED: [],
  RETURNED: [],
};

@Injectable()
export class FulfillmentService {
  constructor(private readonly prisma: PrismaService) {}

  private async verifyParticipant(userId: string, transactionId: string) {
    const tx = await this.prisma.commerceTransaction.findUnique({
      where: { id: transactionId },
    });
    if (!tx) throw new NotFoundException('Transaction not found');

    if (tx.buyerUserId === userId) {
      return { transaction: tx, role: 'BUYER' as const };
    }
    const member = await this.prisma.accountMember.findFirst({
      where: { userId, accountId: tx.sellerAccountId },
      select: { id: true },
    });
    if (member) {
      return { transaction: tx, role: 'SELLER' as const };
    }
    throw new ForbiddenException(
      'You are not an authorized participant in this transaction',
    );
  }

  async createFulfillment(
    userId: string,
    transactionId: string,
    dto: CreateFulfillmentDto,
  ) {
    const { role } = await this.verifyParticipant(userId, transactionId);
    if (role !== 'SELLER') {
      throw new ForbiddenException('Only the seller can create a fulfillment');
    }

    return this.prisma.$transaction(async (tx) => {
      const fulfillment = await tx.transactionFulfillment.create({
        data: {
          transactionId,
          fulfillmentType: dto.fulfillmentType ?? 'SHIPPING',
          status: TransactionFulfillmentStatus.PENDING,
          shippingAddressSnapshot: (dto.shippingAddressSnapshot ?? undefined) as
            | Prisma.InputJsonValue
            | undefined,
          estimatedDeliveryDate: dto.estimatedDeliveryDate
            ? new Date(dto.estimatedDeliveryDate)
            : null,
          notes: dto.notes,
        },
        include: { shipments: true },
      });

      await tx.transactionEvent.create({
        data: {
          transactionId,
          eventType: 'FULFILLMENT_CREATED',
          actorType: 'SELLER',
          actorId: userId,
          summary: `Fulfillment (${fulfillment.fulfillmentType}) created`,
          payload: { fulfillmentId: fulfillment.id },
        },
      });

      await tx.outboxEvent.create({
        data: {
          aggregateType: 'TransactionFulfillment',
          aggregateId: fulfillment.id,
          eventType: 'fulfillment.created',
          payload: { fulfillmentId: fulfillment.id, transactionId },
        },
      });

      return fulfillment;
    });
  }

  async listFulfillments(userId: string, transactionId: string) {
    await this.verifyParticipant(userId, transactionId);
    return this.prisma.transactionFulfillment.findMany({
      where: { transactionId },
      orderBy: { createdAt: 'desc' },
      include: {
        shipments: {
          include: {
            items: true,
            events: { orderBy: { occurredAt: 'desc' } },
          },
        },
      },
    });
  }

  async createShipment(
    userId: string,
    fulfillmentId: string,
    dto: CreateShipmentDto,
  ) {
    const fulfillment = await this.prisma.transactionFulfillment.findUnique({
      where: { id: fulfillmentId },
    });
    if (!fulfillment) throw new NotFoundException('Fulfillment not found');

    const { role } = await this.verifyParticipant(
      userId,
      fulfillment.transactionId,
    );
    if (role !== 'SELLER') {
      throw new ForbiddenException('Only the seller can create shipments');
    }

    return this.prisma.$transaction(async (tx) => {
      const shipment = await tx.transactionShipment.create({
        data: {
          fulfillmentId,
          carrierName: dto.carrierName,
          trackingNumber: dto.trackingNumber,
          status: TransactionFulfillmentStatus.PREPARING,
          items: dto.items?.length
            ? {
                create: dto.items.map((item) => ({
                  name: item.name.trim(),
                  quantity: item.quantity,
                  unit: item.unit ?? 'unit',
                })),
              }
            : undefined,
          events: {
            create: {
              status: TransactionFulfillmentStatus.PREPARING,
              description: 'Shipment created',
            },
          },
        },
        include: { items: true, events: true },
      });

      await tx.transactionFulfillment.update({
        where: { id: fulfillmentId },
        data: {
          status: TransactionFulfillmentStatus.PREPARING,
          version: { increment: 1 },
        },
      });

      await tx.outboxEvent.create({
        data: {
          aggregateType: 'TransactionShipment',
          aggregateId: shipment.id,
          eventType: 'shipment.dispatched',
          payload: {
            shipmentId: shipment.id,
            fulfillmentId,
            transactionId: fulfillment.transactionId,
          },
        },
      });

      return shipment;
    });
  }

  async updateShipmentStatus(
    userId: string,
    shipmentId: string,
    dto: UpdateShipmentStatusDto,
  ) {
    const shipment = await this.prisma.transactionShipment.findUnique({
      where: { id: shipmentId },
      include: { fulfillment: true },
    });
    if (!shipment) throw new NotFoundException('Shipment not found');

    const { role } = await this.verifyParticipant(
      userId,
      shipment.fulfillment.transactionId,
    );
    if (role !== 'SELLER') {
      throw new ForbiddenException('Only the seller can update shipment status');
    }

    if (dto.externalEventId) {
      const dup = await this.prisma.transactionShipmentEvent.findUnique({
        where: {
          uq_tx_shipment_ext_event: {
            shipmentId,
            externalEventId: dto.externalEventId,
          },
        },
      });
      if (dup) {
        return { deduplicated: true, shipmentId, status: shipment.status };
      }
    }

    const allowed = ALLOWED_FULFILLMENT_TRANSITIONS[shipment.status] ?? [];
    if (!allowed.includes(dto.status)) {
      throw new ConflictException(
        `Invalid shipment status transition from ${shipment.status} to ${dto.status}`,
      );
    }

    return this.prisma.$transaction(async (tx) => {
      const lock = await tx.transactionShipment.updateMany({
        where: { id: shipmentId, version: shipment.version },
        data: {
          status: dto.status,
          ...(dto.status === TransactionFulfillmentStatus.SHIPPED
            ? { shippedAt: new Date() }
            : {}),
          ...(dto.status === TransactionFulfillmentStatus.DELIVERED
            ? { deliveredAt: new Date() }
            : {}),
          version: { increment: 1 },
        },
      });
      if (lock.count === 0) {
        throw new ConflictException('Concurrent shipment update detected');
      }

      await tx.transactionShipmentEvent.create({
        data: {
          shipmentId,
          status: dto.status,
          location: dto.location,
          description: dto.description,
          externalEventId: dto.externalEventId ?? null,
        },
      });

      await tx.transactionFulfillment.update({
        where: { id: shipment.fulfillmentId },
        data: {
          status: dto.status,
          ...(dto.status === TransactionFulfillmentStatus.DELIVERED
            ? { deliveredAt: new Date() }
            : {}),
          version: { increment: 1 },
        },
      });

      if (dto.status === TransactionFulfillmentStatus.DELIVERED) {
        await tx.commerceTransaction.update({
          where: { id: shipment.fulfillment.transactionId },
          data: {
            mainStatus: UnifiedTransactionStatus.AWAITING_ACCEPTANCE,
            currentStatus: UnifiedTransactionStatus.AWAITING_ACCEPTANCE,
            version: { increment: 1 },
          },
        });
      }

      await tx.outboxEvent.create({
        data: {
          aggregateType: 'TransactionShipment',
          aggregateId: shipmentId,
          eventType:
            dto.status === TransactionFulfillmentStatus.DELIVERED
              ? 'delivery.completed'
              : 'shipment.status_changed',
          payload: {
            shipmentId,
            transactionId: shipment.fulfillment.transactionId,
            status: dto.status,
          },
        },
      });

      return { deduplicated: false, shipmentId, status: dto.status };
    });
  }

  async getTracking(userId: string, shipmentId: string) {
    const shipment = await this.prisma.transactionShipment.findUnique({
      where: { id: shipmentId },
      include: {
        fulfillment: true,
        items: true,
        events: { orderBy: { occurredAt: 'desc' } },
      },
    });
    if (!shipment) throw new NotFoundException('Shipment not found');
    await this.verifyParticipant(userId, shipment.fulfillment.transactionId);
    return shipment;
  }

  async confirmDelivery(userId: string, fulfillmentId: string) {
    const fulfillment = await this.prisma.transactionFulfillment.findUnique({
      where: { id: fulfillmentId },
    });
    if (!fulfillment) throw new NotFoundException('Fulfillment not found');

    const { role } = await this.verifyParticipant(
      userId,
      fulfillment.transactionId,
    );
    if (role !== 'BUYER') {
      throw new ForbiddenException('Only the buyer can confirm delivery');
    }
    if (fulfillment.status !== TransactionFulfillmentStatus.DELIVERED) {
      throw new ConflictException(
        `Cannot confirm delivery before fulfillment is DELIVERED (current: ${fulfillment.status})`,
      );
    }
    if (fulfillment.buyerConfirmedAt) {
      throw new ConflictException('Delivery has already been confirmed');
    }

    return this.prisma.$transaction(async (tx) => {
      const lock = await tx.transactionFulfillment.updateMany({
        where: {
          id: fulfillmentId,
          version: fulfillment.version,
          buyerConfirmedAt: null,
        },
        data: {
          buyerConfirmedAt: new Date(),
          buyerConfirmedByUserId: userId,
          version: { increment: 1 },
        },
      });
      if (lock.count === 0) {
        throw new ConflictException('Delivery was already confirmed concurrently');
      }

      await tx.commerceTransaction.update({
        where: { id: fulfillment.transactionId },
        data: {
          mainStatus: UnifiedTransactionStatus.COMPLETED,
          currentStatus: UnifiedTransactionStatus.COMPLETED,
          completedAt: new Date(),
          version: { increment: 1 },
        },
      });

      await tx.transactionEvent.create({
        data: {
          transactionId: fulfillment.transactionId,
          eventType: 'TRANSACTION_COMPLETED',
          actorType: 'BUYER',
          actorId: userId,
          toStatus: UnifiedTransactionStatus.COMPLETED,
          summary: 'Buyer confirmed delivery; transaction completed',
          payload: { fulfillmentId },
        },
      });

      await tx.outboxEvent.create({
        data: {
          aggregateType: 'CommerceTransaction',
          aggregateId: fulfillment.transactionId,
          eventType: 'transaction.completed',
          payload: {
            transactionId: fulfillment.transactionId,
            fulfillmentId,
          },
        },
      });

      return {
        fulfillmentId,
        transactionId: fulfillment.transactionId,
        status: UnifiedTransactionStatus.COMPLETED,
      };
    });
  }
}
