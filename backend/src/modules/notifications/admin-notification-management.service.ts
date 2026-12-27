import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../../core/database/prisma.service';
import { NotificationsService } from './notifications.service';

export interface CreateNotificationTemplateInput {
  key: string;
  type: string;
  category?: string;
  priority?: string;
  sectionSlug?: string;
  titleAr: string;
  titleEn: string;
  bodyAr: string;
  bodyEn: string;
  defaultActionUrl?: string;
  isMandatorySystem?: boolean;
  isActive?: boolean;
}

export interface UpdateNotificationTemplateInput {
  titleAr?: string;
  titleEn?: string;
  bodyAr?: string;
  bodyEn?: string;
  category?: string;
  priority?: string;
  sectionSlug?: string | null;
  defaultActionUrl?: string | null;
  isMandatorySystem?: boolean;
  isActive?: boolean;
}

@Injectable()
export class AdminNotificationManagementService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly notificationsService: NotificationsService,
  ) {}

  private async writeAudit(
    staffId: string,
    action: string,
    targetEntity: string,
    targetId: string,
    diffPayload?: Record<string, any>,
  ) {
    await this.prisma.auditLog
      .create({
        data: {
          actorType: 'staff',
          actorId: staffId,
          action,
          targetEntity,
          targetId,
          diffPayload: diffPayload ?? {},
        },
      })
      .catch(() => undefined);
  }

  async listTemplates(category?: string, isActive?: boolean) {
    const where: Record<string, any> = {};
    if (category) where.category = category;
    if (typeof isActive === 'boolean') where.isActive = isActive;

    const items = await this.prisma.notificationTemplate.findMany({
      where,
      orderBy: [{ category: 'asc' }, { key: 'asc' }],
    });
    return { items, total: items.length };
  }

  async createTemplate(input: CreateNotificationTemplateInput, staffId: string) {
    if (!input.key?.trim() || !input.titleAr?.trim() || !input.titleEn?.trim()) {
      throw new BadRequestException('key, titleAr, and titleEn are required');
    }

    const created = await this.prisma.notificationTemplate.create({
      data: {
        key: input.key.trim(),
        type: input.type?.trim() || 'GENERAL',
        category: input.category || 'SYSTEM',
        priority: input.priority || 'NORMAL',
        sectionSlug: input.sectionSlug ?? null,
        titleAr: input.titleAr.trim(),
        titleEn: input.titleEn.trim(),
        bodyAr: input.bodyAr,
        bodyEn: input.bodyEn,
        defaultActionUrl: input.defaultActionUrl ?? null,
        isMandatorySystem: input.isMandatorySystem ?? false,
        isActive: input.isActive ?? true,
        updatedByStaffId: staffId,
      },
    });

    await this.writeAudit(
      staffId,
      'notification_template.created',
      'notification_template',
      created.id,
      { key: created.key, category: created.category },
    );

    return created;
  }

  async updateTemplate(
    id: string,
    input: UpdateNotificationTemplateInput,
    staffId: string,
  ) {
    const existing = await this.prisma.notificationTemplate.findUnique({
      where: { id },
    });
    if (!existing) {
      throw new NotFoundException('Notification template not found');
    }

    const updated = await this.prisma.notificationTemplate.update({
      where: { id },
      data: {
        ...(input.titleAr !== undefined ? { titleAr: input.titleAr } : {}),
        ...(input.titleEn !== undefined ? { titleEn: input.titleEn } : {}),
        ...(input.bodyAr !== undefined ? { bodyAr: input.bodyAr } : {}),
        ...(input.bodyEn !== undefined ? { bodyEn: input.bodyEn } : {}),
        ...(input.category !== undefined ? { category: input.category } : {}),
        ...(input.priority !== undefined ? { priority: input.priority } : {}),
        ...(input.sectionSlug !== undefined
          ? { sectionSlug: input.sectionSlug }
          : {}),
        ...(input.defaultActionUrl !== undefined
          ? { defaultActionUrl: input.defaultActionUrl }
          : {}),
        ...(input.isMandatorySystem !== undefined
          ? { isMandatorySystem: input.isMandatorySystem }
          : {}),
        ...(input.isActive !== undefined ? { isActive: input.isActive } : {}),
        version: { increment: 1 },
        updatedByStaffId: staffId,
      },
    });

    await this.writeAudit(
      staffId,
      'notification_template.updated',
      'notification_template',
      updated.id,
      { key: updated.key, version: updated.version },
    );

    return updated;
  }

  async listDeliveries(query: {
    page?: number;
    limit?: number;
    status?: string;
    errorCode?: string;
  }) {
    const page = Math.max(1, Number(query.page) || 1);
    const limit = Math.min(100, Math.max(1, Number(query.limit) || 20));
    const skip = (page - 1) * limit;

    const where: Record<string, any> = {};
    if (query.status) where.status = query.status;
    if (query.errorCode) where.errorCode = query.errorCode;

    const [total, items] = await Promise.all([
      this.prisma.notificationDelivery.count({ where }),
      this.prisma.notificationDelivery.findMany({
        where,
        orderBy: { createdAt: 'desc' },
        skip,
        take: limit,
        include: {
          notification: {
            select: {
              id: true,
              userId: true,
              type: true,
              category: true,
              title: true,
            },
          },
          device: {
            select: {
              id: true,
              platform: true,
              isActive: true,
            },
          },
        },
      }),
    ]);

    return {
      items,
      meta: { total, page, limit, totalPages: Math.ceil(total / limit) },
    };
  }

  async retryDelivery(deliveryId: string, staffId: string) {
    const delivery = await this.prisma.notificationDelivery.findUnique({
      where: { id: deliveryId },
      include: { notification: true },
    });

    if (!delivery || !delivery.notification) {
      throw new NotFoundException('Notification delivery not found');
    }

    if (delivery.status === 'SENT' || delivery.status === 'DELIVERED') {
      throw new BadRequestException(
        'Cannot retry a notification delivery that was already sent',
      );
    }

    const notif = delivery.notification;
    const res = await this.notificationsService.sendPushNotification(
      notif.userId,
      notif.title,
      notif.body,
      (notif.payload as Record<string, string>) || {},
      {
        category: notif.category,
        priority: notif.priority,
        sectionSlug: notif.sectionSlug ?? undefined,
        actionUrl: notif.actionUrl ?? undefined,
        idempotencyKey: notif.idempotencyKey ?? undefined,
        targetDeviceId: delivery.deviceId ?? undefined,
      },
    );

    const updated = await this.prisma.notificationDelivery.update({
      where: { id: deliveryId },
      data: {
        attemptCount: { increment: 1 },
        status: res.success ? 'SENT' : 'FAILED',
        sentAt: res.success ? new Date() : delivery.sentAt,
        errorCode: res.success ? null : delivery.errorCode,
        errorMessage: res.success ? null : delivery.errorMessage,
      },
    });

    await this.writeAudit(
      staffId,
      'notification_delivery.retried',
      'notification_delivery',
      deliveryId,
      { success: res.success, attemptCount: updated.attemptCount },
    );

    return { success: res.success, delivery: updated };
  }

  async getMetrics() {
    const [activeDevices, totalSent, totalFailed, activeTemplates] =
      await Promise.all([
        this.prisma.userDevice.count({ where: { isActive: true } }),
        this.prisma.notificationDelivery.count({ where: { status: 'SENT' } }),
        this.prisma.notificationDelivery.count({ where: { status: 'FAILED' } }),
        this.prisma.notificationTemplate.count({ where: { isActive: true } }),
      ]);

    return {
      activeDevices,
      deliveries: {
        sent: totalSent,
        failed: totalFailed,
      },
      activeTemplates,
    };
  }
}
