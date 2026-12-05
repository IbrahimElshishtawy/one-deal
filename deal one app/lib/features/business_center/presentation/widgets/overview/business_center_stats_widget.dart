import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/features/business_center/presentation/providers/business_center_overview_provider.dart';
import 'package:market_space/features/business_center/presentation/widgets/common/business_center_state_widgets.dart';

class BusinessCenterStatsWidget extends ConsumerWidget {
  const BusinessCenterStatsWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final overviewAsync = ref.watch(businessCenterOverviewProvider);

    return BusinessCenterSectionShell(
      key: const Key('business_center_stats_widget'),
      title: isArabic ? 'نظرة عامة على الأداء' : 'Overview Statistics',
      icon: Icons.bar_chart_rounded,
      child: overviewAsync.when(
        loading: () => BusinessCenterLoadingWidget(
          label: isArabic
              ? 'جاري تحميل الإحصائيات...'
              : 'Loading statistics...',
        ),
        error: (_, _) => BusinessCenterErrorWidget(
          message: isArabic
              ? 'فشل تحميل إحصائيات النشاط'
              : 'Failed to load business statistics',
          onRetry: () => ref.invalidate(businessCenterOverviewProvider),
        ),
        data: (overview) {
          final s = overview.stats;
          final tiles = [
            _StatTile(
              label: isArabic ? 'إعلانات نشطة' : 'Active Listings',
              value: '${s.activeListings}',
              icon: Icons.check_circle_outline_rounded,
              color: const Color(0xFF16A34A),
            ),
            _StatTile(
              label: isArabic ? 'قيد المراجعة' : 'Pending',
              value: '${s.pendingListings}',
              icon: Icons.hourglass_top_rounded,
              color: const Color(0xFFD97706),
            ),
            _StatTile(
              label: isArabic ? 'استفسارات جديدة' : 'New Inquiries',
              value: '${s.newInquiries}',
              icon: Icons.inbox_rounded,
              color: const Color(0xFF2563EB),
            ),
            _StatTile(
              label: isArabic ? 'محادثات غير مقروءة' : 'Unread Chats',
              value: '${s.unreadConversations}',
              icon: Icons.chat_bubble_outline_rounded,
              color: const Color(0xFF7C3AED),
            ),
            _StatTile(
              label: isArabic ? 'إجمالي المشاهدات' : 'Total Views',
              value: '${s.totalListingViews}',
              icon: Icons.visibility_outlined,
              color: const Color(0xFF0891B2),
            ),
            _StatTile(
              label: isArabic ? 'أنشطة معتمدة' : 'Approved Activities',
              value: '${s.approvedBusinessActivities}',
              icon: Icons.verified_outlined,
              color: const Color(0xFF059669),
            ),
          ];

          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: tiles.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 2.25,
            ),
            itemBuilder: (context, index) => tiles[index],
          );
        },
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.04)
            : color.withValues(alpha: 0.06),
        borderRadius: AppRadii.md,
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : color.withValues(alpha: 0.18),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: DealOneTokens.textPrimaryOf(context),
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: DealOneTokens.textSecondaryOf(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
