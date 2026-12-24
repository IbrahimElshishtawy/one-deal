import { ForbiddenException } from '@nestjs/common';
import { HomeLivingCentersService } from './home-living-centers.service';

describe('HomeLivingCentersService — Phase 7 & 8 Real KPIs & Security', () => {
  let service: HomeLivingCentersService;
  let prisma: any;

  beforeEach(() => {
    prisma = {
      homeSetupPlan: { count: jest.fn().mockResolvedValue(2) },
      financingRequest: { count: jest.fn().mockResolvedValue(1) },
      showroomAppointment: { count: jest.fn().mockResolvedValue(3) },
      conversation: { count: jest.fn().mockResolvedValue(4) },
      sellerBusinessProfile: { findUnique: jest.fn(), count: jest.fn().mockResolvedValue(5) },
      listing: { count: jest.fn().mockResolvedValue(10) },
      bundleDefinition: { count: jest.fn().mockResolvedValue(2) },
      productReel: { count: jest.fn().mockResolvedValue(6) },
    };
    service = new HomeLivingCentersService(prisma);
  });

  it('returns real Buyer Center counts', async () => {
    const res = await service.getBuyerCenterSummary('buyer-1');
    expect(res).toEqual({
      activePlansCount: 2,
      financingRequestsCount: 1,
      upcomingAppointmentsCount: 3,
      conversationsCount: 4,
    });
  });

  it('blocks unauthorized seller from reading another business summary', async () => {
    prisma.sellerBusinessProfile.findUnique.mockResolvedValue({
      id: 'biz-1',
      businessName: 'Store A',
      accountId: 'acc-1',
      account: { id: 'acc-1', ownerUserId: 'real-owner' },
    });

    await expect(
      service.getSellerBusinessSummary('intruder-1', 'biz-1'),
    ).rejects.toThrow(ForbiddenException);
  });

  it('returns Admin Ecosystem Overview counts without PII', async () => {
    const overview = await service.getAdminEcosystemOverview();
    expect(overview.totalBusinesses).toBe(5);
    expect(overview.totalShoppingPlans).toBe(2);
    expect(overview.totalFinancingRequests).toBe(1);
    expect(overview.totalReels).toBe(6);
  });
});
