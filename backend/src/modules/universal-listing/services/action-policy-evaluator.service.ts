import { Injectable } from '@nestjs/common';
import { UleActionType } from '@prisma/client';
import { PrismaService } from '../../../core/database/prisma.service';
import { RedisService } from '../../../core/redis/redis.service';
import {
  ULE_CACHE_KEYS,
  UleSectionSlug,
} from '../constants/ule-sections.constant';

export interface UleViewerContext {
  userId?: string | null;
  accountId?: string | null;
  isVerifiedUser?: boolean;
  isAdmin?: boolean;
}

export interface UleListingActionContext {
  id: string;
  accountId: string;
  sectionSlug: UleSectionSlug;
  listingKind: string;
  moderationStatus: string;
  publicationStatus: string;
  availabilityStatus: string;
  availableQuantity: number;
  isAdminSuspended: boolean;
  deletedAt: Date | null;
  attributes: Record<string, unknown>;
}

export interface UleEvaluatedAction {
  actionType: UleActionType;
  allowed: boolean;
  enabled: boolean;
  reasonCode: string | null;
  labelAr: string;
  labelEn: string;
  requiresAuth: boolean;
  workflowCode: string | null;
  priority: number;
}

interface DefaultPolicySpec {
  actionType: UleActionType;
  labelAr: string;
  labelEn: string;
  requiresAuth: boolean;
  requiresStock: boolean;
  workflowCode: string;
  priority: number;
}

const SECTION_DEFAULT_ACTIONS: Record<UleSectionSlug, DefaultPolicySpec[]> = {
  'real-estate': [
    { actionType: UleActionType.INSPECTION_BOOKING, labelAr: 'حجز معاينة', labelEn: 'Book Viewing', requiresAuth: true, requiresStock: false, workflowCode: 'LIVE_VIEWING', priority: 10 },
    { actionType: UleActionType.NEGOTIATION, labelAr: 'تقديم عرض / تفاوض', labelEn: 'Make Offer / Negotiate', requiresAuth: true, requiresStock: false, workflowCode: 'REAL_ESTATE_WORKFLOW', priority: 20 },
    { actionType: UleActionType.RENTAL_REQUEST, labelAr: 'طلب إيجار', labelEn: 'Rental Request', requiresAuth: true, requiresStock: false, workflowCode: 'REAL_ESTATE_WORKFLOW', priority: 30 },
    { actionType: UleActionType.RESERVATION, labelAr: 'حجز الوحدة', labelEn: 'Reserve Unit', requiresAuth: true, requiresStock: false, workflowCode: 'BOOKING', priority: 40 },
  ],
  'home-appliances': [
    { actionType: UleActionType.DIRECT_PURCHASE, labelAr: 'شراء مباشر', labelEn: 'Buy Now', requiresAuth: true, requiresStock: true, workflowCode: 'ORDER', priority: 10 },
    { actionType: UleActionType.INSTALLMENT_PURCHASE, labelAr: 'شراء بالتقسيط', labelEn: 'Buy on Installments', requiresAuth: true, requiresStock: true, workflowCode: 'ORDER', priority: 20 },
    { actionType: UleActionType.RESERVATION, labelAr: 'حجز المنتج', labelEn: 'Reserve', requiresAuth: true, requiresStock: true, workflowCode: 'BOOKING', priority: 30 },
  ],
  services: [
    { actionType: UleActionType.SERVICE_BOOKING, labelAr: 'حجز الخدمة', labelEn: 'Book Service', requiresAuth: true, requiresStock: false, workflowCode: 'BOOKING', priority: 10 },
    { actionType: UleActionType.REQUEST_QUOTE, labelAr: 'طلب عرض سعر', labelEn: 'Request Quote', requiresAuth: true, requiresStock: false, workflowCode: 'RFQ', priority: 20 },
    { actionType: UleActionType.NEGOTIATION, labelAr: 'تفاوض على النطاق', labelEn: 'Negotiate Scope', requiresAuth: true, requiresStock: false, workflowCode: 'PURCHASE_REQUEST', priority: 30 },
  ],
  'building-materials': [
    { actionType: UleActionType.REQUEST_QUOTE, labelAr: 'طلب عرض سعر كميات', labelEn: 'Request Bulk Quote', requiresAuth: true, requiresStock: false, workflowCode: 'RFQ', priority: 10 },
    { actionType: UleActionType.DIRECT_PURCHASE, labelAr: 'شراء مباشر', labelEn: 'Direct Purchase', requiresAuth: true, requiresStock: true, workflowCode: 'ORDER', priority: 20 },
    { actionType: UleActionType.CUSTOM_PURCHASE_REQUEST, labelAr: 'طلب توريد مخصص', labelEn: 'Custom Supply Request', requiresAuth: true, requiresStock: false, workflowCode: 'PURCHASE_REQUEST', priority: 30 },
  ],
  cars: [
    { actionType: UleActionType.INSPECTION_BOOKING, labelAr: 'حجز فحص ومعاينة', labelEn: 'Book Inspection', requiresAuth: true, requiresStock: false, workflowCode: 'BOOKING', priority: 10 },
    { actionType: UleActionType.NEGOTIATION, labelAr: 'تفاوض على السعر', labelEn: 'Negotiate Price', requiresAuth: true, requiresStock: false, workflowCode: 'PURCHASE_REQUEST', priority: 20 },
    { actionType: UleActionType.INSTALLMENT_PURCHASE, labelAr: 'طلب تمويل / تقسيط', labelEn: 'Apply for Financing', requiresAuth: true, requiresStock: false, workflowCode: 'PURCHASE_REQUEST', priority: 30 },
    { actionType: UleActionType.RESERVATION, labelAr: 'حجز السيارة', labelEn: 'Reserve Vehicle', requiresAuth: true, requiresStock: false, workflowCode: 'BOOKING', priority: 40 },
  ],
  fashion: [
    { actionType: UleActionType.DIRECT_PURCHASE, labelAr: 'إضافة للسلة / شراء', labelEn: 'Buy Now', requiresAuth: true, requiresStock: true, workflowCode: 'ORDER', priority: 10 },
    { actionType: UleActionType.RESERVATION, labelAr: 'حجز القطعة', labelEn: 'Reserve Item', requiresAuth: true, requiresStock: true, workflowCode: 'BOOKING', priority: 20 },
  ],
};

@Injectable()
export class UleActionPolicyEvaluatorService {
  private static readonly POLICY_CACHE_TTL_SECONDS = 300;

  constructor(
    private readonly prisma: PrismaService,
    private readonly redis: RedisService,
  ) {}

  async evaluateActions(
    listing: UleListingActionContext,
    viewer: UleViewerContext,
  ): Promise<UleEvaluatedAction[]> {
    const dbPolicies = await this.getCachedSectionPolicies(listing.sectionSlug);
    const defaults = SECTION_DEFAULT_ACTIONS[listing.sectionSlug] ?? [];

    const specs =
      dbPolicies.length > 0
        ? dbPolicies.map((p) => ({
            actionType: p.actionType,
            labelAr: p.labelAr ?? p.actionType,
            labelEn: p.labelEn ?? p.actionType,
            isEnabled: p.isEnabled,
            requiresAuth: p.requiresAuth,
            requiresVerifiedUser: p.requiresVerifiedUser,
            requiresStock: p.requiresStock,
            workflowCode: p.workflowCode ?? null,
            priority: p.priority,
          }))
        : defaults.map((d) => ({
            ...d,
            isEnabled: true,
            requiresVerifiedUser: false,
          }));

    const isOwner =
      !!viewer.accountId && viewer.accountId === listing.accountId;
    const isListingLive =
      !listing.deletedAt &&
      !listing.isAdminSuspended &&
      listing.moderationStatus === 'approved' &&
      listing.publicationStatus === 'published';

    return specs
      .filter((spec) => spec.isEnabled)
      .filter((spec) => {
        // Rental request only applies to rent listings in real-estate
        if (
          spec.actionType === UleActionType.RENTAL_REQUEST &&
          listing.listingKind !== 'rent'
        ) {
          return false;
        }
        return true;
      })
      .map((spec) => {
        let allowed = true;
        let reasonCode: string | null = null;

        if (!isListingLive) {
          allowed = false;
          reasonCode = 'LISTING_NOT_LIVE';
        } else if (isOwner) {
          allowed = false;
          reasonCode = 'OWNER_CANNOT_TRANSACT';
        } else if (listing.availabilityStatus !== 'available') {
          allowed = false;
          reasonCode = `UNAVAILABLE_${listing.availabilityStatus.toUpperCase()}`;
        } else if (spec.requiresStock && listing.availableQuantity <= 0) {
          allowed = false;
          reasonCode = 'OUT_OF_STOCK';
        } else if (spec.requiresAuth && !viewer.userId) {
          allowed = false;
          reasonCode = 'AUTH_REQUIRED';
        } else if (spec.requiresVerifiedUser && !viewer.isVerifiedUser) {
          allowed = false;
          reasonCode = 'VERIFICATION_REQUIRED';
        }

        return {
          actionType: spec.actionType,
          allowed,
          enabled: spec.isEnabled,
          reasonCode,
          labelAr: spec.labelAr,
          labelEn: spec.labelEn,
          requiresAuth: spec.requiresAuth,
          workflowCode: spec.workflowCode,
          priority: spec.priority,
        };
      })
      .sort((a, b) => a.priority - b.priority);
  }

  private async getCachedSectionPolicies(sectionSlug: string) {
    const cacheKey = ULE_CACHE_KEYS.sectionPolicies(sectionSlug);
    return this.redis.getOrSet(
      cacheKey,
      UleActionPolicyEvaluatorService.POLICY_CACHE_TTL_SECONDS,
      () =>
        this.prisma.uleActionPolicy.findMany({
          where: { sectionSlug, isEnabled: true },
          orderBy: [{ priority: 'asc' }, { createdAt: 'asc' }],
        }),
    );
  }
}
