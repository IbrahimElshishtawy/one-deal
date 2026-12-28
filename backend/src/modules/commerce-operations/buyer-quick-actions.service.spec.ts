import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
} from '@nestjs/common';
import { BuyerQuickActionsService } from './buyer-quick-actions.service';

describe('BuyerQuickActionsService (Modules 5–8)', () => {
  let service: BuyerQuickActionsService;
  let prisma: any;

  beforeEach(() => {
    prisma = {
      orderInvoice: { findUnique: jest.fn(), findMany: jest.fn(), count: jest.fn() },
      buyerWarranty: {
        findUnique: jest.fn(),
        findMany: jest.fn(),
        count: jest.fn(),
        update: jest.fn(),
      },
      order: { findUnique: jest.fn() },
      orderReturnRequest: {
        findUnique: jest.fn(),
        findMany: jest.fn(),
        count: jest.fn(),
        create: jest.fn(),
        updateMany: jest.fn(),
      },
      orderReturnStatusHistory: { create: jest.fn() },
      userRecentlyViewed: {
        findUnique: jest.fn(),
        findMany: jest.fn().mockResolvedValue([]),
        count: jest.fn(),
        upsert: jest.fn(),
        deleteMany: jest.fn(),
      },
      listing: { findMany: jest.fn().mockResolvedValue([]) },
      supportTicket: {
        findUnique: jest.fn(),
        findMany: jest.fn(),
        count: jest.fn(),
        create: jest.fn(),
        update: jest.fn(),
      },
    };
    service = new BuyerQuickActionsService(prisma);
  });

  it('prevents User A from accessing User B invoice (IDOR)', async () => {
    prisma.orderInvoice.findUnique.mockResolvedValue({
      id: 'inv-1',
      buyerUserId: 'user-b',
    });
    await expect(service.getBuyerInvoiceById('user-a', 'inv-1')).rejects.toThrow(
      ForbiddenException,
    );
  });

  it('rejects warranty claim on expired warranty', async () => {
    prisma.buyerWarranty.findUnique.mockResolvedValue({
      id: 'w-1',
      buyerUserId: 'user-a',
      status: 'ACTIVE',
      expiresAt: new Date(Date.now() - 86400000),
    });
    await expect(
      service.claimWarranty('user-a', 'w-1', { issueDescription: 'Broken' }),
    ).rejects.toThrow(BadRequestException);
  });

  it('returns existing return request on duplicate idempotencyKey', async () => {
    const existing = { id: 'ret-1', buyerUserId: 'user-a', status: 'REQUESTED' };
    prisma.orderReturnRequest.findUnique.mockResolvedValue(existing);

    const res = await service.createReturnRequest('user-a', {
      orderId: 'o1',
      orderItemId: 'oi1',
      quantity: 1,
      reasonCode: 'DEFECTIVE',
      description: 'Not working',
      idempotencyKey: 'idem-123',
    });
    expect(res).toBe(existing);
    expect(prisma.orderReturnRequest.create).not.toHaveBeenCalled();
  });

  it('blocks illegal state transition in return workflow', async () => {
    prisma.orderReturnRequest.findUnique.mockResolvedValue({
      id: 'ret-1',
      status: 'REQUESTED',
      version: 1,
    });
    await expect(
      service.transitionReturnStatus(
        'ret-1',
        { toStatus: 'REFUNDED', expectedVersion: 1 },
        'ADMIN',
        'admin-1',
      ),
    ).rejects.toThrow(BadRequestException);
  });

  it('detects concurrent version conflict during return transition', async () => {
    prisma.orderReturnRequest.findUnique.mockResolvedValue({
      id: 'ret-1',
      status: 'REQUESTED',
      version: 2,
    });
    prisma.orderReturnRequest.updateMany.mockResolvedValue({ count: 0 });

    await expect(
      service.transitionReturnStatus(
        'ret-1',
        { toStatus: 'APPROVED', expectedVersion: 1 },
        'SELLER',
        'seller-1',
      ),
    ).rejects.toThrow(ConflictException);
  });

  it('deduplicates recently viewed within 5-minute window', async () => {
    prisma.userRecentlyViewed.findUnique.mockResolvedValue({
      id: 'rv-1',
      viewedAt: new Date(),
      viewCount: 1,
    });
    const res = await service.trackRecentlyViewed('user-a', 'listing-1');
    expect(res.deduplicated).toBe(true);
    expect(prisma.userRecentlyViewed.upsert).not.toHaveBeenCalled();
  });

  it('routes support tickets to the correct responsible party', () => {
    expect(service.resolveResponsibleParty('WARRANTY_ISSUE')).toBe(
      'AUTHORIZED_SERVICE_CENTER',
    );
    expect(service.resolveResponsibleParty('INSTALLATION_ISSUE')).toBe(
      'SELLER_SUPPORT',
    );
    expect(service.resolveResponsibleParty('INVOICE_ISSUE')).toBe(
      'DEAL_ONE_SUPPORT',
    );
  });
});
