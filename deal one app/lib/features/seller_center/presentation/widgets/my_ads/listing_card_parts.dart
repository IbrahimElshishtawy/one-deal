import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Cover thumbnail widget for a seller listing card with photo count badge.
class ListingImageWidget extends StatelessWidget {
  final String? imageUrl;
  final int mediaCount;
  final double size;

  const ListingImageWidget({
    super.key,
    this.imageUrl,
    this.mediaCount = 0,
    this.size = 84,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: size,
            height: size,
            child: imageUrl != null && imageUrl!.isNotEmpty
                ? AppNetworkImage(
                    imageUrl: imageUrl!,
                    width: size,
                    height: size,
                    fit: BoxFit.cover,
                  )
                : Container(
                    color: DealOneTokens.cardBorderOf(context).withValues(alpha: 0.45),
                    child: Icon(
                      Icons.image_outlined,
                      size: 28,
                      color: DealOneTokens.textSecondaryOf(context),
                    ),
                  ),
          ),
        ),
        if (mediaCount > 1)
          Positioned(
            bottom: 4,
            right: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.68),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.photo_library_outlined,
                    size: 10,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 2),
                  Text(
                    '$mediaCount',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Listing title + category breadcrumb + city/location widget.
class ListingTitleWidget extends StatelessWidget {
  final SellerListingItemEntity listing;

  const ListingTitleWidget({super.key, required this.listing});

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final parentCat =
        isArabic ? listing.parentCategoryNameAr : listing.parentCategoryNameEn;
    final subCat = isArabic ? listing.categoryNameAr : listing.categoryNameEn;
    final categoryLine = [
      if (parentCat != null && parentCat.trim().isNotEmpty) parentCat.trim(),
      if (subCat.trim().isNotEmpty) subCat.trim(),
    ].join(' › ');
    final location = listing.displayLocation;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          listing.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
            height: 1.25,
            color: DealOneTokens.textPrimaryOf(context),
          ),
        ),
        if (categoryLine.isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(
            categoryLine,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              color: DealOneTokens.textSecondaryOf(context),
            ),
          ),
        ],
        if (location != null && location.isNotEmpty) ...[
          const SizedBox(height: 2),
          Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 12.5,
                color: DealOneTokens.textSecondaryOf(context),
              ),
              const SizedBox(width: 3),
              Expanded(
                child: Text(
                  location,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: DealOneTokens.textSecondaryOf(context),
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Formatted price display widget for a listing card.
class ListingPriceWidget extends StatelessWidget {
  final double price;
  final String currency;

  const ListingPriceWidget({
    super.key,
    required this.price,
    required this.currency,
  });

  String _formatPrice(double value) {
    final whole = value.truncateToDouble() == value;
    final raw = whole ? value.toStringAsFixed(0) : value.toStringAsFixed(2);
    final parts = raw.split('.');
    final intPart = parts[0].replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
    return parts.length > 1 ? '$intPart.${parts[1]}' : intPart;
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      '${_formatPrice(price)} $currency',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w900,
        color: DealOneTokens.amber,
      ),
    );
  }
}

/// Clear color-coded status badge reflecting the exact 3-axis lifecycle + admin suspension.
class ListingStatusBadgeWidget extends StatelessWidget {
  final SellerListingItemEntity listing;

  const ListingStatusBadgeWidget({super.key, required this.listing});

  ({String label, Color color, IconData icon}) _resolveStatus(bool isArabic) {
    if (listing.isAdminSuspended) {
      return (
        label: isArabic ? 'موقوف إدارياً' : 'Admin Suspended',
        color: DealOneTokens.dangerRed,
        icon: Icons.gpp_bad_outlined,
      );
    }
    if (listing.isArchived) {
      return (
        label: isArabic ? 'مؤرشف' : 'Archived',
        color: const Color(0xFF64748B),
        icon: Icons.archive_outlined,
      );
    }
    if (listing.isSoldOrCompleted) {
      final isRent = listing.availabilityStatus.toLowerCase() == 'rented';
      return (
        label: isRent
            ? (isArabic ? 'مؤجر' : 'Rented')
            : (isArabic ? 'مباع' : 'Sold'),
        color: const Color(0xFF4F46E5),
        icon: Icons.sell_outlined,
      );
    }
    if (listing.isExpired) {
      return (
        label: isArabic ? 'منتهي الصلاحية' : 'Expired',
        color: const Color(0xFFB45309),
        icon: Icons.event_busy_outlined,
      );
    }
    if (listing.isDraft) {
      return (
        label: isArabic ? 'مسودة' : 'Draft',
        color: const Color(0xFF64748B),
        icon: Icons.edit_note_rounded,
      );
    }
    if (listing.isPendingReview) {
      return (
        label: isArabic ? 'قيد المراجعة' : 'Pending Review',
        color: DealOneTokens.amber,
        icon: Icons.hourglass_top_rounded,
      );
    }
    if (listing.isChangesRequired) {
      return (
        label: isArabic ? 'مطلوب تعديل' : 'Changes Required',
        color: const Color(0xFFEA580C),
        icon: Icons.build_circle_outlined,
      );
    }
    if (listing.isRejected) {
      return (
        label: isArabic ? 'مرفوض' : 'Rejected',
        color: DealOneTokens.dangerRed,
        icon: Icons.cancel_outlined,
      );
    }
    if (listing.isPaused) {
      return (
        label: isArabic ? 'متوقف مؤقتاً' : 'Paused',
        color: Colors.blueGrey,
        icon: Icons.pause_circle_outline_rounded,
      );
    }
    return (
      label: isArabic ? 'نشط' : 'Active',
      color: DealOneTokens.successGreen,
      icon: Icons.check_circle_outline_rounded,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final info = _resolveStatus(isArabic);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: info.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: info.color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(info.icon, size: 12.5, color: info.color),
          const SizedBox(width: 4),
          Text(
            info.label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: info.color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Real engagement metrics strip (views, favorites, inquiries, completeness).
class ListingMetricsWidget extends StatelessWidget {
  final int viewsCount;
  final int favoritesCount;
  final int inquiriesCount;
  final int completenessScore;

  const ListingMetricsWidget({
    super.key,
    required this.viewsCount,
    required this.favoritesCount,
    required this.inquiriesCount,
    this.completenessScore = 0,
  });

  @override
  Widget build(BuildContext context) {
    final muted = DealOneTokens.textSecondaryOf(context);
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return Wrap(
      spacing: 12,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _MetricPill(
          icon: Icons.visibility_outlined,
          value: '$viewsCount',
          color: muted,
        ),
        _MetricPill(
          icon: Icons.favorite_border_rounded,
          value: '$favoritesCount',
          color: muted,
        ),
        _MetricPill(
          icon: Icons.chat_bubble_outline_rounded,
          value: '$inquiriesCount',
          color: muted,
        ),
        if (completenessScore > 0)
          _MetricPill(
            icon: Icons.verified_outlined,
            value: isArabic
                ? 'اكتمال $completenessScore%'
                : '$completenessScore% complete',
            color: completenessScore >= 80
                ? DealOneTokens.successGreen
                : DealOneTokens.amber,
          ),
      ],
    );
  }
}

class _MetricPill extends StatelessWidget {
  final IconData icon;
  final String value;
  final Color color;

  const _MetricPill({
    required this.icon,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13.5, color: color),
        const SizedBox(width: 3),
        Text(
          value,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}

/// Compact action trigger button on each listing card that opens [ListingActionBottomSheetWidget]
/// so cards remain uncluttered and never show disallowed actions.
class ListingActionsWidget extends StatelessWidget {
  final String? listingId;
  final bool isBusy;
  final VoidCallback onOpenMenu;

  const ListingActionsWidget({
    super.key,
    this.listingId,
    required this.isBusy,
    required this.onOpenMenu,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    if (isBusy) {
      return const Padding(
        padding: EdgeInsets.all(8),
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    return IconButton(
      key: listingId != null ? Key('my_ad_menu_$listingId') : null,
      tooltip: isArabic ? 'إجراءات المنشور' : 'Listing actions',
      onPressed: onOpenMenu,
      icon: const Icon(Icons.more_vert_rounded, size: 20),
      visualDensity: VisualDensity.compact,
    );
  }
}
