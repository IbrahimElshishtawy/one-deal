import {
  Injectable,
  Logger,
  NotFoundException,
  Optional,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import * as crypto from 'crypto';
import { PrismaService } from '../../core/database/prisma.service';
import { RedisService } from '../../core/redis/redis.service';
import { GetNotificationsQueryDto } from './dto/get-notifications-query.dto';

export interface PushNotificationOptions {
  category?: string;
  priority?: string;
  sectionSlug?: string;
  actionUrl?: string;
  idempotencyKey?: string;
  campaignId?: string;
  targetDeviceId?: string;
}

export type FcmErrorCategory =
  | 'INVALID_TOKEN'
  | 'UNREGISTERED_DEVICE'
  | 'INVALID_PAYLOAD'
  | 'INVALID_CONFIG'
  | 'AUTH_FAILURE'
  | 'TEMPORARY_FAILURE'
  | 'UNKNOWN';

export interface FcmErrorClassification {
  category: FcmErrorCategory;
  shouldDeactivateToken: boolean;
  retryable: boolean;
}

const MANDATORY_TYPES = new Set([
  'SECURITY_ALERT',
  'NEW_DEVICE_LOGIN',
  'PASSWORD_CHANGED',
  'PAYMENT_SUCCEEDED',
  'PAYMENT_FAILED',
]);

@Injectable()
export class NotificationsService {
  private readonly logger = new Logger(NotificationsService.name);
  private readonly firebaseProjectId: string;
  private readonly firebaseClientEmail: string;
  private readonly firebasePrivateKey: string;
  private cachedAccessToken: string | null = null;
  private cachedAccessTokenExpiresAt = 0;

  constructor(
    private readonly configService: ConfigService,
    @Optional() private readonly prisma?: PrismaService,
    @Optional() private readonly redis?: RedisService,
  ) {
    this.firebaseProjectId = this.configService.get<string>(
      'FIREBASE_PROJECT_ID',
      '',
    );
    this.firebaseClientEmail = this.configService.get<string>(
      'FIREBASE_CLIENT_EMAIL',
      '',
    );
    this.firebasePrivateKey = this.configService
      .get<string>('FIREBASE_PRIVATE_KEY', '')
      .replace(/\\n/g, '\n');
  }

  private hasRealFcmCredentials(): boolean {
    return (
      !!this.firebaseProjectId &&
      !!this.firebaseClientEmail &&
      !!this.firebasePrivateKey &&
      !this.firebaseClientEmail.startsWith('placeholder') &&
      !this.firebasePrivateKey.startsWith('placeholder')
    );
  }

  private unreadCacheKey(userId: string): string {
    return `notif:unread:${userId}`;
  }

  private async invalidateUnreadCache(userId: string): Promise<void> {
    if (this.redis) {
      await this.redis.del(this.unreadCacheKey(userId)).catch(() => undefined);
    }
  }

  /**
   * Registers or updates an FCM device token in PostgreSQL `user_devices`.
   * Enforces single-user token ownership by deactivating any other user's binding to the same token.
   */
  async registerDeviceToken(
    userId: string,
    token: string,
    platform: 'ios' | 'android',
    appVersion?: string,
    meta?: { deviceId?: string; locale?: 'ar' | 'en' },
  ) {
    const now = new Date();
    if (this.prisma?.userDevice) {
      // Prevent cross-user notification leakage on shared devices
      if (typeof this.prisma.userDevice.updateMany === 'function') {
        await this.prisma.userDevice
          .updateMany({
            where: {
              fcmToken: token,
              userId: { not: userId },
              isActive: true,
            },
            data: {
              isActive: false,
              invalidatedAt: now,
            },
          })
          .catch(() => undefined);
      }

      await this.prisma.userDevice.upsert({
        where: {
          uq_user_device_token: {
            userId,
            fcmToken: token,
          },
        },
        update: {
          platform,
          appVersion: appVersion ?? null,
          deviceId: meta?.deviceId ?? undefined,
          locale: meta?.locale ?? undefined,
          isActive: true,
          failureCount: 0,
          invalidatedAt: null,
          lastSeenAt: now,
        },
        create: {
          userId,
          fcmToken: token,
          platform,
          appVersion: appVersion ?? null,
          deviceId: meta?.deviceId ?? null,
          locale: meta?.locale ?? 'ar',
          isActive: true,
          failureCount: 0,
          lastSeenAt: now,
        },
      });
    }

    this.logger.log(
      `📲 Registered device token for user ${userId} on platform ${platform}`,
    );
    return { success: true, message: 'Device token registered successfully' };
  }

  /**
   * Revokes/deactivates an FCM device token on user logout.
   */
  async unregisterDeviceToken(userId: string, token: string) {
    let revokedCount = 0;
    if (this.prisma?.userDevice?.updateMany) {
      const res = await this.prisma.userDevice.updateMany({
        where: { userId, fcmToken: token, isActive: true },
        data: { isActive: false, invalidatedAt: new Date() },
      });
      revokedCount = res.count;
    }

    return {
      success: true,
      revokedCount,
      message: 'Device token revoked successfully',
    };
  }

  /**
   * Checks whether a user's notification preferences allow in-app and/or push delivery.
   * Security and critical payment notifications are mandatory and cannot be disabled.
   */
  private async evaluatePreferences(
    userId: string,
    category: string,
    type: string,
  ): Promise<{ allowInApp: boolean; allowPush: boolean }> {
    const normalizedCategory = category.toUpperCase();
    const normalizedType = type.toUpperCase();

    if (
      normalizedCategory === 'SECURITY' ||
      MANDATORY_TYPES.has(normalizedType)
    ) {
      return { allowInApp: true, allowPush: true };
    }

    const pref = await (this.prisma as any)?.userNotificationPreference
      ?.findUnique?.({
        where: { userId },
      })
      .catch(() => null);

    if (!pref) {
      return { allowInApp: true, allowPush: true };
    }

    let categoryAllowed = true;
    if (normalizedCategory === 'MARKETING') {
      categoryAllowed = pref.promotionalNotifications !== false;
    } else if (normalizedCategory === 'CHAT') {
      categoryAllowed = pref.newMessage !== false;
    } else if (normalizedCategory === 'SUPPORT') {
      categoryAllowed = pref.supportUpdates !== false;
    } else if (normalizedCategory === 'SYSTEM') {
      categoryAllowed = pref.systemAnnouncements !== false;
    } else if (normalizedType.startsWith('ORDER')) {
      categoryAllowed = pref.ordersUpdates !== false;
    } else if (normalizedType.startsWith('OFFER')) {
      categoryAllowed = pref.offersUpdates !== false;
    } else if (normalizedType.startsWith('BUYER_REQUEST')) {
      categoryAllowed = pref.buyerRequestsUpdates !== false;
    }

    return {
      allowInApp: pref.inAppEnabled !== false && categoryAllowed,
      allowPush: pref.pushEnabled !== false && categoryAllowed,
    };
  }

  /**
   * Persists notification record (idempotently) and dispatches via FCM HTTP v1 API when configured.
   */
  async sendPushNotification(
    targetUserId: string,
    title: string,
    body: string,
    dataPayload: Record<string, string> = {},
    options?: PushNotificationOptions,
  ) {
    const type = dataPayload.type || 'GENERAL';
    const category = options?.category || dataPayload.category || 'SYSTEM';
    const priority = options?.priority || dataPayload.priority || 'NORMAL';
    const sectionSlug =
      options?.sectionSlug || dataPayload.sectionSlug || undefined;
    const actionUrl =
      options?.actionUrl || dataPayload.deepLink || dataPayload.actionUrl;
    const idempotencyKey =
      options?.idempotencyKey || dataPayload.idempotencyKey || undefined;

    const { allowInApp, allowPush } = await this.evaluatePreferences(
      targetUserId,
      category,
      type,
    );

    let notificationId: string | null = null;

    if (allowInApp && this.prisma?.notification) {
      try {
        if (
          idempotencyKey &&
          typeof (this.prisma.notification as any).upsert === 'function'
        ) {
          const row = await (this.prisma.notification as any).upsert({
            where: { idempotencyKey },
            update: {},
            create: {
              userId: targetUserId,
              campaignId: options?.campaignId ?? null,
              type,
              category,
              priority,
              sectionSlug: sectionSlug ?? null,
              title,
              body,
              actionUrl: actionUrl ?? null,
              payload: dataPayload as any,
              idempotencyKey,
            },
          });
          notificationId = row?.id ?? null;
        } else {
          const row = await this.prisma.notification.create({
            data: {
              userId: targetUserId,
              campaignId: options?.campaignId ?? null,
              type,
              category,
              priority,
              sectionSlug: sectionSlug ?? null,
              title,
              body,
              actionUrl: actionUrl ?? null,
              payload: dataPayload as any,
            },
          });
          notificationId = row?.id ?? null;
        }
        await this.invalidateUnreadCache(targetUserId);
      } catch (err: any) {
        this.logger.warn(
          `Failed to persist notification row: ${err?.message || err}`,
        );
      }
    }

    if (!allowPush) {
      return { success: true, sentCount: 0, skippedByPreference: true };
    }

    if (!this.hasRealFcmCredentials()) {
      this.logger.log(
        `🔔 [FCM Mock Dispatch] To User: ${targetUserId} | Title: "${title}" | Category: ${category}`,
      );
      return {
        success: true,
        notificationId,
        messageId: `fcm-mock-${Date.now()}`,
      };
    }

    const devices = this.prisma?.userDevice
      ? await this.prisma.userDevice.findMany({
          where: {
            userId: targetUserId,
            isActive: true,
            ...(options?.targetDeviceId ? { id: options.targetDeviceId } : {}),
          },
          select: { id: true, fcmToken: true, platform: true },
        })
      : [];

    if (devices.length === 0) {
      return { success: true, notificationId, sentCount: 0 };
    }

    // Deduplicate per-device delivery on retry after partial success
    let pendingDevices = devices;
    if (
      notificationId &&
      typeof (this.prisma as any)?.notificationDelivery?.findMany === 'function'
    ) {
      const alreadySent = await (this.prisma as any).notificationDelivery
        .findMany({
          where: {
            notificationId,
            channel: 'PUSH',
            status: 'SENT',
            deviceId: { in: devices.map((d) => d.id) },
          },
          select: { deviceId: true },
        })
        .catch(() => []);
      const sentSet = new Set(
        alreadySent
          .map((r: { deviceId?: string | null }) => r.deviceId)
          .filter(Boolean),
      );
      pendingDevices = devices.filter((d) => !sentSet.has(d.id));
      if (pendingDevices.length === 0) {
        return {
          success: true,
          notificationId,
          sentCount: 0,
          alreadyDelivered: true,
        };
      }
    }

    const accessToken = await this.mintGoogleAccessToken();
    const fcmEndpoint = `https://fcm.googleapis.com/v1/projects/${this.firebaseProjectId}/messages:send`;

    const results = await Promise.allSettled(
      pendingDevices.map(async (device) => {
        const res = await fetch(fcmEndpoint, {
          method: 'POST',
          signal: AbortSignal.timeout(5000),
          headers: {
            Authorization: `Bearer ${accessToken}`,
            'Content-Type': 'application/json',
          },
          body: JSON.stringify({
            message: {
              token: device.fcmToken,
              notification: { title, body },
              data: {
                ...dataPayload,
                ...(notificationId ? { notificationId } : {}),
                category,
                priority,
              },
            },
          }),
        });

        const rawJson = (await res.json().catch(() => ({}))) as Record<
          string,
          any
        >;

        if (!res.ok) {
          const fcmErrorCode =
            rawJson?.error?.details?.[0]?.errorCode ||
            rawJson?.error?.status ||
            `HTTP_${res.status}`;
          const fcmErrorMessage =
            rawJson?.error?.message || `FCM HTTP ${res.status}`;

          const classification = this.classifyFcmError(
            res.status,
            String(fcmErrorCode),
            String(fcmErrorMessage),
          );

          await this.recordDeliveryAttempt(notificationId, device.id, {
            status: 'FAILED',
            errorCode: `${classification.category}:${fcmErrorCode}`.slice(0, 64),
            errorMessage: String(fcmErrorMessage).slice(0, 500),
          });

          if (classification.shouldDeactivateToken) {
            await this.deactivateInvalidDevice(device.id);
          }

          throw new Error(`FCM ${fcmErrorCode}: ${fcmErrorMessage}`);
        }

        await this.recordDeliveryAttempt(notificationId, device.id, {
          status: 'SENT',
          providerMessageId:
            typeof rawJson?.name === 'string' ? rawJson.name : undefined,
        });

        return rawJson;
      }),
    );

    const sentCount = results.filter((r) => r.status === 'fulfilled').length;
    return { success: sentCount > 0, notificationId, sentCount };
  }

  /**
   * Classifies FCM HTTP v1 errors so ONLY confirmed invalid/unregistered tokens
   * are deactivated — never valid tokens on payload, config, auth, or transient errors.
   */
  classifyFcmError(
    httpStatus: number,
    errorCode?: string,
    errorMessage?: string,
  ): FcmErrorClassification {
    const code = String(errorCode || '').toUpperCase();
    const msg = String(errorMessage || '').toLowerCase();

    if (
      code === 'UNREGISTERED' ||
      code === 'REGISTRATION_TOKEN_NOT_REGISTERED' ||
      httpStatus === 404 ||
      httpStatus === 410
    ) {
      return {
        category: 'UNREGISTERED_DEVICE',
        shouldDeactivateToken: true,
        retryable: false,
      };
    }

    if (
      code === 'INVALID_ARGUMENT' &&
      (msg.includes('registration token') ||
        msg.includes('not a valid fcm') ||
        msg.includes('invalid token'))
    ) {
      return {
        category: 'INVALID_TOKEN',
        shouldDeactivateToken: true,
        retryable: false,
      };
    }

    if (code === 'INVALID_ARGUMENT' || httpStatus === 400) {
      return {
        category: 'INVALID_PAYLOAD',
        shouldDeactivateToken: false,
        retryable: false,
      };
    }

    if (
      code === 'SENDER_ID_MISMATCH' ||
      code === 'THIRD_PARTY_AUTH_ERROR' ||
      code === 'PROJECT_NOT_FOUND'
    ) {
      return {
        category: 'INVALID_CONFIG',
        shouldDeactivateToken: false,
        retryable: false,
      };
    }

    if (
      httpStatus === 401 ||
      httpStatus === 403 ||
      code === 'UNAUTHENTICATED' ||
      code === 'PERMISSION_DENIED'
    ) {
      return {
        category: 'AUTH_FAILURE',
        shouldDeactivateToken: false,
        retryable: false,
      };
    }

    if (
      httpStatus === 429 ||
      httpStatus >= 500 ||
      code === 'QUOTA_EXCEEDED' ||
      code === 'UNAVAILABLE' ||
      code === 'INTERNAL'
    ) {
      return {
        category: 'TEMPORARY_FAILURE',
        shouldDeactivateToken: false,
        retryable: true,
      };
    }

    return {
      category: 'UNKNOWN',
      shouldDeactivateToken: false,
      retryable: true,
    };
  }

  private async deactivateInvalidDevice(deviceId: string): Promise<void> {
    if (!this.prisma?.userDevice?.update) return;
    await this.prisma.userDevice
      .update({
        where: { id: deviceId },
        data: {
          isActive: false,
          invalidatedAt: new Date(),
          failureCount: { increment: 1 },
        },
      })
      .catch(() => undefined);
  }

  private async recordDeliveryAttempt(
    notificationId: string | null,
    deviceId: string | null,
    result: {
      status: 'SENT' | 'FAILED';
      providerMessageId?: string;
      errorCode?: string;
      errorMessage?: string;
    },
  ): Promise<void> {
    if (!notificationId || !(this.prisma as any)?.notificationDelivery?.create) {
      return;
    }
    await (this.prisma as any).notificationDelivery
      .create({
        data: {
          notificationId,
          deviceId,
          channel: 'PUSH',
          status: result.status,
          providerMessageId: result.providerMessageId ?? null,
          errorCode: result.errorCode ?? null,
          errorMessage: result.errorMessage ?? null,
          attemptCount: 1,
          sentAt: result.status === 'SENT' ? new Date() : null,
        },
      })
      .catch(() => undefined);
  }

  /**
   * Returns fast cached unread notification count for a user.
   */
  async getUnreadCount(userId: string): Promise<number> {
    if (!this.prisma?.notification) {
      return 0;
    }

    const compute = () =>
      this.prisma!.notification.count({
        where: { userId, isRead: false, deletedAt: null },
      });

    if (this.redis) {
      return this.redis.getOrSet(this.unreadCacheKey(userId), 300, compute);
    }

    return compute();
  }

  private decodeCursor(cursor?: string): { createdAt: Date; id: string } | null {
    if (!cursor) return null;
    try {
      const decoded = Buffer.from(cursor, 'base64url').toString('utf8');
      const [iso, id] = decoded.split('|');
      if (!iso || !id) return null;
      const createdAt = new Date(iso);
      if (Number.isNaN(createdAt.getTime())) return null;
      return { createdAt, id };
    } catch {
      return null;
    }
  }

  private encodeCursor(createdAt: Date, id: string): string {
    return Buffer.from(`${createdAt.toISOString()}|${id}`, 'utf8').toString(
      'base64url',
    );
  }

  /**
   * Lists paginated notifications for the authenticated user.
   * Supports both keyset cursor pagination (scalable to millions of rows) and legacy page/limit.
   */
  async getUserNotifications(userId: string, query: GetNotificationsQueryDto) {
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;
    const skip = (page - 1) * limit;

    if (!this.prisma?.notification) {
      return {
        items: [],
        unreadCount: 0,
        nextCursor: null,
        meta: { total: 0, page, limit, totalPages: 0 },
      };
    }

    const baseWhere: Record<string, any> = {
      userId,
      deletedAt: null,
      ...(query.unread === true
        ? { isRead: false }
        : query.unread === false
          ? { isRead: true }
          : {}),
      ...(query.category ? { category: query.category } : {}),
      ...(query.sectionSlug ? { sectionSlug: query.sectionSlug } : {}),
    };

    const parsedCursor = this.decodeCursor(query.cursor);
    if (parsedCursor) {
      const cursorWhere = {
        ...baseWhere,
        deletedAt: null,
        OR: [
          { createdAt: { lt: parsedCursor.createdAt } },
          {
            createdAt: parsedCursor.createdAt,
            id: { lt: parsedCursor.id },
          },
        ],
      };

      const [unreadCount, rows] = await Promise.all([
        this.getUnreadCount(userId),
        this.prisma.notification.findMany({
          where: cursorWhere,
          orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
          take: limit + 1,
        }),
      ]);

      const hasMore = rows.length > limit;
      const items = hasMore ? rows.slice(0, limit) : rows;
      const lastItem = items[items.length - 1];
      const nextCursor =
        hasMore && lastItem?.createdAt && lastItem?.id
          ? this.encodeCursor(new Date(lastItem.createdAt), lastItem.id)
          : null;

      return {
        items,
        unreadCount,
        nextCursor,
        meta: {
          page,
          limit,
          hasMore,
        },
      };
    }

    const [total, unreadCount, items] = await Promise.all([
      this.prisma.notification.count({ where: baseWhere }),
      this.getUnreadCount(userId),
      this.prisma.notification.findMany({
        where: baseWhere,
        orderBy: { createdAt: 'desc' },
        skip,
        take: limit,
      }),
    ]);

    const lastItem = items[items.length - 1];
    const hasMore = skip + items.length < total;
    const nextCursor =
      hasMore && lastItem?.createdAt && lastItem?.id
        ? this.encodeCursor(new Date(lastItem.createdAt), lastItem.id)
        : null;

    return {
      items,
      unreadCount,
      nextCursor,
      meta: {
        total,
        page,
        limit,
        totalPages: Math.ceil(total / limit),
      },
    };
  }

  /**
   * Marks a single notification owned by the current user as read.
   */
  async markAsRead(userId: string, notificationId: string) {
    if (!this.prisma?.notification) {
      throw new NotFoundException('Notification not found');
    }

    const notification = await this.prisma.notification.findFirst({
      where: { id: notificationId, userId, deletedAt: null },
    });

    if (!notification) {
      throw new NotFoundException('Notification not found');
    }

    if (notification.isRead) {
      return notification;
    }

    const updated = await this.prisma.notification.update({
      where: { id: notification.id },
      data: { isRead: true, readAt: new Date() },
    });

    await this.invalidateUnreadCache(userId);
    return updated;
  }

  /**
   * Marks all unread notifications belonging to the current user as read.
   */
  async markAllAsRead(userId: string) {
    if (!this.prisma?.notification) {
      return { success: true, updatedCount: 0 };
    }

    const result = await this.prisma.notification.updateMany({
      where: { userId, isRead: false, deletedAt: null },
      data: { isRead: true, readAt: new Date() },
    });

    await this.invalidateUnreadCache(userId);
    return {
      success: true,
      updatedCount: result.count,
    };
  }

  /**
   * Soft-deletes a notification owned by the current user.
   */
  async softDeleteNotification(userId: string, notificationId: string) {
    if (!this.prisma?.notification) {
      throw new NotFoundException('Notification not found');
    }

    const notification = await this.prisma.notification.findFirst({
      where: { id: notificationId, userId, deletedAt: null },
    });

    if (!notification) {
      throw new NotFoundException('Notification not found');
    }

    await this.prisma.notification.update({
      where: { id: notification.id },
      data: { deletedAt: new Date() },
    });

    await this.invalidateUnreadCache(userId);
    return { success: true, id: notification.id };
  }

  /**
   * Generates and caches a short-lived Google OAuth2 access token from Service Account credentials for FCM HTTP v1.
   */
  private async mintGoogleAccessToken(): Promise<string> {
    if (
      this.cachedAccessToken &&
      Date.now() < this.cachedAccessTokenExpiresAt - 60_000
    ) {
      return this.cachedAccessToken;
    }

    const now = Math.floor(Date.now() / 1000);
    const header = Buffer.from(
      JSON.stringify({ alg: 'RS256', typ: 'JWT' }),
    ).toString('base64url');
    const claimSet = Buffer.from(
      JSON.stringify({
        iss: this.firebaseClientEmail,
        scope: 'https://www.googleapis.com/auth/firebase.messaging',
        aud: 'https://oauth2.googleapis.com/token',
        iat: now,
        exp: now + 3600,
      }),
    ).toString('base64url');

    const unsigned = `${header}.${claimSet}`;
    const signature = crypto
      .createSign('RSA-SHA256')
      .update(unsigned)
      .sign(this.firebasePrivateKey, 'base64url');

    const assertion = `${unsigned}.${signature}`;
    const tokenRes = await fetch('https://oauth2.googleapis.com/token', {
      method: 'POST',
      signal: AbortSignal.timeout(5000),
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams({
        grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
        assertion,
      }),
    });

    const tokenJson = (await tokenRes.json()) as {
      access_token?: string;
      expires_in?: number;
    };
    if (!tokenRes.ok || !tokenJson.access_token) {
      throw new Error('Failed to mint Google OAuth2 token for FCM');
    }

    const ttlMs =
      typeof tokenJson.expires_in === 'number' && tokenJson.expires_in > 120
        ? tokenJson.expires_in * 1000
        : 50 * 60 * 1000;
    this.cachedAccessToken = tokenJson.access_token;
    this.cachedAccessTokenExpiresAt = Date.now() + ttlMs;
    return tokenJson.access_token;
  }
}
