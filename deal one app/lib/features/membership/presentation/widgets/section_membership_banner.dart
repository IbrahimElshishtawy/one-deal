import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';
import 'package:market_space/features/membership/domain/entities/membership_entities.dart';
import 'package:market_space/features/membership/presentation/providers/membership_providers.dart';

/// Reusable, section-aware membership invitation / status card.
///
/// - When [showWhenApproved] is false (default for section Home pages),
///   renders [SizedBox.shrink] for APPROVED users so the Home feed stays clean.
/// - For NOT_APPLIED, DRAFT, PENDING, UNDER_REVIEW, NEEDS_MORE_INFORMATION,
///   REJECTED, and SUSPENDED, displays the exact contextual status and action.
class SectionMembershipBanner extends ConsumerWidget {
  final String sectionSlug;
  final bool showWhenApproved;
  final EdgeInsetsGeometry? padding;

  const SectionMembershipBanner({
    super.key,
    required this.sectionSlug,
    this.showWhenApproved = false,
    this.padding,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (!session.isAuthenticated) {
      return const SizedBox.shrink();
    }

    final normalized = MapCategoryRegistry.normalizeSlug(sectionSlug);
    final item = ref.watch(sectionMembershipBySlugProvider(normalized));
    if (item == null) {
      return const SizedBox.shrink();
    }

    if (item.isApproved && !showWhenApproved) {
      return const SizedBox.shrink();
    }

    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hPad = context.horizontalScreenPadding;

    final config = _visualForStatus(item, isArabic, isDark);

    return Padding(
      key: Key('section_membership_banner_$normalized'),
      padding: padding ?? EdgeInsets.fromLTRB(hPad, 8, hPad, 6),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: config.bgColor,
          borderRadius: AppRadii.lg,
          border: Border.all(color: config.borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: config.iconBgColor,
                    borderRadius: AppRadii.md,
                  ),
                  child: Icon(config.icon, color: config.accentColor, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        config.title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: DealOneTokens.textPrimaryOf(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        config.subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.35,
                          color: DealOneTokens.textSecondaryOf(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (config.actionLabel != null) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  key: Key('section_membership_action_$normalized'),
                  onPressed: () {
                    if (item.status == SectionMembershipStatus.suspended) {
                      context.push(RouteNames.myMemberships);
                      return;
                    }
                    if (item.isApproved) {
                      final mode =
                          normalized == MapCategoryRegistry.servicesSlug
                          ? 'services'
                          : normalized ==
                                MapCategoryRegistry.buildingMaterialsSlug
                          ? 'products'
                          : 'listings';
                      context.push(
                        RouteNames.sellerManagementFor(normalized, mode),
                      );
                      return;
                    }
                    context.push(RouteNames.sectionOnboardingFor(normalized));
                  },
                  icon: Icon(config.actionIcon, size: 18),
                  label: Text(config.actionLabel!),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: config.accentColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: AppRadii.md),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  _BannerVisual _visualForStatus(
    SectionMembershipItemEntity item,
    bool isArabic,
    bool isDark,
  ) {
    final surface = isDark ? const Color(0xFF1A1D24) : Colors.white;
    final border = isDark ? const Color(0xFF2B313D) : const Color(0xFFE2E8F0);

    switch (item.status) {
      case SectionMembershipStatus.notApplied:
        return _BannerVisual(
          icon: Icons.storefront_rounded,
          accentColor: DealOneTokens.navy,
          iconBgColor: DealOneTokens.navy.withValues(
            alpha: isDark ? 0.28 : 0.10,
          ),
          bgColor: surface,
          borderColor: border,
          title: item.section.joinCta(isArabic),
          subtitle: isArabic
              ? 'قدّم طلبك للانضمام وإدارة نشاطك بشكل مستقل داخل قسم ${item.section.nameAr}.'
              : 'Apply independently to publish and manage your business inside ${item.section.nameEn}.',
          actionLabel: isArabic ? 'ابدأ طلب الانضمام' : 'Apply Now',
          actionIcon: Icons.arrow_forward_rounded,
        );

      case SectionMembershipStatus.draft:
        return _BannerVisual(
          icon: Icons.edit_note_rounded,
          accentColor: DealOneTokens.navy,
          iconBgColor: DealOneTokens.navy.withValues(alpha: 0.14),
          bgColor: surface,
          borderColor: border,
          title: isArabic
              ? 'مسودة طلب انضمام غير مكتملة'
              : 'Incomplete Application Draft',
          subtitle: isArabic
              ? 'استكمل بيانات ومستندات طلبك لقسم ${item.section.nameAr} ثم أرسله للمراجعة.'
              : 'Complete your application details and documents for ${item.section.nameEn}.',
          actionLabel: isArabic ? 'استكمال الطلب' : 'Continue Application',
          actionIcon: Icons.play_arrow_rounded,
        );

      case SectionMembershipStatus.pending:
      case SectionMembershipStatus.underReview:
        return _BannerVisual(
          icon: Icons.hourglass_top_rounded,
          accentColor: const Color(0xFFD97706),
          iconBgColor: const Color(0xFFD97706).withValues(alpha: 0.15),
          bgColor: surface,
          borderColor: const Color(0xFFD97706).withValues(alpha: 0.4),
          title: item.status == SectionMembershipStatus.underReview
              ? (isArabic
                    ? 'طلبك قيد المراجعة حالياً'
                    : 'Application Under Review')
              : (isArabic
                    ? 'تم استلام طلب الانضمام'
                    : 'Application Pending Review'),
          subtitle: isArabic
              ? 'فريق ديل وان يراجع طلبك لقسم ${item.section.nameAr}. سيتم إشعارك فور اتخاذ القرار.'
              : 'Deal One team is reviewing your ${item.section.nameEn} application.',
        );

      case SectionMembershipStatus.needsMoreInformation:
        final msg = item.latestApplication?.requestedInfoMessage;
        return _BannerVisual(
          icon: Icons.info_outline_rounded,
          accentColor: const Color(0xFFEA580C),
          iconBgColor: const Color(0xFFEA580C).withValues(alpha: 0.15),
          bgColor: surface,
          borderColor: const Color(0xFFEA580C).withValues(alpha: 0.5),
          title: isArabic
              ? 'مطلوب استكمال معلومات إضافية'
              : 'More Information Required',
          subtitle: (msg != null && msg.isNotEmpty)
              ? msg
              : (isArabic
                    ? 'يرجى تحديث البيانات والمستندات المطلوبة وإعادة إرسال الطلب.'
                    : 'Please update the requested fields/documents and resubmit.'),
          actionLabel: isArabic ? 'تعديل وإعادة الإرسال' : 'Update & Resubmit',
          actionIcon: Icons.refresh_rounded,
        );

      case SectionMembershipStatus.rejected:
        final reason = item.latestApplication?.rejectionReason;
        return _BannerVisual(
          icon: Icons.cancel_outlined,
          accentColor: const Color(0xFFDC2626),
          iconBgColor: const Color(0xFFDC2626).withValues(alpha: 0.14),
          bgColor: surface,
          borderColor: const Color(0xFFDC2626).withValues(alpha: 0.45),
          title: isArabic ? 'تم رفض طلب الانضمام' : 'Application Rejected',
          subtitle: (reason != null && reason.isNotEmpty)
              ? (isArabic ? 'السبب: $reason' : 'Reason: $reason')
              : (isArabic
                    ? 'يمكنك مراجعة الملاحظات وإعادة التقديم.'
                    : 'You can review the feedback and resubmit.'),
          actionLabel: isArabic ? 'إعادة التقديم' : 'Resubmit Application',
          actionIcon: Icons.replay_rounded,
        );

      case SectionMembershipStatus.suspended:
        final reason = item.suspensionReason;
        return _BannerVisual(
          icon: Icons.block_rounded,
          accentColor: const Color(0xFFDC2626),
          iconBgColor: const Color(0xFFDC2626).withValues(alpha: 0.14),
          bgColor: surface,
          borderColor: const Color(0xFFDC2626).withValues(alpha: 0.5),
          title: isArabic
              ? 'العضوية موقوفة في هذا القسم'
              : 'Membership Suspended',
          subtitle: (reason != null && reason.isNotEmpty)
              ? (isArabic ? 'السبب: $reason' : 'Reason: $reason')
              : (isArabic
                    ? 'تم إيقاف صلاحيات النشر مؤقتاً. تواصل مع الدعم الفني.'
                    : 'Publishing permissions are suspended. Contact support.'),
          actionLabel: isArabic
              ? 'عرض التفاصيل والدعم'
              : 'View Details & Support',
          actionIcon: Icons.support_agent_rounded,
        );

      case SectionMembershipStatus.approved:
        return _BannerVisual(
          icon: Icons.verified_rounded,
          accentColor: const Color(0xFF16A34A),
          iconBgColor: const Color(0xFF16A34A).withValues(alpha: 0.14),
          bgColor: surface,
          borderColor: const Color(0xFF16A34A).withValues(alpha: 0.4),
          title: item.activityName(isArabic) ?? item.section.name(isArabic),
          subtitle: isArabic
              ? 'عضوية مفعّلة ومعتمدة'
              : 'Approved business membership',
          actionLabel: isArabic ? 'فتح لوحة القسم' : 'Open Section Dashboard',
          actionIcon: Icons.dashboard_rounded,
        );

      case SectionMembershipStatus.expired:
        return _BannerVisual(
          icon: Icons.schedule_rounded,
          accentColor: const Color(0xFFD97706),
          iconBgColor: const Color(0xFFD97706).withValues(alpha: 0.14),
          bgColor: surface,
          borderColor: const Color(0xFFD97706).withValues(alpha: 0.4),
          title: isArabic ? 'انتهت صلاحية العضوية' : 'Membership Expired',
          subtitle: isArabic
              ? 'جدّد عضويتك لاستعادة صلاحيات النشر.'
              : 'Renew your membership to restore publishing permissions.',
          actionLabel: isArabic ? 'تجديد العضوية' : 'Renew Membership',
          actionIcon: Icons.autorenew_rounded,
        );
    }
  }
}

class _BannerVisual {
  final IconData icon;
  final Color accentColor;
  final Color iconBgColor;
  final Color bgColor;
  final Color borderColor;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final IconData? actionIcon;

  const _BannerVisual({
    required this.icon,
    required this.accentColor,
    required this.iconBgColor,
    required this.bgColor,
    required this.borderColor,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.actionIcon,
  });
}
