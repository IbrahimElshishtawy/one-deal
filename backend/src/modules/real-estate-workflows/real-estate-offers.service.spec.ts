import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
} from '@nestjs/common';
import {
  RealEstateOfferStatus,
  RealEstateOfferType,
  RealEstatePaymentFrequency,
  RealEstatePaymentMethod,
  RealEstateRentalPeriodType,
} from '@prisma/client';
import { RealEstateOffersService } from './real-estate-offers.service';

describe('RealEstateOffersService', () => {
  let service: RealEstateOffersService;
  let prisma: any;

  beforeEach(() => {
    prisma = {
      listing: { findUnique: jest.fn() },
      accountMember: { findFirst: jest.fn(), findMany: jest.fn() },
      realEstateOfferPolicy: { findUnique: jest.fn().mockResolvedValue(null), upsert: jest.fn() },
      realEstateWorkflowSession: {
        findFirst: jest.fn(),
        findUnique: jest.fn(),
        create: jest.fn(),
        update: jest.fn(),
        updateMany: jest.fn(),
        findMany: jest.fn(),
        count: jest.fn(),
      },
      realEstatePurchaseOffer: {
        count: jest.fn().mockResolvedValue(0),
        create: jest.fn(),
        update: jest.fn(),
        updateMany: jest.fn(),
      },
      realEstateRentalOffer: {
        count: jest.fn().mockResolvedValue(0),
        create: jest.fn(),
        update: jest.fn(),
        updateMany: jest.fn(),
      },
      realEstateWorkflowTransition: { create: jest.fn() },
      negotiationThread: { create: jest.fn(), update: jest.fn() },
      negotiationMessage: { create: jest.fn(), findMany: jest.fn().mockResolvedValue([]) },
      commerceTransaction: { findUnique: jest.fn(), create: jest.fn() },
      transactionParticipant: { create: jest.fn() },
      transactionEvent: { create: jest.fn() },
      transactionAgreement: { create: jest.fn() },
      outboxEvent: { create: jest.fn() },
      auditLog: { create: jest.fn() },
      $transaction: jest.fn((fn: any) => fn(prisma)),
    };
    service = new RealEstateOffersService(prisma);
  });

  describe('Financial Validation', () => {
    it('validates valid CASH purchase offer', () => {
      const res = service.validatePurchaseFinancials({
        proposedPrice: 2500000,
        paymentMethod: RealEstatePaymentMethod.CASH,
      });
      expect(res.downPayment).toBe(2500000);
      expect(res.remainingAmount).toBe(0);
    });

    it('rejects CASH offer with installment fields', () => {
      expect(() =>
        service.validatePurchaseFinancials({
          proposedPrice: 2500000,
          paymentMethod: RealEstatePaymentMethod.CASH,
          installmentCount: 12,
        }),
      ).toThrow(BadRequestException);
    });

    it('validates INSTALLMENT purchase offer math', () => {
      const res = service.validatePurchaseFinancials({
        proposedPrice: 2000000,
        paymentMethod: RealEstatePaymentMethod.INSTALLMENT,
        downPayment: 500000,
        remainingAmount: 1500000,
        installmentCount: 30,
        installmentAmount: 50000,
      });
      expect(res.remainingAmount).toBe(1500000);
    });

    it('rejects INSTALLMENT offer with mismatched remaining amount', () => {
      expect(() =>
        service.validatePurchaseFinancials({
          proposedPrice: 2000000,
          paymentMethod: RealEstatePaymentMethod.INSTALLMENT,
          downPayment: 500000,
          remainingAmount: 1000000,
          installmentCount: 20,
          installmentAmount: 50000,
        }),
      ).toThrow(BadRequestException);
    });

    it('rejects negative rental deposit or invalid lease end date', () => {
      expect(() =>
        service.validateRentalFinancials({
          proposedRent: 15000,
          securityDeposit: -500,
          leaseDurationMonths: 12,
          leaseStartDate: '2027-01-01',
        }),
      ).toThrow(BadRequestException);

      expect(() =>
        service.validateRentalFinancials({
          proposedRent: 15000,
          securityDeposit: 15000,
          leaseDurationMonths: 12,
          leaseStartDate: '2027-06-01',
          leaseEndDate: '2027-05-01',
        }),
      ).toThrow(BadRequestException);
    });
  });

  describe('Security & Ownership', () => {
    it('blocks submitting offer on unavailable listing', async () => {
      prisma.listing.findUnique.mockResolvedValue({
        id: 'l1',
        accountId: 'acc1',
        publicationStatus: 'unpublished',
        availabilityStatus: 'sold',
        isAdminSuspended: false,
        deletedAt: null,
        price: 1000000,
        currency: 'EGP',
      });

      await expect(
        service.submitPurchaseOffer('buyer1', {
          listingId: 'l1',
          proposedPrice: 950000,
          paymentMethod: RealEstatePaymentMethod.CASH,
        }),
      ).rejects.toThrow(ConflictException);
    });

    it('blocks owner from submitting offer on own listing', async () => {
      prisma.listing.findUnique.mockResolvedValue({
        id: 'l1',
        accountId: 'acc1',
        publicationStatus: 'published',
        availabilityStatus: 'available',
        isAdminSuspended: false,
        deletedAt: null,
        price: 1000000,
        currency: 'EGP',
      });
      prisma.accountMember.findFirst.mockResolvedValue({ id: 'm1' });

      await expect(
        service.submitPurchaseOffer('owner1', {
          listingId: 'l1',
          proposedPrice: 950000,
          paymentMethod: RealEstatePaymentMethod.CASH,
        }),
      ).rejects.toThrow(ForbiddenException);
    });

    it('blocks unauthorized user from viewing offer detail', async () => {
      prisma.realEstateWorkflowSession.findUnique.mockResolvedValue({
        id: 'wf1',
        initiatorUserId: 'buyer1',
        ownerAccountId: 'acc1',
        offerType: RealEstateOfferType.PURCHASE,
        purchaseOffers: [],
        rentalOffers: [],
        transitions: [],
      });
      prisma.accountMember.findFirst.mockResolvedValue(null);

      await expect(service.getOfferDetail('stranger', 'wf1', false)).rejects.toThrow(
        ForbiddenException,
      );
    });
  });

  describe('Dual-Party Acceptance, Conflict Protection & Idempotent Transaction Conversion', () => {
    it('reaches AGREEMENT_REACHED and creates CommerceTransaction when seller confirms buyer offer', async () => {
      const future = new Date(Date.now() + 48 * 3600 * 1000);
      prisma.realEstateWorkflowSession.findUnique
        .mockResolvedValueOnce({
          id: 'wf1',
          reference: 'RE-BUY-1',
          listingId: 'l1',
          initiatorUserId: 'buyer1',
          ownerAccountId: 'acc1',
          offerType: RealEstateOfferType.PURCHASE,
          negotiationThreadId: 'th1',
          commerceTransactionId: null,
          currentStatus: 'PENDING',
          version: 1,
          purchaseOffers: [
            {
              id: 'po1',
              versionNumber: 1,
              currency: 'EGP',
              proposedPrice: 2000000,
              expiresAt: future,
              buyerConfirmedAt: new Date(),
              sellerConfirmedAt: null,
              status: RealEstateOfferStatus.PENDING,
            },
          ],
          rentalOffers: [],
        })
        .mockResolvedValueOnce({
          id: 'wf1',
          currentStatus: 'AGREEMENT_REACHED',
          commerceTransactionId: 'tx1',
        });

      prisma.accountMember.findFirst.mockResolvedValue({ id: 'm1' });
      prisma.realEstateWorkflowSession.findFirst.mockResolvedValue(null); // no conflict
      prisma.realEstateWorkflowSession.updateMany.mockResolvedValue({ count: 1 });
      prisma.commerceTransaction.findUnique.mockResolvedValue(null);
      prisma.commerceTransaction.create.mockResolvedValue({ id: 'tx1' });

      const result = await service.acceptOffer('seller1', 'wf1');
      expect(result?.currentStatus).toBe('AGREEMENT_REACHED');
      expect(prisma.commerceTransaction.create).toHaveBeenCalledTimes(1);
      expect(prisma.transactionAgreement.create).toHaveBeenCalledTimes(1);
      expect(prisma.outboxEvent.create).toHaveBeenCalledWith(
        expect.objectContaining({
          data: expect.objectContaining({
            eventType: 'REAL_ESTATE_OFFER_CONVERTED_TO_TRANSACTION',
          }),
        }),
      );
    });

    it('blocks conflicting offer acceptance on the same listing', async () => {
      const future = new Date(Date.now() + 48 * 3600 * 1000);
      prisma.realEstateWorkflowSession.findUnique.mockResolvedValue({
        id: 'wf2',
        listingId: 'l1',
        initiatorUserId: 'buyer2',
        ownerAccountId: 'acc1',
        offerType: RealEstateOfferType.PURCHASE,
        currentStatus: 'PENDING',
        version: 1,
        purchaseOffers: [
          {
            id: 'po2',
            versionNumber: 1,
            expiresAt: future,
            buyerConfirmedAt: new Date(),
            sellerConfirmedAt: null,
          },
        ],
        rentalOffers: [],
      });
      prisma.accountMember.findFirst.mockResolvedValue({ id: 'm1' });
      prisma.realEstateWorkflowSession.findFirst.mockResolvedValue({ id: 'wf1' });

      await expect(service.acceptOffer('seller1', 'wf2')).rejects.toThrow(
        ConflictException,
      );
    });

    it('returns existing CommerceTransaction idempotently on repeated convertToTransaction', async () => {
      prisma.realEstateWorkflowSession.findUnique.mockResolvedValue({
        id: 'wf1',
        reference: 'RE-RNT-1',
        listingId: 'l1',
        initiatorUserId: 'buyer1',
        ownerAccountId: 'acc1',
        offerType: RealEstateOfferType.RENTAL,
        currentStatus: 'AGREEMENT_REACHED',
        commerceTransactionId: 'tx-existing',
        purchaseOffers: [],
        rentalOffers: [{ id: 'ro1', currency: 'EGP', proposedRent: 15000 }],
      });
      prisma.accountMember.findFirst.mockResolvedValue(null);
      prisma.commerceTransaction.findUnique.mockResolvedValue({ id: 'tx-existing' });

      const tx = await service.convertToTransaction('buyer1', 'wf1');
      expect(tx.id).toBe('tx-existing');
      expect(prisma.commerceTransaction.create).not.toHaveBeenCalled();
    });

    it('marks offer EXPIRED if expired during negotiation', async () => {
      const past = new Date(Date.now() - 3600 * 1000);
      prisma.realEstateWorkflowSession.findUnique.mockResolvedValue({
        id: 'wf-exp',
        listingId: 'l1',
        initiatorUserId: 'buyer1',
        ownerAccountId: 'acc1',
        offerType: RealEstateOfferType.RENTAL,
        currentStatus: 'PENDING',
        version: 1,
        rentalOffers: [
          {
            id: 'ro-exp',
            versionNumber: 1,
            expiresAt: past,
            rentalPeriodType: RealEstateRentalPeriodType.MONTHLY,
            paymentFrequency: RealEstatePaymentFrequency.MONTHLY,
          },
        ],
      });
      prisma.accountMember.findFirst.mockResolvedValue({ id: 'm1' });

      await expect(service.acceptOffer('seller1', 'wf-exp')).rejects.toThrow(
        ConflictException,
      );
      expect(prisma.realEstateWorkflowSession.update).toHaveBeenCalledWith(
        expect.objectContaining({
          where: { id: 'wf-exp' },
          data: expect.objectContaining({ currentStatus: 'EXPIRED' }),
        }),
      );
    });
  });

  describe('Admin Policy & Audit Log', () => {
    it('updates policy and records AuditLog', async () => {
      prisma.realEstateOfferPolicy.upsert.mockResolvedValue({
        id: 'pol1',
        policyKey: 'DEFAULT',
        defaultExpiryHours: 48,
        minExpiryHours: 12,
        maxExpiryHours: 168,
      });

      const updated = await service.updatePolicy('admin-1', {
        defaultExpiryHours: 48,
        maxExpiryHours: 168,
      });
      expect(updated.defaultExpiryHours).toBe(48);
      expect(prisma.auditLog.create).toHaveBeenCalledWith(
        expect.objectContaining({
          data: expect.objectContaining({
            actorId: 'admin-1',
            action: 'REAL_ESTATE_OFFER_POLICY_UPDATED',
          }),
        }),
      );
    });
  });
});
