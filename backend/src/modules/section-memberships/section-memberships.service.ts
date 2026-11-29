import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  HttpException,
  HttpStatus,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../../core/database/prisma.service';
import { AuthenticatedStaff } from '../admin-auth/types/authenticated-staff.type';
import {
  ActivityConfiguration,
  DocumentRequirementConfig,
  OnboardingFieldConfig,
} from './membership-catalog.config';
import {
  ACTIVE_IN_FLIGHT_APPLICATION_STATUSES,
  assertValidMembershipTransition,
  MembershipStatus,
  MembershipVerificationLevel,
} from './membership-state-machine';
import {
  AdminApproveApplicationDto,
  AdminListMembershipApplicationsQueryDto,
  AdminRejectApplicationDto,
  AdminRequestInfoDto,
  AdminRestoreMembershipDto,
  AdminSuspendMembershipDto,
  AdminUpdateActivityTypeDto,
  AdminUpdateSectionConfigDto,
  CreateMembershipApplicationDto,
  ResubmitMembershipApplicationDto,
  UpdateMembershipApplicationDto,
  UploadMembershipDocumentDto,
} from './dto/section-membership.dto';

const SLUG_ALIASES: Record<string, string> = {
  'real-estate': 'real-estate',
  real_estate: 'real-estate',
  realestate: 'real-estate',
  services: 'services',
  'home-services': 'services',
  home_services: 'services',
  engineering: 'services',
  'building-materials': 'building-materials',
  building_materials: 'building-materials',
  construction: 'building-materials',
  materials: 'building-materials',
  'home-appliances': 'home-appliances',
  home_appliances: 'home-appliances',
  appliances: 'home-appliances',
  decor: 'home-appliances',
  cars: 'cars',
  automotive: 'cars',
  vehicles: 'cars',
  fashion: 'fashion',
  clothes: 'fashion',
  accessories: 'fashion',
};

const ALLOWED_DOCUMENT_MIME_TYPES = new Set([
  'image/jpeg',
  'image/png',
  'image/webp',
  'application/pdf',
]);

@Injectable()
export class SectionMembershipsService {
  private readonly submissionRateBucket = new Map<string, number[]>();

  constructor(private readonly prisma: PrismaService) {}

  normalizeSectionSlug(raw: string): string {
    const cleaned = (raw || '').trim().toLowerCase();
    return SLUG_ALIASES[cleaned] ?? cleaned;
  }

  private enforceRateLimit(userId: string, maxRequests = 10, windowMs = 60_000): void {
    const now = Date.now();
    const recent = (this.submissionRateBucket.get(userId) ?? []).filter(
      (ts) => now - ts < windowMs,
    );
    if (recent.length >= maxRequests) {
      throw new HttpException(
        {
          code: 'RATE_LIMIT_EXCEEDED',
          message: 'Too many membership requests. Please wait a minute and try again.',
        },
        HttpStatus.TOO_MANY_REQUESTS,
      );
    }
    recent.push(now);
    this.submissionRateBucket.set(userId, recent);
  }

  // ---------------------------------------------------------------------------
  // PUBLIC / AUTHENTICATED SECTION & ONBOARDING CONFIG APIs
  // ---------------------------------------------------------------------------

  async listSections() {
    const sections = await this.prisma.section.findMany({
      where: { isActive: true },
      orderBy: { sortOrder: 'asc' },
      include: {
        activityTypes: {
          where: { isActive: true },
          orderBy: { sortOrder: 'asc' },
          select: {
            id: true,
            slug: true,
            nameAr: true,
            nameEn: true,
            descriptionAr: true,
            descriptionEn: true,
          },
        },
      },
    });
    return { items: sections, total: sections.length };
  }

  async getSectionBySlug(rawSlug: string) {
    const slug = this.normalizeSectionSlug(rawSlug);
    const section = await this.prisma.section.findUnique({
      where: { slug },
      include: {
        activityTypes: {
          where: { isActive: true },
          orderBy: { sortOrder: 'asc' },
          include: {
            activityPermissions: {
              include: { permission: true },
            },
          },
        },
      },
    });
    if (!section) {
      throw new NotFoundException(`Section '${rawSlug}' not found.`);
    }
    return section;
  }

  async getSectionBusinessTypes(rawSlug: string) {
    const section = await this.getSectionBySlug(rawSlug);
    const items = section.activityTypes.map((act) => ({
      id: act.id,
      sectionId: act.sectionId,
      slug: act.slug,
      nameAr: act.nameAr,
      nameEn: act.nameEn,
      descriptionAr: act.descriptionAr,
      descriptionEn: act.descriptionEn,
      isActive: act.isActive,
      permissions: act.activityPermissions.map((ap) => ap.permission.code),
      configuration: act.configuration,
    }));
    return {
      section: {
        id: section.id,
        slug: section.slug,
        nameAr: section.nameAr,
        nameEn: section.nameEn,
        joinCtaAr: section.joinCtaAr,
        joinCtaEn: section.joinCtaEn,
        onboardingEnabled: section.onboardingEnabled,
      },
      items,
      total: items.length,
    };
  }

  async getSectionOnboardingConfig(rawSlug: string) {
    const section = await this.getSectionBySlug(rawSlug);
    return {
      section: {
        id: section.id,
        slug: section.slug,
        nameAr: section.nameAr,
        nameEn: section.nameEn,
        descriptionAr: section.descriptionAr,
        descriptionEn: section.descriptionEn,
        joinCtaAr: section.joinCtaAr,
        joinCtaEn: section.joinCtaEn,
        isActive: section.isActive,
        onboardingEnabled: section.onboardingEnabled,
        resubmissionCooldownHrs: section.resubmissionCooldownHrs,
        maxResubmissions: section.maxResubmissions,
      },
      activityTypes: section.activityTypes.map((act) => {
        const cfg = (act.configuration ?? {}) as Partial<ActivityConfiguration>;
        return {
          id: act.id,
          slug: act.slug,
          nameAr: act.nameAr,
          nameEn: act.nameEn,
          descriptionAr: act.descriptionAr,
          descriptionEn: act.descriptionEn,
          requiresCommercialRegister: Boolean(cfg.requiresCommercialRegister),
          requiresTaxId: Boolean(cfg.requiresTaxId),
          requiresNationalId: cfg.requiresNationalId ?? true,
          requiresProfessionalLicense: Boolean(cfg.requiresProfessionalLicense),
          allowedListingKinds: cfg.allowedListingKinds ?? [],
          dashboardTools: cfg.dashboardTools ?? [],
          fields: cfg.fields ?? [],
          documents: cfg.documents ?? [],
          permissions: act.activityPermissions.map((ap) => ap.permission.code),
        };
      }),
    };
  }

  // ---------------------------------------------------------------------------
  // USER MEMBERSHIP & PERMISSION APIs
  // ---------------------------------------------------------------------------

  async getMySectionMemberships(userId: string) {
    const [sections, memberships, applications, legacyPermissions] =
      await Promise.all([
        this.prisma.section.findMany({
          where: { isActive: true },
          orderBy: { sortOrder: 'asc' },
        }),
        this.prisma.sectionMembership.findMany({
          where: { userId },
          include: {
            section: true,
            activityType: {
              include: {
                activityPermissions: { include: { permission: true } },
              },
            },
          },
          orderBy: { updatedAt: 'desc' },
        }),
        this.prisma.membershipApplication.findMany({
          where: { userId },
          include: {
            section: true,
            activityType: true,
            documents: true,
          },
          orderBy: { updatedAt: 'desc' },
        }),
        this.getLegacyApprovedCategorySlugs(userId),
      ]);

    const items = sections.map((section) => {
      const sectionMemberships = memberships.filter(
        (m) => m.sectionId === section.id,
      );
      const latestApp = applications.find((a) => a.sectionId === section.id);

      // Priority: APPROVED > SUSPENDED > UNDER_REVIEW > PENDING > NEEDS_MORE_INFORMATION > DRAFT > REJECTED > NOT_APPLIED
      const approved = sectionMemberships.find(
        (m) => m.status === MembershipStatus.APPROVED,
      );
      const suspended = sectionMemberships.find(
        (m) => m.status === MembershipStatus.SUSPENDED,
      );

      let effectiveStatus: string = MembershipStatus.NOT_APPLIED;
      let activeMembership = approved ?? suspended ?? sectionMemberships[0] ?? null;
      let permissions: string[] = [];
      let dashboardTools: string[] = [];

      if (approved) {
        effectiveStatus = MembershipStatus.APPROVED;
        permissions = approved.activityType.activityPermissions.map(
          (ap) => ap.permission.code,
        );
        const cfg = (approved.activityType.configuration ?? {}) as Partial<ActivityConfiguration>;
        dashboardTools = cfg.dashboardTools ?? [];
      } else if (suspended) {
        effectiveStatus = MembershipStatus.SUSPENDED;
        permissions = [];
        dashboardTools = [];
      } else if (latestApp) {
        effectiveStatus = latestApp.status;
      } else if (legacyPermissions.has(section.slug)) {
        // Backward compatibility for existing approved Real Estate / legacy category sellers
        effectiveStatus = MembershipStatus.APPROVED;
        permissions = [
          'listing.create',
          'listing.update_own',
          'listing.delete_own',
          'listing.publish',
          'inquiry.manage_own',
          'chat.access',
          'analytics.view',
        ];
        dashboardTools = ['my_listings', 'add_property', 'inquiries', 'chats', 'statistics'];
      }

      return {
        section: {
          id: section.id,
          slug: section.slug,
          nameAr: section.nameAr,
          nameEn: section.nameEn,
          joinCtaAr: section.joinCtaAr,
          joinCtaEn: section.joinCtaEn,
          onboardingEnabled: section.onboardingEnabled,
        },
        status: effectiveStatus,
        isApproved: effectiveStatus === MembershipStatus.APPROVED,
        membership: activeMembership
          ? {
              id: activeMembership.id,
              status: activeMembership.status,
              verificationLevel: activeMembership.verificationLevel,
              approvedAt: activeMembership.approvedAt,
              suspendedAt: activeMembership.suspendedAt,
              suspensionReason: activeMembership.suspensionReason,
              activityType: {
                id: activeMembership.activityType.id,
                slug: activeMembership.activityType.slug,
                nameAr: activeMembership.activityType.nameAr,
                nameEn: activeMembership.activityType.nameEn,
              },
            }
          : null,
        latestApplication: latestApp ? this.sanitizeApplicationForUser(latestApp) : null,
        permissions,
        dashboardTools,
      };
    });

    return {
      items,
      approvedSections: items
        .filter((i) => i.isApproved)
        .map((i) => i.section.slug),
    };
  }

  async getMySectionMembership(userId: string, rawSlug: string) {
    const slug = this.normalizeSectionSlug(rawSlug);
    const all = await this.getMySectionMemberships(userId);
    const match = all.items.find((i) => i.section.slug === slug);
    if (!match) {
      throw new NotFoundException(`Section '${rawSlug}' not found.`);
    }
    return match;
  }

  async getMyPermissions(userId: string) {
    const memberships = await this.getMySectionMemberships(userId);
    const bySection: Record<string, string[]> = {};
    for (const item of memberships.items) {
      bySection[item.section.slug] = item.isApproved ? item.permissions : [];
    }
    return {
      userId,
      approvedSections: memberships.approvedSections,
      sections: bySection,
    };
  }

  async getMySectionPermissions(userId: string, rawSlug: string) {
    const item = await this.getMySectionMembership(userId, rawSlug);
    return {
      userId,
      sectionSlug: item.section.slug,
      status: item.status,
      isApproved: item.isApproved,
      permissions: item.isApproved ? item.permissions : [],
      dashboardTools: item.isApproved ? item.dashboardTools : [],
    };
  }

  /**
   * Authoritative server-side permission check for protected operations.
   * Never trusts client-provided flags; checks DB membership + status + permission.
   */
  async assertUserHasSectionPermission(
    userId: string,
    rawSectionSlug: string,
    requiredPermission: string,
  ): Promise<{ sectionSlug: string; permissions: string[]; membershipId?: string }> {
    const slug = this.normalizeSectionSlug(rawSectionSlug);
    const section = await this.prisma.section.findUnique({
      where: { slug },
      select: { id: true, slug: true, isActive: true },
    });
    if (!section || !section.isActive) {
      throw new ForbiddenException({
        code: 'SECTION_UNAVAILABLE',
        message: `Section '${rawSectionSlug}' is not available.`,
      });
    }

    const memberships = await this.prisma.sectionMembership.findMany({
      where: { userId, sectionId: section.id },
      include: {
        activityType: {
          include: {
            activityPermissions: { include: { permission: true } },
          },
        },
      },
    });

    // If explicitly suspended in this section, immediately deny even if legacy rows exist.
    const suspended = memberships.find(
      (m) => m.status === MembershipStatus.SUSPENDED,
    );
    if (suspended) {
      throw new ForbiddenException({
        code: 'SECTION_MEMBERSHIP_SUSPENDED',
        message:
          suspended.suspensionReason ||
          `Your membership in '${slug}' is suspended.`,
        sectionSlug: slug,
      });
    }

    const approved = memberships.find(
      (m) => m.status === MembershipStatus.APPROVED,
    );
    if (approved) {
      const perms = approved.activityType.activityPermissions.map(
        (ap) => ap.permission.code,
      );
      if (!perms.includes(requiredPermission)) {
        throw new ForbiddenException({
          code: 'MISSING_SECTION_PERMISSION',
          message: `Your activity '${approved.activityType.slug}' in '${slug}' lacks permission '${requiredPermission}'.`,
          sectionSlug: slug,
          requiredPermission,
        });
      }
      return { sectionSlug: slug, permissions: perms, membershipId: approved.id };
    }

    // Legacy compatibility: allow if user has an explicitly APPROVED SellerCategoryPermission for this exact section
    const legacy = await this.getLegacyApprovedCategorySlugs(userId);
    if (legacy.has(slug)) {
      return {
        sectionSlug: slug,
        permissions: [
          'listing.create',
          'listing.update_own',
          'listing.delete_own',
          'listing.publish',
          'inquiry.manage_own',
          'chat.access',
          'analytics.view',
        ],
      };
    }

    throw new ForbiddenException({
      code: 'SECTION_MEMBERSHIP_REQUIRED',
      message: `An approved membership in section '${slug}' is required for '${requiredPermission}'.`,
      sectionSlug: slug,
      requiredPermission,
    });
  }

  private async getLegacyApprovedCategorySlugs(userId: string): Promise<Set<string>> {
    const accounts = await this.prisma.account.findMany({
      where: {
        ownerUserId: userId,
        isActive: true,
        deletedAt: null,
        verificationStatus: 'approved',
      },
      select: {
        categoryPermissions: {
          where: { status: 'APPROVED' },
          select: { categorySlug: true },
        },
      },
    });
    const slugs = new Set<string>();
    for (const acc of accounts) {
      for (const perm of acc.categoryPermissions) {
        slugs.add(this.normalizeSectionSlug(perm.categorySlug));
      }
    }
    return slugs;
  }

  // ---------------------------------------------------------------------------
  // USER APPLICATION LIFECYCLE APIs
  // ---------------------------------------------------------------------------

  async listMyApplications(userId: string) {
    const apps = await this.prisma.membershipApplication.findMany({
      where: { userId },
      include: {
        section: true,
        activityType: true,
        documents: true,
      },
      orderBy: { updatedAt: 'desc' },
    });
    return {
      items: apps.map((a) => this.sanitizeApplicationForUser(a)),
      total: apps.length,
    };
  }

  async getMyApplicationById(userId: string, applicationId: string) {
    const app = await this.prisma.membershipApplication.findUnique({
      where: { id: applicationId },
      include: {
        section: true,
        activityType: true,
        documents: true,
      },
    });
    if (!app) {
      throw new NotFoundException('Membership application not found.');
    }
    if (app.userId !== userId) {
      throw new ForbiddenException('You do not have access to this application.');
    }
    return this.sanitizeApplicationForUser(app);
  }

  async createApplication(
    userId: string,
    rawSectionSlug: string,
    dto: CreateMembershipApplicationDto,
  ) {
    this.enforceRateLimit(userId);
    const slug = this.normalizeSectionSlug(rawSectionSlug);

    if (dto.idempotencyKey) {
      const existingByKey = await this.prisma.membershipApplication.findUnique({
        where: { idempotencyKey: dto.idempotencyKey },
        include: { section: true, activityType: true, documents: true },
      });
      if (existingByKey) {
        if (existingByKey.userId !== userId) {
          throw new ConflictException('Idempotency key already used.');
        }
        return this.sanitizeApplicationForUser(existingByKey);
      }
    }

    const section = await this.prisma.section.findUnique({
      where: { slug },
      include: { activityTypes: { where: { isActive: true } } },
    });
    if (!section || !section.isActive || !section.onboardingEnabled) {
      throw new BadRequestException(
        `Onboarding is currently unavailable for section '${rawSectionSlug}'.`,
      );
    }

    const activity = section.activityTypes.find(
      (a) =>
        (dto.activityTypeId && a.id === dto.activityTypeId) ||
        (dto.activityTypeSlug && a.slug === dto.activityTypeSlug),
    );
    if (!activity) {
      throw new BadRequestException(
        'A valid active business activity type for this section is required.',
      );
    }

    // Prevent duplicate active membership for the same user & activity
    const existingMembership = await this.prisma.sectionMembership.findUnique({
      where: {
        uq_user_section_activity_membership: {
          userId,
          sectionId: section.id,
          activityTypeId: activity.id,
        },
      },
    });
    if (existingMembership?.status === MembershipStatus.APPROVED) {
      throw new ConflictException({
        code: 'MEMBERSHIP_ALREADY_APPROVED',
        message: 'You already have an approved membership for this activity in this section.',
      });
    }
    if (existingMembership?.status === MembershipStatus.SUSPENDED) {
      throw new ForbiddenException({
        code: 'MEMBERSHIP_SUSPENDED',
        message:
          'Your membership in this section is suspended. Please contact support.',
      });
    }

    // Prevent duplicate in-flight applications in the same section & activity
    const inFlight = await this.prisma.membershipApplication.findFirst({
      where: {
        userId,
        sectionId: section.id,
        activityTypeId: activity.id,
        status: { in: Array.from(ACTIVE_IN_FLIGHT_APPLICATION_STATUSES) },
      },
    });
    if (inFlight) {
      throw new ConflictException({
        code: 'DUPLICATE_ACTIVE_APPLICATION',
        message: 'You already have an active application in progress for this section.',
        applicationId: inFlight.id,
        status: inFlight.status,
      });
    }

    const created = await this.prisma.$transaction(async (tx) => {
      const app = await tx.membershipApplication.create({
        data: {
          userId,
          sectionId: section.id,
          activityTypeId: activity.id,
          membershipId: existingMembership?.id ?? null,
          status: MembershipStatus.DRAFT,
          applicationData: (dto.applicationData ?? {}) as any,
          idempotencyKey: dto.idempotencyKey ?? null,
        },
        include: { section: true, activityType: true, documents: true },
      });

      await tx.membershipAuditLog.create({
        data: {
          applicationId: app.id,
          membershipId: app.membershipId,
          sectionSlug: section.slug,
          actorType: 'user',
          actorUserId: userId,
          action: 'APPLICATION_CREATED',
          previousStatus: MembershipStatus.NOT_APPLIED,
          newStatus: MembershipStatus.DRAFT,
          metadata: { activitySlug: activity.slug } as any,
        },
      });

      return app;
    });

    return this.sanitizeApplicationForUser(created);
  }

  async updateApplication(
    userId: string,
    applicationId: string,
    dto: UpdateMembershipApplicationDto,
  ) {
    const app = await this.prisma.membershipApplication.findUnique({
      where: { id: applicationId },
      include: { section: true, activityType: true, documents: true },
    });
    if (!app) {
      throw new NotFoundException('Membership application not found.');
    }
    if (app.userId !== userId) {
      throw new ForbiddenException('You cannot modify another user application.');
    }
    if (
      app.status !== MembershipStatus.DRAFT &&
      app.status !== MembershipStatus.NEEDS_MORE_INFORMATION
    ) {
      throw new BadRequestException(
        `Application in status '${app.status}' cannot be edited.`,
      );
    }

    let nextActivityTypeId = app.activityTypeId;
    if (dto.activityTypeId && dto.activityTypeId !== app.activityTypeId) {
      const act = await this.prisma.businessActivityType.findFirst({
        where: {
          id: dto.activityTypeId,
          sectionId: app.sectionId,
          isActive: true,
        },
      });
      if (!act) {
        throw new BadRequestException(
          'Selected activity type does not belong to this section.',
        );
      }
      nextActivityTypeId = act.id;
    }

    const mergedData = {
      ...((app.applicationData as Record<string, unknown>) ?? {}),
      ...(dto.applicationData ?? {}),
    };

    const updated = await this.prisma.membershipApplication.update({
      where: { id: app.id },
      data: {
        activityTypeId: nextActivityTypeId,
        applicationData: mergedData as any,
      },
      include: { section: true, activityType: true, documents: true },
    });

    return this.sanitizeApplicationForUser(updated);
  }

  async uploadDocument(
    userId: string,
    applicationId: string,
    dto: UploadMembershipDocumentDto,
  ) {
    const app = await this.prisma.membershipApplication.findUnique({
      where: { id: applicationId },
      include: { section: true, activityType: true },
    });
    if (!app) {
      throw new NotFoundException('Membership application not found.');
    }
    if (app.userId !== userId) {
      throw new ForbiddenException('You cannot upload documents to another user application.');
    }
    if (
      app.status !== MembershipStatus.DRAFT &&
      app.status !== MembershipStatus.NEEDS_MORE_INFORMATION &&
      app.status !== MembershipStatus.REJECTED
    ) {
      throw new BadRequestException(
        `Documents cannot be uploaded while application is '${app.status}'.`,
      );
    }

    if (!ALLOWED_DOCUMENT_MIME_TYPES.has(dto.mimeType.toLowerCase())) {
      throw new BadRequestException(
        `Unsupported document MIME type '${dto.mimeType}'. Allowed: JPEG, PNG, WEBP, PDF.`,
      );
    }

    const cfg = (app.activityType.configuration ?? {}) as Partial<ActivityConfiguration>;
    const docReq = (cfg.documents ?? []).find(
      (d) => d.documentType === dto.documentType,
    );
    const maxBytes = docReq?.maxFileSizeBytes ?? 10 * 1024 * 1024;
    if (dto.fileSizeBytes > maxBytes) {
      throw new BadRequestException(
        `Document exceeds maximum allowed size (${Math.round(maxBytes / (1024 * 1024))} MB).`,
      );
    }

    const storageKey =
      dto.storageKey ??
      `private/memberships/${app.section.slug}/${userId}/${app.id}/${Date.now()}_${dto.documentType}`;

    const doc = await this.prisma.membershipDocument.create({
      data: {
        applicationId: app.id,
        documentType: dto.documentType,
        storageKey,
        fileUrl: dto.fileUrl,
        originalFileName: dto.originalFileName,
        mimeType: dto.mimeType.toLowerCase(),
        fileSizeBytes: dto.fileSizeBytes,
        status: 'UPLOADED',
      },
    });

    return doc;
  }

  async submitApplication(userId: string, applicationId: string) {
    this.enforceRateLimit(userId);
    const app = await this.prisma.membershipApplication.findUnique({
      where: { id: applicationId },
      include: { section: true, activityType: true, documents: true },
    });
    if (!app) {
      throw new NotFoundException('Membership application not found.');
    }
    if (app.userId !== userId) {
      throw new ForbiddenException('You cannot submit another user application.');
    }

    assertValidMembershipTransition(app.status, MembershipStatus.PENDING);
    this.validateApplicationAgainstConfig(
      app.activityType.configuration as Partial<ActivityConfiguration>,
      (app.applicationData ?? {}) as Record<string, unknown>,
      app.documents,
    );

    const updated = await this.prisma.$transaction(async (tx) => {
      const membership = await tx.sectionMembership.upsert({
        where: {
          uq_user_section_activity_membership: {
            userId,
            sectionId: app.sectionId,
            activityTypeId: app.activityTypeId,
          },
        },
        update: { status: MembershipStatus.PENDING },
        create: {
          userId,
          sectionId: app.sectionId,
          activityTypeId: app.activityTypeId,
          status: MembershipStatus.PENDING,
        },
      });

      const saved = await tx.membershipApplication.update({
        where: { id: app.id },
        data: {
          membershipId: membership.id,
          status: MembershipStatus.PENDING,
          submittedAt: new Date(),
        },
        include: { section: true, activityType: true, documents: true },
      });

      await tx.membershipAuditLog.create({
        data: {
          applicationId: saved.id,
          membershipId: membership.id,
          sectionSlug: app.section.slug,
          actorType: 'user',
          actorUserId: userId,
          action: 'APPLICATION_SUBMITTED',
          previousStatus: app.status,
          newStatus: MembershipStatus.PENDING,
        },
      });

      return saved;
    });

    return this.sanitizeApplicationForUser(updated);
  }

  async resubmitApplication(
    userId: string,
    applicationId: string,
    dto: ResubmitMembershipApplicationDto,
  ) {
    this.enforceRateLimit(userId);
    const app = await this.prisma.membershipApplication.findUnique({
      where: { id: applicationId },
      include: { section: true, activityType: true, documents: true },
    });
    if (!app) {
      throw new NotFoundException('Membership application not found.');
    }
    if (app.userId !== userId) {
      throw new ForbiddenException('You cannot resubmit another user application.');
    }
    if (
      app.status !== MembershipStatus.NEEDS_MORE_INFORMATION &&
      app.status !== MembershipStatus.REJECTED
    ) {
      throw new BadRequestException(
        `Only REJECTED or NEEDS_MORE_INFORMATION applications can be resubmitted (current: ${app.status}).`,
      );
    }

    if (
      app.status === MembershipStatus.REJECTED &&
      app.resubmissionCount >= app.section.maxResubmissions
    ) {
      throw new ForbiddenException({
        code: 'MAX_RESUBMISSIONS_REACHED',
        message: 'Maximum number of resubmissions reached for this section.',
      });
    }

    const mergedData = {
      ...((app.applicationData as Record<string, unknown>) ?? {}),
      ...(dto.applicationData ?? {}),
    };

    this.validateApplicationAgainstConfig(
      app.activityType.configuration as Partial<ActivityConfiguration>,
      mergedData,
      app.documents,
    );

    const updated = await this.prisma.$transaction(async (tx) => {
      const membership = await tx.sectionMembership.upsert({
        where: {
          uq_user_section_activity_membership: {
            userId,
            sectionId: app.sectionId,
            activityTypeId: app.activityTypeId,
          },
        },
        update: { status: MembershipStatus.PENDING },
        create: {
          userId,
          sectionId: app.sectionId,
          activityTypeId: app.activityTypeId,
          status: MembershipStatus.PENDING,
        },
      });

      const saved = await tx.membershipApplication.update({
        where: { id: app.id },
        data: {
          membershipId: membership.id,
          status: MembershipStatus.PENDING,
          applicationData: mergedData as any,
          submittedAt: new Date(),
          rejectionReason: null,
          requestedInfoFields: [],
          requestedInfoMessage: null,
          resubmissionCount: { increment: 1 },
        },
        include: { section: true, activityType: true, documents: true },
      });

      await tx.membershipAuditLog.create({
        data: {
          applicationId: saved.id,
          membershipId: membership.id,
          sectionSlug: app.section.slug,
          actorType: 'user',
          actorUserId: userId,
          action: 'APPLICATION_RESUBMITTED',
          previousStatus: app.status,
          newStatus: MembershipStatus.PENDING,
        },
      });

      return saved;
    });

    return this.sanitizeApplicationForUser(updated);
  }

  private validateApplicationAgainstConfig(
    cfg: Partial<ActivityConfiguration> | null | undefined,
    data: Record<string, unknown>,
    documents: Array<{ documentType: string }>,
  ): void {
    const errors: Array<{ field: string; message: string }> = [];
    const fields: OnboardingFieldConfig[] = cfg?.fields ?? [];
    for (const field of fields) {
      const value = data[field.key];
      if (field.required) {
        if (field.type === 'checkbox') {
          if (value !== true) {
            errors.push({
              field: field.key,
              message: `${field.labelEn} must be accepted.`,
            });
          }
          continue;
        }
        const str = value == null ? '' : String(value).trim();
        if (!str) {
          errors.push({
            field: field.key,
            message: `${field.labelEn} is required.`,
          });
          continue;
        }
        if (field.minLength && str.length < field.minLength) {
          errors.push({
            field: field.key,
            message: `${field.labelEn} must be at least ${field.minLength} characters.`,
          });
        }
        if (field.maxLength && str.length > field.maxLength) {
          errors.push({
            field: field.key,
            message: `${field.labelEn} must be at most ${field.maxLength} characters.`,
          });
        }
      }
    }

    const docReqs: DocumentRequirementConfig[] = cfg?.documents ?? [];
    const uploadedTypes = new Set(documents.map((d) => d.documentType));
    for (const docReq of docReqs) {
      if (docReq.required && !uploadedTypes.has(docReq.documentType)) {
        errors.push({
          field: `document.${docReq.documentType}`,
          message: `Required document '${docReq.labelEn}' (${docReq.documentType}) is missing.`,
        });
      }
    }

    if (errors.length > 0) {
      throw new BadRequestException({
        code: 'ONBOARDING_VALIDATION_FAILED',
        message: 'Please complete all required fields and documents before submitting.',
        errors,
      });
    }
  }

  private sanitizeApplicationForUser(app: any) {
    const { adminNotes: _hiddenAdminNotes, ...safe } = app;
    return safe;
  }

  // ---------------------------------------------------------------------------
  // ADMIN MEMBERSHIP REVIEW & CONFIGURATION APIs
  // ---------------------------------------------------------------------------

  async adminListApplications(query: AdminListMembershipApplicationsQueryDto) {
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;
    const skip = (page - 1) * limit;

    const where: any = {};
    if (query.sectionSlug) {
      where.section = { slug: this.normalizeSectionSlug(query.sectionSlug) };
    }
    if (query.activityTypeId) {
      where.activityTypeId = query.activityTypeId;
    }
    if (query.status) {
      where.status = query.status;
    }
    if (query.search?.trim()) {
      const q = query.search.trim();
      where.OR = [
        { user: { fullName: { contains: q, mode: 'insensitive' } } },
        { user: { phone: { contains: q, mode: 'insensitive' } } },
        { user: { email: { contains: q, mode: 'insensitive' } } },
      ];
    }

    const sortBy = query.sortBy ?? 'createdAt';
    const sortOrder = query.sortOrder ?? 'desc';

    const [items, total] = await Promise.all([
      this.prisma.membershipApplication.findMany({
        where,
        skip,
        take: limit,
        orderBy: { [sortBy]: sortOrder },
        include: {
          user: { select: { id: true, fullName: true, phone: true, email: true } },
          section: { select: { id: true, slug: true, nameAr: true, nameEn: true } },
          activityType: { select: { id: true, slug: true, nameAr: true, nameEn: true } },
          documents: true,
        },
      }),
      this.prisma.membershipApplication.count({ where }),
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

  async adminGetApplicationById(applicationId: string) {
    const app = await this.prisma.membershipApplication.findUnique({
      where: { id: applicationId },
      include: {
        user: { select: { id: true, fullName: true, phone: true, email: true } },
        section: true,
        activityType: true,
        membership: true,
        documents: true,
        reviewedBy: { select: { id: true, fullName: true, email: true } },
        auditLogs: { orderBy: { createdAt: 'desc' } },
      },
    });
    if (!app) {
      throw new NotFoundException('Membership application not found.');
    }
    return app;
  }

  async adminStartReview(applicationId: string, staff: AuthenticatedStaff) {
    const app = await this.prisma.membershipApplication.findUnique({
      where: { id: applicationId },
      include: { section: true },
    });
    if (!app) {
      throw new NotFoundException('Membership application not found.');
    }
    assertValidMembershipTransition(app.status, MembershipStatus.UNDER_REVIEW);

    return this.prisma.$transaction(async (tx) => {
      const updated = await tx.membershipApplication.update({
        where: { id: app.id },
        data: {
          status: MembershipStatus.UNDER_REVIEW,
          reviewedByStaffId: staff.id,
        },
      });
      if (app.membershipId) {
        await tx.sectionMembership.update({
          where: { id: app.membershipId },
          data: { status: MembershipStatus.UNDER_REVIEW },
        });
      }
      await tx.membershipAuditLog.create({
        data: {
          applicationId: app.id,
          membershipId: app.membershipId,
          sectionSlug: app.section.slug,
          actorType: 'staff',
          actorStaffId: staff.id,
          action: 'APPLICATION_REVIEW_STARTED',
          previousStatus: app.status,
          newStatus: MembershipStatus.UNDER_REVIEW,
        },
      });
      return updated;
    });
  }

  async adminApproveApplication(
    applicationId: string,
    dto: AdminApproveApplicationDto,
    staff: AuthenticatedStaff,
  ) {
    const app = await this.prisma.membershipApplication.findUnique({
      where: { id: applicationId },
      include: {
        section: true,
        activityType: true,
        user: { select: { id: true, fullName: true, sellerStatus: true } },
      },
    });
    if (!app) {
      throw new NotFoundException('Membership application not found.');
    }
    assertValidMembershipTransition(app.status, MembershipStatus.APPROVED);

    const cfg = (app.activityType.configuration ?? {}) as Partial<ActivityConfiguration>;
    const verificationLevel =
      dto.verificationLevel ??
      (cfg.requiresCommercialRegister
        ? MembershipVerificationLevel.BUSINESS_VERIFIED
        : MembershipVerificationLevel.IDENTITY_VERIFIED);

    const appData = (app.applicationData ?? {}) as Record<string, unknown>;
    const displayName =
      (typeof appData.businessName === 'string' && appData.businessName.trim()) ||
      app.user.fullName ||
      'Deal One Seller';

    return this.prisma.$transaction(async (tx) => {
      // Reuse or create an approved Account for backward compatibility with Listings & Seller Center
      let account = await tx.account.findFirst({
        where: { ownerUserId: app.userId, deletedAt: null },
        orderBy: { createdAt: 'asc' },
      });

      if (!account) {
        const slugSuffix = app.userId.slice(0, 8);
        account = await tx.account.create({
          data: {
            ownerUserId: app.userId,
            accountType: cfg.requiresCommercialRegister ? 'company' : 'individual',
            sellerType: cfg.requiresCommercialRegister ? 'BUSINESS' : 'INDIVIDUAL',
            displayName,
            slug: `seller-${slugSuffix}-${Date.now().toString(36)}`,
            verificationStatus: 'approved',
            verificationTier: verificationLevel,
            verificationApprovedAt: new Date(),
            verificationReviewedAt: new Date(),
            verificationReviewedByStaffId: staff.id,
            isActive: true,
          },
        });
        await tx.accountMember.create({
          data: {
            accountId: account.id,
            userId: app.userId,
            role: 'owner',
          },
        });
      } else if (account.verificationStatus !== 'approved') {
        account = await tx.account.update({
          where: { id: account.id },
          data: {
            verificationStatus: 'approved',
            verificationTier: verificationLevel,
            verificationApprovedAt: new Date(),
            verificationReviewedAt: new Date(),
            verificationReviewedByStaffId: staff.id,
            isActive: true,
          },
        });
      }

      // Sync ONLY this section's SellerCategoryPermission (never grants other sections!)
      await tx.sellerCategoryPermission.upsert({
        where: {
          uq_seller_account_category: {
            accountId: account.id,
            categorySlug: app.section.slug,
          },
        },
        update: {
          status: 'APPROVED',
          reviewedAt: new Date(),
          reviewedByStaffId: staff.id,
        },
        create: {
          accountId: account.id,
          categorySlug: app.section.slug,
          status: 'APPROVED',
          reviewedAt: new Date(),
          reviewedByStaffId: staff.id,
        },
      });

      // Ensure legacy user.sellerStatus is APPROVED so existing Real Estate guards work
      if (app.user.sellerStatus !== 'APPROVED') {
        await tx.user.update({
          where: { id: app.userId },
          data: {
            sellerStatus: 'APPROVED',
            sellerApprovedAt: new Date(),
          },
        });
      }

      const membership = await tx.sectionMembership.upsert({
        where: {
          uq_user_section_activity_membership: {
            userId: app.userId,
            sectionId: app.sectionId,
            activityTypeId: app.activityTypeId,
          },
        },
        update: {
          accountId: account.id,
          status: MembershipStatus.APPROVED,
          verificationLevel,
          approvedAt: new Date(),
          suspendedAt: null,
          suspensionReason: null,
        },
        create: {
          userId: app.userId,
          sectionId: app.sectionId,
          activityTypeId: app.activityTypeId,
          accountId: account.id,
          status: MembershipStatus.APPROVED,
          verificationLevel,
          approvedAt: new Date(),
        },
      });

      const updatedApp = await tx.membershipApplication.update({
        where: { id: app.id },
        data: {
          membershipId: membership.id,
          status: MembershipStatus.APPROVED,
          reviewedAt: new Date(),
          reviewedByStaffId: staff.id,
          adminNotes: dto.adminNotes ?? app.adminNotes,
          rejectionReason: null,
        },
        include: { section: true, activityType: true, membership: true },
      });

      await tx.membershipAuditLog.create({
        data: {
          applicationId: updatedApp.id,
          membershipId: membership.id,
          sectionSlug: app.section.slug,
          actorType: 'staff',
          actorStaffId: staff.id,
          action: 'APPLICATION_APPROVED',
          previousStatus: app.status,
          newStatus: MembershipStatus.APPROVED,
          metadata: { verificationLevel, accountId: account.id } as any,
        },
      });

      return updatedApp;
    });
  }

  async adminRejectApplication(
    applicationId: string,
    dto: AdminRejectApplicationDto,
    staff: AuthenticatedStaff,
  ) {
    const app = await this.prisma.membershipApplication.findUnique({
      where: { id: applicationId },
      include: { section: true },
    });
    if (!app) {
      throw new NotFoundException('Membership application not found.');
    }
    assertValidMembershipTransition(app.status, MembershipStatus.REJECTED);

    return this.prisma.$transaction(async (tx) => {
      const updated = await tx.membershipApplication.update({
        where: { id: app.id },
        data: {
          status: MembershipStatus.REJECTED,
          rejectionReason: dto.rejectionReason.trim(),
          adminNotes: dto.adminNotes ?? app.adminNotes,
          reviewedAt: new Date(),
          reviewedByStaffId: staff.id,
        },
      });
      if (app.membershipId) {
        await tx.sectionMembership.update({
          where: { id: app.membershipId },
          data: {
            status: MembershipStatus.REJECTED,
            rejectedAt: new Date(),
          },
        });
      }
      await tx.membershipAuditLog.create({
        data: {
          applicationId: app.id,
          membershipId: app.membershipId,
          sectionSlug: app.section.slug,
          actorType: 'staff',
          actorStaffId: staff.id,
          action: 'APPLICATION_REJECTED',
          previousStatus: app.status,
          newStatus: MembershipStatus.REJECTED,
          reason: dto.rejectionReason.trim(),
        },
      });
      return updated;
    });
  }

  async adminRequestInformation(
    applicationId: string,
    dto: AdminRequestInfoDto,
    staff: AuthenticatedStaff,
  ) {
    const app = await this.prisma.membershipApplication.findUnique({
      where: { id: applicationId },
      include: { section: true },
    });
    if (!app) {
      throw new NotFoundException('Membership application not found.');
    }
    assertValidMembershipTransition(
      app.status,
      MembershipStatus.NEEDS_MORE_INFORMATION,
    );

    return this.prisma.$transaction(async (tx) => {
      const updated = await tx.membershipApplication.update({
        where: { id: app.id },
        data: {
          status: MembershipStatus.NEEDS_MORE_INFORMATION,
          requestedInfoFields: dto.requestedInfoFields as any,
          requestedInfoMessage: dto.requestedInfoMessage.trim(),
          adminNotes: dto.adminNotes ?? app.adminNotes,
          reviewedAt: new Date(),
          reviewedByStaffId: staff.id,
        },
      });
      if (app.membershipId) {
        await tx.sectionMembership.update({
          where: { id: app.membershipId },
          data: { status: MembershipStatus.NEEDS_MORE_INFORMATION },
        });
      }
      await tx.membershipAuditLog.create({
        data: {
          applicationId: app.id,
          membershipId: app.membershipId,
          sectionSlug: app.section.slug,
          actorType: 'staff',
          actorStaffId: staff.id,
          action: 'MORE_INFORMATION_REQUESTED',
          previousStatus: app.status,
          newStatus: MembershipStatus.NEEDS_MORE_INFORMATION,
          reason: dto.requestedInfoMessage.trim(),
          metadata: { requestedInfoFields: dto.requestedInfoFields } as any,
        },
      });
      return updated;
    });
  }

  async adminSuspendMembership(
    applicationId: string,
    dto: AdminSuspendMembershipDto,
    staff: AuthenticatedStaff,
  ) {
    const app = await this.prisma.membershipApplication.findUnique({
      where: { id: applicationId },
      include: { section: true, membership: true },
    });
    if (!app || !app.membership) {
      throw new NotFoundException('Approved membership not found for this application.');
    }
    assertValidMembershipTransition(
      app.membership.status,
      MembershipStatus.SUSPENDED,
    );

    return this.prisma.$transaction(async (tx) => {
      const membership = await tx.sectionMembership.update({
        where: { id: app.membership!.id },
        data: {
          status: MembershipStatus.SUSPENDED,
          suspendedAt: new Date(),
          suspensionReason: dto.reason.trim(),
        },
      });

      const updatedApp = await tx.membershipApplication.update({
        where: { id: app.id },
        data: {
          status: MembershipStatus.SUSPENDED,
          adminNotes: dto.adminNotes ?? app.adminNotes,
          reviewedAt: new Date(),
          reviewedByStaffId: staff.id,
        },
      });

      // Sync ONLY this section's SellerCategoryPermission to SUSPENDED
      if (membership.accountId) {
        await tx.sellerCategoryPermission.updateMany({
          where: {
            accountId: membership.accountId,
            categorySlug: app.section.slug,
          },
          data: {
            status: 'SUSPENDED',
            reason: dto.reason.trim(),
            reviewedAt: new Date(),
            reviewedByStaffId: staff.id,
          },
        });
      }

      await tx.membershipAuditLog.create({
        data: {
          applicationId: app.id,
          membershipId: membership.id,
          sectionSlug: app.section.slug,
          actorType: 'staff',
          actorStaffId: staff.id,
          action: 'MEMBERSHIP_SUSPENDED',
          previousStatus: app.membership!.status,
          newStatus: MembershipStatus.SUSPENDED,
          reason: dto.reason.trim(),
        },
      });

      return { application: updatedApp, membership };
    });
  }

  async adminRestoreMembership(
    applicationId: string,
    dto: AdminRestoreMembershipDto,
    staff: AuthenticatedStaff,
  ) {
    const app = await this.prisma.membershipApplication.findUnique({
      where: { id: applicationId },
      include: { section: true, membership: true },
    });
    if (!app || !app.membership) {
      throw new NotFoundException('Membership not found for this application.');
    }
    assertValidMembershipTransition(
      app.membership.status,
      MembershipStatus.APPROVED,
    );

    return this.prisma.$transaction(async (tx) => {
      const membership = await tx.sectionMembership.update({
        where: { id: app.membership!.id },
        data: {
          status: MembershipStatus.APPROVED,
          suspendedAt: null,
          suspensionReason: null,
        },
      });

      const updatedApp = await tx.membershipApplication.update({
        where: { id: app.id },
        data: {
          status: MembershipStatus.APPROVED,
          adminNotes: dto.adminNotes ?? app.adminNotes,
          reviewedAt: new Date(),
          reviewedByStaffId: staff.id,
        },
      });

      if (membership.accountId) {
        await tx.sellerCategoryPermission.updateMany({
          where: {
            accountId: membership.accountId,
            categorySlug: app.section.slug,
          },
          data: {
            status: 'APPROVED',
            reason: null,
            reviewedAt: new Date(),
            reviewedByStaffId: staff.id,
          },
        });
      }

      await tx.membershipAuditLog.create({
        data: {
          applicationId: app.id,
          membershipId: membership.id,
          sectionSlug: app.section.slug,
          actorType: 'staff',
          actorStaffId: staff.id,
          action: 'MEMBERSHIP_RESTORED',
          previousStatus: app.membership!.status,
          newStatus: MembershipStatus.APPROVED,
        },
      });

      return { application: updatedApp, membership };
    });
  }

  async adminUpdateSectionConfig(
    rawSlug: string,
    dto: AdminUpdateSectionConfigDto,
    staff: AuthenticatedStaff,
  ) {
    const slug = this.normalizeSectionSlug(rawSlug);
    const section = await this.prisma.section.findUnique({ where: { slug } });
    if (!section) {
      throw new NotFoundException(`Section '${rawSlug}' not found.`);
    }

    const updated = await this.prisma.section.update({
      where: { id: section.id },
      data: {
        isActive: dto.isActive ?? section.isActive,
        onboardingEnabled: dto.onboardingEnabled ?? section.onboardingEnabled,
        joinCtaAr: dto.joinCtaAr ?? section.joinCtaAr,
        joinCtaEn: dto.joinCtaEn ?? section.joinCtaEn,
        resubmissionCooldownHrs:
          dto.resubmissionCooldownHrs ?? section.resubmissionCooldownHrs,
        maxResubmissions: dto.maxResubmissions ?? section.maxResubmissions,
        configuration: (dto.configuration ?? section.configuration) as any,
      },
    });

    await this.prisma.membershipAuditLog.create({
      data: {
        sectionSlug: slug,
        actorType: 'staff',
        actorStaffId: staff.id,
        action: 'SECTION_CONFIG_UPDATED',
        metadata: dto as any,
      },
    });

    return updated;
  }

  async adminUpdateActivityType(
    rawSlug: string,
    activityId: string,
    dto: AdminUpdateActivityTypeDto,
    staff: AuthenticatedStaff,
  ) {
    const slug = this.normalizeSectionSlug(rawSlug);
    const activity = await this.prisma.businessActivityType.findFirst({
      where: { id: activityId, section: { slug } },
    });
    if (!activity) {
      throw new NotFoundException('Business activity type not found in section.');
    }

    return this.prisma.$transaction(async (tx) => {
      const updated = await tx.businessActivityType.update({
        where: { id: activity.id },
        data: {
          nameAr: dto.nameAr ?? activity.nameAr,
          nameEn: dto.nameEn ?? activity.nameEn,
          descriptionAr: dto.descriptionAr ?? activity.descriptionAr,
          descriptionEn: dto.descriptionEn ?? activity.descriptionEn,
          isActive: dto.isActive ?? activity.isActive,
          configuration: (dto.configuration ?? activity.configuration) as any,
        },
      });

      if (dto.permissionCodes) {
        const perms = await tx.sectionPermission.findMany({
          where: { code: { in: dto.permissionCodes } },
        });
        await tx.activityPermission.deleteMany({
          where: { activityTypeId: activity.id },
        });
        for (const p of perms) {
          await tx.activityPermission.create({
            data: { activityTypeId: activity.id, permissionId: p.id },
          });
        }
      }

      await tx.membershipAuditLog.create({
        data: {
          sectionSlug: slug,
          actorType: 'staff',
          actorStaffId: staff.id,
          action: 'ACTIVITY_TYPE_UPDATED',
          metadata: { activityId: activity.id, ...dto } as any,
        },
      });

      return updated;
    });
  }
}
