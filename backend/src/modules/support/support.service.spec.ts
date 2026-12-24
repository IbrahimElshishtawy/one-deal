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
        update: jest.fn(),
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

  it('creates a support ticket linked to the authenticated user with reference number and status history', async () => {
    prisma.supportTicket.create.mockImplementation(async ({ data }: any) => ({
      id: 't-1',
      ...data,
    }));

    const ticket = await service.createTicket('u-1', {
      subject: 'Login issue',
      description: 'Cannot refresh session on Android.',
      category: 'technical',
      subCategory: 'login_auth',
      stepsToReproduce: 'Open app and wait 15m',
      expectedBehavior: 'Session refreshes',
      actualBehavior: 'Logs out',
      deviceInfo: {
        appVersion: '1.0.0',
        buildNumber: '1',
        os: 'android',
        deviceModel: 'Pixel 8',
        locale: 'ar',
      },
    });

    expect(ticket.id).toBe('t-1');
    expect(ticket.referenceNumber).toMatch(/^DL1-TEC-\d{8}-[A-F0-9]{6}$/);
    expect(ticket.statusHistory).toHaveLength(1);
    expect(ticket.statusHistory[0].status).toBe('OPEN');
    expect(prisma.supportTicket.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          userId: 'u-1',
          category: 'technical',
          subCategory: 'login_auth',
        }),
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

  it('allows ticket owner to add a follow-up message and rejects closed tickets', async () => {
    prisma.supportTicket.findUnique.mockResolvedValue({
      id: 't-1',
      userId: 'u-1',
      status: 'OPEN',
      responses: [],
    });
    prisma.supportTicket.update.mockImplementation(async ({ data }: any) => ({
      id: 't-1',
      userId: 'u-1',
      status: 'OPEN',
      responses: data.responses,
    }));

    const updated = await service.addUserMessage('u-1', 't-1', {
      message: 'Adding more details here',
    });
    expect(updated.responses).toHaveLength(1);
    expect(updated.responses[0].senderType).toBe('user');

    prisma.supportTicket.findUnique.mockResolvedValue({
      id: 't-1',
      userId: 'u-1',
      status: 'CLOSED',
      responses: [],
    });
    await expect(
      service.addUserMessage('u-1', 't-1', { message: 'Still closed' }),
    ).rejects.toThrow(BadRequestException);
  });

  it('allows ticket owner to close their ticket and records status history', async () => {
    prisma.supportTicket.findUnique.mockResolvedValue({
      id: 't-1',
      userId: 'u-1',
      status: 'OPEN',
      statusHistory: [{ status: 'OPEN', changedAt: '2026-11-30T00:00:00Z', actorType: 'user' }],
    });
    prisma.supportTicket.update.mockImplementation(async ({ data }: any) => ({
      id: 't-1',
      userId: 'u-1',
      ...data,
    }));

    const closed = await service.closeTicketByUser('u-1', 't-1');
    expect(closed.status).toBe('CLOSED');
    expect(closed.statusHistory).toHaveLength(2);
    expect(closed.statusHistory[1].status).toBe('CLOSED');
  });

  it('allows admin to update ticket status and post official response', async () => {
    prisma.supportTicket.findUnique.mockResolvedValue({
      id: 't-1',
      userId: 'u-1',
      status: 'OPEN',
      statusHistory: [],
      responses: [],
    });
    prisma.supportTicket.update.mockImplementation(async ({ data }: any) => ({
      id: 't-1',
      userId: 'u-1',
      ...data,
    }));

    const updated = await service.updateTicketByAdmin(
      'staff-1',
      'Support Lead',
      't-1',
      {
        status: 'RESOLVED',
        responseMessage: 'Issue resolved.',
      },
    );

    expect(updated.status).toBe('RESOLVED');
    expect(updated.statusHistory).toHaveLength(1);
    expect(updated.responses).toHaveLength(1);
    expect(updated.responses[0].senderType).toBe('staff');
  });

  it('filters FAQ items by category and search query', async () => {
    prisma.cmsItem.findMany.mockResolvedValue([]);

    const byCat = await service.getFaq({ category: 'security' });
    expect(byCat.items.length).toBeGreaterThan(0);
    expect(byCat.items.every((i: any) => i.category === 'security')).toBe(true);

    const byQuery = await service.getFaq({ q: 'password' });
    expect(byQuery.items.length).toBeGreaterThan(0);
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

  it('returns official default legal document when no published legal CMS item exists', async () => {
    prisma.cmsItem.findFirst.mockResolvedValue(null);

    const doc = await service.getLegalDocument('privacy');
    expect(doc.isOfficialContent).toBe(true);
    expect(doc.requiresLegalApproval).toBe(false);
    expect(doc.bodyAr).toBeTruthy();
    expect(doc.bodyEn).toBeTruthy();
    expect(doc.draftSections).toEqual([]);
  });
});
