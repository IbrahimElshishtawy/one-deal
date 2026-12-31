import { BadRequestException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { VideoService } from './video.service';

describe('VideoService (Hardened)', () => {
  const makeService = () => {
    const prisma: any = {
      listing: { findMany: jest.fn() },
      listingMedia: { updateMany: jest.fn() },
    };
    const config: any = {
      get: jest.fn((_k: string, d: any) => d),
    } as unknown as ConfigService;

    return {
      prisma,
      service: new VideoService(prisma, config),
    };
  };

  it('enforces moderationStatus=approved, deletedAt=null, isAdminSuspended=false, and active account in getVideoFeed', async () => {
    const { prisma, service } = makeService();
    prisma.listing.findMany.mockResolvedValue([]);

    await service.getVideoFeed(undefined, 10, 'real-estate');

    expect(prisma.listing.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({
          publicationStatus: 'published',
          moderationStatus: 'approved',
          deletedAt: null,
          isAdminSuspended: false,
          account: { isActive: true, deletedAt: null },
        }),
      }),
    );
  });

  it('throws BadRequestException on invalid cursor', async () => {
    const { service } = makeService();
    await expect(service.getVideoFeed('not-a-valid-date', 10)).rejects.toThrow(
      BadRequestException,
    );
  });

  it('computes nextCursor from the last returned item (not the limit+1 peek item)', async () => {
    const { prisma, service } = makeService();
    const d1 = new Date('2026-12-30T10:00:00.000Z');
    const d2 = new Date('2026-12-30T09:00:00.000Z');
    const d3 = new Date('2026-12-30T08:00:00.000Z');

    const makeRow = (id: string, refreshedAt: Date) => ({
      id,
      title: `Listing ${id}`,
      price: 100,
      currency: 'EGP',
      listingKind: 'sale',
      refreshedAt,
      attributes: {},
      media: [
        {
          publicUrl: 'https://videodelivery.net/x/manifest/video.m3u8',
          storageKey: 'x',
        },
      ],
      category: { slug: 'cars', nameAr: 'سيارات', nameEn: 'Cars' },
      area: {
        nameAr: 'A',
        city: { nameAr: 'C', governorate: { nameAr: 'G' } },
      },
      account: { owner: { id: 'u1', fullName: 'Seller', avatarUrl: null } },
    });

    prisma.listing.findMany.mockResolvedValue([
      makeRow('1', d1),
      makeRow('2', d2),
      makeRow('3', d3),
    ]);

    const res = await service.getVideoFeed(undefined, 2);
    expect(res.items).toHaveLength(2);
    expect(res.nextCursor).toBe(d2.toISOString());
  });
});
