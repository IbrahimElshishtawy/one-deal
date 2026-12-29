import { BadRequestException, NotFoundException } from '@nestjs/common';
import { EngineeringLocationType, EngineeringProviderKind } from '@prisma/client';
import { EngineeringFavoritesService } from './engineering-favorites.service';
import { EngineeringLocationsService } from './engineering-locations.service';

describe('EngineeringLocationsService (Phase 2)', () => {
  const userA = '11111111-1111-4111-8111-111111111111';
  const userB = '22222222-2222-4222-8222-222222222222';
  const locId = '33333333-3333-4333-8333-333333333333';

  let prisma: any;
  let service: EngineeringLocationsService;

  beforeEach(() => {
    prisma = {
      engineeringSavedLocation: {
        findMany: jest.fn(),
        count: jest.fn(),
        findFirst: jest.fn(),
        create: jest.fn(),
        update: jest.fn(),
        updateMany: jest.fn(),
        delete: jest.fn(),
      },
      $transaction: jest.fn((cb: (tx: any) => Promise<any>) => cb(prisma)),
    };
    service = new EngineeringLocationsService(prisma);
  });

  it('auto-marks first saved location as default and enforces sectionSlug=services', async () => {
    prisma.engineeringSavedLocation.count.mockResolvedValue(0);
    prisma.engineeringSavedLocation.create.mockResolvedValue({
      id: locId,
      userId: userA,
      sectionSlug: 'services',
      label: 'موقع المشروع',
      isDefault: true,
    });

    const result = await service.createLocation(userA, {
      label: 'موقع المشروع',
      locationType: EngineeringLocationType.PROJECT_SITE,
      address: 'التجمع الخامس، القاهرة الجديدة',
      latitude: 30.0074,
      longitude: 31.4913,
    });

    expect(result.isDefault).toBe(true);
    expect(prisma.engineeringSavedLocation.updateMany).toHaveBeenCalledWith({
      where: { userId: userA, sectionSlug: 'services', isDefault: true },
      data: { isDefault: false },
    });
  });

  it('blocks User B from updating or deleting User A saved location (IDOR protection)', async () => {
    prisma.engineeringSavedLocation.findFirst.mockResolvedValue(null);

    await expect(
      service.updateLocation(userB, locId, { label: 'Hacked' }),
    ).rejects.toThrow(NotFoundException);

    await expect(service.setDefaultLocation(userB, locId)).rejects.toThrow(
      NotFoundException,
    );

    await expect(service.deleteLocation(userB, locId)).rejects.toThrow(
      NotFoundException,
    );
  });

  it('clears previous default atomically when setting a new default location', async () => {
    prisma.engineeringSavedLocation.findFirst.mockResolvedValue({
      id: locId,
      userId: userA,
      isDefault: false,
    });
    prisma.engineeringSavedLocation.update.mockResolvedValue({
      id: locId,
      userId: userA,
      isDefault: true,
    });

    const res = await service.setDefaultLocation(userA, locId);
    expect(res.isDefault).toBe(true);
    expect(prisma.engineeringSavedLocation.updateMany).toHaveBeenCalledWith({
      where: {
        userId: userA,
        sectionSlug: 'services',
        isDefault: true,
        id: { not: locId },
      },
      data: { isDefault: false },
    });
  });
});

describe('EngineeringFavoritesService (Phase 2 — Section Isolation)', () => {
  const userA = '11111111-1111-4111-8111-111111111111';
  const listingId = '44444444-4444-4444-8444-444444444444';
  const accountId = '55555555-5555-4555-8555-555555555555';

  let prisma: any;
  let service: EngineeringFavoritesService;

  beforeEach(() => {
    prisma = {
      listing: { findFirst: jest.fn() },
      favorite: {
        findMany: jest.fn(),
        count: jest.fn(),
        upsert: jest.fn(),
        deleteMany: jest.fn(),
      },
      account: { findFirst: jest.fn() },
      engineeringProviderFavorite: {
        findMany: jest.fn(),
        count: jest.fn(),
        upsert: jest.fn(),
        deleteMany: jest.fn(),
      },
    };
    service = new EngineeringFavoritesService(prisma);
  });

  it('rejects cross-section listing (e.g. real-estate) when adding to Engineering Favorites', async () => {
    prisma.listing.findFirst.mockResolvedValue({
      id: listingId,
      publicationStatus: 'published',
      isAdminSuspended: false,
      category: { slug: 'apartments', parent: { slug: 'real-estate' } },
    });

    await expect(
      service.addServiceFavorite(userA, listingId),
    ).rejects.toThrow(BadRequestException);
    expect(prisma.favorite.upsert).not.toHaveBeenCalled();
  });

  it('rejects unpublished service listing', async () => {
    prisma.listing.findFirst.mockResolvedValue({
      id: listingId,
      publicationStatus: 'unpublished',
      isAdminSuspended: false,
      category: { slug: 'structural-design', parent: { slug: 'services' } },
    });

    await expect(
      service.addServiceFavorite(userA, listingId),
    ).rejects.toThrow(BadRequestException);
  });

  it('accepts published engineering service listing and upserts favorite', async () => {
    prisma.listing.findFirst.mockResolvedValue({
      id: listingId,
      publicationStatus: 'published',
      isAdminSuspended: false,
      category: { slug: 'structural-design', parent: { slug: 'services' } },
    });
    prisma.favorite.upsert.mockResolvedValue({ id: 'fav-1', userId: userA, listingId });

    const res = await service.addServiceFavorite(userA, listingId);
    expect(res.favorited).toBe(true);
    expect(res.sectionSlug).toBe('services');
  });

  it('rejects provider without approved services section membership', async () => {
    prisma.account.findFirst.mockResolvedValue({
      id: accountId,
      accountType: 'office',
      sectionMemberships: [],
    });

    await expect(
      service.addProviderFavorite(userA, accountId),
    ).rejects.toThrow(BadRequestException);
    expect(prisma.engineeringProviderFavorite.upsert).not.toHaveBeenCalled();
  });

  it('classifies approved office account as OFFICE and individual as ENGINEER', async () => {
    prisma.account.findFirst.mockResolvedValue({
      id: accountId,
      accountType: 'office',
      sectionMemberships: [{ id: 'mem-1' }],
    });
    prisma.engineeringProviderFavorite.upsert.mockResolvedValue({
      id: 'pfav-1',
      providerKind: EngineeringProviderKind.OFFICE,
    });

    const officeRes = await service.addProviderFavorite(userA, accountId);
    expect(officeRes.providerKind).toBe(EngineeringProviderKind.OFFICE);

    prisma.account.findFirst.mockResolvedValue({
      id: accountId,
      accountType: 'individual',
      sectionMemberships: [{ id: 'mem-2' }],
    });
    prisma.engineeringProviderFavorite.upsert.mockResolvedValue({
      id: 'pfav-2',
      providerKind: EngineeringProviderKind.ENGINEER,
    });

    const engRes = await service.addProviderFavorite(userA, accountId);
    expect(engRes.providerKind).toBe(EngineeringProviderKind.ENGINEER);
  });
});
