import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../../core/database/prisma.service';
import { BusinessConversationsQueryDto } from '../dto/business-center.dto';
import { BusinessContextHelper } from './business-context.helper';

@Injectable()
export class BusinessConversationsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly ctxHelper: BusinessContextHelper,
  ) {}

  async getConversations(
    userId: string,
    query: BusinessConversationsQueryDto,
  ) {
    const ctx = await this.ctxHelper.resolveContext(userId);
    const filteredSection = this.ctxHelper.assertSectionAccessible(
      ctx,
      query.sectionSlug,
    );

    if (ctx.accountIds.length === 0 || ctx.approvedSections.length === 0) {
      return { unreadCount: 0, items: [], total: 0 };
    }

    const conversations = await this.prisma.conversation.findMany({
      where: {
        sellerAccountId: { in: ctx.accountIds },
        status: 'open',
      },
      orderBy: { lastMessageAt: 'desc' },
      take: 40,
      include: {
        buyer: { select: { id: true, fullName: true, avatarUrl: true } },
        listing: {
          select: {
            id: true,
            title: true,
            category: {
              select: {
                slug: true,
                parent: {
                  select: { slug: true, parent: { select: { slug: true } } },
                },
              },
            },
          },
        },
        messages: {
          where: { senderUserId: { not: userId }, readAt: null },
          select: { id: true },
        },
      },
    });

    const authorized = conversations
      .map((c) => {
        const sectionSlug = this.ctxHelper.resolveSectionSlugFromCategory(
          c.listing?.category,
        );
        return {
          id: c.id,
          sectionSlug,
          listingId: c.listingId,
          listingTitle: c.listing?.title ?? '',
          customerName: c.buyer?.fullName ?? 'Customer',
          customerAvatarUrl: c.buyer?.avatarUrl ?? null,
          lastMessageText: c.lastMessageText,
          lastMessageAt: c.lastMessageAt,
          unreadMessagesCount: c.messages.length,
        };
      })
      .filter((item) => {
        if (!ctx.approvedSections.includes(item.sectionSlug)) return false;
        if (filteredSection && item.sectionSlug !== filteredSection) return false;
        return true;
      });

    const unreadCount = authorized.filter((c) => c.unreadMessagesCount > 0).length;
    const limit = query.limit ?? 10;

    return {
      unreadCount,
      items: authorized.slice(0, limit),
      total: authorized.length,
    };
  }
}
