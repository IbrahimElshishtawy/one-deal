import { ConfigService } from '@nestjs/config';
import { NotificationsService } from './notifications.service';
import { OutboxPublisherProcessor } from '../../workers/outbox-publisher.processor';
import { WorkerService } from '../../workers/worker.service';

describe('Phase 2.2: Notification Reliability & Hardening', () => {
  const mockConfig = {
    get: jest.fn((_k: string, def?: string) => def ?? ''),
  } as unknown as ConfigService;

  describe('FCM Error Classification', () => {
    const service = new NotificationsService(mockConfig);

    it('deactivates token ONLY for UNREGISTERED / 404 / 410 and invalid registration tokens', () => {
      expect(service.classifyFcmError(404, 'UNREGISTERED', 'Not found')).toEqual({
        category: 'UNREGISTERED_DEVICE',
        shouldDeactivateToken: true,
        retryable: false,
      });

      expect(service.classifyFcmError(410, 'HTTP_410', 'Gone')).toEqual({
        category: 'UNREGISTERED_DEVICE',
        shouldDeactivateToken: true,
        retryable: false,
      });

      expect(
        service.classifyFcmError(
          400,
          'INVALID_ARGUMENT',
          'The registration token is not a valid FCM registration token',
        ),
      ).toEqual({
        category: 'INVALID_TOKEN',
        shouldDeactivateToken: true,
        retryable: false,
      });
    });

    it('NEVER deactivates valid tokens on malformed payload, config, auth, or temporary failures', () => {
      expect(
        service.classifyFcmError(
          400,
          'INVALID_ARGUMENT',
          'Invalid JSON payload received: unknown field',
        ),
      ).toEqual({
        category: 'INVALID_PAYLOAD',
        shouldDeactivateToken: false,
        retryable: false,
      });

      expect(
        service.classifyFcmError(403, 'SENDER_ID_MISMATCH', 'Sender mismatch'),
      ).toEqual({
        category: 'INVALID_CONFIG',
        shouldDeactivateToken: false,
        retryable: false,
      });

      expect(
        service.classifyFcmError(401, 'UNAUTHENTICATED', 'Invalid OAuth token'),
      ).toEqual({
        category: 'AUTH_FAILURE',
        shouldDeactivateToken: false,
        retryable: false,
      });

      expect(
        service.classifyFcmError(503, 'UNAVAILABLE', 'Service unavailable'),
      ).toEqual({
        category: 'TEMPORARY_FAILURE',
        shouldDeactivateToken: false,
        retryable: true,
      });

      expect(
        service.classifyFcmError(429, 'QUOTA_EXCEEDED', 'Rate limit exceeded'),
      ).toEqual({
        category: 'TEMPORARY_FAILURE',
        shouldDeactivateToken: false,
        retryable: true,
      });
    });
  });

  describe('Notification Preferences Matrix', () => {
    const mockPrisma: any = {
      notification: { upsert: jest.fn(), create: jest.fn() },
      userDevice: { findMany: jest.fn() },
      userNotificationPreference: { findUnique: jest.fn() },
    };
    const service = new NotificationsService(mockConfig, mockPrisma);

    beforeEach(() => jest.clearAllMocks());

    it('preserves In-App history when user disables Push notifications', async () => {
      mockPrisma.userNotificationPreference.findUnique.mockResolvedValue({
        inAppEnabled: true,
        pushEnabled: false,
        ordersUpdates: true,
      });
      mockPrisma.notification.upsert.mockResolvedValue({ id: 'notif-inapp-1' });

      const res = await service.sendPushNotification(
        'user-1',
        'Order Confirmed',
        'Your order #123 is confirmed',
        { type: 'ORDER_CONFIRMED' },
        { category: 'TRANSACTIONAL', idempotencyKey: 'order:123' },
      );

      expect(mockPrisma.notification.upsert).toHaveBeenCalledTimes(1);
      expect((res as any).skippedByPreference).toBe(true);
      expect(mockPrisma.userDevice.findMany).not.toHaveBeenCalled();
    });

    it('marketing opt-out does NOT suppress transactional notifications', async () => {
      mockPrisma.userNotificationPreference.findUnique.mockResolvedValue({
        inAppEnabled: true,
        pushEnabled: true,
        promotionalNotifications: false,
        ordersUpdates: true,
      });
      mockPrisma.notification.upsert.mockResolvedValue({ id: 'notif-tx-1' });

      const mkt = await service.sendPushNotification(
        'user-1',
        'Promo',
        'Sale',
        { type: 'CAMPAIGN' },
        { category: 'MARKETING', idempotencyKey: 'camp:9' },
      );
      expect((mkt as any).skippedByPreference).toBe(true);

      const tx = await service.sendPushNotification(
        'user-1',
        'Order Shipped',
        'On the way',
        { type: 'ORDER_SHIPPED' },
        { category: 'TRANSACTIONAL', idempotencyKey: 'order:ship:1' },
      );
      expect(tx.success).toBe(true);
      expect(mockPrisma.notification.upsert).toHaveBeenCalledTimes(1);
    });
  });

  describe('Outbox -> BullMQ Strict Handoff & Redis Outage Preservation', () => {
    it('preserves pending Outbox events when BullMQ/Redis is unavailable (no silent direct fallback)', async () => {
      const mockPrisma: any = {
        outboxEvent: {
          updateMany: jest
            .fn()
            .mockResolvedValueOnce({ count: 0 }) // stale recovery
            .mockResolvedValueOnce({ count: 1 }), // atomic claim
          findMany: jest.fn().mockResolvedValue([
            {
              id: 'evt-redis-down',
              eventType: 'PUSH_NOTIFICATION',
              payload: {
                targetUserId: 'user-1',
                title: 'Security Alert',
                body: 'New login',
                category: 'SECURITY',
                priority: 'CRITICAL',
              },
              retryCount: 0,
              maxRetries: 5,
            },
          ]),
          update: jest.fn().mockResolvedValue({}),
        },
      };

      const mockNotifProcessor: any = {
        processNotificationJob: jest.fn(),
      };

      // WorkerService with no connected BullMQ queues (simulating Redis outage)
      const workerService = new WorkerService(
        {} as any,
        {} as any,
        {} as any,
        mockNotifProcessor,
      );

      const outbox = new OutboxPublisherProcessor(
        mockPrisma,
        mockNotifProcessor,
        undefined,
        workerService,
      );

      const result = await outbox.publishPendingEvents(10);

      expect(result.publishedCount).toBe(0);
      expect(result.failedCount).toBe(1);
      // MUST NOT bypass BullMQ into direct dispatch
      expect(mockNotifProcessor.processNotificationJob).not.toHaveBeenCalled();
      // MUST preserve event as PENDING with exponential backoff
      expect(mockPrisma.outboxEvent.update).toHaveBeenCalledWith(
        expect.objectContaining({
          where: { id: 'evt-redis-down' },
          data: expect.objectContaining({
            status: 'PENDING',
            retryCount: 1,
            nextRetryAt: expect.any(Date),
          }),
        }),
      );
    });
  });
});
