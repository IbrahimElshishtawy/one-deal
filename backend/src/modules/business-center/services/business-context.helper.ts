import { ForbiddenException, Injectable } from '@nestjs/common';
import { PrismaService } from '../../../core/database/prisma.service';
import { SectionMembershipsService } from '../../section-memberships/section-memberships.service';

export interface AuthorizedBusinessContext {
  userId: string;
  accountIds: string[];
  primaryAccount: {
    id: string;
    displayName: string;
    logoUrl: string | null;
    accountType: string;
    verificationStatus: string;
  } | null;
  approvedSections: string[];
  membershipsSnapshot: Awaited<
    ReturnType<SectionMembershipsService['getMySectionMemberships']>
  >;
}

@Injectable()
export class BusinessContextHelper {
  constructor(
    private readonly prisma: PrismaService,
    private readonly membershipsService: SectionMembershipsService,
  ) {}

  async resolveContext(userId: string): Promise<AuthorizedBusinessContext> {
    const [membershipsSnapshot, ownedAccounts, memberLinks] = await Promise.all([
      this.membershipsService.getMySectionMemberships(userId),
      this.prisma.account.findMany({
        where: { ownerUserId: userId, deletedAt: null, isActive: true },
        select: {
          id: true,
          displayName: true,
          logoUrl: true,
          accountType: true,
          verificationStatus: true,
        },
        orderBy: { createdAt: 'asc' },
      }),
      this.prisma.accountMember.findMany({
        where: {
          userId,
          role: { in: ['owner', 'manager', 'lister', 'responder'] },
          account: { deletedAt: null, isActive: true },
        },
        select: { accountId: true },
      }),
    ]);

    const accountIdSet = new Set<string>([
      ...ownedAccounts.map((a) => a.id),
      ...memberLinks.map((m) => m.accountId),
    ]);

    const primaryAccount =
      ownedAccounts.find((a) => a.verificationStatus === 'approved') ??
      ownedAccounts[0] ??
      null;

    return {
      userId,
      accountIds: Array.from(accountIdSet),
      primaryAccount,
      approvedSections: membershipsSnapshot.approvedSections,
      membershipsSnapshot,
    };
  }

  /**
   * Enforces cross-section isolation whenever a caller filters by a specific sectionSlug.
   */
  assertSectionAccessible(
    ctx: AuthorizedBusinessContext,
    rawSectionSlug?: string,
  ): string | undefined {
    if (!rawSectionSlug) return undefined;
    const slug = this.membershipsService.normalizeSectionSlug(rawSectionSlug);
    if (!ctx.approvedSections.includes(slug)) {
      throw new ForbiddenException({
        code: 'SECTION_ACCESS_DENIED',
        message: `You do not have an active approved membership in section '${slug}'.`,
        sectionSlug: slug,
      });
    }
    return slug;
  }

  resolveSectionSlugFromCategory(category: {
    slug?: string | null;
    parent?: { slug?: string | null; parent?: { slug?: string | null } | null } | null;
  } | null | undefined): string {
    if (!category) return 'real-estate';
    const candidates = [
      category.parent?.parent?.slug,
      category.parent?.slug,
      category.slug,
    ];
    for (const c of candidates) {
      if (!c) continue;
      const norm = this.membershipsService.normalizeSectionSlug(c);
      if (
        [
          'real-estate',
          'services',
          'building-materials',
          'home-appliances',
          'cars',
          'fashion',
        ].includes(norm)
      ) {
        return norm;
      }
    }
    return this.membershipsService.normalizeSectionSlug(category.slug ?? 'real-estate');
  }
}
