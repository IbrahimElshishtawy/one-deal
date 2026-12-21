import { BadRequestException, NotFoundException } from '@nestjs/common';
import { PropertyOperationsService } from './property-operations.service';

describe('PropertyOperationsService', () => {
  const listingId = '33333333-3333-3333-3333-333333333333';
  const staffId = '99999999-9999-9999-9999-999999999999';

  const makeMockPrisma = () => ({
    listing: {
      findMany: jest.fn().mockResolvedValue([]),
      findFirst: jest.fn(),
      count: jest.fn().mockResolvedValue(0),
      aggregate: jest.fn().mockResolvedValue({
        _sum: { viewsCount: 1000 },
        _avg: { viewsCount: 50 },
      }),
      update: jest.fn(),
    },
    conversation: { count: jest.fn().mockResolvedValue(100) },
    booking: { count: jest.fn().mockResolvedValue(25) },
    sellerDeal: { count: jest.fn().mockResolvedValue(5) },
    auditLog: { create: jest.fn() },
    $transaction: jest.fn(),
  });

  it('computes real BI conversion rates without NaN', async () => {
    const prisma = makeMockPrisma();
    prisma.listing.count
      .mockResolvedValueOnce(20) // activePropertiesCount
      .mockResolvedValueOnce(3); // unansweredPropertiesCount
    const service = new PropertyOperationsService(prisma as any);

    const bi = await service.getBusinessIntelligence();
    expect(bi.activePropertiesCount).toBe(20);
    expect(bi.totalViews).toBe(1000);
    expect(bi.viewToInquiryRate).toBe(10);
    expect(bi.inquiryToViewingRate).toBe(25);
    expect(bi.dealClosureRate).toBe(25);
    expect(bi.propertiesWithUnansweredInquiries).toBe(3);
  });

  it('rejects suspending an already suspended or missing listing', async () => {
    const prisma = makeMockPrisma();
    prisma.listing.findFirst.mockResolvedValue(null);
    const service = new PropertyOperationsService(prisma as any);

    await expect(
      service.suspendProperty(staffId, listingId, { reason: 'Fraudulent ad' }),
    ).rejects.toThrow(NotFoundException);

    prisma.listing.findFirst.mockResolvedValue({
      id: listingId,
      isAdminSuspended: true,
    });
    await expect(
      service.suspendProperty(staffId, listingId, { reason: 'Fraudulent ad' }),
    ).rejects.toThrow(BadRequestException);
  });
});
