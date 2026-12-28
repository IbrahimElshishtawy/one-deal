import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import {
  AgreementStatus,
  Prisma,
  RealEstateOfferStatus,
  RealEstateOfferType,
  RealEstatePaymentMethod,
  RealEstateWorkflowType,
  UnifiedTransactionStatus,
} from '@prisma/client';
import { randomBytes } from 'crypto';
import { PrismaService } from '../../core/database/prisma.service';
import {
  CounterPurchaseOfferDto,
  CounterRentalOfferDto,
  ListRealEstateOffersQueryDto,
  RejectRealEstateOfferDto,
  SubmitPurchaseOfferDto,
  SubmitRentalOfferDto,
  UpdateRealEstateOfferPolicyDto,
  WithdrawRealEstateOfferDto,
} from './dto/real-estate-offers.dto';
import { isTerminalState } from './real-estate-workflow.state-machine';

const DEFAULT_POLICY = {
  policyKey: 'DEFAULT',
  defaultExpiryHours: 72,
  minExpiryHours: 12,
  maxExpiryHours: 336,
  maxCounterRounds: 10,
  maxActiveOffersPerListing: 25,
  allowSimultaneousOffers: true,
};

const ACTIVE_OFFER_STATUSES: RealEstateOfferStatus[] = [
  RealEstateOfferStatus.PENDING,
  RealEstateOfferStatus.COUNTER_OFFERED,
  RealEstateOfferStatus.ACCEPTED,
];

@Injectable()
export class RealEstateOffersService {
  constructor(private readonly prisma: PrismaService) {}

  private buildReference(prefix: string): string {
    const token = randomBytes(4).toString('hex').toUpperCase();
    return `RE-${prefix}-${Date.now().toString(36).toUpperCase()}-${token}`;
  }

  async getPolicy() {
    const existing = await this.prisma.realEstateOfferPolicy.findUnique({
      where: { policyKey: 'DEFAULT' },
    });
    return existing ?? DEFAULT_POLICY;
  }

  private async resolveAvailableListing(listingId: string) {
    const listing = await this.prisma.listing.findUnique({
      where: { id: listingId },
      select: {
        id: true,
        accountId: true,
        title: true,
        price: true,
        currency: true,
        publicationStatus: true,
        availabilityStatus: true,
        isAdminSuspended: true,
        deletedAt: true,
      },
    });
    if (!listing || listing.deletedAt) {
      throw new NotFoundException('Property listing not found');
    }
    const pubStatus = String(listing.publicationStatus ?? '').toLowerCase();
    const availStatus = String(listing.availabilityStatus ?? '').toLowerCase();
    if (
      listing.isAdminSuspended ||
      pubStatus !== 'published' ||
      availStatus !== 'available'
    ) {
      throw new ConflictException(
        'Property listing is not available for offers',
      );
    }
    return listing;
  }

  private async isAccountMember(
    userId: string,
    accountId: string,
  ): Promise<boolean> {
    const member = await this.prisma.accountMember.findFirst({
      where: { userId, accountId },
      select: { id: true },
    });
    return Boolean(member);
  }

  private resolveExpiryDate(
    expiresAtIso: string | undefined,
    policy: typeof DEFAULT_POLICY,
  ): Date {
    const now = Date.now();
    if (!expiresAtIso) {
      return new Date(now + policy.defaultExpiryHours * 3600 * 1000);
    }
    const parsed = new Date(expiresAtIso);
    if (Number.isNaN(parsed.getTime())) {
      throw new BadRequestException('Invalid expiresAt date');
    }
    const diffHours = (parsed.getTime() - now) / (3600 * 1000);
    if (diffHours <= 0) {
      throw new BadRequestException('Offer expiration date must be in the future');
    }
    if (diffHours < policy.minExpiryHours) {
      throw new BadRequestException(
        `Offer expiration must be at least ${policy.minExpiryHours} hours from now`,
      );
    }
    if (diffHours > policy.maxExpiryHours) {
      throw new BadRequestException(
        `Offer expiration cannot exceed ${policy.maxExpiryHours} hours from now`,
      );
    }
    return parsed;
  }

  validatePurchaseFinancials(dto: {
    proposedPrice: number;
    paymentMethod: RealEstatePaymentMethod;
    downPayment?: number;
    remainingAmount?: number;
    installmentCount?: number;
    installmentAmount?: number;
  }) {
    if (!Number.isFinite(dto.proposedPrice) || dto.proposedPrice <= 0) {
      throw new BadRequestException('Proposed price must be greater than zero');
    }

    if (dto.downPayment !== undefined && dto.downPayment < 0) {
      throw new BadRequestException('Down payment cannot be negative');
    }
    if (dto.remainingAmount !== undefined && dto.remainingAmount < 0) {
      throw new BadRequestException('Remaining amount cannot be negative');
    }

    if (dto.paymentMethod === RealEstatePaymentMethod.CASH) {
      if (
        dto.downPayment !== undefined &&
        Math.abs(dto.downPayment - dto.proposedPrice) > 0.01
      ) {
        throw new BadRequestException(
          'For CASH payment, down payment must equal proposed price if specified',
        );
      }
      if (dto.remainingAmount !== undefined && dto.remainingAmount > 0.01) {
        throw new BadRequestException(
          'For CASH payment, remaining amount must be zero',
        );
      }
      if (dto.installmentCount !== undefined || dto.installmentAmount !== undefined) {
        throw new BadRequestException(
          'Installment fields are not applicable for CASH payment',
        );
      }
      return {
        downPayment: dto.proposedPrice,
        remainingAmount: 0,
        installmentCount: null,
        installmentAmount: null,
      };
    }

    // INSTALLMENT or FINANCING
    const downPayment = dto.downPayment ?? 0;
    if (downPayment >= dto.proposedPrice) {
      throw new BadRequestException(
        'Down payment must be less than proposed price for installment or financing offers',
      );
    }

    const expectedRemaining = Number((dto.proposedPrice - downPayment).toFixed(2));
    if (
      dto.remainingAmount !== undefined &&
      Math.abs(dto.remainingAmount - expectedRemaining) > 0.01
    ) {
      throw new BadRequestException(
        `Remaining amount (${dto.remainingAmount}) must equal proposedPrice - downPayment (${expectedRemaining})`,
      );
    }

    if (!dto.installmentCount || dto.installmentCount <= 0) {
      throw new BadRequestException(
        'Installment count is required and must be greater than zero',
      );
    }
    if (!dto.installmentAmount || dto.installmentAmount <= 0) {
      throw new BadRequestException(
        'Installment amount is required and must be greater than zero',
      );
    }

    const totalInstallments = Number(
      (dto.installmentCount * dto.installmentAmount).toFixed(2),
    );
    if (totalInstallments + 1 < expectedRemaining) {
      throw new BadRequestException(
        `Total installments (${totalInstallments}) cannot be less than remaining amount (${expectedRemaining})`,
      );
    }

    return {
      downPayment,
      remainingAmount: expectedRemaining,
      installmentCount: dto.installmentCount,
      installmentAmount: dto.installmentAmount,
    };
  }

  validateRentalFinancials(dto: {
    proposedRent: number;
    securityDeposit: number;
    advancePayment?: number;
    leaseDurationMonths: number;
    leaseStartDate: string;
    leaseEndDate?: string;
  }) {
    if (!Number.isFinite(dto.proposedRent) || dto.proposedRent <= 0) {
      throw new BadRequestException('Proposed rent must be greater than zero');
    }
    if (!Number.isFinite(dto.securityDeposit) || dto.securityDeposit < 0) {
      throw new BadRequestException('Security deposit cannot be negative');
    }
    if (dto.advancePayment !== undefined && dto.advancePayment < 0) {
      throw new BadRequestException('Advance payment cannot be negative');
    }
    if (!Number.isInteger(dto.leaseDurationMonths) || dto.leaseDurationMonths <= 0) {
      throw new BadRequestException('Lease duration must be at least 1 month');
    }

    const startDate = new Date(dto.leaseStartDate);
    if (Number.isNaN(startDate.getTime())) {
      throw new BadRequestException('Invalid lease start date');
    }

    let endDate: Date | null = null;
    if (dto.leaseEndDate) {
      endDate = new Date(dto.leaseEndDate);
      if (Number.isNaN(endDate.getTime())) {
        throw new BadRequestException('Invalid lease end date');
      }
      if (endDate <= startDate) {
        throw new BadRequestException('Lease end date must be after lease start date');
      }
    }

    return { startDate, endDate };
  }

  async submitPurchaseOffer(userId: string, dto: SubmitPurchaseOfferDto) {
    const listing = await this.resolveAvailableListing(dto.listingId);
    const isOwner = await this.isAccountMember(userId, listing.accountId);
    if (isOwner) {
      throw new ForbiddenException('You cannot submit an offer on your own property');
    }

    const policy = await this.getPolicy();
    const financials = this.validatePurchaseFinancials(dto);
    const expiresAt = this.resolveExpiryDate(dto.expiresAt, policy);
    const idempotencyKey = dto.idempotencyKey?.trim() || null;

    if (idempotencyKey) {
      const existing = await this.prisma.realEstateWorkflowSession.findFirst({
        where: {
          initiatorUserId: userId,
          workflowType: RealEstateWorkflowType.NEGOTIATION,
          idempotencyKey,
        },
        include: {
          purchaseOffers: { orderBy: { versionNumber: 'desc' } },
          transitions: { orderBy: { createdAt: 'asc' } },
        },
      });
      if (existing) return existing;
    }

    const existingActiveByBuyer =
      await this.prisma.realEstateWorkflowSession.findFirst({
        where: {
          initiatorUserId: userId,
          listingId: listing.id,
          offerType: RealEstateOfferType.PURCHASE,
          currentStatus: { in: ['PENDING', 'COUNTER_OFFERED', 'ACCEPTED'] },
        },
        select: { id: true },
      });
    if (existingActiveByBuyer) {
      throw new ConflictException(
        'لديك عرض شراء قائم بالفعل لهذا العقار، يمكنك متابعته من صفحة طلباتي',
      );
    }

    const activeCount = await this.prisma.realEstatePurchaseOffer.count({
      where: {
        listingId: listing.id,
        status: { in: ACTIVE_OFFER_STATUSES },
      },
    });
    if (activeCount >= policy.maxActiveOffersPerListing) {
      throw new ConflictException(
        'Maximum active offers limit reached for this property',
      );
    }

    const currency = (dto.currency ?? listing.currency ?? 'EGP').toUpperCase();
    const listedPrice = listing.price ?? new Prisma.Decimal(0);

    return this.prisma.$transaction(async (tx) => {
      const thread = await tx.negotiationThread.create({
        data: {
          buyerUserId: userId,
          sellerAccountId: listing.accountId,
          status: 'OPEN',
        },
      });

      const workflow = await tx.realEstateWorkflowSession.create({
        data: {
          reference: this.buildReference('BUY'),
          listingId: listing.id,
          initiatorUserId: userId,
          ownerAccountId: listing.accountId,
          workflowType: RealEstateWorkflowType.NEGOTIATION,
          offerType: RealEstateOfferType.PURCHASE,
          negotiationThreadId: thread.id,
          currentStatus: 'PENDING',
          idempotencyKey,
          expiresAt,
          metadata: {
            offerType: 'PURCHASE',
            listingTitle: listing.title,
            listedPrice: listedPrice.toString(),
            paymentMethod: dto.paymentMethod,
          },
        },
      });

      const offer = await tx.realEstatePurchaseOffer.create({
        data: {
          workflowId: workflow.id,
          listingId: listing.id,
          buyerUserId: userId,
          sellerAccountId: listing.accountId,
          versionNumber: 1,
          offeredByUserId: userId,
          offeredByRole: 'BUYER',
          listedPrice,
          proposedPrice: new Prisma.Decimal(dto.proposedPrice),
          currency,
          paymentMethod: dto.paymentMethod,
          downPayment: new Prisma.Decimal(financials.downPayment),
          remainingAmount: new Prisma.Decimal(financials.remainingAmount),
          installmentCount: financials.installmentCount,
          installmentAmount:
            financials.installmentAmount !== null
              ? new Prisma.Decimal(financials.installmentAmount)
              : null,
          paymentFrequency: dto.paymentFrequency ?? null,
          paymentStartDate: dto.paymentStartDate
            ? new Date(dto.paymentStartDate)
            : null,
          handoverDate: dto.handoverDate ? new Date(dto.handoverDate) : null,
          inspectionTerms: dto.inspectionTerms ?? null,
          specialTerms: dto.specialTerms ?? null,
          buyerNotes: dto.buyerNotes ?? null,
          status: RealEstateOfferStatus.PENDING,
          expiresAt,
          buyerConfirmedAt: new Date(),
          idempotencyKey,
        },
      });

      await tx.negotiationMessage.create({
        data: {
          threadId: thread.id,
          senderRole: 'BUYER',
          senderUserId: userId,
          messageType: 'OFFER_CARD',
          body: `Purchase offer v1 submitted: ${dto.proposedPrice} ${currency} (${dto.paymentMethod})`,
          payload: {
            offerType: 'PURCHASE',
            offerId: offer.id,
            versionNumber: 1,
            proposedPrice: dto.proposedPrice,
            currency,
            paymentMethod: dto.paymentMethod,
          },
        },
      });

      await tx.realEstateWorkflowTransition.create({
        data: {
          workflowId: workflow.id,
          previousState: null,
          newState: 'PENDING',
          actorId: userId,
          actorRole: 'BUYER',
          reason: dto.buyerNotes ?? 'Purchase offer submitted',
          metadata: { offerId: offer.id, versionNumber: 1 },
        },
      });

      await tx.outboxEvent.create({
        data: {
          aggregateType: 'REAL_ESTATE_OFFER',
          aggregateId: workflow.id,
          eventType: 'REAL_ESTATE_OFFER_SUBMITTED',
          payload: {
            dedupeKey: `re-offer-submitted:${offer.id}`,
            offerType: 'PURCHASE',
            workflowId: workflow.id,
            offerId: offer.id,
            reference: workflow.reference,
            listingId: listing.id,
            buyerUserId: userId,
            sellerAccountId: listing.accountId,
            proposedPrice: dto.proposedPrice,
            currency,
          },
        },
      });

      return tx.realEstateWorkflowSession.findUnique({
        where: { id: workflow.id },
        include: {
          purchaseOffers: { orderBy: { versionNumber: 'desc' } },
          transitions: { orderBy: { createdAt: 'asc' } },
        },
      });
    });
  }

  async submitRentalOffer(userId: string, dto: SubmitRentalOfferDto) {
    const listing = await this.resolveAvailableListing(dto.listingId);
    const isOwner = await this.isAccountMember(userId, listing.accountId);
    if (isOwner) {
      throw new ForbiddenException('You cannot submit an offer on your own property');
    }

    const policy = await this.getPolicy();
    const { startDate, endDate } = this.validateRentalFinancials(dto);
    const expiresAt = this.resolveExpiryDate(dto.expiresAt, policy);
    const idempotencyKey = dto.idempotencyKey?.trim() || null;

    if (idempotencyKey) {
      const existing = await this.prisma.realEstateWorkflowSession.findFirst({
        where: {
          initiatorUserId: userId,
          workflowType: RealEstateWorkflowType.RENTAL,
          idempotencyKey,
        },
        include: {
          rentalOffers: { orderBy: { versionNumber: 'desc' } },
          transitions: { orderBy: { createdAt: 'asc' } },
        },
      });
      if (existing) return existing;
    }

    const existingActiveByBuyer =
      await this.prisma.realEstateWorkflowSession.findFirst({
        where: {
          initiatorUserId: userId,
          listingId: listing.id,
          offerType: RealEstateOfferType.RENTAL,
          currentStatus: { in: ['PENDING', 'COUNTER_OFFERED', 'ACCEPTED'] },
        },
        select: { id: true },
      });
    if (existingActiveByBuyer) {
      throw new ConflictException(
        'لديك عرض إيجار قائم بالفعل لهذا العقار، يمكنك متابعته من صفحة طلباتي',
      );
    }

    const activeCount = await this.prisma.realEstateRentalOffer.count({
      where: {
        listingId: listing.id,
        status: { in: ACTIVE_OFFER_STATUSES },
      },
    });
    if (activeCount >= policy.maxActiveOffersPerListing) {
      throw new ConflictException(
        'Maximum active offers limit reached for this property',
      );
    }

    const currency = (dto.currency ?? listing.currency ?? 'EGP').toUpperCase();

    return this.prisma.$transaction(async (tx) => {
      const thread = await tx.negotiationThread.create({
        data: {
          buyerUserId: userId,
          sellerAccountId: listing.accountId,
          status: 'OPEN',
        },
      });

      const workflow = await tx.realEstateWorkflowSession.create({
        data: {
          reference: this.buildReference('RNT'),
          listingId: listing.id,
          initiatorUserId: userId,
          ownerAccountId: listing.accountId,
          workflowType: RealEstateWorkflowType.RENTAL,
          offerType: RealEstateOfferType.RENTAL,
          negotiationThreadId: thread.id,
          currentStatus: 'PENDING',
          idempotencyKey,
          expiresAt,
          metadata: {
            offerType: 'RENTAL',
            listingTitle: listing.title,
            rentalPeriodType: dto.rentalPeriodType,
            leaseDurationMonths: dto.leaseDurationMonths,
          },
        },
      });

      const offer = await tx.realEstateRentalOffer.create({
        data: {
          workflowId: workflow.id,
          listingId: listing.id,
          buyerUserId: userId,
          sellerAccountId: listing.accountId,
          versionNumber: 1,
          offeredByUserId: userId,
          offeredByRole: 'BUYER',
          rentalPeriodType: dto.rentalPeriodType,
          listedRent: listing.price ?? null,
          proposedRent: new Prisma.Decimal(dto.proposedRent),
          currency,
          securityDeposit: new Prisma.Decimal(dto.securityDeposit),
          advancePayment:
            dto.advancePayment !== undefined
              ? new Prisma.Decimal(dto.advancePayment)
              : null,
          paymentFrequency: dto.paymentFrequency,
          leaseDurationMonths: dto.leaseDurationMonths,
          leaseStartDate: startDate,
          leaseEndDate: endDate,
          renewalTerms: dto.renewalTerms ?? null,
          rentEscalationTerms: dto.rentEscalationTerms ?? null,
          terminationTerms: dto.terminationTerms ?? null,
          handoverDate: dto.handoverDate ? new Date(dto.handoverDate) : null,
          maintenanceResponsibility: dto.maintenanceResponsibility ?? null,
          utilitiesResponsibility: dto.utilitiesResponsibility ?? null,
          specialTerms: dto.specialTerms ?? null,
          notes: dto.notes ?? null,
          status: RealEstateOfferStatus.PENDING,
          expiresAt,
          buyerConfirmedAt: new Date(),
          idempotencyKey,
        },
      });

      await tx.negotiationMessage.create({
        data: {
          threadId: thread.id,
          senderRole: 'BUYER',
          senderUserId: userId,
          messageType: 'OFFER_CARD',
          body: `Rental offer v1 submitted: ${dto.proposedRent} ${currency} (${dto.rentalPeriodType}, ${dto.leaseDurationMonths}m)`,
          payload: {
            offerType: 'RENTAL',
            offerId: offer.id,
            versionNumber: 1,
            proposedRent: dto.proposedRent,
            currency,
            rentalPeriodType: dto.rentalPeriodType,
            leaseDurationMonths: dto.leaseDurationMonths,
          },
        },
      });

      await tx.realEstateWorkflowTransition.create({
        data: {
          workflowId: workflow.id,
          previousState: null,
          newState: 'PENDING',
          actorId: userId,
          actorRole: 'BUYER',
          reason: dto.notes ?? 'Rental offer submitted',
          metadata: { offerId: offer.id, versionNumber: 1 },
        },
      });

      await tx.outboxEvent.create({
        data: {
          aggregateType: 'REAL_ESTATE_OFFER',
          aggregateId: workflow.id,
          eventType: 'REAL_ESTATE_OFFER_SUBMITTED',
          payload: {
            dedupeKey: `re-offer-submitted:${offer.id}`,
            offerType: 'RENTAL',
            workflowId: workflow.id,
            offerId: offer.id,
            reference: workflow.reference,
            listingId: listing.id,
            buyerUserId: userId,
            sellerAccountId: listing.accountId,
            proposedRent: dto.proposedRent,
            currency,
          },
        },
      });

      return tx.realEstateWorkflowSession.findUnique({
        where: { id: workflow.id },
        include: {
          rentalOffers: { orderBy: { versionNumber: 'desc' } },
          transitions: { orderBy: { createdAt: 'asc' } },
        },
      });
    });
  }

  private async ensureNotExpired(
    workflow: {
      id: string;
      offerType: RealEstateOfferType | null;
      currentStatus: string;
      expiresAt: Date | null;
      negotiationThreadId: string | null;
    },
    latestExpiresAt?: Date | null,
  ) {
    const expiry = latestExpiresAt ?? workflow.expiresAt;
    if (expiry && expiry.getTime() <= Date.now() && !isTerminalState(workflow.currentStatus)) {
      await this.prisma.$transaction(async (tx) => {
        await tx.realEstateWorkflowSession.update({
          where: { id: workflow.id },
          data: { currentStatus: 'EXPIRED', version: { increment: 1 } },
        });
        if (workflow.offerType === RealEstateOfferType.PURCHASE) {
          await tx.realEstatePurchaseOffer.updateMany({
            where: { workflowId: workflow.id, status: { in: ACTIVE_OFFER_STATUSES } },
            data: { status: RealEstateOfferStatus.EXPIRED },
          });
        } else if (workflow.offerType === RealEstateOfferType.RENTAL) {
          await tx.realEstateRentalOffer.updateMany({
            where: { workflowId: workflow.id, status: { in: ACTIVE_OFFER_STATUSES } },
            data: { status: RealEstateOfferStatus.EXPIRED },
          });
        }
        await tx.outboxEvent.create({
          data: {
            aggregateType: 'REAL_ESTATE_OFFER',
            aggregateId: workflow.id,
            eventType: 'REAL_ESTATE_OFFER_EXPIRED',
            payload: {
              dedupeKey: `re-offer-expired:${workflow.id}`,
              workflowId: workflow.id,
              offerType: workflow.offerType,
            },
          },
        });
      });
      throw new ConflictException('Offer has expired');
    }
  }

  async counterPurchaseOffer(
    userId: string,
    workflowId: string,
    dto: CounterPurchaseOfferDto,
  ) {
    const workflow = await this.prisma.realEstateWorkflowSession.findUnique({
      where: { id: workflowId },
      include: { purchaseOffers: { orderBy: { versionNumber: 'desc' }, take: 1 } },
    });
    if (!workflow || workflow.offerType !== RealEstateOfferType.PURCHASE) {
      throw new NotFoundException('Purchase offer workflow not found');
    }

    const isOwner = await this.isAccountMember(userId, workflow.ownerAccountId);
    const isBuyer = workflow.initiatorUserId === userId;
    if (!isOwner && !isBuyer) {
      throw new ForbiddenException('Not authorized to counter this offer');
    }

    const latest = workflow.purchaseOffers[0];
    if (!latest) {
      throw new NotFoundException('No existing purchase offer found');
    }

    await this.ensureNotExpired(workflow, latest.expiresAt);
    if (isTerminalState(workflow.currentStatus)) {
      throw new ConflictException(`Cannot counter offer in status ${workflow.currentStatus}`);
    }

    const policy = await this.getPolicy();
    if (latest.versionNumber >= policy.maxCounterRounds) {
      throw new ConflictException('Maximum counter-offer rounds reached');
    }

    const financials = this.validatePurchaseFinancials(dto);
    const expiresAt = this.resolveExpiryDate(dto.expiresAt, policy);
    const actorRole = isOwner ? 'SELLER' : 'BUYER';
    const nextVersion = latest.versionNumber + 1;

    return this.prisma.$transaction(async (tx) => {
      const lock = await tx.realEstateWorkflowSession.updateMany({
        where: { id: workflow.id, version: workflow.version },
        data: {
          currentStatus: 'COUNTER_OFFERED',
          expiresAt,
          version: { increment: 1 },
        },
      });
      if (lock.count === 0) {
        throw new ConflictException('Concurrent offer update detected; please retry');
      }

      await tx.realEstatePurchaseOffer.update({
        where: { id: latest.id },
        data: {
          status: RealEstateOfferStatus.COUNTER_OFFERED,
          respondedAt: new Date(),
        },
      });

      const counter = await tx.realEstatePurchaseOffer.create({
        data: {
          workflowId: workflow.id,
          listingId: workflow.listingId,
          buyerUserId: workflow.initiatorUserId,
          sellerAccountId: workflow.ownerAccountId,
          parentOfferId: latest.id,
          versionNumber: nextVersion,
          offeredByUserId: userId,
          offeredByRole: actorRole,
          listedPrice: latest.listedPrice,
          proposedPrice: new Prisma.Decimal(dto.proposedPrice),
          currency: latest.currency,
          paymentMethod: dto.paymentMethod,
          downPayment: new Prisma.Decimal(financials.downPayment),
          remainingAmount: new Prisma.Decimal(financials.remainingAmount),
          installmentCount: financials.installmentCount,
          installmentAmount:
            financials.installmentAmount !== null
              ? new Prisma.Decimal(financials.installmentAmount)
              : null,
          paymentFrequency: dto.paymentFrequency ?? null,
          paymentStartDate: dto.paymentStartDate
            ? new Date(dto.paymentStartDate)
            : null,
          handoverDate: dto.handoverDate ? new Date(dto.handoverDate) : null,
          inspectionTerms: dto.inspectionTerms ?? null,
          specialTerms: dto.specialTerms ?? null,
          buyerNotes: dto.buyerNotes ?? null,
          status: RealEstateOfferStatus.PENDING,
          expiresAt,
          buyerConfirmedAt: actorRole === 'BUYER' ? new Date() : null,
          sellerConfirmedAt: actorRole === 'SELLER' ? new Date() : null,
          idempotencyKey: dto.idempotencyKey?.trim() || null,
        },
      });

      if (workflow.negotiationThreadId) {
        await tx.negotiationMessage.create({
          data: {
            threadId: workflow.negotiationThreadId,
            senderRole: actorRole,
            senderUserId: userId,
            messageType: 'COUNTER_OFFER',
            body: `Purchase counter-offer v${nextVersion}: ${dto.proposedPrice} ${latest.currency} (${dto.paymentMethod})`,
            payload: {
              offerType: 'PURCHASE',
              offerId: counter.id,
              parentOfferId: latest.id,
              versionNumber: nextVersion,
              proposedPrice: dto.proposedPrice,
            },
          },
        });
      }

      await tx.realEstateWorkflowTransition.create({
        data: {
          workflowId: workflow.id,
          previousState: workflow.currentStatus,
          newState: 'COUNTER_OFFERED',
          actorId: userId,
          actorRole,
          reason: dto.buyerNotes ?? `Counter offer v${nextVersion} submitted`,
          metadata: { offerId: counter.id, versionNumber: nextVersion },
        },
      });

      await tx.outboxEvent.create({
        data: {
          aggregateType: 'REAL_ESTATE_OFFER',
          aggregateId: workflow.id,
          eventType: 'REAL_ESTATE_OFFER_COUNTERED',
          payload: {
            dedupeKey: `re-offer-countered:${counter.id}`,
            offerType: 'PURCHASE',
            workflowId: workflow.id,
            offerId: counter.id,
            versionNumber: nextVersion,
            actorRole,
            proposedPrice: dto.proposedPrice,
          },
        },
      });

      return tx.realEstateWorkflowSession.findUnique({
        where: { id: workflow.id },
        include: {
          purchaseOffers: { orderBy: { versionNumber: 'desc' } },
          transitions: { orderBy: { createdAt: 'asc' } },
        },
      });
    });
  }

  async counterRentalOffer(
    userId: string,
    workflowId: string,
    dto: CounterRentalOfferDto,
  ) {
    const workflow = await this.prisma.realEstateWorkflowSession.findUnique({
      where: { id: workflowId },
      include: { rentalOffers: { orderBy: { versionNumber: 'desc' }, take: 1 } },
    });
    if (!workflow || workflow.offerType !== RealEstateOfferType.RENTAL) {
      throw new NotFoundException('Rental offer workflow not found');
    }

    const isOwner = await this.isAccountMember(userId, workflow.ownerAccountId);
    const isBuyer = workflow.initiatorUserId === userId;
    if (!isOwner && !isBuyer) {
      throw new ForbiddenException('Not authorized to counter this offer');
    }

    const latest = workflow.rentalOffers[0];
    if (!latest) {
      throw new NotFoundException('No existing rental offer found');
    }

    await this.ensureNotExpired(workflow, latest.expiresAt);
    if (isTerminalState(workflow.currentStatus)) {
      throw new ConflictException(`Cannot counter offer in status ${workflow.currentStatus}`);
    }

    const policy = await this.getPolicy();
    if (latest.versionNumber >= policy.maxCounterRounds) {
      throw new ConflictException('Maximum counter-offer rounds reached');
    }

    const { startDate, endDate } = this.validateRentalFinancials(dto);
    const expiresAt = this.resolveExpiryDate(dto.expiresAt, policy);
    const actorRole = isOwner ? 'SELLER' : 'BUYER';
    const nextVersion = latest.versionNumber + 1;

    return this.prisma.$transaction(async (tx) => {
      const lock = await tx.realEstateWorkflowSession.updateMany({
        where: { id: workflow.id, version: workflow.version },
        data: {
          currentStatus: 'COUNTER_OFFERED',
          expiresAt,
          version: { increment: 1 },
        },
      });
      if (lock.count === 0) {
        throw new ConflictException('Concurrent offer update detected; please retry');
      }

      await tx.realEstateRentalOffer.update({
        where: { id: latest.id },
        data: {
          status: RealEstateOfferStatus.COUNTER_OFFERED,
          respondedAt: new Date(),
        },
      });

      const counter = await tx.realEstateRentalOffer.create({
        data: {
          workflowId: workflow.id,
          listingId: workflow.listingId,
          buyerUserId: workflow.initiatorUserId,
          sellerAccountId: workflow.ownerAccountId,
          parentOfferId: latest.id,
          versionNumber: nextVersion,
          offeredByUserId: userId,
          offeredByRole: actorRole,
          rentalPeriodType: dto.rentalPeriodType,
          listedRent: latest.listedRent,
          proposedRent: new Prisma.Decimal(dto.proposedRent),
          currency: latest.currency,
          securityDeposit: new Prisma.Decimal(dto.securityDeposit),
          advancePayment:
            dto.advancePayment !== undefined
              ? new Prisma.Decimal(dto.advancePayment)
              : null,
          paymentFrequency: dto.paymentFrequency,
          leaseDurationMonths: dto.leaseDurationMonths,
          leaseStartDate: startDate,
          leaseEndDate: endDate,
          renewalTerms: dto.renewalTerms ?? null,
          rentEscalationTerms: dto.rentEscalationTerms ?? null,
          terminationTerms: dto.terminationTerms ?? null,
          handoverDate: dto.handoverDate ? new Date(dto.handoverDate) : null,
          maintenanceResponsibility: dto.maintenanceResponsibility ?? null,
          utilitiesResponsibility: dto.utilitiesResponsibility ?? null,
          specialTerms: dto.specialTerms ?? null,
          notes: dto.notes ?? null,
          status: RealEstateOfferStatus.PENDING,
          expiresAt,
          buyerConfirmedAt: actorRole === 'BUYER' ? new Date() : null,
          sellerConfirmedAt: actorRole === 'SELLER' ? new Date() : null,
          idempotencyKey: dto.idempotencyKey?.trim() || null,
        },
      });

      if (workflow.negotiationThreadId) {
        await tx.negotiationMessage.create({
          data: {
            threadId: workflow.negotiationThreadId,
            senderRole: actorRole,
            senderUserId: userId,
            messageType: 'COUNTER_OFFER',
            body: `Rental counter-offer v${nextVersion}: ${dto.proposedRent} ${latest.currency} (${dto.rentalPeriodType})`,
            payload: {
              offerType: 'RENTAL',
              offerId: counter.id,
              parentOfferId: latest.id,
              versionNumber: nextVersion,
              proposedRent: dto.proposedRent,
            },
          },
        });
      }

      await tx.realEstateWorkflowTransition.create({
        data: {
          workflowId: workflow.id,
          previousState: workflow.currentStatus,
          newState: 'COUNTER_OFFERED',
          actorId: userId,
          actorRole,
          reason: dto.notes ?? `Rental counter offer v${nextVersion} submitted`,
          metadata: { offerId: counter.id, versionNumber: nextVersion },
        },
      });

      await tx.outboxEvent.create({
        data: {
          aggregateType: 'REAL_ESTATE_OFFER',
          aggregateId: workflow.id,
          eventType: 'REAL_ESTATE_OFFER_COUNTERED',
          payload: {
            dedupeKey: `re-offer-countered:${counter.id}`,
            offerType: 'RENTAL',
            workflowId: workflow.id,
            offerId: counter.id,
            versionNumber: nextVersion,
            actorRole,
            proposedRent: dto.proposedRent,
          },
        },
      });

      return tx.realEstateWorkflowSession.findUnique({
        where: { id: workflow.id },
        include: {
          rentalOffers: { orderBy: { versionNumber: 'desc' } },
          transitions: { orderBy: { createdAt: 'asc' } },
        },
      });
    });
  }

  async acceptOffer(userId: string, workflowId: string) {
    const workflow = await this.prisma.realEstateWorkflowSession.findUnique({
      where: { id: workflowId },
      include: {
        purchaseOffers: { orderBy: { versionNumber: 'desc' }, take: 1 },
        rentalOffers: { orderBy: { versionNumber: 'desc' }, take: 1 },
      },
    });
    if (!workflow || !workflow.offerType) {
      throw new NotFoundException('Real estate offer workflow not found');
    }

    const isOwner = await this.isAccountMember(userId, workflow.ownerAccountId);
    const isBuyer = workflow.initiatorUserId === userId;
    if (!isOwner && !isBuyer) {
      throw new ForbiddenException('Not authorized to accept this offer');
    }

    const actorRole = isOwner ? 'SELLER' : 'BUYER';
    const isPurchase = workflow.offerType === RealEstateOfferType.PURCHASE;
    const latest = isPurchase ? workflow.purchaseOffers[0] : workflow.rentalOffers[0];
    if (!latest) {
      throw new NotFoundException('No active offer found');
    }

    await this.ensureNotExpired(workflow, latest.expiresAt);
    if (isTerminalState(workflow.currentStatus)) {
      if (workflow.currentStatus === 'AGREEMENT_REACHED' && workflow.commerceTransactionId) {
        return this.getOfferDetail(userId, workflowId, false);
      }
      throw new ConflictException(`Cannot accept offer in status ${workflow.currentStatus}`);
    }

    const now = new Date();
    const nextBuyerConfirmedAt =
      actorRole === 'BUYER' ? latest.buyerConfirmedAt ?? now : latest.buyerConfirmedAt;
    const nextSellerConfirmedAt =
      actorRole === 'SELLER' ? latest.sellerConfirmedAt ?? now : latest.sellerConfirmedAt;

    if (
      (actorRole === 'BUYER' && latest.buyerConfirmedAt && !latest.sellerConfirmedAt) ||
      (actorRole === 'SELLER' && latest.sellerConfirmedAt && !latest.buyerConfirmedAt)
    ) {
      throw new ConflictException('Awaiting counterparty confirmation');
    }

    const bothConfirmed = Boolean(nextBuyerConfirmedAt && nextSellerConfirmedAt);
    const nextWorkflowStatus = bothConfirmed ? 'AGREEMENT_REACHED' : 'ACCEPTED';

    return this.prisma.$transaction(async (tx) => {
      if (bothConfirmed) {
        const conflicting = await tx.realEstateWorkflowSession.findFirst({
          where: {
            listingId: workflow.listingId,
            id: { not: workflow.id },
            currentStatus: 'AGREEMENT_REACHED',
          },
          select: { id: true },
        });
        if (conflicting) {
          throw new ConflictException(
            'Another offer has already reached final agreement for this property',
          );
        }
      }

      const lock = await tx.realEstateWorkflowSession.updateMany({
        where: { id: workflow.id, version: workflow.version },
        data: {
          currentStatus: nextWorkflowStatus,
          version: { increment: 1 },
        },
      });
      if (lock.count === 0) {
        throw new ConflictException('Concurrent offer update detected; please retry');
      }

      if (isPurchase) {
        await tx.realEstatePurchaseOffer.update({
          where: { id: latest.id },
          data: {
            status: RealEstateOfferStatus.ACCEPTED,
            buyerConfirmedAt: nextBuyerConfirmedAt,
            sellerConfirmedAt: nextSellerConfirmedAt,
            respondedAt: now,
          },
        });
      } else {
        await tx.realEstateRentalOffer.update({
          where: { id: latest.id },
          data: {
            status: RealEstateOfferStatus.ACCEPTED,
            buyerConfirmedAt: nextBuyerConfirmedAt,
            sellerConfirmedAt: nextSellerConfirmedAt,
            respondedAt: now,
          },
        });
      }

      await tx.realEstateWorkflowTransition.create({
        data: {
          workflowId: workflow.id,
          previousState: workflow.currentStatus,
          newState: nextWorkflowStatus,
          actorId: userId,
          actorRole,
          reason: bothConfirmed
            ? 'Both parties confirmed final offer terms'
            : `${actorRole} accepted offer, awaiting counterparty confirmation`,
          metadata: { offerId: latest.id, bothConfirmed },
        },
      });

      if (workflow.negotiationThreadId) {
        await tx.negotiationMessage.create({
          data: {
            threadId: workflow.negotiationThreadId,
            senderRole: 'SYSTEM',
            senderUserId: userId,
            messageType: 'SYSTEM',
            body: bothConfirmed
              ? 'Final agreement reached by both parties.'
              : `${actorRole} accepted offer v${latest.versionNumber}. Awaiting counterparty confirmation.`,
            payload: { offerId: latest.id, bothConfirmed },
          },
        });
      }

      await tx.outboxEvent.create({
        data: {
          aggregateType: 'REAL_ESTATE_OFFER',
          aggregateId: workflow.id,
          eventType: 'REAL_ESTATE_OFFER_ACCEPTED',
          payload: {
            dedupeKey: `re-offer-accepted:${latest.id}:${actorRole}`,
            offerType: workflow.offerType,
            workflowId: workflow.id,
            offerId: latest.id,
            actorRole,
            bothConfirmed,
          },
        },
      });

      if (bothConfirmed) {
        await this.ensureCommerceTransactionInTx(tx, workflow, latest, userId);
      }

      return tx.realEstateWorkflowSession.findUnique({
        where: { id: workflow.id },
        include: {
          purchaseOffers: { orderBy: { versionNumber: 'desc' } },
          rentalOffers: { orderBy: { versionNumber: 'desc' } },
          transitions: { orderBy: { createdAt: 'asc' } },
        },
      });
    });
  }

  private async ensureCommerceTransactionInTx(
    tx: Prisma.TransactionClient,
    workflow: {
      id: string;
      reference: string;
      listingId: string;
      initiatorUserId: string;
      ownerAccountId: string;
      offerType: RealEstateOfferType | null;
      negotiationThreadId: string | null;
      commerceTransactionId: string | null;
    },
    latestOffer: {
      id: string;
      currency: string;
      proposedPrice?: Prisma.Decimal;
      proposedRent?: Prisma.Decimal;
    },
    actorId: string,
  ) {
    const existingTx = await tx.commerceTransaction.findUnique({
      where: { workflowSessionId: workflow.id },
    });
    if (existingTx) {
      if (!workflow.commerceTransactionId) {
        await tx.realEstateWorkflowSession.update({
          where: { id: workflow.id },
          data: { commerceTransactionId: existingTx.id },
        });
      }
      return existingTx;
    }

    const totalAmount =
      latestOffer.proposedPrice ?? latestOffer.proposedRent ?? new Prisma.Decimal(0);

    const commerceTx = await tx.commerceTransaction.create({
      data: {
        transactionType: 'REAL_ESTATE_WORKFLOW',
        sectionSlug: 'real-estate',
        buyerUserId: workflow.initiatorUserId,
        sellerAccountId: workflow.ownerAccountId,
        listingId: workflow.listingId,
        workflowSessionId: workflow.id,
        currentStatus: 'ACTIVE',
        mainStatus: UnifiedTransactionStatus.CONFIRMED,
        idempotencyKey: `re-offer-tx:${workflow.id}`,
      },
    });

    await tx.realEstateWorkflowSession.update({
      where: { id: workflow.id },
      data: { commerceTransactionId: commerceTx.id },
    });

    await tx.transactionParticipant.create({
      data: {
        transactionId: commerceTx.id,
        userId: workflow.initiatorUserId,
        role: 'BUYER',
      },
    });

    await tx.transactionEvent.create({
      data: {
        transactionId: commerceTx.id,
        eventType: 'OFFER_CONVERTED_TO_TRANSACTION',
        actorType: 'SYSTEM',
        actorId,
        toStatus: 'ACTIVE',
        summary: `Real estate ${workflow.offerType} offer ${workflow.reference} converted to CommerceTransaction`,
        payload: {
          workflowId: workflow.id,
          offerId: latestOffer.id,
          offerType: workflow.offerType,
        },
      },
    });

    await tx.transactionAgreement.create({
      data: {
        transactionId: commerceTx.id,
        status: AgreementStatus.CONFIRMED,
        currentVersionNumber: 1,
        currency: latestOffer.currency,
        totalAmount,
        confirmedAt: new Date(),
        finalizedSnapshot: {
          workflowId: workflow.id,
          reference: workflow.reference,
          offerId: latestOffer.id,
          offerType: workflow.offerType,
          totalAmount: totalAmount.toString(),
          currency: latestOffer.currency,
        },
      },
    });

    if (workflow.negotiationThreadId) {
      await tx.negotiationThread.update({
        where: { id: workflow.negotiationThreadId },
        data: { transactionId: commerceTx.id },
      });
    }

    await tx.outboxEvent.create({
      data: {
        aggregateType: 'COMMERCE_TRANSACTION',
        aggregateId: commerceTx.id,
        eventType: 'REAL_ESTATE_OFFER_CONVERTED_TO_TRANSACTION',
        payload: {
          dedupeKey: `re-offer-converted:${workflow.id}`,
          transactionId: commerceTx.id,
          workflowId: workflow.id,
          offerId: latestOffer.id,
          offerType: workflow.offerType,
          buyerUserId: workflow.initiatorUserId,
          sellerAccountId: workflow.ownerAccountId,
        },
      },
    });

    return commerceTx;
  }

  async convertToTransaction(userId: string, workflowId: string) {
    const workflow = await this.prisma.realEstateWorkflowSession.findUnique({
      where: { id: workflowId },
      include: {
        purchaseOffers: { orderBy: { versionNumber: 'desc' }, take: 1 },
        rentalOffers: { orderBy: { versionNumber: 'desc' }, take: 1 },
      },
    });
    if (!workflow || !workflow.offerType) {
      throw new NotFoundException('Real estate offer workflow not found');
    }

    const isOwner = await this.isAccountMember(userId, workflow.ownerAccountId);
    const isBuyer = workflow.initiatorUserId === userId;
    if (!isOwner && !isBuyer) {
      throw new ForbiddenException('Not authorized to convert this offer');
    }

    if (workflow.currentStatus !== 'AGREEMENT_REACHED') {
      throw new ConflictException(
        'Both parties must reach final agreement before converting to a transaction',
      );
    }

    const latest =
      workflow.offerType === RealEstateOfferType.PURCHASE
        ? workflow.purchaseOffers[0]
        : workflow.rentalOffers[0];
    if (!latest) {
      throw new NotFoundException('Offer record not found');
    }

    return this.prisma.$transaction((tx) =>
      this.ensureCommerceTransactionInTx(tx, workflow, latest, userId),
    );
  }

  async rejectOffer(
    userId: string,
    workflowId: string,
    dto: RejectRealEstateOfferDto,
  ) {
    const workflow = await this.prisma.realEstateWorkflowSession.findUnique({
      where: { id: workflowId },
      include: {
        purchaseOffers: { orderBy: { versionNumber: 'desc' }, take: 1 },
        rentalOffers: { orderBy: { versionNumber: 'desc' }, take: 1 },
      },
    });
    if (!workflow || !workflow.offerType) {
      throw new NotFoundException('Real estate offer workflow not found');
    }

    const isOwner = await this.isAccountMember(userId, workflow.ownerAccountId);
    const isBuyer = workflow.initiatorUserId === userId;
    if (!isOwner && !isBuyer) {
      throw new ForbiddenException('Not authorized to reject this offer');
    }
    if (isTerminalState(workflow.currentStatus)) {
      throw new ConflictException(`Cannot reject offer in status ${workflow.currentStatus}`);
    }

    const actorRole = isOwner ? 'SELLER' : 'BUYER';
    const isPurchase = workflow.offerType === RealEstateOfferType.PURCHASE;
    const latest = isPurchase ? workflow.purchaseOffers[0] : workflow.rentalOffers[0];

    return this.prisma.$transaction(async (tx) => {
      await tx.realEstateWorkflowSession.update({
        where: { id: workflow.id },
        data: {
          currentStatus: 'REJECTED',
          cancellationReason: dto.reason ?? null,
          version: { increment: 1 },
        },
      });

      if (latest) {
        if (isPurchase) {
          await tx.realEstatePurchaseOffer.update({
            where: { id: latest.id },
            data: {
              status: RealEstateOfferStatus.REJECTED,
              rejectionReason: dto.reason ?? null,
              respondedAt: new Date(),
            },
          });
        } else {
          await tx.realEstateRentalOffer.update({
            where: { id: latest.id },
            data: {
              status: RealEstateOfferStatus.REJECTED,
              rejectionReason: dto.reason ?? null,
              respondedAt: new Date(),
            },
          });
        }
      }

      await tx.realEstateWorkflowTransition.create({
        data: {
          workflowId: workflow.id,
          previousState: workflow.currentStatus,
          newState: 'REJECTED',
          actorId: userId,
          actorRole,
          reason: dto.reason ?? 'Offer rejected',
        },
      });

      await tx.outboxEvent.create({
        data: {
          aggregateType: 'REAL_ESTATE_OFFER',
          aggregateId: workflow.id,
          eventType: 'REAL_ESTATE_OFFER_REJECTED',
          payload: {
            dedupeKey: `re-offer-rejected:${workflow.id}`,
            workflowId: workflow.id,
            offerType: workflow.offerType,
            actorRole,
            reason: dto.reason ?? null,
          },
        },
      });

      return tx.realEstateWorkflowSession.findUnique({
        where: { id: workflow.id },
        include: {
          purchaseOffers: { orderBy: { versionNumber: 'desc' } },
          rentalOffers: { orderBy: { versionNumber: 'desc' } },
          transitions: { orderBy: { createdAt: 'asc' } },
        },
      });
    });
  }

  async withdrawOffer(
    userId: string,
    workflowId: string,
    dto: WithdrawRealEstateOfferDto,
  ) {
    const workflow = await this.prisma.realEstateWorkflowSession.findUnique({
      where: { id: workflowId },
      include: {
        purchaseOffers: { orderBy: { versionNumber: 'desc' }, take: 1 },
        rentalOffers: { orderBy: { versionNumber: 'desc' }, take: 1 },
      },
    });
    if (!workflow || !workflow.offerType) {
      throw new NotFoundException('Real estate offer workflow not found');
    }

    if (workflow.initiatorUserId !== userId) {
      throw new ForbiddenException('Only the offer initiator can withdraw the offer');
    }
    if (isTerminalState(workflow.currentStatus)) {
      throw new ConflictException(`Cannot withdraw offer in status ${workflow.currentStatus}`);
    }

    const isPurchase = workflow.offerType === RealEstateOfferType.PURCHASE;
    const latest = isPurchase ? workflow.purchaseOffers[0] : workflow.rentalOffers[0];

    return this.prisma.$transaction(async (tx) => {
      await tx.realEstateWorkflowSession.update({
        where: { id: workflow.id },
        data: {
          currentStatus: 'WITHDRAWN',
          cancellationReason: dto.reason ?? null,
          version: { increment: 1 },
        },
      });

      if (latest) {
        if (isPurchase) {
          await tx.realEstatePurchaseOffer.update({
            where: { id: latest.id },
            data: { status: RealEstateOfferStatus.WITHDRAWN, respondedAt: new Date() },
          });
        } else {
          await tx.realEstateRentalOffer.update({
            where: { id: latest.id },
            data: { status: RealEstateOfferStatus.WITHDRAWN, respondedAt: new Date() },
          });
        }
      }

      await tx.realEstateWorkflowTransition.create({
        data: {
          workflowId: workflow.id,
          previousState: workflow.currentStatus,
          newState: 'WITHDRAWN',
          actorId: userId,
          actorRole: 'BUYER',
          reason: dto.reason ?? 'Offer withdrawn by buyer',
        },
      });

      await tx.outboxEvent.create({
        data: {
          aggregateType: 'REAL_ESTATE_OFFER',
          aggregateId: workflow.id,
          eventType: 'REAL_ESTATE_OFFER_WITHDRAWN',
          payload: {
            dedupeKey: `re-offer-withdrawn:${workflow.id}`,
            workflowId: workflow.id,
            offerType: workflow.offerType,
          },
        },
      });

      return tx.realEstateWorkflowSession.findUnique({
        where: { id: workflow.id },
        include: {
          purchaseOffers: { orderBy: { versionNumber: 'desc' } },
          rentalOffers: { orderBy: { versionNumber: 'desc' } },
          transitions: { orderBy: { createdAt: 'asc' } },
        },
      });
    });
  }

  async listBuyerOffers(userId: string, query: ListRealEstateOffersQueryDto) {
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;
    const where: Prisma.RealEstateWorkflowSessionWhereInput = {
      initiatorUserId: userId,
      offerType: query.offerType ?? { in: [RealEstateOfferType.PURCHASE, RealEstateOfferType.RENTAL] },
      ...(query.status ? { currentStatus: query.status } : {}),
      ...(query.listingId ? { listingId: query.listingId } : {}),
    };

    const [items, total] = await Promise.all([
      this.prisma.realEstateWorkflowSession.findMany({
        where,
        include: {
          purchaseOffers: { orderBy: { versionNumber: 'desc' }, take: 1 },
          rentalOffers: { orderBy: { versionNumber: 'desc' }, take: 1 },
        },
        orderBy: { updatedAt: 'desc' },
        skip: (page - 1) * limit,
        take: limit,
      }),
      this.prisma.realEstateWorkflowSession.count({ where }),
    ]);

    return { items, total, page, limit };
  }

  async listIncomingOffers(userId: string, query: ListRealEstateOffersQueryDto) {
    const memberships = await this.prisma.accountMember.findMany({
      where: { userId },
      select: { accountId: true },
    });
    const accountIds = memberships.map((m) => m.accountId);
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;

    if (accountIds.length === 0) {
      return { items: [], total: 0, page, limit };
    }

    const where: Prisma.RealEstateWorkflowSessionWhereInput = {
      ownerAccountId: { in: accountIds },
      offerType: query.offerType ?? { in: [RealEstateOfferType.PURCHASE, RealEstateOfferType.RENTAL] },
      ...(query.status ? { currentStatus: query.status } : {}),
      ...(query.listingId ? { listingId: query.listingId } : {}),
    };

    const [items, total] = await Promise.all([
      this.prisma.realEstateWorkflowSession.findMany({
        where,
        include: {
          purchaseOffers: { orderBy: { versionNumber: 'desc' }, take: 1 },
          rentalOffers: { orderBy: { versionNumber: 'desc' }, take: 1 },
        },
        orderBy: { updatedAt: 'desc' },
        skip: (page - 1) * limit,
        take: limit,
      }),
      this.prisma.realEstateWorkflowSession.count({ where }),
    ]);

    return { items, total, page, limit };
  }

  async getOfferDetail(userId: string, workflowId: string, isAdmin = false) {
    const workflow = await this.prisma.realEstateWorkflowSession.findUnique({
      where: { id: workflowId },
      include: {
        purchaseOffers: { orderBy: { versionNumber: 'desc' } },
        rentalOffers: { orderBy: { versionNumber: 'desc' } },
        transitions: { orderBy: { createdAt: 'asc' } },
      },
    });
    if (!workflow || !workflow.offerType) {
      throw new NotFoundException('Real estate offer workflow not found');
    }

    if (!isAdmin) {
      const isOwner = await this.isAccountMember(userId, workflow.ownerAccountId);
      const isBuyer = workflow.initiatorUserId === userId;
      if (!isOwner && !isBuyer) {
        throw new ForbiddenException('Not authorized to view this offer');
      }
    }

    const negotiationMessages = workflow.negotiationThreadId
      ? await this.prisma.negotiationMessage.findMany({
          where: { threadId: workflow.negotiationThreadId },
          orderBy: { createdAt: 'asc' },
        })
      : [];

    return {
      ...workflow,
      negotiationMessages,
    };
  }

  async listAdminOffers(query: ListRealEstateOffersQueryDto) {
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;
    const where: Prisma.RealEstateWorkflowSessionWhereInput = {
      offerType: query.offerType ?? { in: [RealEstateOfferType.PURCHASE, RealEstateOfferType.RENTAL] },
      ...(query.status ? { currentStatus: query.status } : {}),
      ...(query.listingId ? { listingId: query.listingId } : {}),
      ...(query.userId ? { initiatorUserId: query.userId } : {}),
      ...(query.expiredOnly ? { currentStatus: 'EXPIRED' } : {}),
      ...(query.search
        ? {
            reference: { contains: query.search, mode: 'insensitive' },
          }
        : {}),
    };

    const [items, total] = await Promise.all([
      this.prisma.realEstateWorkflowSession.findMany({
        where,
        include: {
          purchaseOffers: { orderBy: { versionNumber: 'desc' } },
          rentalOffers: { orderBy: { versionNumber: 'desc' } },
          transitions: { orderBy: { createdAt: 'asc' } },
        },
        orderBy: { updatedAt: 'desc' },
        skip: (page - 1) * limit,
        take: limit,
      }),
      this.prisma.realEstateWorkflowSession.count({ where }),
    ]);

    return { items, total, page, limit };
  }

  async updatePolicy(adminId: string, dto: UpdateRealEstateOfferPolicyDto) {
    const current = await this.getPolicy();
    const minH = dto.minExpiryHours ?? current.minExpiryHours;
    const maxH = dto.maxExpiryHours ?? current.maxExpiryHours;
    const defH = dto.defaultExpiryHours ?? current.defaultExpiryHours;

    if (minH > maxH || defH < minH || defH > maxH) {
      throw new BadRequestException(
        'Policy expiry hours must satisfy minExpiryHours <= defaultExpiryHours <= maxExpiryHours',
      );
    }

    return this.prisma.$transaction(async (tx) => {
      const updated = await tx.realEstateOfferPolicy.upsert({
        where: { policyKey: 'DEFAULT' },
        create: {
          policyKey: 'DEFAULT',
          defaultExpiryHours: defH,
          minExpiryHours: minH,
          maxExpiryHours: maxH,
          maxCounterRounds: dto.maxCounterRounds ?? current.maxCounterRounds,
          maxActiveOffersPerListing:
            dto.maxActiveOffersPerListing ?? current.maxActiveOffersPerListing,
          allowSimultaneousOffers:
            dto.allowSimultaneousOffers ?? current.allowSimultaneousOffers,
          updatedByAdminId: adminId,
        },
        update: {
          defaultExpiryHours: defH,
          minExpiryHours: minH,
          maxExpiryHours: maxH,
          maxCounterRounds: dto.maxCounterRounds ?? current.maxCounterRounds,
          maxActiveOffersPerListing:
            dto.maxActiveOffersPerListing ?? current.maxActiveOffersPerListing,
          allowSimultaneousOffers:
            dto.allowSimultaneousOffers ?? current.allowSimultaneousOffers,
          updatedByAdminId: adminId,
        },
      });

      await tx.auditLog.create({
        data: {
          actorId: adminId,
          actorType: 'staff',
          action: 'REAL_ESTATE_OFFER_POLICY_UPDATED',
          targetEntity: 'RealEstateOfferPolicy',
          targetId: updated.id,
          diffPayload: {
            previous: current,
            updated,
          },
        },
      });

      return updated;
    });
  }
}
