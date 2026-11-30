import {
  BadRequestException,
  ForbiddenException,
  NotFoundException,
} from '@nestjs/common';
import { SupportService } from './support.service';

describe('SupportService (FAQ, Support Tickets & Legal Content)', () => {
  let service: SupportService;
  let prisma: any;

  beforeEach(() => {
    prisma = {
      cmsItem: {
        findMany: jest.fn(),
        findFirst: jest.fn(),
      },
      supportTicket: {
        findMany: jest.fn(),
        count: jest.fn(),
        findUnique: jest.fn(),
        create: jest.fn(),
      },
      listing: {
        findFirst: jest.fn(),
      },
      auditLog: {
        create: jest.fn().mockResolvedValue({ id: 'a-1' }),
      },
      $transaction: jest.fn((fn: any) => fn(prisma)),
    };

    service = new SupportService(prisma);
  });

  it('creates a support ticket linked to the authenticated user', async () => {
    prisma.supportTicket.create.mockResolvedValue({
      id: 't-1',
      userId: 'u-1',
      subject: 'Login issue',
      description: 'Cannot refresh session on Android.',
      category: 'technical',
      status: 'OPEN',
    });

    const ticket = await service.createTicket('u-1', {
      subject: 'Login issue',
      description: 'Cannot refresh session on Android.',
      category: 'technical',
    });

    expect(ticket.id).toBe('t-1');
    expect(prisma.supportTicket.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({ userId: 'u-1', category: 'technical' }),
      }),
    );
  });

  it('rejects ticket creation if relatedListingId does not exist', async () => {
    prisma.listing.findFirst.mockResolvedValue(null);

    await expect(
      service.createTicket('u-1', {
        subject: 'Bad listing',
        description: 'This listing has misleading details.',
        category: 'complaint',
        relatedListingId: '11111111-1111-1111-1111-111111111111',
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('enforces ownership when fetching a single ticket', async () => {
    prisma.supportTicket.findUnique.mockResolvedValue({
      id: 't-1',
      userId: 'other-user',
    });

    await expect(service.getTicketById('u-1', 't-1')).rejects.toThrow(
      ForbiddenException,
    );
  });

  it('throws NotFoundException when ticket does not exist', async () => {
    prisma.supportTicket.findUnique.mockResolvedValue(null);
    await expect(service.getTicketById('u-1', 'missing')).rejects.toThrow(
      NotFoundException,
    );
  });

  it('returns official CMS legal content when published', async () => {
    prisma.cmsItem.findFirst.mockResolvedValue({
      slug: 'terms',
      titleAr: 'الشروط والأحكام',
      titleEn: 'Terms & Conditions',
      bodyAr: 'نص رسمي',
      bodyEn: 'Official text',
      revisions: [{ v: 1 }],
      updatedAt: new Date('2026-11-30T00:00:00Z'),
    });

    const doc = await service.getLegalDocument('terms');
    expect(doc.isOfficialContent).toBe(true);
    expect(doc.requiresLegalApproval).toBe(false);
    expect(doc.version).toBe('v2.0');
  });

  it('flags requiresLegalApproval when no published legal CMS item exists', async () => {
    prisma.cmsItem.findFirst.mockResolvedValue(null);

    const doc = await service.getLegalDocument('privacy');
    expect(doc.isOfficialContent).toBe(false);
    expect(doc.requiresLegalApproval).toBe(true);
    expect(doc.bodyAr).toBeNull();
  });
});
