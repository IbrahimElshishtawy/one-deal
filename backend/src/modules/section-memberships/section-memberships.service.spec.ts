import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
} from '@nestjs/common';
import { SectionMembershipsService } from './section-memberships.service';
import {
  assertValidMembershipTransition,
  MembershipStatus,
} from './membership-state-machine';
import { SEED_SECTIONS } from './membership-catalog.config';

describe('SectionMembershipsService', () => {
  const realEstateSeed = SEED_SECTIONS.find((s) => s.slug === 'real-estate')!;
  const servicesSeed = SEED_SECTIONS.find((s) => s.slug === 'services')!;
  const materialsSeed = SEED_SECTIONS.find(
    (s) => s.slug === 'building-materials',
  )!;

  const staff = {
    id: 'staff-1',
    email: 'admin@dealone.eg',
    fullName: 'Admin User',
    role: 'SUPER_ADMIN',
    permissions: ['verification.read', 'verification.approve', 'verification.reject'],
  } as any;

  function createMockPrisma() {
    const mock: any = {
      section: {
        findMany: jest.fn(),
        findUnique: jest.fn(),
        update: jest.fn(),
      },
      businessActivityType: {
        findFirst: jest.fn(),
        update: jest.fn(),
      },
      sectionMembership: {
        findMany: jest.fn(),
        findUnique: jest.fn(),
        upsert: jest.fn(),
        update: jest.fn(),
      },
      membershipApplication: {
        findMany: jest.fn(),
        findUnique: jest.fn(),
        findFirst: jest.fn(),
        create: jest.fn(),
        update: jest.fn(),
        count: jest.fn(),
      },
      membershipDocument: {
        create: jest.fn(),
      },
      membershipAuditLog: {
        create: jest.fn(),
      },
      account: {
        findMany: jest.fn().mockResolvedValue([]),
        findFirst: jest.fn(),
        create: jest.fn(),
        update: jest.fn(),
      },
      accountMember: {
        create: jest.fn(),
      },
      sellerCategoryPermission: {
        upsert: jest.fn(),
        updateMany: jest.fn(),
      },
      user: {
        update: jest.fn(),
      },
      $transaction: jest.fn(async (cb: any) => cb(mock)),
    };
    return mock;
  }

  it('enforces valid and invalid membership state transitions', () => {
    expect(() =>
      assertValidMembershipTransition(
        MembershipStatus.DRAFT,
        MembershipStatus.PENDING,
      ),
    ).not.toThrow();
    expect(() =>
      assertValidMembershipTransition(
        MembershipStatus.UNDER_REVIEW,
        MembershipStatus.APPROVED,
      ),
    ).not.toThrow();
    expect(() =>
      assertValidMembershipTransition(
        MembershipStatus.UNDER_REVIEW,
        MembershipStatus.NEEDS_MORE_INFORMATION,
      ),
    ).not.toThrow();
    expect(() =>
      assertValidMembershipTransition(
        MembershipStatus.APPROVED,
        MembershipStatus.SUSPENDED,
      ),
    ).not.toThrow();

    // Invalid transition: DRAFT -> APPROVED directly must be denied
    expect(() =>
      assertValidMembershipTransition(
        MembershipStatus.DRAFT,
        MembershipStatus.APPROVED,
      ),
    ).toThrow(BadRequestException);

    // Invalid transition: REJECTED -> APPROVED directly must be denied
    expect(() =>
      assertValidMembershipTransition(
        MembershipStatus.REJECTED,
        MembershipStatus.APPROVED,
      ),
    ).toThrow(BadRequestException);
  });

  it('creates draft application for Real Estate and prevents duplicate active applications', async () => {
    const prisma = createMockPrisma();
    const service = new SectionMembershipsService(prisma);

    const ownerActivity = realEstateSeed.activities.find(
      (a) => a.slug === 'property_owner',
    )!;
    prisma.section.findUnique.mockResolvedValue({
      id: 'sec-re',
      slug: 'real-estate',
      isActive: true,
      onboardingEnabled: true,
      activityTypes: [{ id: 'act-owner', ...ownerActivity }],
    });
    prisma.sectionMembership.findUnique.mockResolvedValue(null);
    prisma.membershipApplication.findFirst.mockResolvedValueOnce(null);
    prisma.membershipApplication.create.mockResolvedValue({
      id: 'app-1',
      userId: 'user-1',
      sectionId: 'sec-re',
      activityTypeId: 'act-owner',
      status: MembershipStatus.DRAFT,
      applicationData: { businessName: 'Ibrahim Properties' },
      adminNotes: 'internal secret',
      documents: [],
    });

    const created = await service.createApplication('user-1', 'real-estate', {
      activityTypeSlug: 'property_owner',
      applicationData: { businessName: 'Ibrahim Properties' },
    });

    expect(created.id).toBe('app-1');
    expect(created.status).toBe(MembershipStatus.DRAFT);
    // Internal adminNotes must NEVER leak to regular users
    expect((created as any).adminNotes).toBeUndefined();
    expect(prisma.membershipAuditLog.create).toHaveBeenCalledTimes(1);

    // Duplicate in-flight application must be rejected with ConflictException
    prisma.membershipApplication.findFirst.mockResolvedValueOnce({
      id: 'app-1',
      status: MembershipStatus.DRAFT,
    });
    await expect(
      service.createApplication('user-1', 'real-estate', {
        activityTypeSlug: 'property_owner',
      }),
    ).rejects.toThrow(ConflictException);
  });

  it('enforces dynamic onboarding validation: individual seller vs business entity', async () => {
    const prisma = createMockPrisma();
    const service = new SectionMembershipsService(prisma);

    const individualAct = realEstateSeed.activities.find(
      (a) => a.slug === 'property_owner',
    )!;
    const officeAct = realEstateSeed.activities.find(
      (a) => a.slug === 'real_estate_office',
    )!;

    // 1. Business entity missing commercialRegisterNumber & COMMERCIAL_REGISTER doc -> fails
    prisma.membershipApplication.findUnique.mockResolvedValueOnce({
      id: 'app-office',
      userId: 'user-1',
      sectionId: 'sec-re',
      activityTypeId: 'act-office',
      status: MembershipStatus.DRAFT,
      section: { id: 'sec-re', slug: 'real-estate' },
      activityType: { id: 'act-office', ...officeAct },
      applicationData: {
        businessName: 'Cairo Realty Office',
        contactPhone: '01012345678',
        city: 'Cairo',
        address: 'Nasr City',
        businessDescription: 'Licensed real estate office in Cairo',
        nationalIdNumber: '29901011234567',
        termsAccepted: true,
      },
      documents: [{ documentType: 'NATIONAL_ID' }],
    });

    await expect(
      service.submitApplication('user-1', 'app-office'),
    ).rejects.toThrow(BadRequestException);

    // 2. Individual seller does NOT require commercial register or tax ID -> succeeds!
    prisma.membershipApplication.findUnique.mockResolvedValueOnce({
      id: 'app-ind',
      userId: 'user-1',
      sectionId: 'sec-re',
      activityTypeId: 'act-owner',
      status: MembershipStatus.DRAFT,
      section: { id: 'sec-re', slug: 'real-estate' },
      activityType: { id: 'act-owner', ...individualAct },
      applicationData: {
        businessName: 'Ibrahim',
        contactPhone: '01012345678',
        city: 'Tanta',
        businessDescription: 'Selling my personal apartment in Tanta',
        nationalIdNumber: '29901011234567',
        termsAccepted: true,
      },
      documents: [{ documentType: 'NATIONAL_ID' }],
    });
    prisma.sectionMembership.upsert.mockResolvedValue({
      id: 'mem-1',
      status: MembershipStatus.PENDING,
    });
    prisma.membershipApplication.update.mockResolvedValue({
      id: 'app-ind',
      status: MembershipStatus.PENDING,
      documents: [{ documentType: 'NATIONAL_ID' }],
    });

    const submitted = await service.submitApplication('user-1', 'app-ind');
    expect(submitted.status).toBe(MembershipStatus.PENDING);
  });

  it('isolates section permissions: Real Estate approval does NOT grant Building Materials permissions', async () => {
    const prisma = createMockPrisma();
    const service = new SectionMembershipsService(prisma);

    // User approved ONLY in Real Estate
    prisma.section.findUnique.mockImplementation(async ({ where }: any) => {
      if (where.slug === 'real-estate') {
        return { id: 'sec-re', slug: 'real-estate', isActive: true };
      }
      if (where.slug === 'building-materials') {
        return { id: 'sec-bm', slug: 'building-materials', isActive: true };
      }
      return null;
    });

    prisma.sectionMembership.findMany.mockImplementation(async ({ where }: any) => {
      if (where.sectionId === 'sec-re') {
        return [
          {
            id: 'mem-re',
            status: MembershipStatus.APPROVED,
            activityType: {
              slug: 'real_estate_agent',
              activityPermissions: [
                { permission: { code: 'listing.create' } },
                { permission: { code: 'listing.publish' } },
              ],
            },
          },
        ];
      }
      return [];
    });

    const allowed = await service.assertUserHasSectionPermission(
      'user-1',
      'real-estate',
      'listing.create',
    );
    expect(allowed.sectionSlug).toBe('real-estate');

    // Cross-section attempt in building-materials MUST be denied
    await expect(
      service.assertUserHasSectionPermission(
        'user-1',
        'building-materials',
        'product.create',
      ),
    ).rejects.toThrow(ForbiddenException);
  });

  it('denies rejected and suspended memberships immediately', async () => {
    const prisma = createMockPrisma();
    const service = new SectionMembershipsService(prisma);

    prisma.section.findUnique.mockResolvedValue({
      id: 'sec-srv',
      slug: 'services',
      isActive: true,
    });

    // Rejected membership -> denied
    prisma.sectionMembership.findMany.mockResolvedValueOnce([
      {
        id: 'mem-srv',
        status: MembershipStatus.REJECTED,
        activityType: { slug: 'engineering_office', activityPermissions: [] },
      },
    ]);
    await expect(
      service.assertUserHasSectionPermission('user-1', 'services', 'service.create'),
    ).rejects.toThrow(ForbiddenException);

    // Suspended membership -> immediately denied even if legacy row exists
    prisma.sectionMembership.findMany.mockResolvedValueOnce([
      {
        id: 'mem-srv',
        status: MembershipStatus.SUSPENDED,
        suspensionReason: 'Policy violation',
        activityType: {
          slug: 'engineering_office',
          activityPermissions: [{ permission: { code: 'service.create' } }],
        },
      },
    ]);
    await expect(
      service.assertUserHasSectionPermission('user-1', 'services', 'service.create'),
    ).rejects.toThrow(ForbiddenException);
  });

  it('denies users from accessing or editing other users applications', async () => {
    const prisma = createMockPrisma();
    const service = new SectionMembershipsService(prisma);

    prisma.membershipApplication.findUnique.mockResolvedValue({
      id: 'app-other',
      userId: 'user-owner',
      status: MembershipStatus.DRAFT,
    });

    await expect(
      service.getMyApplicationById('user-attacker', 'app-other'),
    ).rejects.toThrow(ForbiddenException);

    await expect(
      service.updateApplication('user-attacker', 'app-other', {
        applicationData: { businessName: 'Hacked' },
      }),
    ).rejects.toThrow(ForbiddenException);
  });

  it('supports multiple independent memberships across sections for the same user', async () => {
    const prisma = createMockPrisma();
    const service = new SectionMembershipsService(prisma);

    prisma.section.findMany.mockResolvedValue([
      { id: 'sec-re', slug: 'real-estate', nameAr: 'العقارات', nameEn: 'Real Estate', joinCtaAr: 'انضم كتاجر عقارات', joinCtaEn: 'Join', onboardingEnabled: true },
      { id: 'sec-srv', slug: 'services', nameAr: 'الخدمات', nameEn: 'Services', joinCtaAr: 'قدّم طلب', joinCtaEn: 'Apply', onboardingEnabled: true },
      { id: 'sec-bm', slug: 'building-materials', nameAr: 'مواد البناء', nameEn: 'Materials', joinCtaAr: 'قدّم طلب', joinCtaEn: 'Apply', onboardingEnabled: true },
    ]);
    prisma.sectionMembership.findMany.mockResolvedValue([
      {
        id: 'mem-re',
        sectionId: 'sec-re',
        status: MembershipStatus.APPROVED,
        verificationLevel: 'IDENTITY_VERIFIED',
        activityType: {
          id: 'act-re',
          slug: 'real_estate_agent',
          nameAr: 'وسيط عقاري',
          nameEn: 'Real Estate Agent',
          configuration: realEstateSeed.activities[0].configuration,
          activityPermissions: [{ permission: { code: 'listing.create' } }],
        },
      },
      {
        id: 'mem-srv',
        sectionId: 'sec-srv',
        status: MembershipStatus.APPROVED,
        verificationLevel: 'BUSINESS_VERIFIED',
        activityType: {
          id: 'act-srv',
          slug: 'engineering_office',
          nameAr: 'مكتب هندسي',
          nameEn: 'Engineering Office',
          configuration: servicesSeed.activities[1].configuration,
          activityPermissions: [{ permission: { code: 'service.create' } }],
        },
      },
    ]);
    prisma.membershipApplication.findMany.mockResolvedValue([
      {
        id: 'app-bm',
        sectionId: 'sec-bm',
        status: MembershipStatus.REJECTED,
        rejectionReason: 'Expired commercial register',
        adminNotes: 'SECRET_NOTE',
        documents: [],
      },
    ]);

    const snapshot = await service.getMySectionMemberships('user-1');
    expect(snapshot.approvedSections).toEqual(['real-estate', 'services']);
    const bm = snapshot.items.find((i) => i.section.slug === 'building-materials')!;
    expect(bm.status).toBe(MembershipStatus.REJECTED);
    expect(bm.isApproved).toBe(false);
    expect(bm.permissions).toEqual([]);
    expect((bm.latestApplication as any).adminNotes).toBeUndefined();
  });

  it('admin approves and suspends memberships transactionally with audit logs', async () => {
    const prisma = createMockPrisma();
    const service = new SectionMembershipsService(prisma);

    prisma.membershipApplication.findUnique.mockResolvedValueOnce({
      id: 'app-1',
      userId: 'user-1',
      sectionId: 'sec-bm',
      activityTypeId: 'act-bm',
      status: MembershipStatus.PENDING,
      section: { id: 'sec-bm', slug: 'building-materials' },
      activityType: { id: 'act-bm', ...materialsSeed.activities[0] },
      user: { id: 'user-1', fullName: 'Ibrahim', sellerStatus: 'NOT_REQUESTED' },
      applicationData: { businessName: 'Ibrahim Steel' },
    });
    prisma.account.findFirst.mockResolvedValue(null);
    prisma.account.create.mockResolvedValue({ id: 'acc-1' });
    prisma.sectionMembership.upsert.mockResolvedValue({
      id: 'mem-bm',
      accountId: 'acc-1',
      status: MembershipStatus.APPROVED,
    });
    prisma.membershipApplication.update.mockResolvedValue({
      id: 'app-1',
      status: MembershipStatus.APPROVED,
      membershipId: 'mem-bm',
    });

    const approved = await service.adminApproveApplication(
      'app-1',
      { adminNotes: 'Verified all docs' },
      staff,
    );
    expect(approved.status).toBe(MembershipStatus.APPROVED);
    expect(prisma.sellerCategoryPermission.upsert).toHaveBeenCalledWith(
      expect.objectContaining({
        where: {
          uq_seller_account_category: {
            accountId: 'acc-1',
            categorySlug: 'building-materials',
          },
        },
      }),
    );

    // Now suspend membership -> must immediately revoke ONLY building-materials
    prisma.membershipApplication.findUnique.mockResolvedValueOnce({
      id: 'app-1',
      section: { id: 'sec-bm', slug: 'building-materials' },
      membership: {
        id: 'mem-bm',
        accountId: 'acc-1',
        status: MembershipStatus.APPROVED,
      },
    });
    prisma.sectionMembership.update.mockResolvedValue({
      id: 'mem-bm',
      accountId: 'acc-1',
      status: MembershipStatus.SUSPENDED,
    });
    prisma.membershipApplication.update.mockResolvedValue({
      id: 'app-1',
      status: MembershipStatus.SUSPENDED,
    });

    const suspended = await service.adminSuspendMembership(
      'app-1',
      { reason: 'Fraudulent pricing' },
      staff,
    );
    expect(suspended.membership.status).toBe(MembershipStatus.SUSPENDED);
    expect(prisma.sellerCategoryPermission.updateMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { accountId: 'acc-1', categorySlug: 'building-materials' },
      }),
    );
  });
});
