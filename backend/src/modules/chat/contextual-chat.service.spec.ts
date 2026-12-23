import {
  BadRequestException,
  ForbiddenException,
} from '@nestjs/common';
import { ChatService } from './chat.service';

describe('ChatService — Phase 2 Contextual & General Store Conversations', () => {
  let service: ChatService;
  let prisma: any;

  beforeEach(() => {
    prisma = {
      sellerBusinessProfile: { findUnique: jest.fn() },
      bundleDefinition: { findFirst: jest.fn() },
      order: { findUnique: jest.fn() },
      quotation: { findUnique: jest.fn() },
      conversation: {
        findFirst: jest.fn(),
        findUnique: jest.fn(),
        create: jest.fn(),
        update: jest.fn(),
      },
      message: {
        findFirst: jest.fn(),
        create: jest.fn(),
      },
      outboxEvent: { create: jest.fn() },
      $transaction: jest.fn((fn) => fn(prisma)),
    };
    service = new ChatService(prisma);
  });

  it('creates a GENERAL_STORE conversation and prevents duplicates on repeat call', async () => {
    prisma.sellerBusinessProfile.findUnique.mockResolvedValue({
      id: 'biz-1',
      accountId: 'acc-1',
      account: { id: 'acc-1', ownerUserId: 'seller-1', isActive: true },
    });
    prisma.conversation.findFirst.mockResolvedValueOnce(null);
    prisma.conversation.create.mockResolvedValueOnce({
      id: 'conv-1',
      businessId: 'biz-1',
      contextType: 'GENERAL_STORE',
      contextId: null,
    });

    const first = await service.getOrCreateContextualConversation('buyer-1', {
      businessId: 'biz-1',
      contextType: 'GENERAL_STORE',
    });
    expect(first.id).toBe('conv-1');

    prisma.conversation.findFirst.mockResolvedValueOnce({
      id: 'conv-1',
      businessId: 'biz-1',
      contextType: 'GENERAL_STORE',
      contextId: null,
    });
    const second = await service.getOrCreateContextualConversation('buyer-1', {
      businessId: 'biz-1',
      contextType: 'GENERAL_STORE',
    });
    expect(second.id).toBe('conv-1');
    expect(prisma.conversation.create).toHaveBeenCalledTimes(1);
  });

  it('prevents a seller from starting a conversation with their own business', async () => {
    prisma.sellerBusinessProfile.findUnique.mockResolvedValue({
      id: 'biz-1',
      accountId: 'acc-1',
      account: { id: 'acc-1', ownerUserId: 'user-1', isActive: true },
    });

    await expect(
      service.getOrCreateContextualConversation('user-1', {
        businessId: 'biz-1',
        contextType: 'GENERAL_STORE',
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('blocks IDOR when buyer opens ORDER conversation for another user order', async () => {
    prisma.sellerBusinessProfile.findUnique.mockResolvedValue({
      id: 'biz-1',
      accountId: 'acc-1',
      account: { id: 'acc-1', ownerUserId: 'seller-1', isActive: true },
    });
    prisma.order.findUnique.mockResolvedValue({
      id: 'order-1',
      buyerUserId: 'other-buyer',
      sellerAccountId: 'acc-1',
    });

    await expect(
      service.getOrCreateContextualConversation('buyer-1', {
        businessId: 'biz-1',
        contextType: 'ORDER',
        contextId: 'order-1',
      }),
    ).rejects.toThrow(ForbiddenException);
  });

  it('rejects forged system messageType from clients', async () => {
    await expect(
      service.sendMessage(
        'conv-1',
        'buyer-1',
        'Fake system notice',
        undefined,
        'system',
      ),
    ).rejects.toThrow(ForbiddenException);
  });

  it('requires structured payload when sending non-text messageType', async () => {
    await expect(
      service.sendMessage(
        'conv-1',
        'buyer-1',
        'Product card',
        undefined,
        'product_card',
      ),
    ).rejects.toThrow(BadRequestException);
  });
});
