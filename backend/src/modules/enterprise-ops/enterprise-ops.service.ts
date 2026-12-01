import {
  ForbiddenException,
  Injectable,
  NotFoundException,
  Optional,
} from '@nestjs/common';
import * as crypto from 'crypto';
import { PrismaService } from '../../core/database/prisma.service';
import { SecurityAuditService } from '../../core/security/security-audit.service';

const DEFAULT_SLA_POLICIES = [
  { priority: 'LOW', firstResponseMinutes: 240, resolutionMinutes: 2880, escalationMinutes: 1440 },
  { priority: 'MEDIUM', firstResponseMinutes: 60, resolutionMinutes: 720, escalationMinutes: 360 },
  { priority: 'HIGH', firstResponseMinutes: 30, resolutionMinutes: 240, escalationMinutes: 120 },
  { priority: 'URGENT', firstResponseMinutes: 10, resolutionMinutes: 60, escalationMinutes: 30 },
];

const DEFAULT_CANNED_RESPONSES = [
  {
    shortcut: '/welcome',
    category: 'general',
    titleAr: 'ترحيب بالدعم الفني',
    titleEn: 'Support Welcome',
    bodyAr: 'أهلاً بك في الدعم الفني لـ Deal One! كيف يمكنني مساعدتك اليوم؟',
    bodyEn: 'Welcome to Deal One Support! How can I assist you today?',
  },
  {
    shortcut: '/verify',
    category: 'seller',
    titleAr: 'تفعيل حساب البائع',
    titleEn: 'Seller Verification Guide',
    bodyAr: 'لتفعيل حساب البائع، يرجى رفع صورة البطاقة السارية أو السجل التجاري من قسم توثيق البائع داخل التطبيق.',
    bodyEn: 'To verify your seller account, please upload a valid ID or commercial registry from the Seller Verification section in the app.',
  },
];

@Injectable()
export class EnterpriseOpsService {
  constructor(
    private readonly prisma: PrismaService,
    @Optional() private readonly securityAudit?: SecurityAuditService,
  ) {}

  // =============================================================
  // 1. CUSTOMER SUPPORT DASHBOARD, TICKETING & SLA
  // =============================================================

  async ensureDefaultSlaPolicies() {
    const count = await this.prisma.supportSlaPolicy.count();
    if (count === 0) {
      for (const p of DEFAULT_SLA_POLICIES) {
        await this.prisma.supportSlaPolicy.upsert({
          where: { priority: p.priority },
          update: {},
          create: p,
        });
      }
    }
  }

  async getSupportDashboard() {
    await this.ensureDefaultSlaPolicies();
    const [tickets, policies] = await Promise.all([
      this.prisma.supportTicket.findMany({
        select: {
          id: true,
          status: true,
          priority: true,
          category: true,
          assignedStaffId: true,
          createdAt: true,
          updatedAt: true,
          resolvedAt: true,
          responses: true,
        },
      }),
      this.prisma.supportSlaPolicy.findMany(),
    ]);

    const slaByPriority = new Map(
      policies.map((p) => [p.priority.toUpperCase(), p]),
    );
    const nowMs = Date.now();

    const stats = {
      total: tickets.length,
      newCount: 0,
      open: 0,
      inProgress: 0,
      waitingCustomer: 0,
      resolved: 0,
      closed: 0,
      overdueSla: 0,
      avgResolutionMinutes: 0,
      byCategory: {} as Record<string, number>,
    };

    let resolutionSumMin = 0;
    let resolvedWithTime = 0;

    for (const t of tickets) {
      const st = (t.status || '').toLowerCase();
      if (st === 'new' || st === 'submitted') stats.newCount++;
      else if (st === 'open') stats.open++;
      else if (st === 'in_progress' || st === 'under_review') stats.inProgress++;
      else if (st === 'waiting_customer' || st === 'awaiting_user') stats.waitingCustomer++;
      else if (st === 'resolved') stats.resolved++;
      else if (st === 'closed') stats.closed++;

      stats.byCategory[t.category] = (stats.byCategory[t.category] || 0) + 1;

      if (t.resolvedAt) {
        resolutionSumMin +=
          (new Date(t.resolvedAt).getTime() - new Date(t.createdAt).getTime()) /
          60_000;
        resolvedWithTime++;
      } else if (st !== 'closed' && st !== 'resolved') {
        const policy = slaByPriority.get((t.priority || 'MEDIUM').toUpperCase());
        const limitMin = policy?.resolutionMinutes ?? 720;
        const elapsedMin = (nowMs - new Date(t.createdAt).getTime()) / 60_000;
        if (elapsedMin > limitMin) stats.overdueSla++;
      }
    }

    stats.avgResolutionMinutes =
      resolvedWithTime > 0 ? Math.round(resolutionSumMin / resolvedWithTime) : 0;

    return { stats, slaPolicies: policies };
  }

  async listAdminTickets(filters: {
    status?: string;
    priority?: string;
    category?: string;
    assignedStaffId?: string;
    q?: string;
  }) {
    const where: any = {};
    if (filters.status) where.status = filters.status;
    if (filters.priority) where.priority = filters.priority;
    if (filters.category) where.category = filters.category;
    if (filters.assignedStaffId) where.assignedStaffId = filters.assignedStaffId;
    if (filters.q) {
      where.OR = [
        { referenceNumber: { contains: filters.q, mode: 'insensitive' } },
        { subject: { contains: filters.q, mode: 'insensitive' } },
        { description: { contains: filters.q, mode: 'insensitive' } },
      ];
    }

    return this.prisma.supportTicket.findMany({
      where,
      orderBy: [{ createdAt: 'desc' }],
      take: 100,
    });
  }

  async createTicketByStaff(
    dto: {
      userId: string;
      category: string;
      subCategory?: string;
      subject: string;
      description: string;
      priority?: string;
      assignedStaffId?: string;
    },
    staffId: string,
    ipAddress?: string,
  ) {
    const ref = `TK-${Date.now().toString(36).toUpperCase()}-${crypto.randomBytes(2).toString('hex').toUpperCase()}`;
    const ticket = await this.prisma.supportTicket.create({
      data: {
        referenceNumber: ref,
        userId: dto.userId,
        category: dto.category,
        subCategory: dto.subCategory ?? null,
        subject: dto.subject,
        description: dto.description,
        priority: (dto.priority || 'medium').toLowerCase(),
        status: 'open',
        assignedStaffId: dto.assignedStaffId ?? staffId,
        statusHistory: [
          { status: 'open', byStaffId: staffId, at: new Date().toISOString() },
        ],
        responses: [],
      },
    });

    await this.securityAudit?.logEvent({
      action: 'SUPPORT_TICKET_CREATED_BY_STAFF',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'support_ticket',
      targetId: ticket.id,
      ipAddress,
      newValue: { referenceNumber: ref, category: dto.category, priority: ticket.priority },
    });

    return ticket;
  }

  async addTicketReplyOrNote(
    ticketId: string,
    dto: {
      message: string;
      isInternalNote?: boolean;
      nextStatus?: string;
      attachmentUrl?: string;
    },
    staffId: string,
    ipAddress?: string,
  ) {
    const ticket = await this.prisma.supportTicket.findUnique({
      where: { id: ticketId },
    });
    if (!ticket) throw new NotFoundException('Support ticket not found');

    const responses = Array.isArray(ticket.responses) ? [...(ticket.responses as any[])] : [];
    responses.push({
      id: crypto.randomUUID(),
      senderType: 'staff',
      senderId: staffId,
      body: dto.message,
      isInternalNote: Boolean(dto.isInternalNote),
      attachmentUrl: dto.attachmentUrl ?? null,
      createdAt: new Date().toISOString(),
    });

    const nextStatus = dto.nextStatus || ticket.status;
    const statusHistory = Array.isArray(ticket.statusHistory)
      ? [...(ticket.statusHistory as any[])]
      : [];
    if (nextStatus !== ticket.status) {
      statusHistory.push({
        from: ticket.status,
        to: nextStatus,
        byStaffId: staffId,
        at: new Date().toISOString(),
      });
    }

    const updated = await this.prisma.supportTicket.update({
      where: { id: ticketId },
      data: {
        responses: responses as any,
        status: nextStatus,
        statusHistory: statusHistory as any,
        ...(nextStatus === 'resolved' ? { resolvedAt: new Date() } : {}),
        ...(nextStatus === 'closed' ? { closedAt: new Date() } : {}),
      },
    });

    await this.securityAudit?.logEvent({
      action: dto.isInternalNote
        ? 'SUPPORT_TICKET_INTERNAL_NOTE_ADDED'
        : 'SUPPORT_TICKET_REPLIED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'support_ticket',
      targetId: ticketId,
      ipAddress,
      oldValue: { status: ticket.status },
      newValue: { status: updated.status, isInternalNote: Boolean(dto.isInternalNote) },
    });

    return updated;
  }

  async assignOrEscalateTicket(
    ticketId: string,
    dto: {
      assignedStaffId?: string;
      priority?: string;
      escalate?: boolean;
      reason?: string;
    },
    staffId: string,
    ipAddress?: string,
  ) {
    const ticket = await this.prisma.supportTicket.findUnique({
      where: { id: ticketId },
    });
    if (!ticket) throw new NotFoundException('Support ticket not found');

    const updated = await this.prisma.supportTicket.update({
      where: { id: ticketId },
      data: {
        ...(dto.assignedStaffId !== undefined
          ? { assignedStaffId: dto.assignedStaffId }
          : {}),
        ...(dto.priority ? { priority: dto.priority.toLowerCase() } : {}),
        ...(dto.escalate ? { priority: 'urgent', status: 'in_progress' } : {}),
      },
    });

    await this.securityAudit?.logEvent({
      action: dto.escalate ? 'SUPPORT_TICKET_ESCALATED' : 'SUPPORT_TICKET_ASSIGNED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'support_ticket',
      targetId: ticketId,
      ipAddress,
      reason: dto.reason,
      oldValue: { assignedStaffId: ticket.assignedStaffId, priority: ticket.priority },
      newValue: { assignedStaffId: updated.assignedStaffId, priority: updated.priority },
    });

    return updated;
  }

  async upsertSlaPolicy(
    priority: string,
    dto: {
      firstResponseMinutes: number;
      resolutionMinutes: number;
      escalationMinutes: number;
    },
    staffId: string,
    ipAddress?: string,
  ) {
    const key = priority.toUpperCase();
    const saved = await this.prisma.supportSlaPolicy.upsert({
      where: { priority: key },
      update: dto,
      create: { priority: key, ...dto },
    });

    await this.securityAudit?.logEvent({
      action: 'SUPPORT_SLA_POLICY_UPDATED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'support_sla_policy',
      targetId: saved.id,
      ipAddress,
      newValue: saved,
    });

    return saved;
  }

  // =============================================================
  // 2. CALL CENTER MANAGEMENT (MANUAL LOGS & CALLBACKS)
  // =============================================================

  async getCallCenterOverview() {
    const [logs, pendingCallbacks] = await Promise.all([
      this.prisma.callCenterLog.findMany({
        orderBy: { createdAt: 'desc' },
        take: 100,
      }),
      this.prisma.callCenterLog.findMany({
        where: { callbackDone: false, callbackAt: { not: null } },
        orderBy: { callbackAt: 'asc' },
        take: 50,
      }),
    ]);

    const outcomeCounts: Record<string, number> = {};
    const agentCounts: Record<string, number> = {};
    for (const l of logs) {
      outcomeCounts[l.outcome] = (outcomeCounts[l.outcome] || 0) + 1;
      agentCounts[l.staffId] = (agentCounts[l.staffId] || 0) + 1;
    }

    return {
      totalLogs: logs.length,
      pendingCallbacksCount: pendingCallbacks.length,
      outcomeCounts,
      agentCounts,
      recentLogs: logs,
      pendingCallbacks,
      telephonyNotice:
        'Manual call logging & callback scheduling active (no external telephony/PBX recording provider connected).',
    };
  }

  async createCallLog(
    dto: {
      ticketId?: string;
      userId?: string;
      customerPhone?: string;
      channel?: string;
      outcome: string;
      notes?: string;
      callbackAt?: string | null;
      durationSeconds?: number;
    },
    staffId: string,
    ipAddress?: string,
  ) {
    const created = await this.prisma.callCenterLog.create({
      data: {
        ticketId: dto.ticketId ?? null,
        userId: dto.userId ?? null,
        staffId,
        customerPhone: dto.customerPhone ?? null,
        channel: dto.channel || 'PHONE',
        outcome: dto.outcome,
        notes: dto.notes ?? null,
        callbackAt: dto.callbackAt ? new Date(dto.callbackAt) : null,
        durationSeconds: dto.durationSeconds ?? null,
        endedAt: new Date(),
      },
    });

    await this.securityAudit?.logEvent({
      action: 'CALL_CENTER_LOG_CREATED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'call_center_log',
      targetId: created.id,
      ipAddress,
      newValue: { outcome: created.outcome, channel: created.channel },
    });

    return created;
  }

  async markCallbackDone(logId: string, staffId: string) {
    return this.prisma.callCenterLog.update({
      where: { id: logId },
      data: { callbackDone: true },
    });
  }

  // =============================================================
  // 3. SUPPORT LIVE CHAT (SEPARATE FROM BUYER-SELLER PRIVATE CHAT)
  // =============================================================

  async startOrGetUserSupportChat(userId: string, subject?: string) {
    const existing = await this.prisma.supportChatSession.findFirst({
      where: { userId, status: { in: ['WAITING', 'ACTIVE'] } },
      orderBy: { updatedAt: 'desc' },
      include: { messages: { where: { isInternalNote: false }, orderBy: { createdAt: 'asc' } } },
    });
    if (existing) return existing;

    return this.prisma.supportChatSession.create({
      data: { userId, subject: subject || 'Customer Support', status: 'WAITING' },
      include: { messages: true },
    });
  }

  async sendUserSupportMessage(
    sessionId: string,
    userId: string,
    body: string,
    attachmentUrl?: string,
  ) {
    const session = await this.prisma.supportChatSession.findUnique({
      where: { id: sessionId },
    });
    if (!session) throw new NotFoundException('Support chat session not found');
    if (session.userId !== userId) {
      throw new ForbiddenException('Access denied to this support chat session');
    }

    return this.prisma.supportChatMessage.create({
      data: {
        sessionId,
        senderType: 'USER',
        senderId: userId,
        body,
        attachmentUrl: attachmentUrl ?? null,
        isInternalNote: false,
      },
    });
  }

  async listAdminSupportChats(status?: string) {
    const count = await this.prisma.cannedResponse.count();
    if (count === 0) {
      for (const c of DEFAULT_CANNED_RESPONSES) {
        await this.prisma.cannedResponse.upsert({
          where: { shortcut: c.shortcut },
          update: {},
          create: c,
        });
      }
    }

    const [sessions, cannedResponses] = await Promise.all([
      this.prisma.supportChatSession.findMany({
        where: status ? { status } : undefined,
        orderBy: { updatedAt: 'desc' },
        take: 100,
        include: {
          messages: { orderBy: { createdAt: 'asc' } },
        },
      }),
      this.prisma.cannedResponse.findMany({
        where: { isActive: true },
        orderBy: { shortcut: 'asc' },
      }),
    ]);

    return { sessions, cannedResponses };
  }

  async sendStaffSupportMessage(
    sessionId: string,
    staffId: string,
    dto: { body: string; isInternalNote?: boolean; attachmentUrl?: string },
  ) {
    const session = await this.prisma.supportChatSession.findUnique({
      where: { id: sessionId },
    });
    if (!session) throw new NotFoundException('Support chat session not found');

    const msg = await this.prisma.supportChatMessage.create({
      data: {
        sessionId,
        senderType: 'STAFF',
        senderId: staffId,
        body: dto.body,
        attachmentUrl: dto.attachmentUrl ?? null,
        isInternalNote: Boolean(dto.isInternalNote),
      },
    });

    await this.prisma.supportChatSession.update({
      where: { id: sessionId },
      data: {
        assignedStaffId: session.assignedStaffId ?? staffId,
        status: session.status === 'WAITING' ? 'ACTIVE' : session.status,
        firstResponseAt: session.firstResponseAt ?? new Date(),
      },
    });

    return msg;
  }

  async closeSupportChat(sessionId: string, staffId: string) {
    return this.prisma.supportChatSession.update({
      where: { id: sessionId },
      data: { status: 'CLOSED', closedAt: new Date() },
    });
  }

  async convertSupportChatToTicket(
    sessionId: string,
    staffId: string,
    ipAddress?: string,
  ) {
    const session = await this.prisma.supportChatSession.findUnique({
      where: { id: sessionId },
      include: { messages: { orderBy: { createdAt: 'asc' } } },
    });
    if (!session) throw new NotFoundException('Support chat session not found');

    const transcript = session.messages
      .map((m) => `[${m.senderType}] ${m.body}`)
      .join('\n');

    const ticket = await this.createTicketByStaff(
      {
        userId: session.userId,
        category: 'live_chat_escalation',
        subject: session.subject || 'Escalated Live Chat',
        description: transcript || 'Converted from support live chat session.',
        priority: 'high',
        assignedStaffId: session.assignedStaffId ?? staffId,
      },
      staffId,
      ipAddress,
    );

    await this.prisma.supportChatSession.update({
      where: { id: sessionId },
      data: { linkedTicketId: ticket.id, status: 'CLOSED', closedAt: new Date() },
    });

    return ticket;
  }

  // =============================================================
  // 4. KNOWLEDGE BASE & NOTIFICATION TEMPLATES
  // =============================================================

  async listPublicKbArticles(category?: string, q?: string) {
    const where: any = {
      isPublished: true,
      audience: { in: ['PUBLIC_APP', 'BOTH'] },
    };
    if (category) where.category = category;
    if (q) {
      where.OR = [
        { titleAr: { contains: q, mode: 'insensitive' } },
        { titleEn: { contains: q, mode: 'insensitive' } },
        { bodyAr: { contains: q, mode: 'insensitive' } },
        { bodyEn: { contains: q, mode: 'insensitive' } },
      ];
    }

    return this.prisma.knowledgeBaseArticle.findMany({
      where,
      orderBy: [{ sortOrder: 'asc' }, { createdAt: 'desc' }],
    });
  }

  async listAdminKbArticles() {
    return this.prisma.knowledgeBaseArticle.findMany({
      orderBy: [{ sortOrder: 'asc' }, { updatedAt: 'desc' }],
    });
  }

  async upsertKbArticle(
    dto: {
      slug: string;
      category: string;
      titleAr: string;
      titleEn: string;
      bodyAr: string;
      bodyEn: string;
      audience?: string;
      isPublished?: boolean;
      sortOrder?: number;
    },
    staffId: string,
    ipAddress?: string,
  ) {
    const saved = await this.prisma.knowledgeBaseArticle.upsert({
      where: { slug: dto.slug },
      update: {
        category: dto.category,
        titleAr: dto.titleAr,
        titleEn: dto.titleEn,
        bodyAr: dto.bodyAr,
        bodyEn: dto.bodyEn,
        audience: dto.audience ?? 'BOTH',
        isPublished: dto.isPublished ?? true,
        sortOrder: dto.sortOrder ?? 0,
      },
      create: {
        slug: dto.slug,
        category: dto.category,
        titleAr: dto.titleAr,
        titleEn: dto.titleEn,
        bodyAr: dto.bodyAr,
        bodyEn: dto.bodyEn,
        audience: dto.audience ?? 'BOTH',
        isPublished: dto.isPublished ?? true,
        sortOrder: dto.sortOrder ?? 0,
      },
    });

    await this.securityAudit?.logEvent({
      action: 'KB_ARTICLE_SAVED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'knowledge_base_article',
      targetId: saved.id,
      ipAddress,
      newValue: { slug: saved.slug, audience: saved.audience, isPublished: saved.isPublished },
    });

    return saved;
  }

  async listNotificationTemplates() {
    return this.prisma.notificationTemplate.findMany({
      orderBy: { key: 'asc' },
    });
  }

  async upsertNotificationTemplate(
    dto: {
      key: string;
      type: string;
      titleAr: string;
      titleEn: string;
      bodyAr: string;
      bodyEn: string;
      defaultActionUrl?: string;
      isMandatorySystem?: boolean;
      isActive?: boolean;
    },
    staffId: string,
    ipAddress?: string,
  ) {
    const saved = await this.prisma.notificationTemplate.upsert({
      where: { key: dto.key },
      update: dto,
      create: dto,
    });

    await this.securityAudit?.logEvent({
      action: 'NOTIFICATION_TEMPLATE_SAVED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'notification_template',
      targetId: saved.id,
      ipAddress,
      newValue: { key: saved.key, type: saved.type },
    });

    return saved;
  }
}
