import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/listing_card_parts.dart';

/// Clean, uncluttered, responsive Seller Listing Card composed of independent sub-widgets.
class ListingCardWidget extends StatelessWidget {
  final SellerListingItemEntity listing;
  final bool isBusy;
  final bool isSelectionMode;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onToggleSelect;
  final VoidCallback onOpenActionsSheet;
  final VoidCallback? onTapRejectionBanner;

  const ListingCardWidget({
    super.key,
    required this.listing,
    required this.isBusy,
    required this.isSelectionMode,
    required this.isSelected,
    required this.onTap,
    required this.onToggleSelect,
    required this.onOpenActionsSheet,
    this.onTapRejectionBanner,
  });

  String _formatDate(DateTime? dt) {
    if (dt == null) return '-';
    return '${dt.year}/${dt.month.toString().padLeft(2, '0')}/${dt.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final surface = DealOneTokens.cardSurfaceOf(context);
    final borderColor = isSelected
        ? DealOneTokens.navy
        : listing.isAdminSuspended || listing.isRejected
            ? DealOneTokens.dangerRed.withValues(alpha: 0.40)
            : DealOneTokens.cardBorderOf(context);

    final alertReason = listing.isAdminSuspended
        ? (listing.adminSuspensionReason ??
            (isArabic
                ? 'تم إيقاف هذا المنشور من الإدارة لمخالفة السياسات'
                : 'This listing was suspended by an administrator'))
        : (listing.isRejected
            ? (listing.rejectionReason ??
                listing.moderationNotes ??
                (isArabic
                    ? 'تم رفض المنشور. اضغط لعرض السبب والتعديل.'
                    : 'Listing rejected. Tap to view reason and fix.'))
            : null);

    return Material(
      color: surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: isSelectionMode ? onToggleSelect : onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: borderColor,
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
                      padding: const EdgeInsetsDirectional.only(end: 6, top: 20),
                      child: Checkbox(
                        value: isSelected,
                        onChanged: (_) => onToggleSelect(),
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ListingImageWidget(
                    imageUrl: listing.thumbnailUrl,
                    mediaCount: listing.mediaCount,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: ListingTitleWidget(listing: listing),
                            ),
                            if (!isSelectionMode)
                              ListingActionsWidget(
                                listingId: listing.id,
                                isBusy: isBusy,
                                onOpenMenu: onOpenActionsSheet,
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            ListingPriceWidget(
                              price: listing.price,
                              currency: listing.currency,
                            ),
                            ListingStatusBadgeWidget(listing: listing),
                            if (listing.isExpiringSoon)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2.5,
                                ),
                                decoration: BoxDecoration(
                                  color: DealOneTokens.amber
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  isArabic ? 'ينتهي قريباً' : 'Expiring soon',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: DealOneTokens.amber,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (alertReason != null) ...[
                const SizedBox(height: 10),
                InkWell(
                  onTap: onTapRejectionBanner,
                  borderRadius: BorderRadius.circular(9),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: DealOneTokens.dangerRed.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: DealOneTokens.dangerRed.withValues(alpha: 0.30),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 16,
                          color: DealOneTokens.dangerRed,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            alertReason,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: DealOneTokens.dangerRed,
                            ),
                          ),
                        ),
                        Icon(
                          isArabic
                              ? Icons.chevron_left_rounded
                              : Icons.chevron_right_rounded,
                          size: 18,
                          color: DealOneTokens.dangerRed,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Divider(
                height: 1,
                color: DealOneTokens.cardBorderOf(context).withValues(alpha: 0.65),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ListingMetricsWidget(
                      viewsCount: listing.viewsCount,
                      favoritesCount: listing.favoritesCount,
                      inquiriesCount: listing.inquiriesCount,
                      completenessScore: listing.completenessScore,
                    ),
                  ),
                  Text(
                    isArabic
                        ? 'تحديث ${_formatDate(listing.updatedAt ?? listing.createdAt)}'
                        : 'Upd ${_formatDate(listing.updatedAt ?? listing.createdAt)}',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: DealOneTokens.textSecondaryOf(context),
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
