import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/business_center/presentation/providers/business_conversations_provider.dart';
import 'package:market_space/features/business_center/presentation/widgets/common/business_center_state_widgets.dart';

class BusinessConversationsSummaryWidget extends ConsumerWidget {
  const BusinessConversationsSummaryWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final convAsync = ref.watch(businessConversationsProvider);

    return BusinessCenterSectionShell(
      key: const Key('business_conversations_summary_widget'),
      title: isArabic ? 'محادثات النشاط التجاري' : 'Business Conversations',
      icon: Icons.chat_bubble_outline_rounded,
      trailing: TextButton(
        onPressed: () => context.push(RouteNames.conversations),
        child: Text(isArabic ? 'فتح المحادثات' : 'Open Chat'),
      ),
      child: convAsync.when(
        loading: () => const BusinessCenterLoadingWidget(),
        error: (_, _) => BusinessCenterErrorWidget(
          message: isArabic
              ? 'فشل تحميل المحادثات'
              : 'Failed to load conversations',
          onRetry: () => ref.invalidate(businessConversationsProvider),
        ),
        data: (data) {
          if (data.items.isEmpty) {
            return BusinessCenterEmptyWidget(
              icon: Icons.forum_outlined,
              title: isArabic
                  ? 'لا توجد محادثات تجارية بعد'
                  : 'No business conversations yet',
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isArabic
                    ? 'المحادثات غير المقروءة: ${data.unreadCount}'
                    : 'Unread conversations: ${data.unreadCount}',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: DealOneTokens.textSecondaryOf(context),
                ),
              ),
              const SizedBox(height: 6),
              ...data.items
                  .take(3)
                  .map(
                    (c) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        c.customerName,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: DealOneTokens.textPrimaryOf(context),
                        ),
                      ),
                      subtitle: Text(
                        '${c.listingTitle}${c.lastMessageText != null ? ' — ${c.lastMessageText}' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: DealOneTokens.textSecondaryOf(context),
                        ),
                      ),
                      trailing: c.unreadMessagesCount > 0
                          ? CircleAvatar(
                              radius: 10,
                              backgroundColor: DealOneTokens.navy,
                              child: Text(
                                '${c.unreadMessagesCount}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.white,
                                ),
                              ),
                            )
                          : null,
                      onTap: () => context.push(
                        c.id.isNotEmpty
                            ? '/conversations/${c.id}'
                            : RouteNames.conversations,
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}
