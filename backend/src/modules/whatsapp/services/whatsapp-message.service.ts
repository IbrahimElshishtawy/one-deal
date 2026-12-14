import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import * as crypto from 'crypto';
import { PrismaService } from '../../../core/database/prisma.service';
import { PhoneNormalizationService } from '../../../core/identity/phone-normalization.service';
import { SecurityAuditService } from '../../../core/security/security-audit.service';
import {
  CreateWhatsAppCampaignDto,
  ListWhatsAppMessagesQueryDto,
  PreviewWhatsAppCampaignDto,
  SearchWhatsAppCustomersQueryDto,
  SendWhatsAppMessageDto,
} from '../dto/whatsapp.dto';
import { WhatsAppQueueProcessor } from '../processors/whatsapp-queue.processor';
import { WhatsAppConnectionService } from './whatsapp-connection.service';
import { WhatsAppTemplateService } from './whatsapp-template.service';

@Injectable()
export class WhatsAppMessageService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly phoneNormalization: PhoneNormalizationService,
    private readonly securityAudit: SecurityAuditService,
    private readonly connectionService: WhatsAppConnectionService,
    private readonly templateService: WhatsAppTemplateService,
    private readonly queueProcessor: WhatsAppQueueProcessor,
  ) {}

  async getOverviewStats() {
    const since24h = new Date(Date.now() - 24 * 60 * 60 * 1000);

    const [
      connection,
      totalMessages,
      sentCount,
      deliveredCount,
      failedCount,
      queuedCount,
      otpTotal24h,
      otpSent24h,
      otpFailed24h,
      otpVerified24h,
      recentMessages,
    ] = await Promise.all([
      this.connectionService.getSanitizedConnectionStatus(),
      this.prisma.whatsAppMessageLog.count(),
      this.prisma.whatsAppMessageLog.count({
        where: { status: { in: ['SENT', 'DELIVERED', 'READ'] } },
      }),
      this.prisma.whatsAppMessageLog.count({
        where: { status: { in: ['DELIVERED', 'READ'] } },
      }),
      this.prisma.whatsAppMessageLog.count({ where: { status: 'FAILED' } }),
      this.prisma.whatsAppMessageLog.count({
        where: { status: { in: ['QUEUED', 'PROCESSING'] } },
      }),
      this.prisma.whatsAppMessageLog.count({
        where: { messageType: 'OTP', createdAt: { gte: since24h } },
      }),
      this.prisma.whatsAppMessageLog.count({
        where: {
          messageType: 'OTP',
          status: { in: ['SENT', 'DELIVERED', 'READ'] },
          createdAt: { gte: since24h },
        },
      }),
      this.prisma.whatsAppMessageLog.count({
        where: {
          messageType: 'OTP',
          status: 'FAILED',
          createdAt: { gte: since24h },
        },
      }),
      this.prisma.otp.count({
        where: { isConsumed: true, createdAt: { gte: since24h } },
      }),
      this.prisma.whatsAppMessageLog.findMany({
        orderBy: { createdAt: 'desc' },
        take: 15,
        select: {
          id: true,
          recipientPhone: true,
          messageType: true,
          bodyPreview: true,
          providerType: true,
          status: true,
          attempts: true,
          errorMessage: true,
          queuedAt: true,
          sentAt: true,
          deliveredAt: true,
          failedAt: true,
        },
      }),
    ]);

    return {
      connection,
      metrics: {
        totalMessages,
        sentCount,
        deliveredCount,
        failedCount,
        queuedCount,
        deliveryRate:
          totalMessages > 0
            ? Math.round((sentCount / totalMessages) * 1000) / 10
            : 0,
      },
      otpStats: {
        last24hTotal: otpTotal24h,
        last24hSent: otpSent24h,
        last24hFailed: otpFailed24h,
        last24hVerified: otpVerified24h,
      },
      recentActivity: recentMessages,
    };
  }

  async searchEligibleCustomers(query: SearchWhatsAppCustomersQueryDto) {
    const limit = query.limit ?? 25;
    const search = query.search?.trim();

    const users = await this.prisma.user.findMany({
      where: {
        isActive: true,
        bannedAt: null,
        phone: { not: '' },
        ...(search
          ? {
              OR: [
                { fullName: { contains: search, mode: 'insensitive' } },
                { phone: { contains: search } },
                { email: { contains: search, mode: 'insensitive' } },
              ],
            }
          : {}),
      },
      select: {
        id: true,
        fullName: true,
        phone: true,
        email: true,
        isPhoneVerified: true,
        sellerStatus: true,
        createdAt: true,
      },
      orderBy: { createdAt: 'desc' },
      take: limit,
    });

    return { items: users };
  }

  async listMessages(query: ListWhatsAppMessagesQueryDto) {
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;
    const skip = (page - 1) * limit;

    const where: Record<string, unknown> = {};
    if (query.status && query.status !== 'all') {
      where.status = query.status;
    }
    if (query.messageType && query.messageType !== 'all') {
      where.messageType = query.messageType;
    }
    if (query.search?.trim()) {
      where.recipientPhone = { contains: query.search.trim() };
    }

    const [items, total] = await Promise.all([
      this.prisma.whatsAppMessageLog.findMany({
        where,
        orderBy: { createdAt: 'desc' },
        skip,
        take: limit,
      }),
      this.prisma.whatsAppMessageLog.count({ where }),
    ]);

    return {
      items,
      meta: {
        total,
        page,
        limit,
        totalPages: Math.max(1, Math.ceil(total / limit)),
      },
    };
  }

  async sendDirectMessage(
    dto: SendWhatsAppMessageDto,
    staffId: string,
    ipAddress?: string,
    userAgent?: string,
  ) {
    let targetPhone = dto.phone?.trim();
    let targetUserId = dto.userId;
    let customerName = '';

    if (dto.userId) {
      const user = await this.prisma.user.findUnique({
        where: { id: dto.userId },
        select: { id: true, phone: true, fullName: true, isActive: true },
      });
      if (!user) {
        throw new NotFoundException('Target customer not found.');
      }
      targetPhone = user.phone;
      targetUserId = user.id;
      customerName = user.fullName;
    }

    if (!targetPhone) {
      throw new BadRequestException(
        'Either a customer (userId) or a phone number must be provided.',
      );
    }

    const normalizedPhone = this.phoneNormalization.normalize(targetPhone);

    let resolvedBody = dto.message?.trim() || '';
    let templateName: string | undefined;
    let templateLanguage: string | undefined;

    if (dto.templateId) {
      const template = await this.templateService.getTemplateById(
        dto.templateId,
      );
      resolvedBody = this.templateService.renderBody(template.body, {
        name: customerName || 'العميل',
        ...(dto.variables || {}),
      });
      templateName = template.providerTemplateName || undefined;
      templateLanguage = template.language;
    }

    if (!resolvedBody) {
      throw new BadRequestException(
        'Message body or an active template is required.',
      );
    }

    const conn = await this.connectionService.getOrCreateConnection();
    const idempotencyKey = `direct:${staffId}:${normalizedPhone}:${crypto.randomUUID()}`;

    const log = await this.prisma.whatsAppMessageLog.create({
      data: {
        idempotencyKey,
        recipientPhone: normalizedPhone,
        userId: targetUserId ?? null,
        messageType: 'DIRECT',
        templateId: dto.templateId ?? null,
        bodyPreview: resolvedBody.slice(0, 480),
        providerType: conn.providerType,
        status: 'QUEUED',
        createdByStaffId: staffId,
      },
    });

    await this.queueProcessor.enqueueMessage({
      messageLogId: log.id,
      idempotencyKey,
      recipientPhone: normalizedPhone,
      body: resolvedBody,
      messageType: 'DIRECT',
      templateName,
      templateLanguage,
      templateVariables: dto.variables ? Object.values(dto.variables) : undefined,
    });

    await this.securityAudit.logEvent({
      action: 'WHATSAPP_DIRECT_MESSAGE_QUEUED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'WhatsAppMessageLog',
      targetId: log.id,
      ipAddress,
      userAgent,
      metadata: {
        recipientPhone: normalizedPhone,
        templateId: dto.templateId ?? null,
      },
    });

    return this.prisma.whatsAppMessageLog.findUnique({ where: { id: log.id } });
  }

  async previewCampaign(dto: PreviewWhatsAppCampaignDto) {
    const recipients = await this.resolveEligibleRecipients(
      dto.audienceType || 'verified_phone',
      dto.userIds,
    );

    const renderedPreview = await this.resolveCampaignBody(
      dto.templateId,
      dto.customMessage,
      { name: recipients[0]?.fullName || 'أحمد', ...(dto.variables || {}) },
    );

    return {
      estimatedRecipients: recipients.length,
      renderedPreview,
      sampleRecipients: recipients.slice(0, 10),
    };
  }

  async listCampaigns() {
    const items = await this.prisma.whatsAppCampaign.findMany({
      include: {
        template: { select: { id: true, name: true, key: true } },
      },
      orderBy: { createdAt: 'desc' },
      take: 50,
    });
    return { items };
  }

  async createCampaign(
    dto: CreateWhatsAppCampaignDto,
    staffId: string,
    ipAddress?: string,
    userAgent?: string,
  ) {
    const audienceType = dto.audienceType || 'verified_phone';
    const recipients = await this.resolveEligibleRecipients(
      audienceType,
      dto.userIds,
    );

    if (recipients.length === 0) {
      throw new BadRequestException(
        'No eligible customers matched the selected audience filter.',
      );
    }

    const renderedPreview = await this.resolveCampaignBody(
      dto.templateId,
      dto.customMessage,
      { name: '{{name}}', ...(dto.variables || {}) },
    );

    const campaign = await this.prisma.whatsAppCampaign.create({
      data: {
        name: dto.name.trim(),
        templateId: dto.templateId ?? null,
        renderedPreview,
        audienceFilter: {
          audienceType,
          userIds: dto.userIds ?? [],
        },
        templateVariables: dto.variables ?? {},
        status: 'DRAFT',
        totalRecipients: recipients.length,
        createdByStaffId: staffId,
      },
    });

    await this.prisma.whatsAppCampaignRecipient.createMany({
      data: recipients.map((u) => ({
        campaignId: campaign.id,
        userId: u.id,
        phone: u.phone,
        customerName: u.fullName,
        status: 'PENDING',
      })),
      skipDuplicates: true,
    });

    await this.securityAudit.logEvent({
      action: 'WHATSAPP_CAMPAIGN_CREATED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'WhatsAppCampaign',
      targetId: campaign.id,
      ipAddress,
      userAgent,
      metadata: {
        name: campaign.name,
        totalRecipients: recipients.length,
        audienceType,
      },
    });

    if (dto.sendImmediately) {
      return this.sendCampaign(campaign.id, staffId, ipAddress, userAgent);
    }

    return campaign;
  }

  async sendCampaign(
    campaignId: string,
    staffId: string,
    ipAddress?: string,
    userAgent?: string,
  ) {
    const campaign = await this.prisma.whatsAppCampaign.findUnique({
      where: { id: campaignId },
      include: { template: true },
    });
    if (!campaign) {
      throw new NotFoundException('WhatsApp campaign not found.');
    }
    if (campaign.status !== 'DRAFT') {
      throw new BadRequestException(
        `Campaign is already in status "${campaign.status}" and cannot be re-sent.`,
      );
    }

    const conn = await this.connectionService.getOrCreateConnection();
    const recipients = await this.prisma.whatsAppCampaignRecipient.findMany({
      where: { campaignId, status: 'PENDING' },
    });

    await this.prisma.whatsAppCampaign.update({
      where: { id: campaignId },
      data: { status: 'QUEUED', startedAt: new Date() },
    });

    const baseVars =
      (campaign.templateVariables as Record<string, string>) || {};

    for (let i = 0; i < recipients.length; i++) {
      const recipient = recipients[i];
      const normalizedPhone = this.phoneNormalization.normalize(recipient.phone);
      const idempotencyKey = `campaign:${campaignId}:${normalizedPhone}`;

      const rawTemplate = campaign.template?.body || campaign.renderedPreview;
      const personalizedBody = this.templateService.renderBody(rawTemplate, {
        ...baseVars,
        name: recipient.customerName || 'العميل',
      });

      const log = await this.prisma.whatsAppMessageLog.upsert({
        where: { idempotencyKey },
        update: {},
        create: {
          idempotencyKey,
          recipientPhone: normalizedPhone,
          userId: recipient.userId ?? null,
          messageType: 'CAMPAIGN',
          templateId: campaign.templateId ?? null,
          campaignId: campaign.id,
          campaignRecipientId: recipient.id,
          bodyPreview: personalizedBody.slice(0, 480),
          providerType: conn.providerType,
          status: 'QUEUED',
          createdByStaffId: staffId,
        },
      });

      await this.prisma.whatsAppCampaignRecipient.update({
        where: { id: recipient.id },
        data: { status: 'QUEUED' },
      });

      await this.queueProcessor.enqueueMessage(
        {
          messageLogId: log.id,
          idempotencyKey,
          recipientPhone: normalizedPhone,
          body: personalizedBody,
          messageType: 'CAMPAIGN',
          templateName: campaign.template?.providerTemplateName || undefined,
          templateLanguage: campaign.template?.language || 'ar',
          campaignId: campaign.id,
          campaignRecipientId: recipient.id,
        },
        { delayMs: i * 1500 },
      );
    }

    await this.securityAudit.logEvent({
      action: 'WHATSAPP_CAMPAIGN_SENT',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'WhatsAppCampaign',
      targetId: campaignId,
      ipAddress,
      userAgent,
      metadata: { recipientsQueued: recipients.length },
    });

    return this.prisma.whatsAppCampaign.findUnique({
      where: { id: campaignId },
    });
  }

  private async resolveCampaignBody(
    templateId?: string,
    customMessage?: string,
    variables: Record<string, string> = {},
  ): Promise<string> {
    if (templateId) {
      const template = await this.templateService.getTemplateById(templateId);
      return this.templateService.renderBody(template.body, variables);
    }
    if (customMessage?.trim()) {
      return this.templateService.renderBody(customMessage.trim(), variables);
    }
    throw new BadRequestException(
      'Either a templateId or customMessage is required for a campaign.',
    );
  }

  private async resolveEligibleRecipients(
    audienceType: string,
    userIds?: string[],
  ) {
    const where: Record<string, unknown> = {
      isActive: true,
      bannedAt: null,
      phone: { not: '' },
    };

    if (audienceType === 'verified_phone') {
      where.isPhoneVerified = true;
    } else if (audienceType === 'sellers') {
      where.sellerStatus = 'APPROVED';
    } else if (audienceType === 'buyers') {
      where.sellerStatus = { not: 'APPROVED' };
    } else if (audienceType === 'selected_users') {
      if (!userIds || userIds.length === 0) {
        return [];
      }
      where.id = { in: userIds };
    }

    return this.prisma.user.findMany({
      where,
      select: {
        id: true,
        fullName: true,
        phone: true,
      },
      take: 500,
    });
  }
}
