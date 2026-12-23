import { randomBytes } from 'crypto';
import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../../core/database/prisma.service';

export interface CreateHomeSetupPlanDto {
  title: string;
  planType?: 'CUSTOMER_PACKAGE' | 'HOME_SETUP_PLAN';
  budgetAmount?: number;
  notes?: string;
}

export interface AddPlanItemDto {
  roomName?: string;
  itemType: 'PRODUCT' | 'PACKAGE' | 'REQUIREMENT';
  listingId?: string;
  bundleId?: string;
  quantity?: number;
  selectedOptions?: Record<string, unknown>;
  requirementTitle?: string;
}

@Injectable()
export class HomeSetupPlannerService {
  constructor(private readonly prisma: PrismaService) {}

  async createPlan(userId: string, dto: CreateHomeSetupPlanDto) {
    if (!dto.title?.trim()) {
      throw new BadRequestException('Plan title is required');
    }
    const planType =
      dto.planType === 'HOME_SETUP_PLAN' ? 'HOME_SETUP_PLAN' : 'CUSTOMER_PACKAGE';

    return this.prisma.homeSetupPlan.create({
      data: {
        userId,
        title: dto.title.trim(),
        planType,
        budgetAmount:
          dto.budgetAmount != null && Number.isFinite(dto.budgetAmount) && dto.budgetAmount >= 0
            ? dto.budgetAmount
            : null,
        notes: dto.notes?.trim() || null,
        status: 'ACTIVE',
      },
    });
  }

  async listMyPlans(userId: string, planType?: string) {
    return this.prisma.homeSetupPlan.findMany({
      where: {
        userId,
        deletedAt: null,
        ...(planType ? { planType } : {}),
      },
      orderBy: { updatedAt: 'desc' },
      include: {
        _count: { select: { items: true } },
      },
    });
  }

  /**
   * Returns a single plan with backend-computed totals and items grouped by independent businessId.
   */
  async getPlanDetails(userId: string, planId: string) {
    const plan = await this.prisma.homeSetupPlan.findFirst({
      where: { id: planId, deletedAt: null },
      include: {
        items: {
          orderBy: { createdAt: 'asc' },
          include: {
            bundle: {
              select: { id: true, titleAr: true, titleEn: true, bundlePrice: true, status: true },
            },
            business: {
              select: { id: true, businessName: true, logoUrl: true },
            },
          },
        },
      },
    });

    if (!plan) {
      throw new NotFoundException('Home setup plan not found');
    }
    if (plan.userId !== userId) {
      throw new ForbiddenException('You do not have access to this plan');
    }

    // Group commercial items by independent businessId (AD-02)
    const businessGroupsMap = new Map<
      string,
      {
        businessId: string;
        businessName: string;
        subtotal: number;
        items: any[];
      }
    >();

    let estimatedTotal = 0;

    for (const item of plan.items) {
      const unitPrice = item.priceSnapshot ? Number(item.priceSnapshot) : 0;
      const lineTotal = unitPrice * item.quantity;
      estimatedTotal += lineTotal;

      if (item.businessId) {
        const group = businessGroupsMap.get(item.businessId) ?? {
          businessId: item.businessId,
          businessName: item.business?.businessName ?? 'Store',
          subtotal: 0,
          items: [],
        };
        group.subtotal += lineTotal;
        group.items.push(item);
        businessGroupsMap.set(item.businessId, group);
      }
    }

    const budget = plan.budgetAmount ? Number(plan.budgetAmount) : null;

    return {
      ...plan,
      pricing: {
        estimatedTotal,
        budgetAmount: budget,
        remainingBudget: budget != null ? budget - estimatedTotal : null,
        isOverBudget: budget != null ? estimatedTotal > budget : false,
      },
      businessGroups: Array.from(businessGroupsMap.values()),
    };
  }

  /**
   * Adds a Product, Seller Package, or Open Requirement to a plan.
   * Resolves priceSnapshot and independent businessId strictly on the backend.
   */
  async addItem(userId: string, planId: string, dto: AddPlanItemDto) {
    const plan = await this.prisma.homeSetupPlan.findFirst({
      where: { id: planId, deletedAt: null },
      select: { id: true, userId: true },
    });
    if (!plan) {
      throw new NotFoundException('Home setup plan not found');
    }
    if (plan.userId !== userId) {
      throw new ForbiddenException('You do not have access to this plan');
    }

    const quantity = Math.max(1, Math.min(100, Math.floor(dto.quantity ?? 1)));
    let resolvedBusinessId: string | null = null;
    let resolvedPriceSnapshot: number | null = null;

    if (dto.itemType === 'PRODUCT') {
      if (!dto.listingId) {
        throw new BadRequestException('listingId is required for PRODUCT item');
      }
      const listing = await this.prisma.listing.findFirst({
        where: {
          id: dto.listingId,
          publicationStatus: 'published',
          moderationStatus: 'approved',
          isAdminSuspended: false,
          deletedAt: null,
        },
        select: {
          id: true,
          price: true,
          account: {
            select: { businessProfile: { select: { id: true } } },
          },
        },
      });
      if (!listing) {
        throw new NotFoundException('Product not found or unavailable');
      }
      resolvedBusinessId = listing.account.businessProfile?.id ?? null;
      resolvedPriceSnapshot = Number(listing.price);
    } else if (dto.itemType === 'PACKAGE') {
      if (!dto.bundleId) {
        throw new BadRequestException('bundleId is required for PACKAGE item');
      }
      const bundle = await this.prisma.bundleDefinition.findFirst({
        where: {
          id: dto.bundleId,
          status: 'PUBLISHED',
          deletedAt: null,
        },
        select: { id: true, bundlePrice: true, sellerAccountId: true },
      });
      if (!bundle) {
        throw new NotFoundException('Package not found or unavailable');
      }
      const profile = await this.prisma.sellerBusinessProfile.findUnique({
        where: { accountId: bundle.sellerAccountId },
        select: { id: true },
      });
      resolvedBusinessId = profile?.id ?? null;
      resolvedPriceSnapshot = Number(bundle.bundlePrice);
    } else if (dto.itemType === 'REQUIREMENT') {
      if (!dto.requirementTitle?.trim()) {
        throw new BadRequestException(
          'requirementTitle is required for REQUIREMENT item',
        );
      }
    } else {
      throw new BadRequestException('Invalid itemType');
    }

    return this.prisma.homeSetupPlanItem.create({
      data: {
        planId: plan.id,
        roomName: dto.roomName?.trim() || null,
        itemType: dto.itemType,
        listingId: dto.itemType === 'PRODUCT' ? dto.listingId! : null,
        bundleId: dto.itemType === 'PACKAGE' ? dto.bundleId! : null,
        businessId: resolvedBusinessId,
        quantity,
        selectedOptions: (dto.selectedOptions as any) ?? undefined,
        requirementTitle:
          dto.itemType === 'REQUIREMENT' ? dto.requirementTitle!.trim() : null,
        priceSnapshot: resolvedPriceSnapshot,
      },
    });
  }

  async removeItem(userId: string, planId: string, itemId: string) {
    const plan = await this.prisma.homeSetupPlan.findFirst({
      where: { id: planId, deletedAt: null },
      select: { id: true, userId: true },
    });
    if (!plan) {
      throw new NotFoundException('Home setup plan not found');
    }
    if (plan.userId !== userId) {
      throw new ForbiddenException('You do not have access to this plan');
    }

    const deleted = await this.prisma.homeSetupPlanItem.deleteMany({
      where: { id: itemId, planId: plan.id },
    });
    if (deleted.count === 0) {
      throw new NotFoundException('Plan item not found');
    }
    return { removed: true, itemId };
  }

  /**
   * Phase 4: Multi-store commercial quote generation.
   * Groups plan items by independent businessId and creates ONE separate RfqRequest per Business.
   */
  async requestMultiStoreQuotes(
    userId: string,
    planId: string,
    deliveryLocation: string,
  ) {
    if (!deliveryLocation?.trim()) {
      throw new BadRequestException('deliveryLocation is required');
    }

    const details = await this.getPlanDetails(userId, planId);
    if (details.businessGroups.length === 0) {
      throw new BadRequestException(
        'No commercial products or packages linked to a business in this plan',
      );
    }

    const createdRfqs = await this.prisma.$transaction(async (tx) => {
      const results: Array<{
        businessId: string;
        businessName: string;
        rfqId: string;
        reference: string;
        itemCount: number;
        estimatedSubtotal: number;
      }> = [];

      for (const group of details.businessGroups) {
        const reference = `HSP-${Date.now().toString(36).toUpperCase()}-${randomBytes(3).toString('hex').toUpperCase()}`;
        const rfq = await tx.rfqRequest.create({
          data: {
            reference,
            userId,
            title: `${details.title} — ${group.businessName}`.slice(0, 200),
            description: `Home Setup Plan (${planId}) quote request for Business ${group.businessId}`,
            deliveryLocation: deliveryLocation.trim(),
            additionalNotes: JSON.stringify({
              source: 'HOME_SETUP_PLAN',
              planId,
              businessId: group.businessId,
              estimatedSubtotal: group.subtotal,
            }),
            status: 'submitted',
            items: {
              create: group.items.map((item: any) => ({
                name: (
                  item.bundle?.titleAr ??
                  item.requirementTitle ??
                  `Listing ${item.listingId ?? item.id}`
                ).slice(0, 150),
                quantity: item.quantity,
                unit: 'unit',
                specifications: JSON.stringify({
                  listingId: item.listingId,
                  bundleId: item.bundleId,
                  priceSnapshot: item.priceSnapshot,
                  ...(item.selectedOptions ? { selectedOptions: item.selectedOptions } : {}),
                }),
              })),
            },
          },
          select: { id: true, reference: true },
        });

        results.push({
          businessId: group.businessId,
          businessName: group.businessName,
          rfqId: rfq.id,
          reference: rfq.reference,
          itemCount: group.items.length,
          estimatedSubtotal: group.subtotal,
        });
      }

      return results;
    });

    return {
      planId,
      businessQuotesCreated: createdRfqs.length,
      quotes: createdRfqs,
    };
  }

  async duplicatePlan(userId: string, planId: string) {
    const plan = await this.prisma.homeSetupPlan.findFirst({
      where: { id: planId, deletedAt: null },
      include: { items: true },
    });
    if (!plan) throw new NotFoundException('Home setup plan not found');
    if (plan.userId !== userId) {
      throw new ForbiddenException('You do not have access to this plan');
    }

    return this.prisma.homeSetupPlan.create({
      data: {
        userId,
        title: `${plan.title} (Copy)`.slice(0, 200),
        planType: plan.planType,
        budgetAmount: plan.budgetAmount,
        notes: plan.notes,
        status: 'ACTIVE',
        items: {
          create: plan.items.map((i) => ({
            roomName: i.roomName,
            itemType: i.itemType,
            listingId: i.listingId,
            bundleId: i.bundleId,
            businessId: i.businessId,
            quantity: i.quantity,
            selectedOptions: i.selectedOptions ?? undefined,
            requirementTitle: i.requirementTitle,
            priceSnapshot: i.priceSnapshot,
          })),
        },
      },
      include: { _count: { select: { items: true } } },
    });
  }

  async archivePlan(userId: string, planId: string) {
    const plan = await this.prisma.homeSetupPlan.findFirst({
      where: { id: planId, deletedAt: null },
      select: { id: true, userId: true },
    });
    if (!plan) throw new NotFoundException('Home setup plan not found');
    if (plan.userId !== userId) {
      throw new ForbiddenException('You do not have access to this plan');
    }

    return this.prisma.homeSetupPlan.update({
      where: { id: plan.id },
      data: { status: 'ARCHIVED' },
      select: { id: true, status: true },
    });
  }

  async generateShareToken(userId: string, planId: string) {
    const plan = await this.prisma.homeSetupPlan.findFirst({
      where: { id: planId, deletedAt: null },
      select: { id: true, userId: true, shareToken: true },
    });
    if (!plan) throw new NotFoundException('Home setup plan not found');
    if (plan.userId !== userId) {
      throw new ForbiddenException('You do not have access to this plan');
    }

    if (plan.shareToken) {
      return { planId: plan.id, shareToken: plan.shareToken };
    }

    const token = randomBytes(24).toString('hex');
    await this.prisma.homeSetupPlan.update({
      where: { id: plan.id },
      data: { shareToken: token },
    });
    return { planId: plan.id, shareToken: token };
  }
}
