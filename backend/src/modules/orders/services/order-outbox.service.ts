import { Injectable } from '@nestjs/common';
import { Prisma } from '@prisma/client';

export type CommerceAggregateType = 'order' | 'order_payment' | 'shipment';

/**
 * Dedicated Transactional Outbox Emitter for Commerce Domain Events.
 * Always writes inside the caller's Prisma transaction so events are never lost
 * or published before DB commit.
 */
@Injectable()
export class OrderOutboxService {
  async emit(
    tx: Prisma.TransactionClient,
    aggregateType: CommerceAggregateType,
    aggregateId: string,
    eventType: string,
    payload: Record<string, unknown>,
  ): Promise<void> {
    if (!tx.outboxEvent) return;
    await tx.outboxEvent.create({
      data: {
        aggregateType,
        aggregateId,
        eventType,
        payload: payload as Prisma.InputJsonValue,
        status: 'PENDING',
      },
    });
  }
}
