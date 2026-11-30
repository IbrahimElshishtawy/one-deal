import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../../core/database/prisma.service';
import { CreateSupportTicketDto } from './dto/create-support-ticket.dto';
import { GetSupportTicketsQueryDto } from './dto/get-support-tickets-query.dto';

const DEFAULT_FAQ_ITEMS = [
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
    sortOrder: 1,
  },
  {
    id: 'faq-inspection-booking',
    slug: 'inspection-booking',
    titleAr: 'كيف أحجز أو ألغي موعد معاينة؟',
    titleEn: 'How do I book or cancel an inspection appointment?',
    bodyAr:
      'يمكنك حجز المعاينة مباشرة من صفحة الإعلان، ومتابعة جميع طلباتك ومواعيدك أو إلغائها من صفحة «طلباتي ومعايناتي».',
    bodyEn:
      'You can schedule an inspection directly from any eligible listing page, and track or cancel your appointments in "My Orders & Inspections".',
    category: 'bookings',
    sortOrder: 2,
  },
  {
    id: 'faq-account-security',
    slug: 'account-security',
    titleAr: 'كيف أحمي حسابي وأنهي الجلسات النشطة؟',
    titleEn: 'How do I secure my account and manage active sessions?',
    bodyAr:
      'من الإعدادات > إعدادات الحساب > أمان الحساب، يمكنك تغيير كلمة المرور ومراجعة الأجهزة المتصلة وإنهاء أي جلسة غير معروفة.',
    bodyEn:
      'Go to Settings > Account Settings > Account Security to change your password, inspect active sessions, and revoke any unrecognized device.',
    category: 'account',
    sortOrder: 3,
  },
  {
    id: 'faq-report-issue',
    slug: 'report-issue',
    titleAr: 'كيف أقدّم شكوى أو أبلّغ عن مشكلة تقنية؟',
    titleEn: 'How do I submit a complaint or report a technical issue?',
    bodyAr:
      'استخدم زر «تقديم شكوى» أو «الإبلاغ عن مشكلة» داخل مركز المساعدة لفتح تذكرة دعم ومتابعة حالتها مباشرة.',
    bodyEn:
      'Use "Submit a Complaint" or "Report a Technical Issue" in the Help Center to create a support ticket and track its status.',
    category: 'support',
    sortOrder: 4,
  },
];

@Injectable()
export class SupportService {
  constructor(private readonly prisma: PrismaService) {}

  async getFaq() {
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

    if (cmsFaqs.length > 0) {
      return {
        isFromCms: true,
        items: cmsFaqs.map((item) => ({
          id: item.id,
          slug: item.slug,
          titleAr: item.titleAr,
          titleEn: item.titleEn,
          bodyAr: item.bodyAr ?? '',
          bodyEn: item.bodyEn ?? '',
          category: item.placement ?? 'general',
          sortOrder: item.sortOrder,
          updatedAt: item.updatedAt,
        })),
      };
    }

    return {
      isFromCms: false,
      items: DEFAULT_FAQ_ITEMS,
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
      items,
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

    return ticket;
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

    return this.prisma.$transaction(async (tx) => {
      const created = await tx.supportTicket.create({
        data: {
          userId,
          subject: dto.subject.trim(),
          description: dto.description.trim(),
          category: dto.category,
          relatedListingId: dto.relatedListingId ?? null,
          attachments: cleanedAttachments,
          status: 'OPEN',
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
              category: created.category,
              relatedListingId: created.relatedListingId,
            },
          },
        });
      }

      return created;
    });
  }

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
    };
  }
}
