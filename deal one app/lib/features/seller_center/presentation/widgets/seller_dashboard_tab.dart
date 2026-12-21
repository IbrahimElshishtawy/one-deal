import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' as intl;
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/navigation/config/deal_one_navigation_tokens.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/seller_center/application/providers/seller_center_providers.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';
import 'package:market_space/features/seller_center/presentation/widgets/seller_department_switcher_bar.dart';
import 'package:market_space/shared/widgets/app_loading_indicator.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Formats integer counts with thousands separators (e.g. `5744` → `5,744`).
String formatSellerDashboardCount(int value) {
  return intl.NumberFormat('#,##0', 'en_US').format(value);
}

/// Formats a relative timestamp from [timestamp] against [now].
String formatRelativeConversationTime(
  DateTime? timestamp, {
  required bool isArabic,
  DateTime? now,
}) {
  if (timestamp == null) return '';
  final refNow = now ?? DateTime.now();
  final diff = refNow.difference(timestamp);
  if (diff.isNegative || diff.inMinutes < 1) {
    return isArabic ? 'الآن' : 'Now';
  }
  if (diff.inMinutes < 60) {
    return isArabic ? 'منذ ${diff.inMinutes} د' : '${diff.inMinutes}m ago';
  }
  if (diff.inHours < 24) {
    if (diff.inHours == 1) return isArabic ? 'منذ ساعة' : '1h ago';
    return isArabic ? 'منذ ${diff.inHours} س' : '${diff.inHours}h ago';
  }
  if (diff.inDays == 1) {
    return isArabic ? 'أمس' : 'Yesterday';
  }
  if (diff.inDays < 7) {
    return isArabic ? 'منذ ${diff.inDays} أيام' : '${diff.inDays}d ago';
  }
  final local = timestamp.toLocal();
  return '${local.day}/${local.month}';
}

class SellerDashboardTab extends ConsumerWidget {
  final ValueChanged<int> onJumpToTab;

  const SellerDashboardTab({super.key, required this.onJumpToTab});

  static const Color _accentAmber = Color(0xFFF59E0B);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final dashboardAsync = ref.watch(sellerDashboardProvider);

    return RefreshIndicator(
      color: DealOneTokens.navy,
      onRefresh: () async {
        ref.invalidate(sellerDashboardProvider);
      },
      child: dashboardAsync.when(
        loading: () => const Center(child: DealOneDotLoader(dotSize: 9)),
        error: (err, _) => DealOneErrorStateView(
          error: err,
          onRetry: () => ref.invalidate(sellerDashboardProvider),
        ),
        data: (data) {
          final s = data.summary;
          final top3Listings = data.topListings.take(3).toList();
          final sortedConversations =
              List<SellerInboxConversationEntity>.from(data.recentConversations)
                ..sort((a, b) {
                  final at = a.lastMessageAt;
                  final bt = b.lastMessageAt;
                  if (at == null && bt == null) return 0;
                  if (at == null) return 1;
                  if (bt == null) return -1;
                  return bt.compareTo(at);
                });
          final top3Conversations = sortedConversations.take(3).toList();

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              DealOneBottomNavTokens.safeScrollBottomPadding(context),
            ),
            children: [
              const SellerDepartmentSwitcherBar(),
              // 1. Compact KPI Summary Grid (no outer padding, tight spacing)
              GridView(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  mainAxisExtent: 100,
                ),
                children: [
                  _KpiCard(
                    title: isArabic ? 'الإعلانات النشطة' : 'Active Ads',
                    value:
                        '${formatSellerDashboardCount(s.activeAds)} / ${formatSellerDashboardCount(s.totalAds)}',
                    icon: Icons.campaign_outlined,
                    onTap: () => onJumpToTab(1),
                  ),
                  _KpiCard(
                    title: isArabic ? 'إجمالي المشاهدات' : 'Total Views',
                    value: formatSellerDashboardCount(s.totalViews),
                    icon: Icons.visibility_outlined,
                    onTap: () => onJumpToTab(8),
                  ),
                  _KpiCard(
                    title: isArabic ? 'استفسارات معلقة' : 'Pending Inquiries',
                    value: formatSellerDashboardCount(s.pendingInquiries),
                    icon: Icons.mark_chat_unread_outlined,
                    highlight: s.pendingInquiries > 0,
                    onTap: () => onJumpToTab(4),
                  ),
                  _KpiCard(
                    title: isArabic ? 'صفقات مكتملة' : 'Completed Deals',
                    value: formatSellerDashboardCount(s.completedDealsCount),
                    icon: Icons.verified_outlined,
                    onTap: () => onJumpToTab(5),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 2. Compact Single-Row Property Statuses (4 items in 1 horizontal row)
              _SectionHeader(
                title: isArabic ? 'حالات العقارات' : 'Property Status',
                actionLabel: isArabic ? 'إدارة العقارات' : 'Manage Properties',
                onAction: () => onJumpToTab(1),
              ),
              const SizedBox(height: 6),
              Row(
                key: const Key('seller_overview_status_row'),
                children: [
                  Expanded(
                    child: _CompactStatusTile(
                      key: const Key('status_tile_pending'),
                      label: isArabic ? 'قيد المراجعة' : 'Review',
                      count: formatSellerDashboardCount(s.pendingAds),
                      accentColor: _accentAmber,
                      onTap: () => onJumpToTab(1),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _CompactStatusTile(
                      key: const Key('status_tile_rejected'),
                      label: isArabic ? 'مرفوضة' : 'Rejected',
                      count: formatSellerDashboardCount(s.rejectedAds),
                      accentColor: const Color(0xFFEF4444),
                      onTap: () => onJumpToTab(1),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _CompactStatusTile(
                      key: const Key('status_tile_sold'),
                      label: isArabic ? 'مباعة أو مؤجرة' : 'Sold/Rent',
                      count: formatSellerDashboardCount(s.soldOrRentedAds),
                      accentColor: const Color(0xFF22C55E),
                      onTap: () => onJumpToTab(1),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _CompactStatusTile(
                      key: const Key('status_tile_drafts'),
                      label: isArabic ? 'مسودات' : 'Drafts',
                      count: formatSellerDashboardCount(s.draftAds),
                      accentColor: const Color(0xFF60A5FA),
                      onTap: () => onJumpToTab(1),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 3. Top 3 Listings Performance with 48x48 real thumbnails
              _SectionHeader(
                title: isArabic ? 'أداء الإعلانات' : 'Top Advertisements',
                actionLabel: isArabic ? 'عرض الكل' : 'View All',
                onAction: () => onJumpToTab(1),
              ),
              const SizedBox(height: 6),
              if (top3Listings.isEmpty)
                _EmptyCard(
                  text: isArabic
                      ? 'لم تقم بإضافة إعلانات بعد.'
                      : 'No advertisements created yet.',
                )
              else
                ...top3Listings.map(
                  (ad) => _PerformanceListingCard(
                    ad: ad,
                    isArabic: isArabic,
                    onTap: () => context.push('/listings/${ad.id}'),
                  ),
                ),
              const SizedBox(height: 14),

              // 4. Top 3 Recent Conversations with Unified 3-line Card
              _SectionHeader(
                title: isArabic ? 'أحدث المحادثات' : 'Recent Conversations',
                actionLabel: isArabic ? 'صندوق الوارد' : 'Inbox',
                onAction: () => onJumpToTab(4),
              ),
              const SizedBox(height: 6),
              if (top3Conversations.isEmpty)
                _EmptyCard(
                  text: isArabic
                      ? 'لا توجد محادثات عملاء حتى الآن.'
                      : 'No customer conversations yet.',
                )
              else
                ...top3Conversations.map(
                  (conv) => _UnifiedConversationCard(
                    conversation: conv,
                    isArabic: isArabic,
                    onTap: () => context.push('/conversations/${conv.id}'),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _CompactStatusTile extends StatelessWidget {
  final String label;
  final String count;
  final Color accentColor;
  final VoidCallback onTap;

  const _CompactStatusTile({
    super.key,
    required this.label,
    required this.count,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: DealOneTokens.cardSurfaceOf(context),
      borderRadius: AppRadii.md,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.md,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: AppRadii.md,
            border: Border.all(color: DealOneTokens.cardBorderOf(context)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: accentColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      count,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: DealOneTokens.textPrimaryOf(context),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: DealOneTokens.textSecondaryOf(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PerformanceListingCard extends StatelessWidget {
  final SellerListingItemEntity ad;
  final bool isArabic;
  final VoidCallback onTap;

  const _PerformanceListingCard({
    required this.ad,
    required this.isArabic,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final thumb = ad.thumbnailUrl;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: DealOneTokens.cardSurfaceOf(context),
        borderRadius: AppRadii.md,
        child: InkWell(
          key: Key('overview_perf_item_${ad.id}'),
          onTap: onTap,
          borderRadius: AppRadii.md,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: AppRadii.md,
              border: Border.all(color: DealOneTokens.cardBorderOf(context)),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: thumb != null && thumb.isNotEmpty
                        ? AppNetworkImage(imageUrl: thumb, fit: BoxFit.cover)
                        : Container(
                            color: DealOneTokens.pageBgOf(context),
                            child: Icon(
                              Icons.home_work_outlined,
                              size: 20,
                              color: DealOneTokens.textSecondaryOf(context),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ad.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: DealOneTokens.textPrimaryOf(context),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${formatSellerDashboardCount(ad.viewsCount)} ${isArabic ? 'مشاهدة' : 'views'} • ${formatSellerDashboardCount(ad.favoritesCount)} ${isArabic ? 'مفضلة' : 'favs'} • ${formatSellerDashboardCount(ad.inquiriesCount)} ${isArabic ? 'استفسار' : 'inquiries'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: DealOneTokens.textSecondaryOf(context),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  isArabic
                      ? Icons.chevron_left_rounded
                      : Icons.chevron_right_rounded,
                  size: 18,
                  color: DealOneTokens.textSecondaryOf(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UnifiedConversationCard extends StatelessWidget {
  final SellerInboxConversationEntity conversation;
  final bool isArabic;
  final VoidCallback onTap;

  const _UnifiedConversationCard({
    required this.conversation,
    required this.isArabic,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final relativeTime = formatRelativeConversationTime(
      conversation.lastMessageAt,
      isArabic: isArabic,
    );
    final preview = conversation.lastMessageText.trim().isNotEmpty
        ? conversation.lastMessageText.trim()
        : (isArabic ? 'لا توجد رسائل بعد' : 'No messages yet');

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: DealOneTokens.cardSurfaceOf(context),
        borderRadius: AppRadii.md,
        child: InkWell(
          key: Key('overview_conv_item_${conversation.id}'),
          onTap: onTap,
          borderRadius: AppRadii.md,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: AppRadii.md,
              border: Border.all(color: DealOneTokens.cardBorderOf(context)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: DealOneTokens.navy,
                  child: Text(
                    conversation.customerName.isNotEmpty
                        ? conversation.customerName[0].toUpperCase()
                        : 'C',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Line 1: Customer name + relative time + unread badge
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              conversation.customerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: DealOneTokens.textPrimaryOf(context),
                              ),
                            ),
                          ),
                          if (relativeTime.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            Text(
                              relativeTime,
                              style: TextStyle(
                                fontSize: 11,
                                color: DealOneTokens.textSecondaryOf(context),
                              ),
                            ),
                          ],
                          if (conversation.unreadCount > 0) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: const BoxDecoration(
                                color: Color(0xFFD97706),
                                borderRadius: AppRadii.full,
                              ),
                              child: Text(
                                '${conversation.unreadCount}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      // Line 2: Associated property title in subtle amber
                      if (conversation.listingTitle.trim().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          conversation.listingTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFF59E0B),
                          ),
                        ),
                      ],
                      // Line 3: Last message preview
                      const SizedBox(height: 2),
                      Text(
                        preview,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: DealOneTokens.textSecondaryOf(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final bool highlight;
  final VoidCallback onTap;

  const _KpiCard({
    required this.title,
    required this.value,
    required this.icon,
    this.highlight = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return Material(
      color: DealOneTokens.cardSurfaceOf(context),
      borderRadius: AppRadii.lg,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.lg,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: AppRadii.lg,
            border: Border.all(
              color: highlight
                  ? const Color(0xFFD97706)
                  : DealOneTokens.cardBorderOf(context),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: DealOneTokens.textSecondaryOf(context),
                      ),
                    ),
                  ),
                  Icon(
                    icon,
                    size: 18,
                    color: highlight
                        ? const Color(0xFFD97706)
                        : (isDark ? Colors.white70 : DealOneTokens.navy),
                  ),
                ],
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  value,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: DealOneTokens.textPrimaryOf(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    const actionColor = Color(0xFFF59E0B);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: DealOneTokens.textPrimaryOf(context),
            ),
          ),
        ),
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: actionColor,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            minimumSize: const Size(0, 34),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          onPressed: onAction,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                actionLabel,
                style: const TextStyle(
                  color: actionColor,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 2),
              Icon(
                isArabic
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                size: 16,
                color: actionColor,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final String text;
  const _EmptyCard({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: DealOneTokens.cardDecoration(context),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 12.5,
          color: DealOneTokens.textSecondaryOf(context),
        ),
      ),
    );
  }
}
