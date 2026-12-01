import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Prisma, PurchaseRequestStatus } from '@prisma/client';
import * as crypto from 'crypto';
import { PrismaService } from '../../core/database/prisma.service';
import {
  CancelPurchaseRequestDto,
  CreatePurchaseRequestDto,
  RespondPurchaseRequestDto,
} from './dto/purchase-requests.dto';

@Injectable()
export class PurchaseRequestsService {
  constructor(private readonly prisma: PrismaService) {}

  private generateReference(): string {
    const datePart = new Date().toISOString().slice(0, 10).replace(/-/g, '');
    const rand = crypto.randomBytes(3).toString('hex').toUpperCase();
    return `PR-${datePart}-${rand}`;
  }

  /**
   * Atomically reserves/requests units from a listing using a conditional
   * row-locked UPDATE (`available_quantity >= qty`).
   * Guarantees that concurrent buyers racing for the last item cannot oversell.
   */
  async createRequest(buyerUserId: string, dto: CreatePurchaseRequestDto) {
    const quantity = dto.quantity ?? 1;
    const idempotencyKey = dto.idempotencyKey.trim();

    // 1. Idempotency check before acquiring locks
    const existingIdempotent = await this.prisma.purchaseRequest.findUnique({
      where: {
        uq_purchase_request_buyer_idempotency: {
          buyerUserId,
          idempotencyKey,
        },
      },
      include: {
        listing: {
          select: {
            id: true,
            title: true,
            availableQuantity: true,
            availabilityStatus: true,
          },
        },
      },
    });
    if (existingIdempotent) {
      return existingIdempotent;
    }

    try {
      return await this.prisma.$transaction(async (tx) => {
        const listing = await tx.listing.findUnique({
          where: { id: dto.listingId },
          include: {
            account: {
              select: {
                id: true,
                ownerUserId: true,
                isActive: true,
                deletedAt: true,
                members: {
                  where: { userId: buyerUserId },
                  select: { id: true },
                },
              },
            },
          },
        });

        if (
          !listing ||
          listing.deletedAt ||
          listing.moderationStatus !== 'approved' ||
          listing.publicationStatus !== 'published'
        ) {
          throw new NotFoundException(
            'Listing not found or not publicly available',
          );
        }

        if (!listing.account.isActive || listing.account.deletedAt) {
          throw new BadRequestException('Seller account is not active');
        }

        if (
          listing.account.ownerUserId === buyerUserId ||
          (listing.account.members?.length ?? 0) > 0
        ) {
          throw new BadRequestException(
            'You cannot submit a purchase request for your own listing',
          );
        }

        // Prevent duplicate active purchase request by same buyer on same listing
        const existingActive = await tx.purchaseRequest.findFirst({
          where: {
            buyerUserId,
            listingId: dto.listingId,
            status: { in: ['PENDING_SELLER', 'CONFIRMED'] },
          },
          select: { id: true },
        });
        if (existingActive) {
          throw new ConflictException(
            'You already have an active purchase request for this listing',
          );
        }

        // Atomic conditional decrement under PostgreSQL row lock
        const updatedRows = await tx.$queryRaw<
          Array<{
            id: string;
            available_quantity: number;
            availability_status: string;
          }>
        >`
          UPDATE listings
          SET available_quantity = available_quantity - ${quantity},
              availability_status = CASE
                WHEN available_quantity - ${quantity} = 0 THEN 'reserved'
                ELSE availability_status
              END,
              updated_at = NOW()
          WHERE id = ${dto.listingId}::uuid
            AND deleted_at IS NULL
            AND moderation_status = 'approved'
            AND publication_status = 'published'
            AND availability_status = 'available'
            AND available_quantity >= ${quantity}
          RETURNING id, available_quantity, availability_status
        `;

        if (!updatedRows || updatedRows.length === 0) {
          throw new ConflictException(
            'Listing is no longer available or has insufficient remaining quantity',
          );
        }

        const unitPrice = Number(listing.price);
        const totalAmount = Number((unitPrice * quantity).toFixed(2));

        const created = await tx.purchaseRequest.create({
          data: {
            reference: this.generateReference(),
            listingId: listing.id,
            buyerUserId,
            sellerAccountId: listing.accountId,
            quantity,
            unitPrice,
            totalAmount,
            currency: listing.currency,
            status: PurchaseRequestStatus.PENDING_SELLER,
            idempotencyKey,
            buyerNotes: dto.buyerNotes?.trim() || null,
          },
          include: {
            listing: {
              select: {
                id: true,
                title: true,
                availableQuantity: true,
                availabilityStatus: true,
              },
            },
          },
        });

        await tx.outboxEvent.create({
          data: {
            aggregateType: 'PurchaseRequest',
            aggregateId: created.id,
            eventType: 'PUSH_NOTIFICATION',
            payload: {
              targetUserId: listing.account.ownerUserId,
              title: 'New Purchase Request',
              body: `New request (${created.reference}) for "${listing.title}"`,
              data: {
                purchaseRequestId: created.id,
                listingId: listing.id,
              },
            },
          },
        });

        return created;
      });
    } catch (err) {
      if (
        err instanceof Prisma.PrismaClientKnownRequestError &&
        err.code === 'P2002'
      ) {
        const retryExisting = await this.prisma.purchaseRequest.findUnique({
          where: {
            uq_purchase_request_buyer_idempotency: {
              buyerUserId,
              idempotencyKey,
            },
          },
          include: {
            listing: {
              select: {
                id: true,
                title: true,
                availableQuantity: true,
                availabilityStatus: true,
              },
            },
          },
        });
        if (retryExisting) return retryExisting;
        throw new ConflictException(
          'Duplicate active purchase request for this listing',
        );
      }
      throw err;
    }
  }

  async listBuyerRequests(buyerUserId: string) {
    return this.prisma.purchaseRequest.findMany({
      where: { buyerUserId },
      include: {
        listing: {
          select: {
            id: true,
            title: true,
            price: true,
            currency: true,
            availableQuantity: true,
            availabilityStatus: true,
          },
        },
        sellerAccount: {
          select: { id: true, displayName: true },
        },
      },
      orderBy: { createdAt: 'desc' },
    });
  }

  async listSellerRequests(userId: string) {
    const accounts = await this.prisma.account.findMany({
      where: {
        deletedAt: null,
        OR: [
          { ownerUserId: userId },
          {
            members: {
              some: { userId, role: { in: ['owner', 'manager', 'responder'] } },
            },
          },
        ],
      },
      select: { id: true },
    });
    const accountIds = accounts.map((a) => a.id);
    if (accountIds.length === 0) return [];

    return this.prisma.purchaseRequest.findMany({
      where: { sellerAccountId: { in: accountIds } },
      include: {
        listing: {
          select: {
            id: true,
            title: true,
            price: true,
            currency: true,
            availableQuantity: true,
            availabilityStatus: true,
          },
        },
        buyer: {
          select: { id: true, fullName: true },
        },
      },
      orderBy: { createdAt: 'desc' },
    });
  }

  async respondToRequest(
    requestId: string,
    sellerUserId: string,
    dto: RespondPurchaseRequestDto,
  ) {
    return this.prisma.$transaction(async (tx) => {
      const request = await tx.purchaseRequest.findUnique({
        where: { id: requestId },
        include: {
          sellerAccount: {
            select: {
              ownerUserId: true,
              members: {
                where: {
                  userId: sellerUserId,
                  role: { in: ['owner', 'manager', 'responder'] },
                },
                select: { id: true },
              },
            },
          },
        },
      });

      if (!request) {
        throw new NotFoundException('Purchase request not found');
      }

      const isAuthorized =
        request.sellerAccount.ownerUserId === sellerUserId ||
        request.sellerAccount.members.length > 0;
      if (!isAuthorized) {
        throw new ForbiddenException(
          'You do not have permission to respond to this purchase request',
        );
      }

      if (dto.action === 'CONFIRM') {
        if (request.status !== PurchaseRequestStatus.PENDING_SELLER) {
          throw new BadRequestException(
            `Cannot confirm request in status ${request.status}`,
          );
        }
        return tx.purchaseRequest.update({
          where: { id: request.id },
          data: {
            status: PurchaseRequestStatus.CONFIRMED,
            sellerNotes: dto.sellerNotes?.trim() || request.sellerNotes,
            confirmedAt: new Date(),
          },
        });
      }

      if (dto.action === 'COMPLETE') {
        if (
          request.status !== PurchaseRequestStatus.PENDING_SELLER &&
          request.status !== PurchaseRequestStatus.CONFIRMED
        ) {
          throw new BadRequestException(
            `Cannot complete request in status ${request.status}`,
          );
        }

        const updated = await tx.purchaseRequest.update({
          where: { id: request.id },
          data: {
            status: PurchaseRequestStatus.COMPLETED,
            sellerNotes: dto.sellerNotes?.trim() || request.sellerNotes,
            confirmedAt: request.confirmedAt ?? new Date(),
            completedAt: new Date(),
          },
        });

        await tx.$executeRaw`
          UPDATE listings
          SET availability_status = CASE
                WHEN available_quantity = 0 THEN 'sold'
                ELSE availability_status
              END,
              updated_at = NOW()
          WHERE id = ${request.listingId}::uuid
        `;

        return updated;
      }

      // REJECT: restore reserved quantity
      if (
        request.status !== PurchaseRequestStatus.PENDING_SELLER &&
        request.status !== PurchaseRequestStatus.CONFIRMED
      ) {
        throw new BadRequestException(
          `Cannot reject request in status ${request.status}`,
        );
      }

      const rejected = await tx.purchaseRequest.update({
        where: { id: request.id },
        data: {
          status: PurchaseRequestStatus.REJECTED,
          rejectionReason: dto.rejectionReason?.trim() || 'Rejected by seller',
          sellerNotes: dto.sellerNotes?.trim() || request.sellerNotes,
          rejectedAt: new Date(),
        },
      });

      await tx.$executeRaw`
        UPDATE listings
        SET available_quantity = available_quantity + ${request.quantity},
            availability_status = CASE
              WHEN availability_status = 'reserved' THEN 'available'
              ELSE availability_status
            END,
            updated_at = NOW()
        WHERE id = ${request.listingId}::uuid
      `;

      return rejected;
    });
  }

  async cancelRequest(
    requestId: string,
    buyerUserId: string,
    dto: CancelPurchaseRequestDto,
  ) {
    return this.prisma.$transaction(async (tx) => {
      const request = await tx.purchaseRequest.findUnique({
        where: { id: requestId },
      });
      if (!request) {
        throw new NotFoundException('Purchase request not found');
      }
      if (request.buyerUserId !== buyerUserId) {
        throw new ForbiddenException(
          'Only the requesting buyer can cancel this purchase request',
        );
      }
      if (
        request.status !== PurchaseRequestStatus.PENDING_SELLER &&
        request.status !== PurchaseRequestStatus.CONFIRMED
      ) {
        throw new BadRequestException(
          `Cannot cancel request in status ${request.status}`,
        );
      }

      const cancelled = await tx.purchaseRequest.update({
        where: { id: request.id },
        data: {
          status: PurchaseRequestStatus.CANCELLED,
          buyerNotes: dto.reason?.trim() || request.buyerNotes,
          cancelledAt: new Date(),
        },
      });

      await tx.$executeRaw`
        UPDATE listings
        SET available_quantity = available_quantity + ${request.quantity},
            availability_status = CASE
              WHEN availability_status = 'reserved' THEN 'available'
              ELSE availability_status
            END,
            updated_at = NOW()
        WHERE id = ${request.listingId}::uuid
      `;

      return cancelled;
    });
  }
}
