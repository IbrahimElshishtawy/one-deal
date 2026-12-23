import { ForbiddenException, NotFoundException } from '@nestjs/common';
import { HomeSetupPlannerService } from './home-setup-planner.service';

describe('HomeSetupPlannerService — Phase 3 Customer Packages & Multi-Store Grouping', () => {
  let service: HomeSetupPlannerService;
  let prisma: any;

  beforeEach(() => {
    prisma = {
      homeSetupPlan: {
        create: jest.fn(),
        findMany: jest.fn(),
        findFirst: jest.fn(),
        update: jest.fn(),
      },
      homeSetupPlanItem: {
        create: jest.fn(),
        deleteMany: jest.fn(),
      },
      rfqRequest: { create: jest.fn() },
      listing: { findFirst: jest.fn() },
      bundleDefinition: { findFirst: jest.fn() },
      sellerBusinessProfile: { findUnique: jest.fn() },
      $transaction: jest.fn((fn) => fn(prisma)),
    };
    service = new HomeSetupPlannerService(prisma);
  });

  it('groups items by independent businessId and computes totals server-side', async () => {
    prisma.homeSetupPlan.findFirst.mockResolvedValue({
      id: 'plan-1',
      userId: 'buyer-1',
      title: 'تجهيز شقة الزوجية',
      planType: 'CUSTOMER_PACKAGE',
      budgetAmount: 50000,
      items: [
        {
          id: 'i-1',
          businessId: 'biz-a',
          quantity: 1,
          priceSnapshot: 20000,
          business: { id: 'biz-a', businessName: 'Store A', logoUrl: null },
        },
        {
          id: 'i-2',
          businessId: 'biz-b',
          quantity: 2,
          priceSnapshot: 10000,
          business: { id: 'biz-b', businessName: 'Store B', logoUrl: null },
        },
      ],
    });

    const details = await service.getPlanDetails('buyer-1', 'plan-1');
    expect(details.pricing.estimatedTotal).toBe(40000);
    expect(details.pricing.remainingBudget).toBe(10000);
    expect(details.pricing.isOverBudget).toBe(false);
    expect(details.businessGroups).toHaveLength(2);
    expect(details.businessGroups[0].businessId).toBe('biz-a');
    expect(details.businessGroups[0].subtotal).toBe(20000);
    expect(details.businessGroups[1].businessId).toBe('biz-b');
    expect(details.businessGroups[1].subtotal).toBe(20000);
  });

  it('blocks IDOR when another user tries to read a plan', async () => {
    prisma.homeSetupPlan.findFirst.mockResolvedValue({
      id: 'plan-1',
      userId: 'owner-1',
      items: [],
    });

    await expect(service.getPlanDetails('intruder-2', 'plan-1')).rejects.toThrow(
      ForbiddenException,
    );
  });

  it('resolves priceSnapshot and businessId strictly from backend Listing', async () => {
    prisma.homeSetupPlan.findFirst.mockResolvedValue({
      id: 'plan-1',
      userId: 'buyer-1',
    });
    prisma.listing.findFirst.mockResolvedValue({
      id: 'listing-1',
      price: 15500,
      account: { businessProfile: { id: 'biz-a' } },
    });
    prisma.homeSetupPlanItem.create.mockResolvedValue({
      id: 'item-1',
      businessId: 'biz-a',
      priceSnapshot: 15500,
    });

    const created = await service.addItem('buyer-1', 'plan-1', {
      itemType: 'PRODUCT',
      listingId: 'listing-1',
      quantity: 1,
    });

    expect(created.businessId).toBe('biz-a');
    expect(prisma.homeSetupPlanItem.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          businessId: 'biz-a',
          priceSnapshot: 15500,
        }),
      }),
    );
  });

  it('throws NotFoundException when adding an unavailable product', async () => {
    prisma.homeSetupPlan.findFirst.mockResolvedValue({
      id: 'plan-1',
      userId: 'buyer-1',
    });
    prisma.listing.findFirst.mockResolvedValue(null);

    await expect(
      service.addItem('buyer-1', 'plan-1', {
        itemType: 'PRODUCT',
        listingId: 'missing-listing',
      }),
    ).rejects.toThrow(NotFoundException);
  });

  it('creates independent RfqRequest per Business for multi-store Shopping Plan', async () => {
    prisma.homeSetupPlan.findFirst.mockResolvedValue({
      id: 'plan-1',
      userId: 'buyer-1',
      title: 'تجهيز شقة الزوجية',
      planType: 'HOME_SETUP_PLAN',
      budgetAmount: 80000,
      items: [
        {
          id: 'i-1',
          businessId: 'biz-a',
          listingId: 'l-1',
          quantity: 1,
          priceSnapshot: 25000,
          business: { id: 'biz-a', businessName: 'Store A', logoUrl: null },
        },
        {
          id: 'i-2',
          businessId: 'biz-b',
          listingId: 'l-2',
          quantity: 2,
          priceSnapshot: 12000,
          business: { id: 'biz-b', businessName: 'Store B', logoUrl: null },
        },
      ],
    });
    prisma.rfqRequest.create
      .mockResolvedValueOnce({ id: 'rfq-a', reference: 'HSP-A' })
      .mockResolvedValueOnce({ id: 'rfq-b', reference: 'HSP-B' });

    const result = await service.requestMultiStoreQuotes(
      'buyer-1',
      'plan-1',
      'New Cairo, Egypt',
    );

    expect(result.businessQuotesCreated).toBe(2);
    expect(prisma.rfqRequest.create).toHaveBeenCalledTimes(2);
    expect(result.quotes[0].businessId).toBe('biz-a');
    expect(result.quotes[1].businessId).toBe('biz-b');
  });

  it('archives a plan and generates a secure shareToken', async () => {
    prisma.homeSetupPlan.findFirst.mockResolvedValue({
      id: 'plan-1',
      userId: 'buyer-1',
      shareToken: null,
    });
    prisma.homeSetupPlan.update.mockResolvedValue({
      id: 'plan-1',
      status: 'ARCHIVED',
    });

    const archived = await service.archivePlan('buyer-1', 'plan-1');
    expect(archived.status).toBe('ARCHIVED');

    const shared = await service.generateShareToken('buyer-1', 'plan-1');
    expect(shared.shareToken).toHaveLength(48);
  });
});
