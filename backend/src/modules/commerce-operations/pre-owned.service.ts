import { Injectable, NotFoundException } from '@nestjs/common';
import {
  InspectionStatus,
  PreOwnedConditionGrade,
  Prisma,
  VerificationBadgeStatus,
} from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';

export interface PreOwnedQueryDto {
  conditionGrade?: PreOwnedConditionGrade;
  inspectedOnly?: boolean;
  warrantyOnly?: boolean;
  page?: number;
  limit?: number;
}

export interface ReviewInspectionDto {
  status: InspectionStatus;
  notes?: string;
  documentUrl?: string;
  checklistJson?: Record<string, unknown>;
}

export interface ReviewWarrantyDto {
  providerName: string;
  warrantyType: string;
  expiresAt: string;
  documentUrl?: string;
  verificationStatus: VerificationBadgeStatus;
}

@Injectable()
export class PreOwnedService {
  constructor(private readonly prisma: PrismaService) {}

  /**
   * Computes strict backend-proven verification flags.
   * Badges are NEVER emitted without real passed/verified records.
   */
  computeProofFlags(
    inspectionRecords: Array<{ status: string; inspectedAt: Date | null }>,
    warrantyRecords: Array<{
      verificationStatus: string;
      expiresAt: Date;
      providerName: string;
      warrantyType: string;
    }>,
    now = new Date(),
  ) {
    const passedInspection = (inspectionRecords ?? []).find(
      (r) => r.status === InspectionStatus.PASSED && r.inspectedAt != null,
    );
    const activeVerifiedWarranty = (warrantyRecords ?? []).find(
      (w) =>
        w.verificationStatus === VerificationBadgeStatus.VERIFIED &&
        new Date(w.expiresAt).getTime() > now.getTime(),
    );

    return {
      isInspectionVerified: Boolean(passedInspection),
      inspectedAt: passedInspection?.inspectedAt ?? null,
      isWarrantyVerified: Boolean(activeVerifiedWarranty),
      warranty: activeVerifiedWarranty
        ? {
            providerName: activeVerifiedWarranty.providerName,
            warrantyType: activeVerifiedWarranty.warrantyType,
            expiresAt: activeVerifiedWarranty.expiresAt,
          }
        : null,
    };
  }

  async listPreOwnedProducts(query: PreOwnedQueryDto = {}) {
    const page = Math.max(query.page ?? 1, 1);
    const limit = Math.min(Math.max(query.limit ?? 12, 1), 40);
    const skip = (page - 1) * limit;
    const now = new Date();

    const where: Prisma.ListingWhereInput = {
      deletedAt: null,
      publicationStatus: 'published',
      moderationStatus: 'approved',
      availabilityStatus: 'available',
      preOwnedInfo: {
        is: {
          ...(query.conditionGrade
            ? { conditionGrade: query.conditionGrade }
            : { conditionGrade: { not: PreOwnedConditionGrade.NEW } }),
        },
      },
      ...(query.inspectedOnly
        ? {
            inspectionRecords: {
              some: {
                status: InspectionStatus.PASSED,
                inspectedAt: { not: null },
              },
            },
          }
        : {}),
      ...(query.warrantyOnly
        ? {
            warrantyRecords: {
              some: {
                verificationStatus: VerificationBadgeStatus.VERIFIED,
                expiresAt: { gt: now },
              },
            },
          }
        : {}),
    };

    const [total, items] = await Promise.all([
      this.prisma.listing.count({ where }),
      this.prisma.listing.findMany({
        where,
        select: {
          id: true,
          title: true,
          price: true,
          currency: true,
          availabilityStatus: true,
          availableQuantity: true,
          preOwnedInfo: true,
          inspectionRecords: {
            orderBy: { createdAt: 'desc' },
            take: 3,
          },
          warrantyRecords: {
            orderBy: { expiresAt: 'desc' },
            take: 3,
          },
          media: {
            where: { mediaType: 'image' },
            orderBy: { sortOrder: 'asc' },
            take: 1,
            select: { publicUrl: true, thumbnailUrl: true },
          },
          account: {
            select: {
              id: true,
              displayName: true,
              verificationStatus: true,
            },
          },
        },
        orderBy: { refreshedAt: 'desc' },
        skip,
        take: limit,
      }),
    ]);

    return {
      items: items.map((item) => {
        const proof = this.computeProofFlags(
          item.inspectionRecords,
          item.warrantyRecords,
          now,
        );
        return {
          id: item.id,
          title: item.title,
          price: Number(item.price),
          currency: item.currency,
          availabilityStatus: item.availabilityStatus,
          availableQuantity: item.availableQuantity,
          imageUrl:
            item.media[0]?.thumbnailUrl ?? item.media[0]?.publicUrl ?? null,
          seller: item.account,
          conditionGrade:
            item.preOwnedInfo?.conditionGrade ?? PreOwnedConditionGrade.USED,
          usageDurationMonths: item.preOwnedInfo?.usageDurationMonths ?? null,
          purchaseDate: item.preOwnedInfo?.purchaseDate ?? null,
          defectsSummary: item.preOwnedInfo?.defectsSummary ?? null,
          isInspectionVerified: proof.isInspectionVerified,
          inspectedAt: proof.inspectedAt,
          isWarrantyVerified: proof.isWarrantyVerified,
          warranty: proof.warranty,
        };
      }),
      pagination: {
        page,
        limit,
        total,
        hasMore: skip + items.length < total,
      },
    };
  }

  async adminRecordInspection(
    staffId: string,
    listingId: string,
    dto: ReviewInspectionDto,
  ) {
    const listing = await this.prisma.listing.findFirst({
      where: { id: listingId, deletedAt: null },
      select: { id: true },
    });
    if (!listing) {
      throw new NotFoundException('Listing not found');
    }

    return this.prisma.inspectionRecord.create({
      data: {
        listingId,
        inspectorStaffId: staffId,
        status: dto.status,
        notes: dto.notes?.trim() ?? null,
        documentUrl: dto.documentUrl?.trim() ?? null,
        checklistJson: (dto.checklistJson ?? {}) as Prisma.InputJsonValue,
        inspectedAt:
          dto.status === InspectionStatus.PASSED ||
          dto.status === InspectionStatus.FAILED
            ? new Date()
            : null,
      },
    });
  }

  async adminRecordWarranty(
    staffId: string,
    listingId: string,
    dto: ReviewWarrantyDto,
  ) {
    const listing = await this.prisma.listing.findFirst({
      where: { id: listingId, deletedAt: null },
      select: { id: true },
    });
    if (!listing) {
      throw new NotFoundException('Listing not found');
    }

    return this.prisma.warrantyRecord.create({
      data: {
        listingId,
        providerName: dto.providerName.trim(),
        warrantyType: dto.warrantyType.trim(),
        expiresAt: new Date(dto.expiresAt),
        documentUrl: dto.documentUrl?.trim() ?? null,
        verificationStatus: dto.verificationStatus,
        verifiedByStaffId:
          dto.verificationStatus === VerificationBadgeStatus.VERIFIED
            ? staffId
            : null,
      },
    });
  }
}
