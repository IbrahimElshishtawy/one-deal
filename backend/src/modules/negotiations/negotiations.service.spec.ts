import { ConflictException, ForbiddenException } from '@nestjs/common';
import { NegotiationsService } from './negotiations.service';

describe('NegotiationsService', () => {
  let service: NegotiationsService;
  let prisma: any;

  const sampleThread = {
    id: 'th-1',
    buyerUserId: 'buyer-1',
    sellerAccountId: 'acc-1',
    transactionId: 'tx-1',
    status: 'OPEN',
  };

  beforeEach(() => {
    prisma = {
      negotiationThread: {
        findUnique: jest.fn(),
      },
      accountMember: {
        findFirst: jest.fn(),
      },
      negotiationMessage: {
        findMany: jest.fn(),
        findUnique: jest.fn(),
        create: jest.fn(),
      },
    };
    service = new NegotiationsService(prisma);
  });

  it('allows buyer participant to access thread', async () => {
    prisma.negotiationThread.findUnique.mockResolvedValue(sampleThread);
    const res = await service.getThread('buyer-1', 'th-1');
    expect(res.id).toBe('th-1');
    expect(res.transactionId).toBe('tx-1');
  });

  it('allows authorized seller account member to access thread', async () => {
    prisma.negotiationThread.findUnique.mockResolvedValue(sampleThread);
    prisma.accountMember.findFirst.mockResolvedValue({ id: 'mem-1' });
    const res = await service.getThread('seller-user-1', 'th-1');
    expect(res.id).toBe('th-1');
  });

  it('blocks unrelated user and other sellers from accessing thread (IDOR)', async () => {
    prisma.negotiationThread.findUnique.mockResolvedValue(sampleThread);
    prisma.accountMember.findFirst.mockResolvedValue(null);

    await expect(service.getThread('intruder', 'th-1')).rejects.toThrow(
      ForbiddenException,
    );
  });

  it('rejects new messages on closed threads', async () => {
    prisma.negotiationThread.findUnique.mockResolvedValue({
      ...sampleThread,
      status: 'CLOSED',
    });

    await expect(
      service.sendMessage('buyer-1', 'th-1', { body: 'Hello' }),
    ).rejects.toThrow(ConflictException);
  });

  it('returns existing message idempotently on duplicate clientMessageId', async () => {
    prisma.negotiationThread.findUnique.mockResolvedValue(sampleThread);
    prisma.negotiationMessage.findUnique.mockResolvedValue({
      id: 'msg-1',
      body: 'Hello',
      clientMessageId: 'cm-1',
    });

    const res = await service.sendMessage('buyer-1', 'th-1', {
      body: 'Hello',
      clientMessageId: 'cm-1',
    });

    expect(res.id).toBe('msg-1');
    expect(prisma.negotiationMessage.create).not.toHaveBeenCalled();
  });

  it('scopes cursor pagination strictly to threadId', async () => {
    prisma.negotiationThread.findUnique.mockResolvedValue(sampleThread);
    prisma.negotiationMessage.findMany.mockResolvedValue([
      { id: 'msg-1', threadId: 'th-1', body: 'Hi' },
    ]);

    const res = await service.listMessages('buyer-1', 'th-1', { limit: 10 });
    expect(res.data).toHaveLength(1);
    expect(prisma.negotiationMessage.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { threadId: 'th-1' },
      }),
    );
  });
});
