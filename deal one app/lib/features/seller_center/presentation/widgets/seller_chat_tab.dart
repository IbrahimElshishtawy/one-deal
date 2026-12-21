import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/navigation/config/deal_one_navigation_tokens.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/seller_center/application/providers/seller_center_providers.dart';
import 'package:market_space/shared/widgets/app_loading_indicator.dart';

class SellerChatTab extends ConsumerStatefulWidget {
  const SellerChatTab({super.key});

  @override
  ConsumerState<SellerChatTab> createState() => _SellerChatTabState();
}

class _SellerChatTabState extends ConsumerState<SellerChatTab> {
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final unreadOnly = ref.watch(sellerInboxUnreadOnlyProvider);
    final inboxState = ref.watch(sellerInboxConversationsProvider);
    final controller = ref.read(sellerInboxConversationsProvider.notifier);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    hintText: isArabic
                        ? 'ابحث بالعميل أو الإعلان...'
                        : 'Search by customer or ad...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: AppRadii.md),
                  ),
                  onChanged: (value) {
                    ref.read(sellerInboxSearchDraftProvider.notifier).state =
                        value;
                    _searchDebounce?.cancel();
                    _searchDebounce = Timer(
                      const Duration(milliseconds: 300),
                      () {
                        if (!mounted) return;
                        ref.read(sellerInboxSearchProvider.notifier).state =
                            value;
                      },
                    );
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              FilterChip(
                label: Text(
                  isArabic ? 'غير مقروءة' : 'Unread',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: unreadOnly
                        ? const Color(0xFFF59E0B)
                        : DealOneTokens.textPrimaryOf(context),
                  ),
                ),
                selected: unreadOnly,
                showCheckmark: false,
                selectedColor: const Color(0xFFF59E0B).withValues(alpha: 0.16),
                backgroundColor: DealOneTokens.cardSurfaceOf(context),
                side: BorderSide(
                  color: unreadOnly
                      ? const Color(0xFFF59E0B)
                      : DealOneTokens.cardBorderOf(context),
                ),
                onSelected: (v) =>
                    ref.read(sellerInboxUnreadOnlyProvider.notifier).state = v,
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: DealOneTokens.navy,
            onRefresh: () => controller.loadInitial(isRefresh: true),
            child: inboxState.isLoadingInitial && inboxState.items.isEmpty
                ? const Center(child: DealOneDotLoader(dotSize: 9))
                : inboxState.error != null && inboxState.items.isEmpty
                ? DealOneErrorStateView(
                    error: inboxState.error!,
                    onRetry: controller.loadInitial,
                  )
                : inboxState.items.isEmpty
                ? DealOneEmptyStateView(
                    icon: Icons.forum_outlined,
                    title: isArabic ? 'لا توجد محادثات' : 'No Conversations',
                    description: isArabic
                        ? 'عندما يتواصل معك العملاء بخصوص إعلاناتك ستظهر محادثاتهم هنا.'
                        : 'Customer messages regarding your ads will appear here.',
                  )
                : ListView.separated(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.lg,
                      DealOneBottomNavTokens.safeScrollBottomPadding(context),
                    ),
                    itemCount:
                        inboxState.items.length +
                        (inboxState.hasMore ||
                                inboxState.isLoadingMore ||
                                inboxState.error != null
                            ? 1
                            : 0),
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      if (index == inboxState.items.length) {
                        if (inboxState.isLoadingMore) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(AppSpacing.md),
                              child: CircularProgressIndicator.adaptive(),
                            ),
                          );
                        }
                        return TextButton(
                          onPressed: controller.loadMore,
                          child: Text(
                            isArabic
                                ? (inboxState.error != null
                                      ? 'إعادة المحاولة'
                                      : 'عرض المزيد من المحادثات')
                                : (inboxState.error != null
                                      ? 'Retry'
                                      : 'Load more conversations'),
                          ),
                        );
                      }

                      final conv = inboxState.items[index];
                      return Container(
                        decoration: DealOneTokens.cardDecoration(context),
                        child: ListTile(
                          onTap: () =>
                              context.push('/conversations/${conv.id}'),
                          leading: CircleAvatar(
                            backgroundColor: DealOneTokens.navy,
                            child: Text(
                              conv.customerName.isNotEmpty
                                  ? conv.customerName[0].toUpperCase()
                                  : 'C',
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                          title: Text(
                            conv.customerName,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: DealOneTokens.textPrimaryOf(context),
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                conv.listingTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFFD97706),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                conv.lastMessageText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: DealOneTokens.textSecondaryOf(context),
                                ),
                              ),
                            ],
                          ),
                          trailing: conv.unreadCount > 0
                              ? CircleAvatar(
                                  radius: 12,
                                  backgroundColor: const Color(0xFFD97706),
                                  child: Text(
                                    '${conv.unreadCount}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                )
                              : const Icon(Icons.chevron_right_rounded),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}
