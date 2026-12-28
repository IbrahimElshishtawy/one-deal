import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import {
  FashionCouponDiscountType,
  FashionReturnStatus,
  Prisma,
} from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import { FashionWorkspaceService } from './fashion-workspace.service';

@Injectable()
export class FashionSellerService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly workspaceService: FashionWorkspaceService,
  ) {}

  // ---- Variant Inventory Management & Atomic Reservation ----

  async createVariant(
    sellerUserId: string,
    dto: {
      listingId: string;
      sellerAccountId: string;
      sku?: string;
      size?: string;
      sizeSystem?: string;
      color?: string;
      material?: string;
      style?: string;
      imageUrl?: string;
      price: number;
      discountPrice?: number;
      availableQty: number;
    },
  ) {
    const ctx = await this.workspaceService.assertUserHasFashionActivity(sellerUserId);
    if (!ctx.activeActivities.some((a) => a.accountId === dto.sellerAccountId)) {
      throw new ForbiddenException('Not authorized for this seller store account');
    }
    if (dto.price < 0 || dto.availableQty < 0) {
      throw new BadRequestException('Price and available quantity must be non-negative');
    }
    if (dto.discountPrice !== undefined && dto.discountPrice > dto.price) {
      throw new BadRequestException('Discount price cannot exceed base price');
    }

    return this.prisma.fashionProductVariant.create({
      data: {
        listingId: dto.listingId,
        sellerAccountId: dto.sellerAccountId,
        sku: dto.sku?.trim() ?? null,
        size: dto.size?.trim() ?? null,
        sizeSystem: dto.sizeSystem?.trim() ?? null,
        color: dto.color?.trim() ?? null,
        material: dto.material?.trim() ?? null,
        style: dto.style?.trim() ?? null,
        imageUrl: dto.imageUrl?.trim() ?? null,
        price: new Prisma.Decimal(dto.price),
        discountPrice:
          dto.discountPrice !== undefined ? new Prisma.Decimal(dto.discountPrice) : null,
        availableQty: dto.availableQty,
      },
    });
  }

  /**
   * Atomic Inventory Reservation: prevents overselling under concurrent purchases.
   */
  async reserveVariantInventory(variantId: string, quantity: number) {
    if (quantity <= 0) {
      throw new BadRequestException('Reservation quantity must be positive');
    }

    return this.prisma.$transaction(async (tx) => {
      const updated = await tx.fashionProductVariant.updateMany({
        where: {
          id: variantId,
          isActive: true,
          availableQty: { gte: quantity },
        },
        data: {
          availableQty: { decrement: quantity },
          reservedQty: { increment: quantity },
        },
      });

      if (updated.count === 0) {
        throw new ConflictException('Insufficient variant inventory available');
      }

      return tx.fashionProductVariant.findUnique({ where: { id: variantId } });
    });
  }

  // ---- Seller Coupons (Platform Policy Enforced) ----

  async createCoupon(
    sellerUserId: string,
    dto: {
      storeAccountId: string;
      code: string;
      titleAr: string;
      titleEn?: string;
      discountType: FashionCouponDiscountType;
      discountValue: number;
      minOrderAmount?: number;
      maxDiscountAmount?: number;
      maxTotalUses?: number;
      startsAt: string;
      endsAt: string;
      terms?: string;
    },
  ) {
    const ctx = await this.workspaceService.assertUserHasFashionActivity(sellerUserId);
    if (!ctx.activeActivities.some((a) => a.accountId === dto.storeAccountId)) {
      throw new ForbiddenException('Not authorized for this store account');
    }
    if (dto.discountValue <= 0) {
      throw new BadRequestException('Discount value must be positive');
    }
    if (
      dto.discountType === FashionCouponDiscountType.PERCENTAGE &&
      dto.discountValue > 90
    ) {
      throw new BadRequestException('Percentage discount cannot exceed platform cap (90%)');
    }

    return this.prisma.fashionCoupon.create({
      data: {
        storeAccountId: dto.storeAccountId,
        createdByUserId: sellerUserId,
        code: dto.code.trim().toUpperCase(),
        titleAr: dto.titleAr.trim(),
        titleEn: dto.titleEn?.trim() ?? null,
        discountType: dto.discountType,
        discountValue: new Prisma.Decimal(dto.discountValue),
        minOrderAmount:
          dto.minOrderAmount !== undefined ? new Prisma.Decimal(dto.minOrderAmount) : null,
        maxDiscountAmount:
          dto.maxDiscountAmount !== undefined
            ? new Prisma.Decimal(dto.maxDiscountAmount)
            : null,
        maxTotalUses: dto.maxTotalUses ?? null,
        startsAt: new Date(dto.startsAt),
        endsAt: new Date(dto.endsAt),
        terms: dto.terms?.trim() ?? null,
      },
    });
  }

  // ---- Seller Returns & Exchanges Decision (Audited) ----

  async listSellerReturns(sellerUserId: string) {
    const ctx = await this.workspaceService.assertUserHasFashionActivity(sellerUserId);
    const accountIds = ctx.activeActivities
      .map((a) => a.accountId)
      .filter((id): id is string => Boolean(id));

    return this.prisma.fashionReturnRequest.findMany({
      where: { sellerAccountId: { in: accountIds } },
      orderBy: { createdAt: 'desc' },
    });
  }

  async decideReturnRequest(
    sellerUserId: string,
    returnId: string,
    dto: { status: FashionReturnStatus; decisionNotes?: string },
  ) {
    const ctx = await this.workspaceService.assertUserHasFashionActivity(sellerUserId);
    const req = await this.prisma.fashionReturnRequest.findUnique({ where: { id: returnId } });
    if (!req) throw new NotFoundException('Return request not found');

    if (!ctx.activeActivities.some((a) => a.accountId === req.sellerAccountId)) {
      throw new ForbiddenException('Not authorized to decide this return request');
    }

    const existingAudit = Array.isArray(req.auditLog) ? req.auditLog : [];
    const nextAudit = [
      ...existingAudit,
      {
        at: new Date().toISOString(),
        actorUserId: sellerUserId,
        previousStatus: req.status,
        newStatus: dto.status,
        notes: dto.decisionNotes ?? null,
      },
    ];

    return this.prisma.fashionReturnRequest.update({
      where: { id: returnId },
      data: {
        status: dto.status,
        decisionNotes: dto.decisionNotes?.trim() ?? null,
        decidedByUserId: sellerUserId,
        decidedAt: new Date(),
        auditLog: nextAudit as Prisma.InputJsonValue,
      },
    });
  }
}
