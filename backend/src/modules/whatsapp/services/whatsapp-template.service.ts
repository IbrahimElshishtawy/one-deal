import {
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { WhatsAppTemplate } from '@prisma/client';
import { PrismaService } from '../../../core/database/prisma.service';
import { SecurityAuditService } from '../../../core/security/security-audit.service';
import {
  CreateWhatsAppTemplateDto,
  UpdateWhatsAppTemplateDto,
} from '../dto/whatsapp.dto';

const DEFAULT_TEMPLATES: Array<{
  key: string;
  name: string;
  category: string;
  language: string;
  body: string;
  variables: string[];
  providerTemplateName?: string;
}> = [
  {
    key: 'auth_otp',
    name: 'OTP Verification Code (AR)',
    category: 'OTP',
    language: 'ar',
    body: 'رمز التحقق الخاص بك في Deal One هو {{code}}. صالح لمدة {{expiry_minutes}} دقائق. لا تشارك هذا الرمز مع أي شخص.',
    variables: ['code', 'expiry_minutes'],
    providerTemplateName: 'auth_otp',
  },
  {
    key: 'welcome_customer',
    name: 'Welcome Customer (AR)',
    category: 'TRANSACTIONAL',
    language: 'ar',
    body: 'مرحباً {{name}} في Deal One! يسعدنا انضمامك إلينا. يمكنك التواصل معنا في أي وقت للمساعدة.',
    variables: ['name'],
  },
  {
    key: 'promo_announcement',
    name: 'Promotional Announcement (AR)',
    category: 'MARKETING',
    language: 'ar',
    body: 'مرحباً {{name}}، {{headline}} — اكتشف أحدث العروض الآن على Deal One.',
    variables: ['name', 'headline'],
  },
];

@Injectable()
export class WhatsAppTemplateService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly securityAudit: SecurityAuditService,
  ) {}

  async ensureDefaultTemplates(): Promise<void> {
    const existingCount = await this.prisma.whatsAppTemplate.count();
    if (existingCount > 0) return;

    for (const tpl of DEFAULT_TEMPLATES) {
      await this.prisma.whatsAppTemplate.upsert({
        where: { key: tpl.key },
        update: {},
        create: {
          key: tpl.key,
          name: tpl.name,
          category: tpl.category,
          language: tpl.language,
          body: tpl.body,
          variables: tpl.variables,
          providerTemplateName: tpl.providerTemplateName ?? null,
          isActive: true,
        },
      });
    }
  }

  async listTemplates(category?: string): Promise<WhatsAppTemplate[]> {
    await this.ensureDefaultTemplates();
    return this.prisma.whatsAppTemplate.findMany({
      where: category ? { category } : undefined,
      orderBy: [{ category: 'asc' }, { updatedAt: 'desc' }],
    });
  }

  async getTemplateById(id: string): Promise<WhatsAppTemplate> {
    const tpl = await this.prisma.whatsAppTemplate.findUnique({
      where: { id },
    });
    if (!tpl) {
      throw new NotFoundException('WhatsApp template not found.');
    }
    return tpl;
  }

  async getOtpTemplate(): Promise<WhatsAppTemplate | null> {
    await this.ensureDefaultTemplates();
    return this.prisma.whatsAppTemplate.findFirst({
      where: { category: 'OTP', isActive: true },
      orderBy: { updatedAt: 'desc' },
    });
  }

  async createTemplate(
    dto: CreateWhatsAppTemplateDto,
    staffId: string,
    ipAddress?: string,
    userAgent?: string,
  ): Promise<WhatsAppTemplate> {
    const normalizedKey = dto.key.trim().toLowerCase().replace(/\s+/g, '_');
    const existing = await this.prisma.whatsAppTemplate.findUnique({
      where: { key: normalizedKey },
    });
    if (existing) {
      throw new ConflictException(
        `Template with key "${normalizedKey}" already exists.`,
      );
    }

    const extractedVars =
      dto.variables && dto.variables.length > 0
        ? dto.variables
        : this.extractVariables(dto.body);

    const created = await this.prisma.whatsAppTemplate.create({
      data: {
        key: normalizedKey,
        name: dto.name.trim(),
        category: dto.category || 'TRANSACTIONAL',
        language: dto.language || 'ar',
        body: dto.body,
        variables: extractedVars,
        providerTemplateName: dto.providerTemplateName?.trim() || null,
        isActive: dto.isActive ?? true,
        createdByStaffId: staffId,
      },
    });

    await this.securityAudit.logEvent({
      action: 'WHATSAPP_TEMPLATE_CREATED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'WhatsAppTemplate',
      targetId: created.id,
      ipAddress,
      userAgent,
      metadata: { key: created.key, category: created.category },
    });

    return created;
  }

  async updateTemplate(
    id: string,
    dto: UpdateWhatsAppTemplateDto,
    staffId: string,
    ipAddress?: string,
    userAgent?: string,
  ): Promise<WhatsAppTemplate> {
    const existing = await this.getTemplateById(id);

    const nextBody = dto.body ?? existing.body;
    const nextVariables =
      dto.variables !== undefined
        ? dto.variables
        : dto.body !== undefined
          ? this.extractVariables(nextBody)
          : (existing.variables as string[]);

    const updated = await this.prisma.whatsAppTemplate.update({
      where: { id },
      data: {
        ...(dto.name !== undefined ? { name: dto.name.trim() } : {}),
        ...(dto.category !== undefined ? { category: dto.category } : {}),
        ...(dto.language !== undefined ? { language: dto.language } : {}),
        ...(dto.body !== undefined ? { body: dto.body } : {}),
        variables: nextVariables,
        ...(dto.providerTemplateName !== undefined
          ? { providerTemplateName: dto.providerTemplateName?.trim() || null }
          : {}),
        ...(dto.isActive !== undefined ? { isActive: dto.isActive } : {}),
      },
    });

    await this.securityAudit.logEvent({
      action: 'WHATSAPP_TEMPLATE_UPDATED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'WhatsAppTemplate',
      targetId: updated.id,
      ipAddress,
      userAgent,
      metadata: { key: updated.key },
    });

    return updated;
  }

  extractVariables(body: string): string[] {
    const matches = new Set<string>();
    const regex = /\{\{\s*([a-zA-Z0-9_]+)\s*\}\}/g;
    let match: RegExpExecArray | null;
    while ((match = regex.exec(body)) !== null) {
      matches.add(match[1]);
    }
    return Array.from(matches);
  }

  renderBody(body: string, variables: Record<string, string> = {}): string {
    return body.replace(/\{\{\s*([a-zA-Z0-9_]+)\s*\}\}/g, (_full, key) => {
      const value = variables[key];
      return value !== undefined && value !== null ? String(value) : '';
    });
  }
}
