import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
} from '@nestjs/common';
import { SellerCenterService } from './seller-center.service';
import { SellerDealStatus } from './dto/seller-center.dto';

describe('SellerCenterService SellerDeal Lifecycle (P0-03)', () => {
  let service: SellerCenterService;
  let prisma: any;
  let securityAudit: { logEvent: jest.Mock };

  const baseDeal = {
    id: 'deal-1',
    sellerAccountId: 'acc-1',
    createdByUserId: 'seller-1',
    listingId: 'listing-1',
    customerUserId: 'buyer-1',
    customerName: 'Ahmed',
    customerReference: null,
    conversationId: null,
    initialPrice: 1000000,
    agreedPrice: 950000,
    currency: 'EGP',
    status: SellerDealStatus.NEW_INQUIRY,
    sellerReportedOnly: true,
    notes: 'Initial note',
    completedAt: null,
    createdAt: new Date(),
    updatedAt: new Date(),
    listing: {
      id: 'listing-1',
      title: 'Villa',
      price: 1000000,
      currency: 'EGP',
      media: [],
    },
  };

  beforeEach(() => {
    prisma = {
      sellerDeal: {
        findUnique: jest.fn(),
        findUniqueOrThrow: jest.fn(),
        updateMany: jest.fn(),
        delete: jest.fn(),
      },
    };
    securityAudit = { logEvent: jest.fn().mockResolvedValue(undefined) };

    service = new SellerCenterService(
      prisma,
      securityAudit as any,
    );
    jest
      .spyOn(service as any, 'getAuthorizedSellerAccountIds')
      .mockResolvedValue(['acc-1']);
  });

  it('allows legal transition NEW_INQUIRY -> NEGOTIATING with audit log', async () => {
    prisma.sellerDeal.findUnique.mockResolvedValue({ ...baseDeal });
    prisma.sellerDeal.updateMany.mockResolvedValue({ count: 1 });
    prisma.sellerDeal.findUniqueOrThrow.mockResolvedValue({
      ...baseDeal,
      status: SellerDealStatus.NEGOTIATING,
    });

    const result = await service.updateDeal('seller-1', 'deal-1', {
      status: SellerDealStatus.NEGOTIATING,
    });

    expect(result.status).toBe(SellerDealStatus.NEGOTIATING);
    expect(prisma.sellerDeal.updateMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { id: 'deal-1', status: SellerDealStatus.NEW_INQUIRY },
      }),
    );
    expect(securityAudit.logEvent).toHaveBeenCalledWith(
      expect.objectContaining({
        action: 'SELLER_CRM_DEAL_UPDATED',
        actorId: 'seller-1',
        targetId: 'deal-1',
      }),
    );
  });

  it('blocks illegal transition NEW_INQUIRY -> COMPLETED and double completion', async () => {
    prisma.sellerDeal.findUnique.mockResolvedValue({ ...baseDeal });
    await expect(
      service.updateDeal('seller-1', 'deal-1', {
        status: SellerDealStatus.COMPLETED,
      }),
    ).rejects.toThrow(BadRequestException);

    prisma.sellerDeal.findUnique.mockResolvedValue({
      ...baseDeal,
      status: SellerDealStatus.COMPLETED,
      completedAt: new Date(),
    });
    await expect(
      service.updateDeal('seller-1', 'deal-1', {
        status: SellerDealStatus.COMPLETED,
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('throws ConflictException when concurrent update modifies status', async () => {
    prisma.sellerDeal.findUnique.mockResolvedValue({ ...baseDeal });
    prisma.sellerDeal.updateMany.mockResolvedValue({ count: 0 });

    await expect(
      service.updateDeal('seller-1', 'deal-1', {
        status: SellerDealStatus.CONTACTED,
      }),
    ).rejects.toThrow(ConflictException);
  });

  it('soft-cancels instead of hard-deleting and blocks cancelling completed deals', async () => {
    prisma.sellerDeal.findUnique.mockResolvedValue({ ...baseDeal });
    prisma.sellerDeal.updateMany.mockResolvedValue({ count: 1 });

    const res = await service.deleteDeal('seller-1', 'deal-1', 'Buyer withdrew');
    expect(res).toEqual({
      deleted: true,
      cancelled: true,
      id: 'deal-1',
      status: SellerDealStatus.CANCELLED,
    });
    expect(prisma.sellerDeal.delete).not.toHaveBeenCalled();
    expect(securityAudit.logEvent).toHaveBeenCalledWith(
      expect.objectContaining({
        action: 'SELLER_CRM_DEAL_CANCELLED',
        actorId: 'seller-1',
      }),
    );

    prisma.sellerDeal.findUnique.mockResolvedValue({
      ...baseDeal,
      status: SellerDealStatus.COMPLETED,
    });
    await expect(service.deleteDeal('seller-1', 'deal-1')).rejects.toThrow(
      BadRequestException,
    );
  });

  it('blocks unauthorized seller from modifying or cancelling another seller deal', async () => {
    prisma.sellerDeal.findUnique.mockResolvedValue({
      ...baseDeal,
      sellerAccountId: 'acc-other',
    });

    await expect(
      service.updateDeal('seller-1', 'deal-1', {
        status: SellerDealStatus.CONTACTED,
      }),
    ).rejects.toThrow(ForbiddenException);
  });
});
