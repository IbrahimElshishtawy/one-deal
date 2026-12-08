import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
} from '@nestjs/common';
import { ViewingsService } from './viewings.service';
import {
  PropertyViewingBookingStatus,
  PropertyViewingStatus,
  PropertyViewingType,
} from './viewings.enums';

describe('ViewingsService', () => {
  let service: ViewingsService;
  let prisma: any;

  const sellerUserId = '11111111-1111-4111-8111-111111111111';
  const otherSellerUserId = '22222222-2222-4222-8222-222222222222';
  const buyerUserId = '33333333-3333-4333-8333-333333333333';
  const accountId = '44444444-4444-4444-8444-444444444444';
  const propertyId = '55555555-5555-4555-8555-555555555555';
  const viewingId = '66666666-6666-4666-8666-666666666666';

  const futureDate = '2027-06-15';

  const makeViewingRecord = (overrides: Record<string, any> = {}) => ({
    id: viewingId,
    propertyId,
    sellerId: sellerUserId,
    sellerAccountId: accountId,
    title: 'معاينة مفتوحة لشقة بالتجمع',
    description: 'معاينة حية للعقار',
    viewingType: PropertyViewingType.PHYSICAL,
    scheduledDate: new Date(`${futureDate}T00:00:00.000Z`),
    startTime: '14:00',
    endTime: '15:30',
    startsAt: new Date(`${futureDate}T11:00:00.000Z`),
    endsAt: new Date(`${futureDate}T12:30:00.000Z`),
    location: 'التجمع الخامس، القاهرة',
    meetingUrl: null,
    meetingInstructions: 'التجمع أمام البوابة الرئيسية',
    capacity: 5,
    availableSlots: 5,
    status: PropertyViewingStatus.SCHEDULED,
    cancellationReason: null,
    cancelledAt: null,
    suspensionReason: null,
    createdAt: new Date(),
    updatedAt: new Date(),
    property: {
      id: propertyId,
      title: 'شقة 180م بالتجمع الخامس',
      price: 4500000,
      currency: 'EGP',
      listingKind: 'sale',
      moderationStatus: 'approved',
      publicationStatus: 'published',
      availabilityStatus: 'available',
      deletedAt: null,
      governorateName: 'القاهرة',
      cityName: 'القاهرة الجديدة',
      districtName: 'التجمع الخامس',
      fullAddress: 'التجمع الخامس، القاهرة الجديدة',
      latitude: 30.01,
      longitude: 31.45,
      category: {
        id: 'cat-1',
        slug: 'apartments',
        nameAr: 'شقق',
        nameEn: 'Apartments',
        parent: { slug: 'real-estate', nameAr: 'عقارات', nameEn: 'Real Estate' },
      },
      area: null,
      media: [
        {
          id: 'm-1',
          mediaType: 'image',
          publicUrl: 'https://cdn.example.com/1.jpg',
          thumbnailUrl: null,
          isPrimary: true,
          sortOrder: 0,
        },
      ],
    },
    seller: { id: sellerUserId, fullName: 'أحمد البائع', avatarUrl: null },
    sellerAccount: {
      id: accountId,
      ownerUserId: sellerUserId,
      displayName: 'شركة ديل وان العقارية',
      logoUrl: null,
      sellerType: 'BUSINESS',
      verificationStatus: 'approved',
      verificationTier: 'BUSINESS_VERIFIED',
    },
    _count: { bookings: 0 },
    ...overrides,
  });

  beforeEach(() => {
    prisma = {
      user: { findUnique: jest.fn() },
      account: { findMany: jest.fn().mockResolvedValue([]), findUnique: jest.fn() },
      listing: { findUnique: jest.fn() },
      propertyViewing: {
        create: jest.fn(),
        findUnique: jest.fn(),
        findUniqueOrThrow: jest.fn(),
        findMany: jest.fn(),
        count: jest.fn(),
        update: jest.fn(),
        updateMany: jest.fn(),
      },
      propertyViewingBooking: {
        findUnique: jest.fn(),
        findMany: jest.fn(),
        create: jest.fn(),
        update: jest.fn(),
        count: jest.fn(),
      },
      propertyViewingReport: {
        create: jest.fn(),
      },
      outboxEvent: {
        create: jest.fn().mockResolvedValue({ id: 'evt-1' }),
      },
      $queryRaw: jest.fn(),
      $transaction: jest.fn(async (cb: any) => cb(prisma)),
    };

    service = new ViewingsService(prisma);
  });

  it('creates a viewing for an approved seller who owns the published real estate property', async () => {
    prisma.user.findUnique.mockResolvedValue({
      id: sellerUserId,
      isActive: true,
      deletedAt: null,
      moderationStatus: 'active',
      sellerStatus: 'APPROVED',
    });
    prisma.listing.findUnique.mockResolvedValue({
      id: propertyId,
      accountId,
      title: 'شقة 180م',
      moderationStatus: 'approved',
      publicationStatus: 'published',
      availabilityStatus: 'available',
      deletedAt: null,
      fullAddress: 'التجمع الخامس',
      category: { slug: 'apartments', parent: { slug: 'real-estate' } },
      account: {
        id: accountId,
        ownerUserId: sellerUserId,
        isActive: true,
        deletedAt: null,
        verificationStatus: 'approved',
        members: [],
      },
      area: null,
    });
    prisma.propertyViewing.create.mockResolvedValue(makeViewingRecord());

    const result = await service.createViewing(sellerUserId, {
      propertyId,
      title: 'معاينة مفتوحة لشقة بالتجمع',
      viewingType: PropertyViewingType.PHYSICAL,
      scheduledDate: futureDate,
      startTime: '14:00',
      endTime: '15:30',
      capacity: 5,
    });

    expect(result.id).toBe(viewingId);
    expect(result.propertyId).toBe(propertyId);
    expect(result.capacity).toBe(5);
    expect(result.availableSlots).toBe(5);
    expect(prisma.outboxEvent.create).toHaveBeenCalledTimes(1);
  });

  it('rejects normal non-seller user trying to create a viewing', async () => {
    prisma.user.findUnique.mockResolvedValue({
      id: buyerUserId,
      isActive: true,
      deletedAt: null,
      moderationStatus: 'active',
      sellerStatus: 'NOT_REQUESTED',
    });

    await expect(
      service.createViewing(buyerUserId, {
        propertyId,
        title: 'محاولة غير مصرح بها',
        viewingType: PropertyViewingType.PHYSICAL,
        scheduledDate: futureDate,
        startTime: '14:00',
        endTime: '15:00',
        capacity: 5,
      }),
    ).rejects.toThrow(ForbiddenException);
  });

  it('rejects seller trying to create a viewing for another seller property', async () => {
    prisma.user.findUnique.mockResolvedValue({
      id: otherSellerUserId,
      isActive: true,
      deletedAt: null,
      moderationStatus: 'active',
      sellerStatus: 'APPROVED',
    });
    prisma.listing.findUnique.mockResolvedValue({
      id: propertyId,
      accountId,
      title: 'شقة شخص آخر',
      moderationStatus: 'approved',
      publicationStatus: 'published',
      availabilityStatus: 'available',
      deletedAt: null,
      category: { slug: 'apartments', parent: { slug: 'real-estate' } },
      account: {
        id: accountId,
        ownerUserId: sellerUserId,
        isActive: true,
        deletedAt: null,
        verificationStatus: 'approved',
        members: [],
      },
      area: null,
    });

    await expect(
      service.createViewing(otherSellerUserId, {
        propertyId,
        title: 'معاينة لعقار آخر',
        viewingType: PropertyViewingType.PHYSICAL,
        scheduledDate: futureDate,
        startTime: '14:00',
        endTime: '15:00',
        capacity: 5,
      }),
    ).rejects.toThrow(ForbiddenException);
  });

  it('books a slot transactionally and decrements availableSlots', async () => {
    prisma.$queryRaw.mockResolvedValue([
      {
        id: viewingId,
        property_id: propertyId,
        seller_id: sellerUserId,
        seller_account_id: accountId,
        title: 'معاينة مفتوحة',
        scheduled_date: new Date(`${futureDate}T00:00:00.000Z`),
        start_time: '14:00',
        end_time: '15:30',
        starts_at: new Date(`${futureDate}T11:00:00.000Z`),
        ends_at: new Date(`${futureDate}T12:30:00.000Z`),
        capacity: 5,
        available_slots: 2,
        status: PropertyViewingStatus.SCHEDULED,
      },
    ]);
    prisma.listing.findUnique.mockResolvedValue({
      id: propertyId,
      moderationStatus: 'approved',
      publicationStatus: 'published',
      availabilityStatus: 'available',
      deletedAt: null,
      account: { ownerUserId: sellerUserId, members: [] },
    });
    prisma.propertyViewingBooking.findUnique.mockResolvedValue(null);
    prisma.propertyViewingBooking.create.mockResolvedValue({
      id: 'booking-1',
      viewingId,
      userId: buyerUserId,
      status: PropertyViewingBookingStatus.CONFIRMED,
      notes: 'سأحضر في الموعد',
      bookedAt: new Date(),
    });
    prisma.propertyViewing.update.mockResolvedValue({
      availableSlots: 1,
      capacity: 5,
    });

    const res = await service.bookViewing(viewingId, buyerUserId, {
      notes: 'سأحضر في الموعد',
    });

    expect(res.booking.status).toBe(PropertyViewingBookingStatus.CONFIRMED);
    expect(res.availableSlots).toBe(1);
    expect(prisma.outboxEvent.create).toHaveBeenCalledTimes(2);
  });

  it('prevents duplicate booking for the same user on the same viewing', async () => {
    prisma.$queryRaw.mockResolvedValue([
      {
        id: viewingId,
        property_id: propertyId,
        seller_id: sellerUserId,
        seller_account_id: accountId,
        title: 'معاينة مفتوحة',
        scheduled_date: new Date(`${futureDate}T00:00:00.000Z`),
        start_time: '14:00',
        end_time: '15:30',
        starts_at: new Date(`${futureDate}T11:00:00.000Z`),
        ends_at: new Date(`${futureDate}T12:30:00.000Z`),
        capacity: 5,
        available_slots: 2,
        status: PropertyViewingStatus.SCHEDULED,
      },
    ]);
    prisma.listing.findUnique.mockResolvedValue({
      id: propertyId,
      moderationStatus: 'approved',
      publicationStatus: 'published',
      availabilityStatus: 'available',
      deletedAt: null,
      account: { ownerUserId: sellerUserId, members: [] },
    });
    prisma.propertyViewingBooking.findUnique.mockResolvedValue({
      id: 'booking-1',
      status: PropertyViewingBookingStatus.CONFIRMED,
    });

    await expect(service.bookViewing(viewingId, buyerUserId, {})).rejects.toThrow(
      ConflictException,
    );
  });

  it('prevents overbooking when capacity is full (availableSlots == 0)', async () => {
    prisma.$queryRaw.mockResolvedValue([
      {
        id: viewingId,
        property_id: propertyId,
        seller_id: sellerUserId,
        seller_account_id: accountId,
        title: 'معاينة ممتلئة',
        scheduled_date: new Date(`${futureDate}T00:00:00.000Z`),
        start_time: '14:00',
        end_time: '15:30',
        starts_at: new Date(`${futureDate}T11:00:00.000Z`),
        ends_at: new Date(`${futureDate}T12:30:00.000Z`),
        capacity: 5,
        available_slots: 0,
        status: PropertyViewingStatus.SCHEDULED,
      },
    ]);
    prisma.listing.findUnique.mockResolvedValue({
      id: propertyId,
      moderationStatus: 'approved',
      publicationStatus: 'published',
      availabilityStatus: 'available',
      deletedAt: null,
      account: { ownerUserId: sellerUserId, members: [] },
    });
    prisma.propertyViewingBooking.findUnique.mockResolvedValue(null);

    await expect(service.bookViewing(viewingId, buyerUserId, {})).rejects.toThrow(
      ConflictException,
    );
  });

  it('cancels buyer booking and restores available slot', async () => {
    prisma.$queryRaw.mockResolvedValue([
      {
        id: viewingId,
        property_id: propertyId,
        seller_id: sellerUserId,
        seller_account_id: accountId,
        title: 'معاينة مفتوحة',
        scheduled_date: new Date(`${futureDate}T00:00:00.000Z`),
        start_time: '14:00',
        end_time: '15:30',
        starts_at: new Date(`${futureDate}T11:00:00.000Z`),
        ends_at: new Date(`${futureDate}T12:30:00.000Z`),
        capacity: 5,
        available_slots: 3,
        status: PropertyViewingStatus.SCHEDULED,
      },
    ]);
    prisma.propertyViewingBooking.findUnique.mockResolvedValue({
      id: 'booking-1',
      viewingId,
      userId: buyerUserId,
      status: PropertyViewingBookingStatus.CONFIRMED,
    });
    prisma.propertyViewingBooking.update.mockResolvedValue({
      id: 'booking-1',
      viewingId,
      status: PropertyViewingBookingStatus.CANCELLED,
      cancelledAt: new Date(),
      cancellationReason: 'تغيير في الموعد',
    });

    const res = await service.cancelBooking(viewingId, buyerUserId, {
      reason: 'تغيير في الموعد',
    });

    expect(res.availableSlots).toBe(4);
    expect(res.booking.status).toBe(PropertyViewingBookingStatus.CANCELLED);
    expect(prisma.outboxEvent.create).toHaveBeenCalledTimes(2);
  });

  it('auto-cancels active viewings and notifies buyers when property becomes unavailable', async () => {
    prisma.propertyViewing.findMany.mockResolvedValue([
      {
        id: viewingId,
        propertyId,
        sellerId: sellerUserId,
        title: 'معاينة شقة',
        bookings: [{ userId: buyerUserId }],
      },
    ]);

    const count = await service.cancelActiveViewingsForProperty(
      propertyId,
      'PROPERTY_DELETED',
    );

    expect(count).toBe(1);
    expect(prisma.propertyViewing.updateMany).toHaveBeenCalled();
    expect(prisma.outboxEvent.create).toHaveBeenCalledTimes(2); // seller + 1 buyer
  });

  it('rejects endTime before startTime', async () => {
    prisma.user.findUnique.mockResolvedValue({
      id: sellerUserId,
      isActive: true,
      deletedAt: null,
      moderationStatus: 'active',
      sellerStatus: 'APPROVED',
    });

    await expect(
      service.createViewing(sellerUserId, {
        propertyId,
        title: 'موعد غير صالح',
        viewingType: PropertyViewingType.PHYSICAL,
        scheduledDate: futureDate,
        startTime: '16:00',
        endTime: '15:00',
        capacity: 5,
      }),
    ).rejects.toThrow(BadRequestException);
  });
});
