import { EnterpriseOpsService } from './enterprise-ops.service';

describe('EnterpriseOpsService', () => {
  let service: EnterpriseOpsService;
  let prisma: any;
  let audit: any;

  beforeEach(() => {
    prisma = {
      supportSlaPolicy: {
        count: jest.fn().mockResolvedValue(4),
        findMany: jest.fn().mockResolvedValue([
          { priority: 'URGENT', firstResponseMinutes: 10, resolutionMinutes: 60, escalationMinutes: 30 },
        ]),
      },
      supportTicket: {
        findMany: jest.fn().mockResolvedValue([]),
        create: jest.fn().mockResolvedValue({ id: 'tk-1', referenceNumber: 'TK-1', priority: 'high' }),
      },
      supportChatSession: {
        findUnique: jest.fn(),
        update: jest.fn().mockResolvedValue({}),
      },
      knowledgeBaseArticle: {
        findMany: jest.fn().mockResolvedValue([]),
      },
    };
    audit = { logEvent: jest.fn().mockResolvedValue(undefined) };
    service = new EnterpriseOpsService(prisma, audit);
  });

  it('computes overdue SLA tickets accurately from real timestamps', async () => {
    const twoHoursAgo = new Date(Date.now() - 120 * 60_000);
    prisma.supportTicket.findMany.mockResolvedValue([
      { id: 't1', status: 'open', priority: 'urgent', category: 'login', createdAt: twoHoursAgo, resolvedAt: null },
    ]);

    const res = await service.getSupportDashboard();
    expect(res.stats.total).toBe(1);
    expect(res.stats.open).toBe(1);
    expect(res.stats.overdueSla).toBe(1);
  });

  it('converts a support live chat session into a linked support ticket', async () => {
    prisma.supportChatSession.findUnique.mockResolvedValue({
      id: 'chat-1',
      userId: 'user-1',
      subject: 'Cannot upload image',
      assignedStaffId: 'staff-1',
      messages: [{ senderType: 'USER', body: 'Upload fails with 500' }],
    });

    const ticket = await service.convertSupportChatToTicket('chat-1', 'staff-1', '127.0.0.1');
    expect(ticket.id).toBe('tk-1');
    expect(prisma.supportChatSession.update).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { id: 'chat-1' },
        data: expect.objectContaining({ linkedTicketId: 'tk-1', status: 'CLOSED' }),
      }),
    );
  });
});
