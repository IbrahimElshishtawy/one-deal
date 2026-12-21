import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/features/seller_center/domain/entities/my_ads_models.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/listing_card_parts.dart';

/// Bottom sheet presenting ONLY the actions permitted by the listing's current status.
class ListingActionBottomSheetWidget extends StatelessWidget {
  final SellerListingItemEntity listing;
  final List<MyAdAction> actions;

  const ListingActionBottomSheetWidget({
    super.key,
    required this.listing,
    required this.actions,
  });

  static Future<MyAdAction?> show(
    BuildContext context, {
    required SellerListingItemEntity listing,
  }) {
    final allowed = MyAdLifecycleRules.availableActionsFor(listing);
    return showModalBottomSheet<MyAdAction>(
      context: context,
      isScrollControlled: true,
      backgroundColor: DealOneTokens.cardSurfaceOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => ListingActionBottomSheetWidget(
        listing: listing,
        actions: allowed,
      ),
    );
  }

  ({String label, IconData icon, Color? color}) _meta(
    MyAdAction action,
    bool isArabic,
    bool isDark,
  ) {
    final isRent = listing.listingKind.toLowerCase() == 'rent';
    final accentBlue = isDark ? const Color(0xFF93C5FD) : DealOneTokens.navy;
    final mutedSlate = isDark ? const Color(0xFFCBD5E1) : Colors.blueGrey;
    switch (action) {
      case MyAdAction.viewDetails:
        return (
          label: isArabic ? 'عرض التفاصيل الكاملة' : 'View Details',
          icon: Icons.article_outlined,
          color: null,
        );
      case MyAdAction.previewPublic:
        return (
          label: isArabic ? 'معاينة العرض العام' : 'Preview Public Listing',
          icon: Icons.open_in_new_rounded,
          color: accentBlue,
        );
      case MyAdAction.edit:
        return (
          label: isArabic ? 'تعديل المنشور' : 'Edit Listing',
          icon: Icons.edit_outlined,
          color: null,
        );
      case MyAdAction.submitForReview:
        return (
          label: isArabic ? 'إرسال للمراجعة' : 'Submit for Review',
          icon: Icons.send_rounded,
          color: isDark ? DealOneTokens.amberWarm : DealOneTokens.amber,
        );
      case MyAdAction.pause:
        return (
          label: isArabic ? 'إيقاف مؤقت' : 'Pause Listing',
          icon: Icons.pause_circle_outline_rounded,
          color: mutedSlate,
        );
      case MyAdAction.resume:
        return (
          label: isArabic ? 'إعادة التفعيل' : 'Activate Listing',
          icon: Icons.play_circle_outline_rounded,
          color: DealOneTokens.successGreen,
        );
      case MyAdAction.markSoldOrRented:
        return (
          label: isRent
              ? (isArabic ? 'تحديد كمؤجر' : 'Mark as Rented')
              : (isArabic ? 'تحديد كمباع / مكتمل' : 'Mark as Sold / Completed'),
          icon: Icons.sell_outlined,
          color: isDark ? const Color(0xFFA5B4FC) : const Color(0xFF4F46E5),
        );
      case MyAdAction.markAvailable:
        return (
          label: isArabic ? 'إعادة كمتاح' : 'Mark as Available',
          icon: Icons.check_circle_outline_rounded,
          color: DealOneTokens.successGreen,
        );
      case MyAdAction.renew:
        return (
          label: isArabic ? 'تجديد الصلاحية' : 'Renew Listing',
          icon: Icons.autorenew_rounded,
          color: DealOneTokens.successGreen,
        );
      case MyAdAction.viewInterestedBuyers:
        return (
          label: isArabic
              ? 'المشترون المهتمون (${listing.inquiriesCount})'
              : 'View Interested Buyers (${listing.inquiriesCount})',
          icon: Icons.people_outline_rounded,
          color: accentBlue,
        );
      case MyAdAction.viewPerformance:
        return (
          label: isArabic ? 'إحصائيات الأداء' : 'View Analytics',
          icon: Icons.bar_chart_rounded,
          color: null,
        );
      case MyAdAction.viewRejection:
        return (
          label: listing.isAdminSuspended
              ? (isArabic ? 'سبب الإيقاف الإداري' : 'View Suspension Reason')
              : (isArabic ? 'عرض سبب الرفض' : 'View Rejection Reason'),
          icon: Icons.info_outline_rounded,
          color: DealOneTokens.dangerRed,
        );
      case MyAdAction.duplicateAsDraft:
        return (
          label: isArabic ? 'نسخ كمسودة جديدة' : 'Duplicate as Draft',
          icon: Icons.copy_rounded,
          color: null,
        );
      case MyAdAction.archive:
        return (
          label: isArabic ? 'أرشفة المنشور' : 'Archive Listing',
          icon: Icons.archive_outlined,
          color: mutedSlate,
        );
      case MyAdAction.delete:
        return (
          label: isArabic ? 'حذف المنشور' : 'Delete Listing',
          icon: Icons.delete_outline_rounded,
          color: DealOneTokens.dangerRed,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: DealOneTokens.cardBorderOf(context),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    listing.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ListingStatusBadgeWidget(listing: listing),
              ],
            ),
            const SizedBox(height: 8),
            Divider(color: DealOneTokens.cardBorderOf(context)),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: actions.length,
                itemBuilder: (context, index) {
                  final action = actions[index];
                  final info = _meta(action, isArabic, isDark);
                  return ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    leading: Icon(
                      info.icon,
                      size: 21,
                      color: info.color ?? DealOneTokens.textPrimaryOf(context),
                    ),
                    title: Text(
                      info.label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color:
                            info.color ?? DealOneTokens.textPrimaryOf(context),
                      ),
                    ),
                    onTap: () => Navigator.of(context).pop(action),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
