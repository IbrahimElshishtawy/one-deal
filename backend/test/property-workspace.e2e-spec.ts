import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  NotFoundException,
} from '@nestjs/common';
import { PrismaClient } from '@prisma/client';
import { randomUUID } from 'crypto';
import { PropertyWorkspaceService } from '../src/modules/seller-center/property-workspace.service';
import { PropertyOperationsService } from '../src/modules/commerce-operations/property-operations.service';
import { AdminPropertyOperationsController } from '../src/modules/commerce-operations/admin-property-operations.controller';

/**
 * Real PostgreSQL Integration, Lifecycle, Security & Concurrency E2E Suite
 * for Enterprise Seller Property Workspace & Admin Property Operations.
 * ZERO mocked Prisma calls — runs directly against PostgreSQL with isolated test records.
 */
describe('Property Workspace & Admin Property Operations — Real PostgreSQL E2E', () => {
  let prisma: PrismaClient;
  let workspaceService: PropertyWorkspaceService;
  let adminOpsService: PropertyOperationsService;
  let adminController: AdminPropertyOperationsController;

  const tag = randomUUID().slice(0, 8);
  let govId: number;
  let cityId: number;
  let areaId: string;
  let categoryId: string;

  let sellerUserId: string;
  let sellerAccountId: string;
  let otherSellerUserId: string;
  let otherSellerAccountId: string;
  let buyerUserId: string;
  let nonFavBuyerUserId: string;
  let staffId: string;

  let listingId: string;
  let concurrentListingId: string;
  const buyerPhone = `+20109${Math.floor(1000000 + Math.random() * 8999999)}`;
  const buyerEmail = `buyer-${tag}@dealone-e2e.test`;

  beforeAll(async () => {
    prisma = new PrismaClient();
    await prisma.$connect();

    workspaceService = new PropertyWorkspaceService(prisma as any);
    adminOpsService = new PropertyOperationsService(prisma as any);
    adminController = new AdminPropertyOperationsController(adminOpsService);

    const gov = await prisma.governorate.create({
      data: { nameAr: `محافظة-${tag}`, nameEn: `Gov-${tag}`, slug: `gov-${tag}` },
    });
    govId = gov.id;

    const city = await prisma.city.create({
      data: {
        governorateId: govId,
        nameAr: `مدينة-${tag}`,
        nameEn: `City-${tag}`,
        slug: `city-${tag}`,
      },
    });
    cityId = city.id;

    const area = await prisma.area.create({
      data: { cityId, nameAr: `منطقة-${tag}`, nameEn: `Area-${tag}` },
    });
    areaId = area.id;

    const category = await prisma.category.create({
      data: {
        nameAr: `عقارات-${tag}`,
        nameEn: `RealEstate-${tag}`,
        slug: `re-${tag}`,
      },
    });
    categoryId = category.id;

    const sellerUser = await prisma.user.create({
      data: {
        email: `seller-${tag}@dealone-e2e.test`,
        phone: `+20101${Math.floor(1000000 + Math.random() * 8999999)}`,
        passwordHash: 'e2e-hash',
        fullName: `Seller ${tag}`,
      } as any,
    });
    sellerUserId = sellerUser.id;

    const sellerAccount = await prisma.account.create({
      data: {
        ownerUserId: sellerUserId,
        displayName: `Seller Agency ${tag}`,
        slug: `seller-agency-${tag}`,
        accountType: 'individual',
      } as any,
    });
    sellerAccountId = sellerAccount.id;

    const otherSeller = await prisma.user.create({
      data: {
        email: `other-seller-${tag}@dealone-e2e.test`,
        phone: `+20102${Math.floor(1000000 + Math.random() * 8999999)}`,
        passwordHash: 'e2e-hash',
        fullName: `Other Seller ${tag}`,
      } as any,
    });
    otherSellerUserId = otherSeller.id;

    const otherAcc = await prisma.account.create({
      data: {
        ownerUserId: otherSellerUserId,
        displayName: `Other Agency ${tag}`,
        slug: `other-agency-${tag}`,
        accountType: 'individual',
      } as any,
    });
    otherSellerAccountId = otherAcc.id;

    const buyer = await prisma.user.create({
      data: {
        email: buyerEmail,
        phone: buyerPhone,
        passwordHash: 'e2e-hash',
        fullName: `Interested Buyer ${tag}`,
      } as any,
    });
    buyerUserId = buyer.id;

    const nonFavBuyer = await prisma.user.create({
      data: {
        email: `nonfav-${tag}@dealone-e2e.test`,
        phone: `+20103${Math.floor(1000000 + Math.random() * 8999999)}`,
        passwordHash: 'e2e-hash',
        fullName: `NonFav Buyer ${tag}`,
      } as any,
    });
    nonFavBuyerUserId = nonFavBuyer.id;

    staffId = randomUUID();

    const listing = await prisma.listing.create({
      data: {
        accountId: sellerAccountId,
        categoryId,
        areaId,
        title: `شقة فاخرة للتجربة ${tag}`,
        description: 'وصف تفصيلي كامل للشقة التجريبية مع جميع المرافق والموقع المميز',
        price: 3500000,
        currency: 'EGP',
        listingKind: 'sale',
        moderationStatus: 'approved',
        publicationStatus: 'published',
        availabilityStatus: 'available',
        cityName: `مدينة-${tag}`,
        viewsCount: 42,
        contactRevealsCount: 3,
        expiresAt: new Date(Date.now() + 5 * 24 * 3600 * 1000),
      },
    });
    listingId = listing.id;

    const concurrentListing = await prisma.listing.create({
      data: {
        accountId: sellerAccountId,
        categoryId,
        areaId,
        title: `فيلا اختبار التزامن ${tag}`,
        description: 'وصف تفصيلي لاختبار التزامن في إتمام الصفقات العقارية',
        price: 8500000,
        currency: 'EGP',
        listingKind: 'sale',
        moderationStatus: 'approved',
        publicationStatus: 'published',
        availabilityStatus: 'available',
        expiresAt: new Date(Date.now() + 20 * 24 * 3600 * 1000),
      },
    });
    concurrentListingId = concurrentListing.id;
  });

  afterAll(async () => {
    // Clean up all isolated test records in safe FK order
    const listingIds = [listingId, concurrentListingId].filter(Boolean);
    if (listingIds.length > 0) {
      await prisma.auditLog.deleteMany({
        where: { targetEntity: 'listing', targetId: { in: listingIds } },
      });
      await prisma.sellerDeal.deleteMany({
        where: { listingId: { in: listingIds } },
      });
      await prisma.booking.deleteMany({
        where: { listingId: { in: listingIds } },
      });
      await prisma.favorite.deleteMany({
        where: { listingId: { in: listingIds } },
      });
      await prisma.conversation.deleteMany({
        where: { listingId: { in: listingIds } },
      });
      await prisma.listing.deleteMany({
        where: { id: { in: listingIds } },
      });
    }
    const accountIds = [sellerAccountId, otherSellerAccountId].filter(Boolean);
    if (accountIds.length > 0) {
      await prisma.account.deleteMany({ where: { id: { in: accountIds } } });
    }
    const userIds = [
      sellerUserId,
      otherSellerUserId,
      buyerUserId,
      nonFavBuyerUserId,
    ].filter(Boolean);
    if (userIds.length > 0) {
      await prisma.user.deleteMany({ where: { id: { in: userIds } } });
    }
    if (categoryId) await prisma.category.deleteMany({ where: { id: categoryId } });
    if (areaId) await prisma.area.deleteMany({ where: { id: areaId } });
    if (cityId) await prisma.city.deleteMany({ where: { id: cityId } });
    if (govId) await prisma.governorate.deleteMany({ where: { id: govId } });
    await prisma.$disconnect();
  });

  it('1. Full Lifecycle: Favorite -> Workspace KPIs -> Privacy-safe Outreach -> Inquiry -> Viewing -> Close Deal -> Admin Timeline & BI', async () => {
    // Buyer favorites property
    await prisma.favorite.create({
      data: { userId: buyerUserId, listingId },
    });

    // Seller checks workspace summary
    const ws = await workspaceService.getPropertyWorkspace(sellerUserId, listingId);
    expect(ws.kpis.viewsCount).toBe(42);
    expect(ws.kpis.favoritesCount).toBe(1);
    expect(ws.alerts.map((a) => a.code)).toEqual(
      expect.arrayContaining(['missing_photos', 'missing_location', 'expiring_soon']),
    );
    expect(ws.lifecycle.canMarkSoldOrRented).toBe(true);

    // Seller checks interested buyers — verify privacy (NO phone/email leaked)
    const interestedBefore = await workspaceService.getPropertyInterested(
      sellerUserId,
      listingId,
      { section: 'all', limit: 20 },
    );
    expect(interestedBefore.favorites).toHaveLength(1);
    expect(interestedBefore.favorites[0].canInitiateOutreach).toBe(true);
    const serialized = JSON.stringify(interestedBefore);
    expect(serialized).not.toContain(buyerPhone);
    expect(serialized).not.toContain(buyerEmail);

    // Seller initiates single outreach
    const outreach = await workspaceService.initiateOutreach(
      sellerUserId,
      listingId,
      {
        buyerUserId,
        message: 'عرض خاص لك على الشقة',
        offerPrice: 3400000,
      },
      `req-outreach-${tag}`,
    );
    expect(outreach.created).toBe(true);
    expect(outreach.conversationId).toBeTruthy();

    // Buyer replies in conversation (creates unanswered inquiry)
    await prisma.message.create({
      data: {
        conversationId: outreach.conversationId,
        senderUserId: buyerUserId,
        body: 'ممتاز، أريد حجز معاينة غداً',
      },
    });

    // Buyer creates individual viewing booking
    const booking = await prisma.booking.create({
      data: {
        reference: `BK-${tag}`,
        userId: buyerUserId,
        listingId,
        providerAccountId: sellerAccountId,
        bookingType: 'property_viewing',
        scheduledDate: new Date(),
        scheduledTime: '14:00',
        scheduledAt: new Date(Date.now() + 24 * 3600 * 1000),
        status: 'pending',
      },
    });

    const interestedAfter = await workspaceService.getPropertyInterested(
      sellerUserId,
      listingId,
      { section: 'all', limit: 20 },
    );
    expect(interestedAfter.favorites[0].canInitiateOutreach).toBe(false);
    expect(interestedAfter.inquiries[0].replyStatus).toBe('unanswered');
    expect(interestedAfter.viewings.individualBookings).toHaveLength(1);
    expect(interestedAfter.viewings.individualBookings[0].id).toBe(booking.id);

    // Complete booking
    await prisma.booking.update({
      where: { id: booking.id },
      data: { status: 'completed' },
    });

    // Close deal via Deal One
    const deal = await workspaceService.closePropertyDeal(
      sellerUserId,
      listingId,
      {
        dealType: 'sale',
        viaDealOne: true,
        finalPrice: 3400000,
        buyerUserId,
        buyerName: `Interested Buyer ${tag}`,
        notes: 'تمت المعاينة والاتفاق',
      },
      `req-deal-${tag}`,
    );
    expect(deal.availabilityStatus).toBe('sold');
    expect(deal.transactionId).toMatch(
      /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i,
    );

    // Admin Property Operations verification
    const adminList = await adminOpsService.listProperties({
      listingId,
      page: 1,
      limit: 10,
    });
    expect(adminList.items).toHaveLength(1);
    expect(adminList.items[0].availabilityStatus).toBe('sold');

    const adminDetail = await adminOpsService.getPropertyDetails(listingId);
    expect(adminDetail.deals).toHaveLength(1);
    expect(adminDetail.metrics.favoritesCount).toBe(1);
    expect(adminDetail.metrics.individualBookingsCount).toBe(1);

    const timeline = await adminOpsService.getPropertyTimeline(listingId);
    const types = timeline.events.map((e) => e.type);
    expect(types).toEqual(
      expect.arrayContaining([
        'listing_created',
        'favorite_added',
        'inquiry_started',
        'viewing_booking',
        'deal_recorded',
        'audit_log',
      ]),
    );
    expect(
      timeline.events.some((e) => e.details?.includes(deal.transactionId)),
    ).toBe(true);

    const bi = await adminOpsService.getBusinessIntelligence();
    expect(bi.totalViews).toBeGreaterThanOrEqual(42);
  });

  it('2. Security: IDOR, Duplicate Outreach, Unsolicited Outreach, Duplicate Close Deal', async () => {
    // IDOR: other seller cannot access workspace or interested
    await expect(
      workspaceService.getPropertyWorkspace(otherSellerUserId, listingId),
    ).rejects.toThrow(NotFoundException);
    await expect(
      workspaceService.getPropertyInterested(otherSellerUserId, listingId, {}),
    ).rejects.toThrow(NotFoundException);

    // Duplicate outreach blocked
    await expect(
      workspaceService.initiateOutreach(sellerUserId, listingId, {
        buyerUserId,
        message: 'محاولة تكرار الرسالة',
      }),
    ).rejects.toThrow(ConflictException);

    // Unsolicited outreach to buyer who did NOT favorite blocked
    await expect(
      workspaceService.initiateOutreach(sellerUserId, listingId, {
        buyerUserId: nonFavBuyerUserId,
        message: 'رسالة غير مصرح بها',
      }),
    ).rejects.toThrow(ForbiddenException);

    // Duplicate close deal blocked
    await expect(
      workspaceService.closePropertyDeal(sellerUserId, listingId, {
        dealType: 'sale',
        viaDealOne: true,
        finalPrice: 3400000,
      }),
    ).rejects.toThrow(ConflictException);
  });

  it('3. Concurrency: Simultaneous closePropertyDeal calls allow exactly 1 winner', async () => {
    const results = await Promise.allSettled([
      workspaceService.closePropertyDeal(sellerUserId, concurrentListingId, {
        dealType: 'sale',
        viaDealOne: true,
        finalPrice: 8400000,
      }),
      workspaceService.closePropertyDeal(sellerUserId, concurrentListingId, {
        dealType: 'sale',
        viaDealOne: false,
        finalPrice: 8300000,
      }),
    ]);

    const fulfilled = results.filter((r) => r.status === 'fulfilled');
    const rejected = results.filter((r) => r.status === 'rejected');
    expect(fulfilled).toHaveLength(1);
    expect(rejected).toHaveLength(1);
  });

  it('4. Admin RBAC & Moderation State Transitions', async () => {
    // Missing staff identity rejected by controller
    expect(() =>
      adminController.suspendProperty(
        {} as any,
        listingId,
        { reason: 'Policy violation' },
      ),
    ).toThrow(ForbiddenException);

    // Valid suspend + duplicate suspend rejected + valid unsuspend
    const sus = await adminOpsService.suspendProperty(
      staffId,
      listingId,
      { reason: 'E2E moderation test' },
      `req-sus-${tag}`,
    );
    expect(sus.isAdminSuspended).toBe(true);

    await expect(
      adminOpsService.suspendProperty(staffId, listingId, {
        reason: 'Duplicate suspend',
      }),
    ).rejects.toThrow(BadRequestException);

    const unsus = await adminOpsService.unsuspendProperty(
      staffId,
      listingId,
      'E2E moderation cleared',
      `req-unsus-${tag}`,
    );
    expect(unsus.isAdminSuspended).toBe(false);
  });
});
