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

const KNOWN_SECTION_SLUGS = [
  'real-estate',
  'services',
  'building-materials',
  'home-appliances',
  'cars',
  'fashion',
];

/**
 * Pure replica of BusinessContextHelper.resolveSectionSlugFromCategory's
 * category -> section slug resolution, operating on a plain category shape.
 */
export function resolveCategorySectionSlug(
  category:
    | {
        slug?: string | null;
        parent?: { slug?: string | null; parent?: { slug?: string | null } | null } | null;
      }
    | null
    | undefined,
): string {
  if (!category) {
    return 'real-estate';
  }
  const candidates = [
    category.parent?.parent?.slug,
    category.parent?.slug,
    category.slug,
  ];
  for (const c of candidates) {
    if (!c) continue;
    if (KNOWN_SECTION_SLUGS.includes(c)) {
      return c;
    }
  }
  return 'real-estate';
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
   * Resolves the set of category ids whose resolved section is accessible
   * for the given context (all approved sections, or just the requested
   * section when the caller filters by one). The resolution replicates
   * resolveSectionSlugFromCategory exactly.
   */
  async resolveAuthorizedCategoryIds(
    ctx: AuthorizedBusinessContext,
    filteredSection?: string,
  ): Promise<Set<string>> {
    const allowed = filteredSection
      ? [filteredSection]
      : ctx.approvedSections;
    if (allowed.length === 0) {
      return new Set<string>();
    }

    const rows = await this.prisma.category.findMany({
      select: { id: true, slug: true, parentId: true },
    });
    const byId = new Map<string, (typeof rows)[number]>();
    for (const row of rows) {
      byId.set(row.id, row);
    }

    const ids = new Set<string>();
    for (const row of rows) {
      const parent = row.parentId ? byId.get(row.parentId) ?? null : null;
      const grandParent = parent?.parentId ? byId.get(parent.parentId) ?? null : null;
      const section = resolveCategorySectionSlug({
        slug: row.slug,
        parent: parent ? { slug: parent.slug, parent: { slug: grandParent?.slug } } : null,
      });
      if (allowed.includes(section)) {
        ids.add(row.id);
      }
    }
    return ids;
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
