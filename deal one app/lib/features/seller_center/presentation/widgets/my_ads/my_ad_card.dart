import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/design_system/deal_one_section_chrome.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/seller_center/domain/entities/my_ads_models.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Reusable Seller Advertisement Card for My Ads Management.
/// Displays key metadata and metrics while keeping status-specific actions
/// neatly inside the 3-dot overflow menu.
class MyAdCard extends StatelessWidget {
  final SellerListingItemEntity ad;
  final bool isBusy;
  final bool isSelectionMode;
  final bool isSelected;
  final VoidCallback? onTap;
  final VoidCallback? onToggleSelect;
  final ValueChanged<MyAdAction> onAction;

  const MyAdCard({
    super.key,
    required this.ad,
    this.isBusy = false,
    this.isSelectionMode = false,
    this.isSelected = false,
    this.onTap,
    this.onToggleSelect,
    required this.onAction,
  });

  ({String label, Color color}) _statusBadge(bool isArabic) {
    if (ad.isArchived) {
      return (label: isArabic ? 'مؤرشف' : 'Archived', color: Colors.blueGrey);
    }
    if (ad.isExpired) {
      return (label: isArabic ? 'منتهي' : 'Expired', color: Colors.deepOrange);
    }
    if (ad.isDraft) {
      return (label: isArabic ? 'مسودة' : 'Draft', color: AppColors.info);
    }
    if (ad.isPendingReview) {
      return (
        label: isArabic ? 'تحت المراجعة' : 'Pending Review',
        color: DealOneTokens.amberWarm,
      );
    }
    if (ad.isChangesRequired) {
      return (
        label: isArabic ? 'مطلوب تعديلات' : 'Changes Required',
        color: DealOneTokens.dangerRed,
      );
    }
    if (ad.isRejected) {
      return (
        label: isArabic ? 'مرفوض' : 'Rejected',
        color: DealOneTokens.dangerRed,
      );
    }
    if (ad.isPaused) {
      return (
        label: isArabic ? 'متوقف مؤقتاً' : 'Paused',
        color: DealOneTokens.amberWarm,
      );
    }
    return (
      label: isArabic ? 'منشور' : 'Published',
      color: DealOneTokens.successGreen,
    );
  }

  String? _availabilityLabel(bool isArabic) {
    switch (ad.availabilityStatus.toLowerCase()) {
      case 'sold':
        return isArabic ? 'مباع' : 'Sold';
      case 'rented':
        return isArabic ? 'مؤجر' : 'Rented';
      case 'reserved':
        return isArabic ? 'محجوز' : 'Reserved';
      case 'out_of_stock':
        return isArabic ? 'نفد المخزون' : 'Out of Stock';
      default:
        return null;
    }
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    return '${local.year}/${local.month.toString().padLeft(2, '0')}/${local.day.toString().padLeft(2, '0')}';
  }

  ({String label, IconData icon, bool isDanger}) _actionMeta(
    MyAdAction action,
    bool isArabic,
  ) {
    switch (action) {
      case MyAdAction.viewDetails:
        return (
          label: isArabic ? 'عرض تفاصيل الإعلان' : 'View Details',
          icon: Icons.article_outlined,
          isDanger: false,
        );
      case MyAdAction.previewPublic:
        return (
          label: isArabic ? 'معاينة العرض العام' : 'Preview Public Listing',
          icon: Icons.open_in_new_rounded,
          isDanger: false,
        );
      case MyAdAction.viewInterestedBuyers:
        return (
          label: isArabic ? 'المشترون المهتمون' : 'Interested Buyers',
          icon: Icons.people_outline_rounded,
          isDanger: false,
        );
      case MyAdAction.viewPerformance:
        return (
          label: isArabic ? 'تفاصيل الأداء' : 'Performance',
          icon: Icons.bar_chart_rounded,
          isDanger: false,
        );
      case MyAdAction.viewRejection:
        return (
          label: isArabic ? 'عرض سبب الرفض' : 'View Rejection Reason',
          icon: Icons.report_problem_outlined,
          isDanger: true,
        );
      case MyAdAction.edit:
        return (
          label: isArabic ? 'تعديل الإعلان' : 'Edit Ad',
          icon: Icons.edit_outlined,
          isDanger: false,
        );
      case MyAdAction.submitForReview:
        return (
          label: ad.isRejected
              ? (isArabic ? 'إعادة الإرسال للمراجعة' : 'Resubmit for Review')
              : (isArabic ? 'إرسال للمراجعة' : 'Submit for Review'),
          icon: Icons.send_rounded,
          isDanger: false,
        );
      case MyAdAction.pause:
        return (
          label: isArabic ? 'إيقاف مؤقت' : 'Pause Ad',
          icon: Icons.pause_circle_outline_rounded,
          isDanger: false,
        );
      case MyAdAction.resume:
        return (
          label: isArabic ? 'إعادة النشر' : 'Resume Ad',
          icon: Icons.play_circle_outline_rounded,
          isDanger: false,
        );
      case MyAdAction.archive:
        return (
          label: isArabic ? 'أرشفة الإعلان' : 'Archive Ad',
          icon: Icons.archive_outlined,
          isDanger: false,
        );
      case MyAdAction.markSoldOrRented:
        final isRent = ad.listingKind.toLowerCase() == 'rent';
        return (
          label: isRent
              ? (isArabic ? 'تحديد كمؤجر' : 'Mark as Rented')
              : (isArabic ? 'تحديد كمباع' : 'Mark as Sold'),
          icon: Icons.sell_outlined,
          isDanger: false,
        );
      case MyAdAction.markAvailable:
        return (
          label: isArabic ? 'تحديد كمتاح' : 'Mark as Available',
          icon: Icons.check_circle_outline_rounded,
          isDanger: false,
        );
      case MyAdAction.renew:
        return (
          label: isArabic ? 'تجديد الإعلان' : 'Renew Ad',
          icon: Icons.autorenew_rounded,
          isDanger: false,
        );
      case MyAdAction.duplicateAsDraft:
        return (
          label: isArabic ? 'نسخ كمسودة جديدة' : 'Copy as New Draft',
          icon: Icons.copy_rounded,
          isDanger: false,
        );
      case MyAdAction.delete:
        return (
          label: ad.isDraft
              ? (isArabic ? 'حذف المسودة' : 'Delete Draft')
              : (isArabic ? 'حذف الإعلان' : 'Delete Ad'),
          icon: Icons.delete_outline_rounded,
          isDanger: true,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final badge = _statusBadge(isArabic);
    final availability = _availabilityLabel(isArabic);
    final actions = MyAdLifecycleRules.availableActionsFor(ad);
    final categoryLabel = isArabic ? ad.categoryNameAr : ad.categoryNameEn;
    final parentCategory = isArabic
        ? ad.parentCategoryNameAr
        : ad.parentCategoryNameEn;
    final fullCategory = (parentCategory != null && parentCategory.isNotEmpty)
        ? '$parentCategory • $categoryLabel'
        : categoryLabel;
    final displayDate = ad.createdAt ?? ad.updatedAt;

    return Material(
      color: DealOneTokens.cardSurfaceOf(context),
      borderRadius: AppRadii.lg,
      child: InkWell(
        key: Key('my_ad_card_${ad.id}'),
        borderRadius: AppRadii.lg,
        onTap: isSelectionMode ? onToggleSelect : onTap,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: AppRadii.lg,
            border: Border.all(
              color: isSelected
                  ? DealOneTokens.navy
                  : DealOneTokens.cardBorderOf(context),
              width: isSelected ? 1.6 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isSelectionMode)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: Checkbox(
                        key: Key('my_ad_checkbox_${ad.id}'),
                        value: isSelected,
                        onChanged: (_) => onToggleSelect?.call(),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  // Thumbnail
                  ClipRRect(
                    borderRadius: AppRadii.md,
                    child: SizedBox(
                      width: 78,
                      height: 78,
                      child:
                          (ad.thumbnailUrl != null &&
                              ad.thumbnailUrl!.trim().isNotEmpty)
                          ? AppNetworkImage(
                              imageUrl: ad.thumbnailUrl!,
                              fit: BoxFit.cover,
                            )
                          : Container(
                              color: DealOneTokens.softTileBgOf(context),
                              child: Icon(
                                Icons.image_outlined,
                                color: DealOneTokens.textSecondaryOf(context),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  // Info Column
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                ad.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  height: 1.25,
                                  color: DealOneTokens.textPrimaryOf(context),
                                ),
                              ),
                            ),
                            if (!isSelectionMode) ...[
                              const SizedBox(width: 4),
                              if (isBusy)
                                const Padding(
                                  padding: EdgeInsets.all(8),
                                  child: SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                )
                              else
                                PopupMenuButton<MyAdAction>(
                                  key: Key('my_ad_menu_${ad.id}'),
                                  padding: EdgeInsets.zero,
                                  icon: Icon(
                                    Icons.more_vert_rounded,
                                    size: 20,
                                    color: DealOneTokens.textSecondaryOf(
                                      context,
                                    ),
                                  ),
                                  onSelected: onAction,
                                  itemBuilder: (_) => actions.map((action) {
                                    final meta = _actionMeta(action, isArabic);
                                    return PopupMenuItem<MyAdAction>(
                                      key: Key(
                                        'my_ad_action_${ad.id}_${action.name}',
                                      ),
                                      value: action,
                                      child: Row(
                                        children: [
                                          Icon(
                                            meta.icon,
                                            size: 18,
                                            color: meta.isDanger
                                                ? DealOneTokens.dangerRed
                                                : DealOneTokens.textPrimaryOf(
                                                    context,
                                                  ),
                                          ),
                                          const SizedBox(width: 10),
                                          Flexible(
                                            child: Text(
                                              meta.label,
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: meta.isDanger
                                                    ? DealOneTokens.dangerRed
                                                    : null,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          formatDealOnePrice(
                            ad.price,
                            currency: ad.currency,
                            isArabic: isArabic,
                          ),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: DealOneTokens.amberWarm,
                          ),
                        ),
                        if (fullCategory.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            fullCategory,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: DealOneTokens.textSecondaryOf(context),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              // Status badges + date row
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _StatusPill(label: badge.label, color: badge.color),
                  if (availability != null)
                    _StatusPill(label: availability, color: Colors.purple),
                  if (ad.isExpiringSoon && ad.expiresAt != null)
                    _StatusPill(
                      label: isArabic
                          ? 'ينتهي قريباً: ${_formatDate(ad.expiresAt!)}'
                          : 'Expires soon: ${_formatDate(ad.expiresAt!)}',
                      color: Colors.deepOrange,
                    )
                  else if (ad.expiresAt != null && !ad.isArchived)
                    Text(
                      isArabic
                          ? 'ينتهي: ${_formatDate(ad.expiresAt!)}'
                          : 'Expires: ${_formatDate(ad.expiresAt!)}',
                      style: TextStyle(
                        fontSize: 11,
                        color: DealOneTokens.textSecondaryOf(context),
                      ),
                    ),
                  if (displayDate != null)
                    Text(
                      ad.isPendingReview
                          ? (isArabic
                                ? 'أُرسل: ${_formatDate(ad.updatedAt ?? displayDate)}'
                                : 'Submitted: ${_formatDate(ad.updatedAt ?? displayDate)}')
                          : _formatDate(displayDate),
                      style: TextStyle(
                        fontSize: 11,
                        color: DealOneTokens.textSecondaryOf(context),
                      ),
                    ),
                ],
              ),
              // Compact rejection notice banner for rejected ads
              if (ad.isRejected) ...[
                const SizedBox(height: AppSpacing.sm),
                InkWell(
                  onTap: () => onAction(MyAdAction.viewRejection),
                  borderRadius: AppRadii.sm,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: DealOneTokens.dangerRed.withValues(alpha: 0.08),
                      borderRadius: AppRadii.sm,
                      border: Border.all(
                        color: DealOneTokens.dangerRed.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 16,
                          color: DealOneTokens.dangerRed,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            ad.rejectionReason?.trim().isNotEmpty == true
                                ? ad.rejectionReason!
                                : (isArabic
                                      ? 'اضغط لعرض ملاحظات المراجعة وتعديل الإعلان'
                                      : 'Tap to view review details & edit'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: DealOneTokens.dangerRed,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 16,
                          color: DealOneTokens.dangerRed,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              Divider(height: 1, color: DealOneTokens.cardBorderOf(context)),
              const SizedBox(height: AppSpacing.sm),
              // Metrics footer
              Row(
                children: [
                  _MetricChip(
                    icon: Icons.visibility_outlined,
                    value: '${ad.viewsCount}',
                    tooltip: isArabic ? 'المشاهدات' : 'Views',
                  ),
                  const SizedBox(width: 14),
                  _MetricChip(
                    icon: Icons.favorite_border_rounded,
                    value: '${ad.favoritesCount}',
                    tooltip: isArabic ? 'المفضلة' : 'Favorites',
                  ),
                  const SizedBox(width: 14),
                  _MetricChip(
                    icon: Icons.chat_bubble_outline_rounded,
                    value: '${ad.inquiriesCount}',
                    tooltip: isArabic ? 'الاستفسارات' : 'Inquiries',
                  ),
                  const Spacer(),
                  if (ad.isExpired && ad.moderationStatus == 'approved')
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: isBusy
                          ? null
                          : () => onAction(MyAdAction.renew),
                      icon: const Icon(Icons.autorenew_rounded, size: 15),
                      label: Text(
                        isArabic ? 'تجديد' : 'Renew',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: AppRadii.full,
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  final IconData icon;
  final String value;
  final String tooltip;

  const _MetricChip({
    required this.icon,
    required this.value,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: DealOneTokens.textSecondaryOf(context)),
          const SizedBox(width: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: DealOneTokens.textSecondaryOf(context),
            ),
          ),
        ],
      ),
    );
  }
}
