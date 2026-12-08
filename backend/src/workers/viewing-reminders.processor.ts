import { Injectable, Logger } from '@nestjs/common';
import { PrismaService } from '../core/database/prisma.service';
import {
  PropertyViewingBookingStatus,
  PropertyViewingStatus,
} from '../modules/viewings/viewings.enums';

@Injectable()
export class ViewingRemindersProcessor {
  private readonly logger = new Logger(ViewingRemindersProcessor.name);

  constructor(private readonly prisma: PrismaService) {}

  /**
   * Finds scheduled viewings starting within the next 60 minutes that haven't had
   * reminders dispatched yet, and writes transactional OutboxEvent push notifications
   * for the host seller and all confirmed buyers.
   */
  async processUpcomingViewingReminders(): Promise<number> {
    const now = new Date();
    const horizon = new Date(now.getTime() + 60 * 60 * 1000);

    const dueViewings = await this.prisma.propertyViewing.findMany({
      where: {
        status: PropertyViewingStatus.SCHEDULED,
        reminderSentAt: null,
        startsAt: { gte: now, lte: horizon },
      },
      include: {
        bookings: {
          where: { status: PropertyViewingBookingStatus.CONFIRMED },
          select: { userId: true },
        },
      },
      take: 50,
    });

    if (dueViewings.length === 0) {
      return 0;
    }

    let remindedCount = 0;

    for (const viewing of dueViewings) {
      await this.prisma.$transaction(async (tx) => {
        const claimed = await tx.propertyViewing.updateMany({
          where: { id: viewing.id, reminderSentAt: null },
          data: { reminderSentAt: new Date() },
        });
        if (claimed.count === 0) return;

        await tx.outboxEvent.create({
          data: {
            aggregateType: 'PropertyViewing',
            aggregateId: viewing.id,
            eventType: 'PUSH_NOTIFICATION',
            payload: {
              targetUserId: viewing.sellerId,
              title: 'تذكير بموعد المعاينة',
              body: `تبدأ معاينة "${viewing.title}" خلال أقل من ساعة (الساعة ${viewing.startTime}).`,
              dataPayload: {
                type: 'VIEWING_REMINDER',
                viewingId: viewing.id,
                propertyId: viewing.propertyId,
                targetRoute: `/real-estate/live-viewings/${viewing.id}`,
              },
            },
            status: 'PENDING',
          },
        });

        for (const booking of viewing.bookings) {
          await tx.outboxEvent.create({
            data: {
              aggregateType: 'PropertyViewing',
              aggregateId: viewing.id,
              eventType: 'PUSH_NOTIFICATION',
              payload: {
                targetUserId: booking.userId,
                title: 'تذكير بموعد المعاينة',
                body: `تبدأ معاينتك المحجوزة "${viewing.title}" قريباً الساعة ${viewing.startTime}.`,
                dataPayload: {
                  type: 'VIEWING_REMINDER',
                  viewingId: viewing.id,
                  propertyId: viewing.propertyId,
                  targetRoute: `/real-estate/live-viewings/${viewing.id}`,
                },
              },
              status: 'PENDING',
            },
          });
        }

        remindedCount += 1;
      });
    }

    if (remindedCount > 0) {
      this.logger.log(
        `Dispatched upcoming reminders for ${remindedCount} property viewing(s).`,
      );
    }

    return remindedCount;
  }
}
