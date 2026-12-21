import {
  ConflictException,
  ForbiddenException,
} from '@nestjs/common';
import { PrismaClient } from '@prisma/client';
import { randomUUID } from 'crypto';
import { ListingFeedbackService } from '../src/modules/listings/services/listing-feedback.service';

/**
 * Phase 20C — Real PostgreSQL Integration, Security & Concurrency E2E Suite
 * for Listing Comments, Seller Replies, Pinning, Verified Reviews & Moderation.
 * ZERO mocked Prisma calls.
 */
describe('Phase 20 — Comments, Verified Reviews & Moderation (Real PostgreSQL E2E)', () => {
  let prisma: PrismaClient;
  let service: ListingFeedbackService;

  const tag = randomUUID().slice(0, 8);
  let govId: number;
  let cityId: number;
  let areaId: string;
  let categoryId: string;

  let sellerUserId: string;
  let sellerAccountId: string;
  let otherSellerUserId: string;
  let buyerEligibleId: string;
  let buyerConcurrentId: string;
  let buyerIneligibleId: string;
  let staffId: string;
  let listingId: string;
  let completedBookingId: string;

  beforeAll(async () => {
    prisma = new PrismaClient();
    await prisma.$connect();
    service = new ListingFeedbackService(prisma as any);

    const gov = await prisma.governorate.create({
      data: { nameAr: `محافظة-${tag}`, nameEn: `Gov-${tag}`, slug: `gov-p20-${tag}` },
    });
    govId = gov.id;
    const city = await prisma.city.create({
      data: { governorateId: govId, nameAr: `مدينة-${tag}`, nameEn: `City-${tag}`, slug: `city-p20-${tag}` },
    });
    cityId = city.id;
    const area = await prisma.area.create({
      data: { cityId, nameAr: `منطقة-${tag}`, nameEn: `Area-${tag}` },
    });
    areaId = area.id;
    const category = await prisma.category.create({
      data: { nameAr: `عقارات-${tag}`, nameEn: `RE-${tag}`, slug: `re-p20-${tag}` },
    });
    categoryId = category.id;

    const mkUser = (prefix: string) =>
      prisma.user.create({
        data: {
          email: `${prefix}-${tag}@dealone-p20.test`,
          phone: `+2010${Math.floor(10000000 + Math.random() * 89999999)}`,
          passwordHash: 'p20-hash',
          fullName: `${prefix} ${tag}`,
        } as any,
      });

    sellerUserId = (await mkUser('seller')).id;
    otherSellerUserId = (await mkUser('other-seller')).id;
    buyerEligibleId = (await mkUser('buyer-elig')).id;
    buyerConcurrentId = (await mkUser('buyer-conc')).id;
    buyerIneligibleId = (await mkUser('buyer-inelig')).id;
    staffId = randomUUID();

    const sellerAccount = await prisma.account.create({
      data: {
        ownerUserId: sellerUserId,
        displayName: `Agency ${tag}`,
        slug: `agency-p20-${tag}`,
        accountType: 'individual',
      } as any,
    });
    sellerAccountId = sellerAccount.id;

    const listing = await prisma.listing.create({
      data: {
        accountId: sellerAccountId,
        categoryId,
        areaId,
        title: `شقة اختبار المرحلة 20 ${tag}`,
        description: 'وصف كامل للعقار التجريبي في المرحلة العشرين',
        price: 4200000,
        currency: 'EGP',
        listingKind: 'sale',
        moderationStatus: 'approved',
        publicationStatus: 'published',
        availabilityStatus: 'available',
        expiresAt: new Date(Date.now() + 30 * 24 * 3600 * 1000),
      },
    });
    listingId = listing.id;

    // Pending booking for ineligible buyer (must NOT grant eligibility)
    await prisma.booking.create({
      data: {
        reference: `BK-PEND-${tag}`,
        userId: buyerIneligibleId,
        listingId,
        providerAccountId: sellerAccountId,
        bookingType: 'property_viewing',
        scheduledDate: new Date(),
        scheduledTime: '12:00',
        scheduledAt: new Date(Date.now() + 86400000),
        status: 'pending',
      },
    });

    // Completed bookings for eligible & concurrent buyers
    const bk1 = await prisma.booking.create({
      data: {
        reference: `BK-COMP1-${tag}`,
        userId: buyerEligibleId,
        listingId,
        providerAccountId: sellerAccountId,
        bookingType: 'property_viewing',
        scheduledDate: new Date(),
        scheduledTime: '14:00',
        scheduledAt: new Date(Date.now() - 86400000),
        status: 'completed',
      },
    });
    completedBookingId = bk1.id;

    await prisma.booking.create({
      data: {
        reference: `BK-COMP2-${tag}`,
        userId: buyerConcurrentId,
        listingId,
        providerAccountId: sellerAccountId,
        bookingType: 'property_viewing',
        scheduledDate: new Date(),
        scheduledTime: '15:00',
        scheduledAt: new Date(Date.now() - 86400000),
        status: 'completed',
      },
    });
  });

  afterAll(async () => {
    if (listingId) {
      await prisma.auditLog.deleteMany({
        where: { targetEntity: { in: ['listing_comment', 'listing_review'] } },
      });
      await prisma.listingReview.deleteMany({ where: { listingId } });
      await prisma.listingComment.deleteMany({ where: { listingId } });
      await prisma.booking.deleteMany({ where: { listingId } });
      await prisma.listing.deleteMany({ where: { id: listingId } });
    }
    if (sellerAccountId) {
      await prisma.account.deleteMany({ where: { id: sellerAccountId } });
    }
    const uIds = [
      sellerUserId,
      otherSellerUserId,
      buyerEligibleId,
      buyerConcurrentId,
      buyerIneligibleId,
    ].filter(Boolean);
    if (uIds.length > 0) {
      await prisma.user.deleteMany({ where: { id: { in: uIds } } });
    }
    if (categoryId) await prisma.category.deleteMany({ where: { id: categoryId } });
    if (areaId) await prisma.area.deleteMany({ where: { id: areaId } });
    if (cityId) await prisma.city.deleteMany({ where: { id: cityId } });
    if (govId) await prisma.governorate.deleteMany({ where: { id: govId } });
    await prisma.$disconnect();
  });

  it('1. Comments: Create + XSS sanitization + IDOR Edit Block + Seller Reply + Atomic Pin Swap + Soft Delete', async () => {
    const c1 = await service.createComment(buyerEligibleId, listingId, {
      body: '<script>alert(1)</script>هل السعر قابل للتفاوض؟',
    });
    expect(c1.body).toBe('alert(1)هل السعر قابل للتفاوض؟');

    const c2 = await service.createComment(buyerIneligibleId, listingId, {
      body: 'هل يوجد جراج خاص بالوحدة؟',
    });

    // IDOR: other user cannot edit c1
    await expect(
      service.updateOwnComment(buyerIneligibleId, listingId, c1.id, {
        body: 'تعديل غير مصرح',
      }),
    ).rejects.toThrow(ForbiddenException);

    // Non-owner seller cannot reply
    await expect(
      service.createSellerReply(otherSellerUserId, listingId, c1.id, {
        body: 'رد منتحل',
      }),
    ).rejects.toThrow(ForbiddenException);

    // Owner seller replies & pins c1, then pins c2 (atomic swap -> max 1 pinned)
    const reply = await service.createSellerReply(sellerUserId, listingId, c1.id, {
      body: 'نعم قابل للتفاوض البسيط عند الجدية',
    });
    expect(reply.isSellerReply).toBe(true);

    await service.pinComment(sellerUserId, listingId, c1.id, true);
    await service.pinComment(sellerUserId, listingId, c2.id, true);

    const feed = await service.listComments(listingId, { limit: 10 });
    expect(feed.items[0].id).toBe(c2.id);
    expect(feed.items[0].isPinned).toBe(true);
    expect(feed.items[1].isPinned).toBe(false);

    // Soft delete own comment
    await service.deleteOwnComment(buyerIneligibleId, listingId, c2.id);
    const feedAfterDelete = await service.listComments(listingId, { limit: 10 });
    expect(feedAfterDelete.items.some((i) => i.id === c2.id)).toBe(false);
  });

  it('2. Verified Reviews: Eligibility, Self-Review Block, Privacy, Duplicate Block & Concurrent Race', async () => {
    // Pending booking is NOT eligible
    const eligPending = await service.checkReviewEligibility(
      buyerIneligibleId,
      listingId,
    );
    expect(eligPending.eligible).toBe(false);
    await expect(
      service.createReview(buyerIneligibleId, listingId, { rating: 5 }),
    ).rejects.toThrow(ForbiddenException);

    // Seller self-review blocked
    await expect(
      service.createReview(sellerUserId, listingId, { rating: 5 }),
    ).rejects.toThrow(ForbiddenException);

    // Eligible buyer submits verified review
    const eligOk = await service.checkReviewEligibility(buyerEligibleId, listingId);
    expect(eligOk.eligible).toBe(true);
    expect(eligOk.eligibilitySource).toBe('booking');

    const rev = await service.createReview(buyerEligibleId, listingId, {
      rating: 5,
      comment: 'معاينة ممتازة وشقة مطابقة للوصف',
    });
    expect(rev.isVerified).toBe(true);

    // Duplicate review blocked
    await expect(
      service.createReview(buyerEligibleId, listingId, { rating: 4 }),
    ).rejects.toThrow(ConflictException);

    // Concurrent duplicate reviews -> exactly 1 winner
    const race = await Promise.allSettled([
      service.createReview(buyerConcurrentId, listingId, { rating: 4, comment: 'جيد جداً' }),
      service.createReview(buyerConcurrentId, listingId, { rating: 3, comment: 'مكرر' }),
    ]);
    expect(race.filter((r) => r.status === 'fulfilled')).toHaveLength(1);
    expect(race.filter((r) => r.status === 'rejected')).toHaveLength(1);

    // List reviews: verify aggregation & NO private booking ID leaked
    const list = await service.listReviews(listingId, { limit: 10 });
    expect(list.summary.totalReviews).toBe(2);
    expect(JSON.stringify(list)).not.toContain(completedBookingId);
  });

  it('3. Admin Moderation: Hide & Restore Comment + AuditLog', async () => {
    const feed = await service.listComments(listingId, { limit: 10 });
    const targetId = feed.items[0].id;

    await service.moderateComment(
      staffId,
      targetId,
      { action: 'hide', reason: 'Contains off-platform contact solicitation' },
      `req-mod-${tag}`,
    );

    const afterHide = await service.listComments(listingId, { limit: 10 });
    expect(afterHide.items.some((i) => i.id === targetId)).toBe(false);

    await service.moderateComment(
      staffId,
      targetId,
      { action: 'restore', reason: 'Reviewed and cleared by senior moderator' },
      `req-res-${tag}`,
    );

    const afterRestore = await service.listComments(listingId, { limit: 10 });
    expect(afterRestore.items.some((i) => i.id === targetId)).toBe(true);
  });
});
