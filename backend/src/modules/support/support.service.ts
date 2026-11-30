import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import * as crypto from 'crypto';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import { CreateSupportTicketDto } from './dto/create-support-ticket.dto';
import { GetSupportTicketsQueryDto } from './dto/get-support-tickets-query.dto';
import {
  AddSupportMessageDto,
  AdminUpdateSupportTicketDto,
  GetFaqQueryDto,
} from './dto/support-ticket-actions.dto';

interface SupportStatusHistoryEntry {
  status: string;
  changedAt: string;
  actorType: 'user' | 'staff' | 'system';
  note?: string | null;
}

interface SupportResponseEntry {
  id: string;
  senderType: 'user' | 'staff';
  senderName?: string | null;
  message: string;
  attachments: string[];
  createdAt: string;
}

const DEFAULT_FAQ_ITEMS = [
  {
    id: 'faq-account-profile',
    slug: 'account-profile-management',
    titleAr: 'كيف أعدّل بياناتي الشخصية أو البريد الإلكتروني؟',
    titleEn: 'How do I update my personal information or email address?',
    bodyAr:
      'افتح الإعدادات > إدارة الحساب > البيانات الشخصية لتعديل الاسم والصورة الشخصية، ويمكنك طلب رابط تأكيد البريد الإلكتروني مباشرة من نفس الصفحة.',
    bodyEn:
      'Open Settings > Account Management > Personal Information to update your name and profile photo. You can also request an email verification link directly from that page.',
    category: 'account',
    sortOrder: 1,
  },
  {
    id: 'faq-account-security',
    slug: 'account-security',
    titleAr: 'كيف أحمي حسابي وأنهي الجلسات النشطة؟',
    titleEn: 'How do I secure my account and manage active sessions?',
    bodyAr:
      'من الإعدادات > إدارة الحساب > أمان الحساب، يمكنك تعيين أو تغيير كلمة المرور، ومن صفحة الجلسات النشطة يمكنك مراجعة الأجهزة المتصلة وإنهاء أي جلسة غير معروفة.',
    bodyEn:
      'Go to Settings > Account Management > Account Security to set or change your password, and open Active Sessions to review connected devices and revoke any unrecognized session.',
    category: 'security',
    sortOrder: 2,
  },
  {
    id: 'faq-buying-selling',
    slug: 'buying-selling-guide',
    titleAr: 'كيف أحجز أو ألغي موعد معاينة؟',
    titleEn: 'How do I book or cancel an inspection appointment?',
    bodyAr:
      'يمكنك حجز المعاينة مباشرة من صفحة الإعلان المؤهل، ومتابعة جميع طلباتك ومواعيدك أو إلغائها من صفحة «طلباتي ومعايناتي».',
    bodyEn:
      'You can schedule an inspection directly from any eligible listing page, and track or cancel your appointments in "My Orders & Inspections".',
    category: 'buying_selling',
    sortOrder: 3,
  },
  {
    id: 'faq-seller-verification',
    slug: 'seller-verification',
    titleAr: 'كيف أوثّق حسابي كبائع فردي أو شركة؟',
    titleEn: 'How do I verify my account as an individual or company seller?',
    bodyAr:
      'من صفحة الملف الشخصي، اضغط على قسم التوثيق أو الترقية إلى شركة/مكتب موثق، ثم أرفق المستندات المطلوبة ليتم مراجعتها من فريق ديل ون.',
    bodyEn:
      'From your Profile page, open Seller Verification or Upgrade to Verified Company, upload the required documents, and our moderation team will review your application.',
    category: 'verification',
    sortOrder: 4,
  },
  {
    id: 'faq-listing-management',
    slug: 'listing-management',
    titleAr: 'كيف أضيف أو أعدّل إعلاني وأتابع حالة المراجعة؟',
    titleEn: 'How do I publish or edit my listing and track moderation?',
    bodyAr:
      'من مركز البائع أو قائمة إعلاناتي يمكنك إنشاء إعلان جديد أو تعديل إعلاناتك الحالية ومتابعة حالة المراجعة والملاحظات المطلوبة.',
    bodyEn:
      'From Seller Center or My Listings you can create a new listing, update existing ones, and follow moderation status and feedback.',
    category: 'listings',
    sortOrder: 5,
  },
  {
    id: 'faq-chat-messaging',
    slug: 'chat-messaging',
    titleAr: 'كيف أتواصل بأمان مع البائع أو المشتري داخل المحادثة؟',
    titleEn: 'How do I communicate safely with buyers or sellers in chat?',
    bodyAr:
      'استخدم المحادثة الداخلية داخل ديل ون لتوثيق الاتفاقات، وتجنّب مشاركة رموز التحقق أو كلمات المرور، واستخدم زر الشكوى عند ملاحظة أي سلوك مريب.',
    bodyEn:
      'Keep your agreements inside Deal One chat, never share OTP codes or passwords, and submit a complaint immediately if you notice suspicious behavior.',
    category: 'chat',
    sortOrder: 6,
  },
  {
    id: 'faq-report-issue',
    slug: 'report-issue',
    titleAr: 'كيف أقدّم شكوى أو أبلّغ عن مشكلة تقنية؟',
    titleEn: 'How do I submit a complaint or report a technical issue?',
    bodyAr:
      'استخدم «تقديم شكوى» أو «الإبلاغ عن مشكلة تقنية» داخل مركز المساعدة لفتح طلب دعم برقم مرجعي ومتابعة حالته والردود من صفحة «طلبات الدعم».',
    bodyEn:
      'Use "Submit a Complaint" or "Report a Technical Problem" in the Help Center to open a referenced support request and track status updates and responses under "My Support Requests".',
    category: 'security',
    sortOrder: 7,
  },
];

const TERMS_DRAFT_SECTIONS = [
  {
    id: 'terms-eligibility',
    headingAr: '1. الأهلية وتسجيل الحساب',
    headingEn: '1. Eligibility & Account Registration',
    summaryAr: 'شروط إنشاء الحساب واستخدام رقم الهاتف والبريد الإلكتروني والتحقق من الهوية.',
    summaryEn: 'Requirements for account registration, phone/email verification, and accurate user information.',
  },
  {
    id: 'terms-marketplace',
    headingAr: '2. قواعد الإعلانات والبيع والشراء',
    headingEn: '2. Marketplace Listings & Transactions',
    summaryAr: 'التزامات البائعين والمشترين، دقة تفاصيل الإعلانات، والمحتوى المحظور على المنصة.',
    summaryEn: 'Seller and buyer obligations, listing accuracy, prohibited items, and inspection appointments.',
  },
  {
    id: 'terms-verification',
    headingAr: '3. توثيق البائعين وحسابات الشركات',
    headingEn: '3. Seller & Company Verification',
    summaryAr: 'آلية مراجعة مستندات التوثيق، صلاحيات البائع الموثق، وحالات تعليق التوثيق.',
    summaryEn: 'Document review procedures, verified seller badges, and suspension conditions.',
  },
  {
    id: 'terms-disputes',
    headingAr: '4. الشكاوى والإشراف وإنهاء الحساب',
    headingEn: '4. Complaints, Moderation & Account Termination',
    summaryAr: 'إجراءات تقديم الشكاوى، صلاحيات فريق الإشراف، وطلبات إغلاق أو حذف الحساب.',
    summaryEn: 'Complaint handling, moderation actions, and account closure/deletion procedures.',
  },
];

const PRIVACY_DRAFT_SECTIONS = [
  {
    id: 'privacy-collection',
    headingAr: '1. البيانات التي نجمعها',
    headingEn: '1. Data We Collect',
    summaryAr: 'بيانات الحساب (الاسم، رقم الهاتف، البريد الإلكتروني، الصورة)، بيانات الإعلانات، والمحتوى الذي ينشئه المستخدم.',
    summaryEn: 'Account information (name, phone, email, avatar), marketplace listings, and user-generated content.',
  },
  {
    id: 'privacy-location-device',
    headingAr: '2. بيانات الموقع والجهاز والتشخيص',
    headingEn: '2. Location, Device & Diagnostic Information',
    summaryAr: 'الموقع المختار للإعلانات، بيانات الجلسات النشطة لأغراض الأمان، والبيانات التشخيصية المرسلة طوعاً في بلاغات المشكلات التقنية.',
    summaryEn: 'Listing location data, active session metadata for security, and safe diagnostics attached to technical issue reports.',
  },
  {
    id: 'privacy-usage-sharing',
    headingAr: '3. استخدام البيانات ومشاركتها',
    headingEn: '3. How We Use & Share Data',
    summaryAr: 'تشغيل المنصة، إرسال الإشعارات حسب تفضيلاتك، مراجعة التوثيق والشكاوى، ومشاركة البيانات اللازمة فقط لتشغيل البنية التحتية.',
    summaryEn: 'Operating the marketplace, delivering notifications per your preferences, reviewing verifications/complaints, and essential infrastructure providers.',
  },
  {
    id: 'privacy-retention-rights',
    headingAr: '4. الاحتفاظ بالبيانات وحقوق المستخدم وحذف الحساب',
    headingEn: '4. Data Retention, User Rights & Account Deletion',
    summaryAr: 'حقوق الوصول والتصحيح وتحديث تفضيلات الإشعارات، وإجراءات حذف الحساب وإخفاء البيانات الشخصية.',
    summaryEn: 'Rights to access and update your data, manage notification preferences, and request account deletion/anonymization.',
  },
  {
    id: 'privacy-contact',
    headingAr: '5. التواصل بشأن الخصوصية',
    headingEn: '5. Privacy Contact Information',
    summaryAr: 'قنوات التواصل الرسمية مع فريق الدعم والخصوصية عبر مركز المساعدة وتذاكر الدعم داخل التطبيق.',
    summaryEn: 'Official channels to reach Deal One support and privacy staff through the in-app Help Center.',
  },
];

@Injectable()
export class SupportService {
  constructor(private readonly prisma: PrismaService) {}

  private generateReferenceNumber(category: string): string {
    const prefixMap: Record<string, string> = {
      complaint: 'CMP',
      technical: 'TEC',
      listing: 'LST',
      account: 'ACC',
      verification: 'VER',
      general: 'SUP',
    };
    const prefix = prefixMap[category] ?? 'SUP';
    const now = new Date();
    const ymd = `${now.getUTCFullYear()}${String(now.getUTCMonth() + 1).padStart(2, '0')}${String(now.getUTCDate()).padStart(2, '0')}`;
    const rand = crypto.randomBytes(3).toString('hex').toUpperCase();
    return `DL1-${prefix}-${ymd}-${rand}`;
  }

  private normalizeTicket(ticket: any) {
    const statusHistory = Array.isArray(ticket.statusHistory)
      ? ticket.statusHistory
      : [];
    const responses = Array.isArray(ticket.responses) ? ticket.responses : [];
    const attachments = Array.isArray(ticket.attachments)
      ? ticket.attachments
      : [];

    return {
      ...ticket,
      referenceNumber:
        ticket.referenceNumber ??
        `DL1-${String(ticket.id ?? '').slice(0, 8).toUpperCase()}`,
      attachments,
      statusHistory,
      responses,
    };
  }

  async getFaq(query?: GetFaqQueryDto) {
    const cmsFaqs = await this.prisma.cmsItem.findMany({
      where: {
        type: 'faq',
        status: 'published',
        isActive: true,
      },
      orderBy: [{ sortOrder: 'asc' }, { updatedAt: 'desc' }],
      select: {
        id: true,
        slug: true,
        titleAr: true,
        titleEn: true,
        bodyAr: true,
        bodyEn: true,
        placement: true,
        sortOrder: true,
        updatedAt: true,
      },
    });

    const isFromCms = cmsFaqs.length > 0;
    let items = isFromCms
      ? cmsFaqs.map((item) => ({
          id: item.id,
          slug: item.slug,
          titleAr: item.titleAr,
          titleEn: item.titleEn,
          bodyAr: item.bodyAr ?? '',
          bodyEn: item.bodyEn ?? '',
          category: item.placement ?? 'general',
          sortOrder: item.sortOrder,
          updatedAt: item.updatedAt,
        }))
      : DEFAULT_FAQ_ITEMS;

    const categoryFilter = query?.category?.trim().toLowerCase();
    if (categoryFilter && categoryFilter !== 'all') {
      items = items.filter(
        (item) => (item.category ?? 'general').toLowerCase() === categoryFilter,
      );
    }

    const search = query?.q?.trim().toLowerCase();
    if (search) {
      items = items.filter((item) => {
        const haystack = [
          item.titleAr,
          item.titleEn,
          item.bodyAr,
          item.bodyEn,
          item.category,
        ]
          .join(' ')
          .toLowerCase();
        return haystack.includes(search);
      });
    }

    return {
      isFromCms,
      items,
    };
  }

  async getTickets(userId: string, query: GetSupportTicketsQueryDto) {
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;
    const skip = (page - 1) * limit;

    const where: Record<string, unknown> = {
      userId,
      ...(query.status ? { status: query.status } : {}),
      ...(query.category ? { category: query.category } : {}),
    };

    const [items, total] = await Promise.all([
      this.prisma.supportTicket.findMany({
        where,
        orderBy: { createdAt: 'desc' },
        skip,
        take: limit,
        include: {
          relatedListing: {
            select: {
              id: true,
              title: true,
              price: true,
              currency: true,
            },
          },
        },
      }),
      this.prisma.supportTicket.count({ where }),
    ]);

    return {
      items: items.map((item) => this.normalizeTicket(item)),
      pagination: {
        page,
        limit,
        total,
        totalPages: Math.ceil(total / limit),
      },
    };
  }

  async getTicketById(userId: string, ticketId: string) {
    const ticket = await this.prisma.supportTicket.findUnique({
      where: { id: ticketId },
      include: {
        relatedListing: {
          select: {
            id: true,
            title: true,
            price: true,
            currency: true,
          },
        },
      },
    });

    if (!ticket) {
      throw new NotFoundException('Support ticket not found');
    }

    if (ticket.userId !== userId) {
      throw new ForbiddenException(
        'You do not have permission to view this support ticket',
      );
    }

    return this.normalizeTicket(ticket);
  }

  async createTicket(userId: string, dto: CreateSupportTicketDto) {
    if (dto.relatedListingId) {
      const listing = await this.prisma.listing.findFirst({
        where: { id: dto.relatedListingId, deletedAt: null },
        select: { id: true },
      });
      if (!listing) {
        throw new BadRequestException('Related listing does not exist');
      }
    }

    const cleanedAttachments = (dto.attachments ?? [])
      .map((u) => u.trim())
      .filter((u) => u.length > 0)
      .slice(0, 5);

    const referenceNumber = this.generateReferenceNumber(dto.category);
    const nowIso = new Date().toISOString();
    const initialHistory: SupportStatusHistoryEntry[] = [
      {
        status: 'OPEN',
        changedAt: nowIso,
        actorType: 'user',
        note: 'Ticket submitted',
      },
    ];

    const safeDeviceInfo = dto.deviceInfo
      ? {
          appVersion: dto.deviceInfo.appVersion?.trim() || null,
          buildNumber: dto.deviceInfo.buildNumber?.trim() || null,
          os: dto.deviceInfo.os?.trim() || null,
          osVersion: dto.deviceInfo.osVersion?.trim() || null,
          deviceModel: dto.deviceInfo.deviceModel?.trim() || null,
          locale: dto.deviceInfo.locale?.trim() || null,
          timestamp: dto.deviceInfo.timestamp?.trim() || nowIso,
        }
      : undefined;

    return this.prisma.$transaction(async (tx) => {
      const created = await tx.supportTicket.create({
        data: {
          referenceNumber,
          userId,
          subject: dto.subject.trim(),
          description: dto.description.trim(),
          category: dto.category,
          subCategory: dto.subCategory?.trim() || null,
          relatedListingId: dto.relatedListingId ?? null,
          relatedUserId: dto.relatedUserId ?? null,
          relatedConversationId: dto.relatedConversationId ?? null,
          stepsToReproduce: dto.stepsToReproduce?.trim() || null,
          expectedBehavior: dto.expectedBehavior?.trim() || null,
          actualBehavior: dto.actualBehavior?.trim() || null,
          ...(safeDeviceInfo
            ? { deviceInfo: safeDeviceInfo as Prisma.InputJsonValue }
            : {}),
          attachments: cleanedAttachments as Prisma.InputJsonValue,
          status: 'OPEN',
          statusHistory: initialHistory as unknown as Prisma.InputJsonValue,
          responses: [] as Prisma.InputJsonValue,
        },
        include: {
          relatedListing: {
            select: {
              id: true,
              title: true,
              price: true,
              currency: true,
            },
          },
        },
      });

      if ((tx as any).auditLog?.create) {
        await (tx as any).auditLog.create({
          data: {
            actorType: 'user',
            actorId: userId,
            action: 'SUPPORT_TICKET_CREATED',
            targetEntity: 'support_ticket',
            targetId: created.id,
            diffPayload: {
              referenceNumber: created.referenceNumber,
              category: created.category,
              subCategory: created.subCategory,
              relatedListingId: created.relatedListingId,
            },
          },
        });
      }

      return this.normalizeTicket(created);
    });
  }

  async addUserMessage(
    userId: string,
    ticketId: string,
    dto: AddSupportMessageDto,
  ) {
    const ticket = await this.prisma.supportTicket.findUnique({
      where: { id: ticketId },
    });

    if (!ticket) {
      throw new NotFoundException('Support ticket not found');
    }
    if (ticket.userId !== userId) {
      throw new ForbiddenException(
        'You do not have permission to update this support ticket',
      );
    }
    if (ticket.status === 'CLOSED') {
      throw new BadRequestException(
        'Cannot add a message to a closed support ticket',
      );
    }

    const existingResponses = Array.isArray(ticket.responses)
      ? (ticket.responses as unknown as SupportResponseEntry[])
      : [];

    const cleanedAttachments = (dto.attachments ?? [])
      .map((u) => u.trim())
      .filter((u) => u.length > 0)
      .slice(0, 5);

    const nextResponses: SupportResponseEntry[] = [
      ...existingResponses,
      {
        id: crypto.randomUUID(),
        senderType: 'user',
        senderName: null,
        message: dto.message.trim(),
        attachments: cleanedAttachments,
        createdAt: new Date().toISOString(),
      },
    ];

    const updated = await this.prisma.supportTicket.update({
      where: { id: ticketId },
      data: {
        responses: nextResponses as unknown as Prisma.InputJsonValue,
      },
      include: {
        relatedListing: {
          select: {
            id: true,
            title: true,
            price: true,
            currency: true,
          },
        },
      },
    });

    return this.normalizeTicket(updated);
  }

  async closeTicketByUser(userId: string, ticketId: string) {
    const ticket = await this.prisma.supportTicket.findUnique({
      where: { id: ticketId },
    });

    if (!ticket) {
      throw new NotFoundException('Support ticket not found');
    }
    if (ticket.userId !== userId) {
      throw new ForbiddenException(
        'You do not have permission to close this support ticket',
      );
    }
    if (ticket.status === 'CLOSED') {
      return this.normalizeTicket(ticket);
    }

    const existingHistory = Array.isArray(ticket.statusHistory)
      ? (ticket.statusHistory as unknown as SupportStatusHistoryEntry[])
      : [];

    const nextHistory: SupportStatusHistoryEntry[] = [
      ...existingHistory,
      {
        status: 'CLOSED',
        changedAt: new Date().toISOString(),
        actorType: 'user',
        note: 'Closed by requester',
      },
    ];

    const updated = await this.prisma.supportTicket.update({
      where: { id: ticketId },
      data: {
        status: 'CLOSED',
        statusHistory: nextHistory as unknown as Prisma.InputJsonValue,
      },
      include: {
        relatedListing: {
          select: {
            id: true,
            title: true,
            price: true,
            currency: true,
          },
        },
      },
    });

    return this.normalizeTicket(updated);
  }

  // ---------------------------------------------------------------------------
  // Admin Support Management
  // ---------------------------------------------------------------------------

  async listTicketsForAdmin(query: GetSupportTicketsQueryDto) {
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;
    const skip = (page - 1) * limit;

    const where: Record<string, unknown> = {
      ...(query.status ? { status: query.status } : {}),
      ...(query.category ? { category: query.category } : {}),
    };

    const [items, total] = await Promise.all([
      this.prisma.supportTicket.findMany({
        where,
        orderBy: { createdAt: 'desc' },
        skip,
        take: limit,
        include: {
          user: {
            select: { id: true, fullName: true, phone: true, email: true },
          },
          relatedListing: {
            select: { id: true, title: true, price: true, currency: true },
          },
        },
      }),
      this.prisma.supportTicket.count({ where }),
    ]);

    return {
      items: items.map((item) => this.normalizeTicket(item)),
      pagination: {
        page,
        limit,
        total,
        totalPages: Math.ceil(total / limit),
      },
    };
  }

  async getTicketForAdmin(ticketId: string) {
    const ticket = await this.prisma.supportTicket.findUnique({
      where: { id: ticketId },
      include: {
        user: {
          select: { id: true, fullName: true, phone: true, email: true },
        },
        relatedListing: {
          select: { id: true, title: true, price: true, currency: true },
        },
      },
    });

    if (!ticket) {
      throw new NotFoundException('Support ticket not found');
    }

    return this.normalizeTicket(ticket);
  }

  async updateTicketByAdmin(
    staffId: string,
    staffName: string | undefined,
    ticketId: string,
    dto: AdminUpdateSupportTicketDto,
  ) {
    const ticket = await this.prisma.supportTicket.findUnique({
      where: { id: ticketId },
    });

    if (!ticket) {
      throw new NotFoundException('Support ticket not found');
    }

    const nowIso = new Date().toISOString();
    const existingHistory = Array.isArray(ticket.statusHistory)
      ? (ticket.statusHistory as unknown as SupportStatusHistoryEntry[])
      : [];
    const existingResponses = Array.isArray(ticket.responses)
      ? (ticket.responses as unknown as SupportResponseEntry[])
      : [];

    const nextHistory =
      dto.status && dto.status !== ticket.status
        ? [
            ...existingHistory,
            {
              status: dto.status,
              changedAt: nowIso,
              actorType: 'staff' as const,
              note: dto.adminNotes?.trim() || null,
            },
          ]
        : existingHistory;

    const nextResponses = dto.responseMessage?.trim()
      ? [
          ...existingResponses,
          {
            id: crypto.randomUUID(),
            senderType: 'staff' as const,
            senderName: staffName ?? 'Deal One Support',
            message: dto.responseMessage.trim(),
            attachments: [],
            createdAt: nowIso,
          },
        ]
      : existingResponses;

    return this.prisma.$transaction(async (tx) => {
      const updated = await tx.supportTicket.update({
        where: { id: ticketId },
        data: {
          ...(dto.status ? { status: dto.status } : {}),
          ...(dto.adminNotes !== undefined
            ? { adminNotes: dto.adminNotes.trim() || null }
            : {}),
          statusHistory: nextHistory as unknown as Prisma.InputJsonValue,
          responses: nextResponses as unknown as Prisma.InputJsonValue,
        },
        include: {
          user: {
            select: { id: true, fullName: true, phone: true, email: true },
          },
          relatedListing: {
            select: { id: true, title: true, price: true, currency: true },
          },
        },
      });

      if ((tx as any).auditLog?.create) {
        await (tx as any).auditLog.create({
          data: {
            actorType: 'staff',
            actorId: staffId,
            action: 'SUPPORT_TICKET_UPDATED_BY_ADMIN',
            targetEntity: 'support_ticket',
            targetId: ticketId,
            diffPayload: {
              previousStatus: ticket.status,
              newStatus: updated.status,
              hasResponse: Boolean(dto.responseMessage?.trim()),
            },
          },
        });
      }

      return this.normalizeTicket(updated);
    });
  }

  // ---------------------------------------------------------------------------
  // Legal Documents
  // ---------------------------------------------------------------------------

  async getLegalDocument(type: 'terms' | 'privacy') {
    const item = await this.prisma.cmsItem.findFirst({
      where: {
        type,
        status: 'published',
        isActive: true,
      },
      orderBy: [{ updatedAt: 'desc' }, { createdAt: 'desc' }],
    });

    if (item && (item.bodyAr || item.bodyEn)) {
      const revisionsCount = Array.isArray(item.revisions)
        ? item.revisions.length
        : 0;
      const version = `v${Math.max(1, revisionsCount + 1)}.0`;
      return {
        type,
        slug: item.slug,
        version,
        updatedAt: item.updatedAt,
        isOfficialContent: true,
        requiresLegalApproval: false,
        titleAr: item.titleAr,
        titleEn: item.titleEn,
        bodyAr: item.bodyAr,
        bodyEn: item.bodyEn,
        noticeAr: null,
        noticeEn: null,
        draftSections: [],
      };
    }

    const isTerms = type === 'terms';
    return {
      type,
      slug: isTerms ? 'terms-and-conditions' : 'privacy-policy',
      version: 'pending-approval',
      updatedAt: null,
      isOfficialContent: false,
      requiresLegalApproval: true,
      titleAr: isTerms ? 'الشروط والأحكام' : 'سياسة الخصوصية',
      titleEn: isTerms ? 'Terms & Conditions' : 'Privacy Policy',
      bodyAr: null,
      bodyEn: null,
      noticeAr: isTerms
        ? 'لم يتم نشر النسخة الرسمية المعتمدة من الشروط والأحكام في نظام إدارة المحتوى (CMS) بعد. يتطلب نشر النص الرسمي مراجعة واعتماد الفريق القانوني عبر لوحة الإدارة.'
        : 'لم يتم نشر النسخة الرسمية المعتمدة من سياسة الخصوصية في نظام إدارة المحتوى (CMS) بعد. يتطلب نشر النص الرسمي مراجعة واعتماد الفريق القانوني عبر لوحة الإدارة.',
      noticeEn: isTerms
        ? 'The official Terms & Conditions document has not been published in the CMS yet. Official legal copy requires legal team approval and publishing via the Admin Console.'
        : 'The official Privacy Policy document has not been published in the CMS yet. Official legal copy requires legal team approval and publishing via the Admin Console.',
      draftSections: isTerms ? TERMS_DRAFT_SECTIONS : PRIVACY_DRAFT_SECTIONS,
    };
  }
}
