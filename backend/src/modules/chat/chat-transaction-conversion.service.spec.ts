import { ConflictException, ForbiddenException } from '@nestjs/common';
import { UnifiedTransactionStatus } from '@prisma/client';
import { ChatTransactionConversionService } from './chat-transaction-conversion.service';

describe('ChatTransactionConversionService', () => {
  let service: ChatTransactionConversionService;
  let prisma: any;
  let workflows: any;

  beforeEach(() => {
    prisma = {
      conversation: {
        findUnique: jest.fn(),
        updateMany: jest.fn(),
      },
      accountMember: { findFirst: jest.fn() },
      commerceTransaction: {
        findUnique: jest.fn(),
        create: jest.fn(),
      },
      negotiationThread: { create: jest.fn() },
      transactionParticipant: { createMany: jest.fn() },
      transactionEvent: { create: jest.fn() },
      outboxEvent: { create: jest.fn() },
      $transaction: jest.fn((cb: any) => cb(prisma)),
    };
    workflows = {
      getActiveWorkflow: jest.fn().mockResolvedValue({
        id: 'wf-ver-1',
        steps: [
          {
            stepKey: 'inquiry',
            mappedMainStatus: UnifiedTransactionStatus.INITIATED,
          },
        ],
      }),
    };
    service = new ChatTransactionConversionService(prisma, workflows);
  });

  it('blocks non-participant from converting a conversation', async () => {
    prisma.conversation.findUnique.mockResolvedValue({
      id: 'conv-1',
      buyerUserId: 'buyer-1',
      sellerAccountId: 'acc-1',
    });
    prisma.accountMember.findFirst.mockResolvedValue(null);

    await expect(
      service.startTransactionFromConversation('intruder', 'conv-1', {
        sectionSlug: 'cars',
      }),
    ).rejects.toThrow(ForbiddenException);
  });

  it('returns existing transaction idempotently when same idempotencyKey is reused', async () => {
    prisma.conversation.findUnique.mockResolvedValue({
      id: 'conv-1',
      buyerUserId: 'buyer-1',
      sellerAccountId: 'acc-1',
      activeTransactionId: 'tx-1',
    });
    prisma.commerceTransaction.findUnique.mockResolvedValue({
      id: 'tx-1',
      idempotencyKey: 'idem-1',
    });

    const res = await service.startTransactionFromConversation(
      'buyer-1',
      'conv-1',
      { sectionSlug: 'cars' },
      'idem-1',
    );

    expect(res.idempotent).toBe(true);
    expect(res.transaction.id).toBe('tx-1');
  });

  it('rejects concurrent duplicate conversion when conversation activeTransactionId lock fails', async () => {
    prisma.conversation.findUnique.mockResolvedValue({
      id: 'conv-1',
      buyerUserId: 'buyer-1',
      sellerAccountId: 'acc-1',
      activeTransactionId: null,
    });
    prisma.commerceTransaction.create.mockResolvedValue({ id: 'tx-new' });
    prisma.conversation.updateMany.mockResolvedValue({ count: 0 });

    await expect(
      service.startTransactionFromConversation(
        'buyer-1',
        'conv-1',
        { sectionSlug: 'cars' },
        'idem-2',
      ),
    ).rejects.toThrow(ConflictException);
  });
});
