import { Test, TestingModule } from '@nestjs/testing';
import { ConfigService } from '@nestjs/config';
import { NotFoundException } from '@nestjs/common';
import { NotificationsService } from './notifications.service';
import { PrismaService } from '../../core/database/prisma.service';

describe('NotificationsService (Inbox & Read State)', () => {
  let service: NotificationsService;

  const mockPrisma = {
    notification: {
      count: jest.fn(),
      findMany: jest.fn(),
      findFirst: jest.fn(),
      update: jest.fn(),
      updateMany: jest.fn(),
      create: jest.fn(),
      upsert: jest.fn(),
    },
    userDevice: {
      upsert: jest.fn(),
      findMany: jest.fn(),
      updateMany: jest.fn(),
    },
    userNotificationPreference: {
      findUnique: jest.fn(),
    },
    notificationDelivery: {
      findMany: jest.fn(),
      create: jest.fn(),
    },
  };

  const mockConfig = {
    get: jest.fn((_k: string, def?: string) => def ?? ''),
  };

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      providers: [
        NotificationsService,
        { provide: ConfigService, useValue: mockConfig },
        { provide: PrismaService, useValue: mockPrisma },
      ],
    }).compile();

    service = module.get<NotificationsService>(NotificationsService);
    jest.clearAllMocks();
  });

  it('should list paginated notifications with unread filter and unreadCount', async () => {
    mockPrisma.notification.count
      .mockResolvedValueOnce(1)
      .mockResolvedValueOnce(3);
    mockPrisma.notification.findMany.mockResolvedValue([
      { id: 'n-1', userId: 'user-1', isRead: false, title: 'New message' },
    ]);

    const res = await service.getUserNotifications('user-1', {
      page: 1,
      limit: 10,
      unread: true,
    });

    expect(res.items).toHaveLength(1);
    expect(res.unreadCount).toBe(3);
    expect(res.meta.total).toBe(1);
    expect(mockPrisma.notification.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { userId: 'user-1', deletedAt: null, isRead: false },
        skip: 0,
        take: 10,
      }),
    );
  });

  it('should mark own notification as read and reject access to another user notification', async () => {
    mockPrisma.notification.findFirst.mockResolvedValueOnce({
      id: 'n-1',
      userId: 'user-1',
      isRead: false,
    });
    mockPrisma.notification.update.mockResolvedValueOnce({
      id: 'n-1',
      userId: 'user-1',
      isRead: true,
    });

    const updated = await service.markAsRead('user-1', 'n-1');
    expect(updated.isRead).toBe(true);
    expect(mockPrisma.notification.findFirst).toHaveBeenCalledWith({
      where: { id: 'n-1', userId: 'user-1', deletedAt: null },
    });

    mockPrisma.notification.findFirst.mockResolvedValueOnce(null);
    await expect(service.markAsRead('user-2', 'n-1')).rejects.toThrow(
      NotFoundException,
    );
  });

  it('should mark all unread notifications as read for user', async () => {
    mockPrisma.notification.updateMany.mockResolvedValue({ count: 4 });

    const res = await service.markAllAsRead('user-1');
    expect(res).toEqual({ success: true, updatedCount: 4 });
    expect(mockPrisma.notification.updateMany).toHaveBeenCalledWith({
      where: { userId: 'user-1', isRead: false, deletedAt: null },
      data: { isRead: true, readAt: expect.any(Date) },
    });
  });

  it('should transfer device token ownership on register and revoke on unregister', async () => {
    mockPrisma.userDevice.updateMany.mockResolvedValue({ count: 1 });
    mockPrisma.userDevice.upsert.mockResolvedValue({ id: 'dev-1' });

    const reg = await service.registerDeviceToken('user-2', 'tok-abc', 'ios', '1.0.2', {
      deviceId: 'iphone-15',
      locale: 'ar',
    });
    expect(reg.success).toBe(true);
    expect(mockPrisma.userDevice.updateMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { fcmToken: 'tok-abc', userId: { not: 'user-2' }, isActive: true },
      }),
    );

    const unreg = await service.unregisterDeviceToken('user-2', 'tok-abc');
    expect(unreg).toEqual({
      success: true,
      revokedCount: 1,
      message: 'Device token revoked successfully',
    });
  });

  it('should soft-delete own notification', async () => {
    mockPrisma.notification.findFirst.mockResolvedValueOnce({
      id: 'n-1',
      userId: 'user-1',
      deletedAt: null,
    });
    mockPrisma.notification.update.mockResolvedValueOnce({ id: 'n-1' });

    const res = await service.softDeleteNotification('user-1', 'n-1');
    expect(res).toEqual({ success: true, id: 'n-1' });
    expect(mockPrisma.notification.update).toHaveBeenCalledWith({
      where: { id: 'n-1' },
      data: { deletedAt: expect.any(Date) },
    });
  });

  it('should respect marketing opt-out but NEVER disable security or payment notifications', async () => {
    mockPrisma.userNotificationPreference.findUnique.mockResolvedValue({
      inAppEnabled: true,
      pushEnabled: true,
      promotionalNotifications: false,
      securityAlerts: false,
      paymentsUpdates: false,
    });
    mockPrisma.notification.upsert.mockResolvedValue({ id: 'n-sec' });

    // Marketing should be skipped
    const mktRes = await service.sendPushNotification(
      'user-1',
      'Promo',
      '50% off',
      { type: 'CAMPAIGN' },
      { category: 'MARKETING', idempotencyKey: 'camp:1:user-1' },
    );
    expect((mktRes as any).skippedByPreference).toBe(true);
    expect(mockPrisma.notification.upsert).not.toHaveBeenCalled();

    // Security MUST NOT be skipped
    const secRes = await service.sendPushNotification(
      'user-1',
      'New login',
      'New device detected',
      { type: 'NEW_DEVICE_LOGIN' },
      { category: 'SECURITY', priority: 'CRITICAL', idempotencyKey: 'sec:1' },
    );
    expect(secRes.success).toBe(true);
    expect(mockPrisma.notification.upsert).toHaveBeenCalledWith(
      expect.objectContaining({ where: { idempotencyKey: 'sec:1' } }),
    );

    // Payment MUST NOT be skipped
    const payRes = await service.sendPushNotification(
      'user-1',
      'Payment confirmed',
      'Your payment succeeded',
      { type: 'PAYMENT_SUCCEEDED' },
      { category: 'TRANSACTIONAL', priority: 'CRITICAL', idempotencyKey: 'pay:1' },
    );
    expect(payRes.success).toBe(true);
  });
});
