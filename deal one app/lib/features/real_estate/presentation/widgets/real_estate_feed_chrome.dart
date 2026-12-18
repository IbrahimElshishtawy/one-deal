import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/loading/deal_one_shimmer.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';
import 'package:market_space/features/membership/domain/entities/membership_entities.dart';
import 'package:market_space/features/membership/presentation/providers/membership_providers.dart';
import 'package:market_space/features/real_estate/presentation/providers/real_estate_view_mode_provider.dart';

/// Compact single-row bar for Live Property Previews (`معاينات حية`).
/// Replaces oversized banners so properties appear immediately above the fold.
class RealEstateLivePreviewsBar extends StatelessWidget {
  final int availableCount;
  final VoidCallback onViewAllTap;

  const RealEstateLivePreviewsBar({
    super.key,
    required this.availableCount,
    required this.onViewAllTap,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hPad = context.horizontalScreenPadding;

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(hPad, 4, hPad, 6),
      child: Material(
        color: isDark
            ? AppColors.darkSurface
            : DealOneDesignColors.navy.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          key: const Key('real_estate_live_previews_bar'),
          onTap: onViewAllTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark
                    ? AppColors.darkBorder
                    : DealOneDesignColors.navy.withValues(alpha: 0.10),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: DealOneTokens.amberWarm.withValues(
                      alpha: isDark ? 0.20 : 0.14,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.live_tv_rounded,
                    size: 16,
                    color: DealOneTokens.amberWarm,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    isArabic ? 'معاينات حية' : 'Live Previews',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : DealOneDesignColors.navy,
                    ),
                  ),
                ),
                if (availableCount > 0) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: DealOneTokens.amberWarm.withValues(
                        alpha: isDark ? 0.22 : 0.15,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      isArabic ? '$availableCount متاح' : '$availableCount live',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? DealOneTokens.amberWarm
                            : DealOneTokens.amber,
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isArabic ? 'عرض الكل' : 'View All',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? const Color(0xFF93C5FD)
                            : DealOneDesignColors.navy,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 12,
                      color: isDark
                          ? const Color(0xFF93C5FD)
                          : DealOneDesignColors.navy,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Section title (`أحدث العقارات` + count) paired with the 3-mode View Switcher
/// (Grid, Compact List, Large Card).
class RealEstateSectionTitleBar extends ConsumerWidget {
  final int count;

  const RealEstateSectionTitleBar({super.key, required this.count});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hPad = context.horizontalScreenPadding;
    final activeMode = ref.watch(propertyViewModeProvider);

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(hPad, 4, hPad, 6),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    isArabic ? 'أحدث العقارات' : 'Latest Properties',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w900,
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : DealOneDesignColors.navy,
                    ),
                  ),
                ),
                if (count > 0) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkSurfaceElevated
                          : DealOneTokens.softTileBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : DealOneDesignColors.navy,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isDark
                    ? AppColors.darkBorder
                    : Colors.black.withValues(alpha: 0.08),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ViewModeButton(
                  key: const Key('view_mode_grid'),
                  icon: Icons.grid_view_rounded,
                  tooltip: isArabic ? 'عرض شبكة' : 'Grid View',
                  selected: activeMode == PropertyViewMode.grid,
                  onTap: () => ref
                      .read(propertyViewModeProvider.notifier)
                      .setMode(PropertyViewMode.grid),
                ),
                const SizedBox(width: 2),
                _ViewModeButton(
                  key: const Key('view_mode_list'),
                  icon: Icons.view_list_rounded,
                  tooltip: isArabic ? 'قائمة مضغوطة' : 'Compact List',
                  selected: activeMode == PropertyViewMode.list,
                  onTap: () => ref
                      .read(propertyViewModeProvider.notifier)
                      .setMode(PropertyViewMode.list),
                ),
                const SizedBox(width: 2),
                _ViewModeButton(
                  key: const Key('view_mode_large'),
                  icon: Icons.view_agenda_outlined,
                  tooltip: isArabic ? 'بطاقة كبيرة' : 'Large Card',
                  selected: activeMode == PropertyViewMode.large,
                  onTap: () => ref
                      .read(propertyViewModeProvider.notifier)
                      .setMode(PropertyViewMode.large),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewModeButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;

  const _ViewModeButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: selected
            ? (isDark ? const Color(0xFF2B4268) : DealOneDesignColors.navy)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(7),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(7),
          child: SizedBox(
            width: 32,
            height: 30,
            child: Icon(
              icon,
              size: 17,
              color: selected
                  ? Colors.white
                  : (isDark ? AppColors.darkTextSecondary : Colors.black54),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact, dismissible inline promotion card for Real Estate seller onboarding.
/// Placed inside the property feed (after the 3rd or 4th listing) instead of
/// crowding the top of the buyer screen.
class RealEstateSellerPromoCard extends ConsumerWidget {
  final String sectionSlug;

  const RealEstateSellerPromoCard({super.key, required this.sectionSlug});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (!session.isAuthenticated) return const SizedBox.shrink();

    final dismissed = ref.watch(realEstatePromoDismissedProvider);
    if (dismissed) return const SizedBox.shrink();

    final normalized = MapCategoryRegistry.normalizeSlug(sectionSlug);
    final item = ref.watch(sectionMembershipBySlugProvider(normalized));
    if (item == null || item.isApproved) return const SizedBox.shrink();

    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hPad = context.horizontalScreenPadding;

    final (title, subtitle, actionLabel) = _copyForStatus(item, isArabic);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 6),
      child: Dismissible(
        key: Key('real_estate_seller_promo_dismissible_$normalized'),
        direction: DismissDirection.horizontal,
        onDismissed: (_) =>
            ref.read(realEstatePromoDismissedProvider.notifier).dismiss(),
        child: Container(
          key: Key('section_membership_banner_$normalized'),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : Colors.white,
            borderRadius: AppRadii.md,
            border: Border.all(
              color: isDark
                  ? AppColors.darkBorder
                  : DealOneDesignColors.navy.withValues(alpha: 0.12),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: DealOneTokens.amberWarm.withValues(
                    alpha: isDark ? 0.18 : 0.12,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.storefront_rounded,
                  size: 20,
                  color: DealOneTokens.amberWarm,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : DealOneDesignColors.navy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textMutedOf(context),
                      ),
                    ),
                  ],
                ),
              ),
              if (actionLabel != null) ...[
                const SizedBox(width: 8),
                TextButton(
                  key: Key('section_membership_action_$normalized'),
                  onPressed: () {
                    if (item.status == SectionMembershipStatus.suspended) {
                      context.push(RouteNames.myMemberships);
                      return;
                    }
                    context.push(RouteNames.sectionOnboardingFor(normalized));
                  },
                  style: TextButton.styleFrom(
                    backgroundColor: DealOneDesignColors.navy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  child: Text(
                    actionLabel,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 4),
              IconButton(
                key: const Key('real_estate_promo_dismiss'),
                onPressed: () => ref
                    .read(realEstatePromoDismissedProvider.notifier)
                    .dismiss(),
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: AppColors.textMutedOf(context),
                ),
                padding: const EdgeInsets.all(4),
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                tooltip: isArabic ? 'إغلاق' : 'Dismiss',
              ),
            ],
          ),
        ),
      ),
    );
  }

  (String, String, String?) _copyForStatus(
    SectionMembershipItemEntity item,
    bool isArabic,
  ) {
    switch (item.status) {
      case SectionMembershipStatus.notApplied:
        return (
          item.section.joinCta(isArabic),
          isArabic
              ? 'اعرض عقاراتك وتواصل مباشرة مع المشترين'
              : 'List your properties and reach buyers directly',
          isArabic ? 'انضم' : 'Join',
        );
      case SectionMembershipStatus.draft:
        return (
          isArabic ? 'استكمل طلب تاجر العقارات' : 'Complete Your Application',
          isArabic
              ? 'مسودة طلبك جاهزة للاستكمال والإرسال'
              : 'Your application draft is ready to finish',
          isArabic ? 'استكمال' : 'Continue',
        );
      case SectionMembershipStatus.pending:
      case SectionMembershipStatus.underReview:
        return (
          isArabic ? 'طلبك قيد المراجعة' : 'Application Under Review',
          isArabic
              ? 'سيتم إشعارك فور تفعيل عضويتك العقارية'
              : 'We will notify you once approved',
          null,
        );
      case SectionMembershipStatus.needsMoreInformation:
        return (
          isArabic ? 'مطلوب استكمال بيانات' : 'More Info Needed',
          isArabic
              ? 'حدّث المستندات المطلوبة لإعادة المراجعة'
              : 'Update requested documents to proceed',
          isArabic ? 'تحديث' : 'Update',
        );
      case SectionMembershipStatus.rejected:
        return (
          isArabic ? 'تم رفض طلب الانضمام' : 'Application Rejected',
          isArabic
              ? 'راجع الملاحظات وأعد التقديم بسهولة'
              : 'Review feedback and resubmit anytime',
          isArabic ? 'إعادة' : 'Resubmit',
        );
      case SectionMembershipStatus.suspended:
        return (
          isArabic ? 'العضوية موقوفة مؤقتاً' : 'Membership Suspended',
          isArabic
              ? 'عرض التفاصيل أو التواصل مع الدعم'
              : 'View details or contact support',
          isArabic ? 'التفاصيل' : 'Details',
        );
      case SectionMembershipStatus.expired:
        return (
          isArabic ? 'انتهت صلاحية العضوية' : 'Membership Expired',
          isArabic
              ? 'جدّد عضويتك لاستعادة صلاحيات النشر'
              : 'Renew to restore publishing access',
          isArabic ? 'تجديد' : 'Renew',
        );
      case SectionMembershipStatus.approved:
        return ('', '', null);
    }
  }
}

/// Layout-matched shimmer skeleton for all three [PropertyViewMode]s.
class RealEstateFeedSkeleton extends StatelessWidget {
  final PropertyViewMode mode;

  const RealEstateFeedSkeleton({super.key, required this.mode});

  @override
  Widget build(BuildContext context) {
    final hPad = context.horizontalScreenPadding;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : Colors.white;
    final border = isDark
        ? AppColors.darkBorder
        : Colors.black.withValues(alpha: 0.06);

    switch (mode) {
      case PropertyViewMode.grid:
        return DealOneShimmer(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 4),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 4,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                mainAxisExtent: 256,
              ),
              itemBuilder: (_, _) => Container(
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: border),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const DealOneShimmerBox(
                      width: double.infinity,
                      height: 128,
                      borderRadius: BorderRadius.zero,
                    ),
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          DealOneShimmerBox(width: 90, height: 14),
                          SizedBox(height: 6),
                          DealOneShimmerBox(width: double.infinity, height: 12),
                          SizedBox(height: 6),
                          DealOneShimmerBox(width: 70, height: 10),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

      case PropertyViewMode.list:
        return DealOneShimmer(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 4),
            child: Column(
              children: List.generate(
                4,
                (_) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: border),
                  ),
                  child: Row(
                    children: [
                      const DealOneShimmerBox(
                        width: 98,
                        height: 98,
                        borderRadius: BorderRadius.all(Radius.circular(10)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            DealOneShimmerBox(width: 110, height: 15),
                            SizedBox(height: 8),
                            DealOneShimmerBox(
                              width: double.infinity,
                              height: 13,
                            ),
                            SizedBox(height: 6),
                            DealOneShimmerBox(width: 120, height: 11),
                            SizedBox(height: 8),
                            DealOneShimmerBox(width: 140, height: 11),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

      case PropertyViewMode.large:
        return DealOneShimmer(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 4),
            child: Column(
              children: List.generate(
                2,
                (_) => Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      AspectRatio(
                        aspectRatio: 16 / 9,
                        child: DealOneShimmerBox(
                          width: double.infinity,
                          height: double.infinity,
                          borderRadius: BorderRadius.all(Radius.circular(12)),
                        ),
                      ),
                      SizedBox(height: 10),
                      DealOneShimmerBox(width: 130, height: 16),
                      SizedBox(height: 8),
                      DealOneShimmerBox(width: double.infinity, height: 14),
                      SizedBox(height: 6),
                      DealOneShimmerBox(width: 150, height: 12),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
    }
  }
}
