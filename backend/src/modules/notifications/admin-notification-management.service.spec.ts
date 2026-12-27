import { BadRequestException, NotFoundException } from '@nestjs/common';
import { AdminNotificationManagementService } from './admin-notification-management.service';
import { INITIAL_ADMIN_ROLES } from '../admin-auth/constants/admin-permissions.constant';

describe('AdminNotificationManagementService & RBAC', () => {
  const mockPrisma: any = {
    notificationTemplate: {
      findMany: jest.fn(),
      findUnique: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
      count: jest.fn(),
    },
    notificationDelivery: {
      count: jest.fn(),
      findMany: jest.fn(),
      findUnique: jest.fn(),
      update: jest.fn(),
    },
    userDevice: {
      count: jest.fn(),
    },
    auditLog: {
      create: jest.fn().mockResolvedValue({ id: 'audit-1' }),
    },
  };

  const mockNotificationsService: any = {
    sendPushNotification: jest.fn(),
  };

  let service: AdminNotificationManagementService;

  beforeEach(() => {
    jest.clearAllMocks();
    service = new AdminNotificationManagementService(
      mockPrisma,
      mockNotificationsService,
    );
  });

  it('grants notifications.templates.manage and notifications.deliveries.retry ONLY to super_admin by default', () => {
    const superAdmin = INITIAL_ADMIN_ROLES.find((r) => r.name === 'super_admin');
    expect(superAdmin?.permissions).toContain('notifications.templates.manage');
    expect(superAdmin?.permissions).toContain('notifications.deliveries.retry');

    const nonSuperRoles = INITIAL_ADMIN_ROLES.filter(
      (r) => r.name !== 'super_admin',
    );
    for (const role of nonSuperRoles) {
      expect(role.permissions).not.toContain('notifications.templates.manage');
      expect(role.permissions).not.toContain('notifications.deliveries.retry');
    }
  });

  it('creates template and records an AuditLog entry', async () => {
    mockPrisma.notificationTemplate.create.mockResolvedValue({
      id: 'tpl-1',
      key: 'order.created',
      category: 'TRANSACTIONAL',
    });

    const res = await service.createTemplate(
      {
        key: 'order.created',
        type: 'ORDER_CREATED',
        category: 'TRANSACTIONAL',
        titleAr: 'طلب جديد',
        titleEn: 'New Order',
        bodyAr: 'لديك طلب جديد',
        bodyEn: 'You have a new order',
      },
      'staff-1',
    );

    expect(res.id).toBe('tpl-1');
    expect(mockPrisma.auditLog.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          actorType: 'staff',
          actorId: 'staff-1',
          action: 'notification_template.created',
          targetEntity: 'notification_template',
          targetId: 'tpl-1',
        }),
      }),
    );
  });

  it('rejects retrying an already SENT delivery and targets only failed deviceId on retry', async () => {
    mockPrisma.notificationDelivery.findUnique.mockResolvedValueOnce(null);
    await expect(service.retryDelivery('del-missing', 'staff-1')).rejects.toThrow(
      NotFoundException,
    );

    mockPrisma.notificationDelivery.findUnique.mockResolvedValueOnce({
      id: 'del-sent',
      status: 'SENT',
      notification: { id: 'n-1' },
    });
    await expect(service.retryDelivery('del-sent', 'staff-1')).rejects.toThrow(
      BadRequestException,
    );

    mockPrisma.notificationDelivery.findUnique.mockResolvedValueOnce({
      id: 'del-fail',
      status: 'FAILED',
      deviceId: 'dev-99',
      notification: {
        id: 'n-1',
        userId: 'user-1',
        title: 'Test',
        body: 'Body',
        category: 'TRANSACTIONAL',
        priority: 'HIGH',
        payload: {},
        idempotencyKey: 'key-1',
      },
    });
    mockNotificationsService.sendPushNotification.mockResolvedValueOnce({
      success: true,
    });
    mockPrisma.notificationDelivery.update.mockResolvedValueOnce({
      id: 'del-fail',
      status: 'SENT',
      attemptCount: 2,
    });

    const retryRes = await service.retryDelivery('del-fail', 'staff-1');
    expect(retryRes.success).toBe(true);
    expect(mockNotificationsService.sendPushNotification).toHaveBeenCalledWith(
      'user-1',
      'Test',
      'Body',
      {},
      expect.objectContaining({
        targetDeviceId: 'dev-99',
        idempotencyKey: 'key-1',
      }),
    );
    expect(mockPrisma.auditLog.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          action: 'notification_delivery.retried',
          targetId: 'del-fail',
        }),
      }),
    );
  });
});
