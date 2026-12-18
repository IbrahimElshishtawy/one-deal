import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_interest_status.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_journey_models.dart';
import 'package:market_space/features/buyer_journey/presentation/theme/buyer_journey_theme.dart';
import 'package:market_space/features/buyer_journey/presentation/theme/buyer_responsive_metrics.dart';
import 'package:market_space/features/listings/presentation/widgets/deal_one_listing_card.dart'
    show formatEgpPrice;

/// Compact, information-dense, responsive saved listing card for mobile & tablet.
///
/// Uses a horizontal thumbnail + content hierarchy to minimize vertical bloat,
/// keeps titles and EGP prices prominent, visually distinguishes private notes
/// from public listing data, and preserves accessible touch targets across
/// 320px–430px phones and landscape widths.
class BuyerSavedListingCard extends StatelessWidget {
  final BuyerSavedListing listing;
  final bool isCompared;
  final VoidCallback onChangeStatus;
  final VoidCallback onEditNote;
  final VoidCallback onToggleCompare;
  final VoidCallback onManageCollections;
  final VoidCallback onRemove;
  final VoidCallback? onTap;

  const BuyerSavedListingCard({
    super.key,
    required this.listing,
    required this.isCompared,
    required this.onChangeStatus,
    required this.onEditNote,
    required this.onToggleCompare,
    required this.onManageCollections,
    required this.onRemove,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final status = listing.interestStatus;
    final statusColor = status?.color ?? const Color(0xFF64748B);
    final statusLabel = status != null
        ? status.label(isArabic: isArabic)
        : BuyerInterestStatus.unclassifiedLabel(isArabic: isArabic);
    final formattedPrice =
        '${formatEgpPrice(listing.price, isArabic: isArabic)}'
        '${listing.priceUnitAr.isNotEmpty ? ' ${listing.priceUnitAr}' : ''}';
    final prevPrice = listing.previousPrice;
    final discountPct = listing.discountPercent;
    final savedDateLabel = DateFormat('d/M/yyyy').format(listing.savedAt);
    final availabilityColor = listing.isAvailable
        ? const Color(0xFF22C55E)
        : const Color(0xFFF59E0B);
    final availabilityText = listing.isAvailable
        ? (isArabic ? 'متاح' : 'Available')
        : (listing.conditionAr.isNotEmpty
              ? listing.conditionAr
              : (isArabic ? 'غير متاح' : 'Unavailable'));

    return LayoutBuilder(
      builder: (context, constraints) {
        final m = BuyerResponsiveMetrics.fromConstraints(context, constraints);
        final pad = m.cardPadding;

        return InkWell(
          onTap:
              onTap ??
              () => GoRouter.maybeOf(
                context,
              )?.push(RouteNames.listingDetailFor(listing.id)),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            key: Key('buyer_saved_card_${listing.id}'),
            decoration: BuyerJourneyTheme.cardDecoration(context, radius: 14),
            padding: EdgeInsets.all(pad),
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Horizontal main block: proportioned square thumbnail + info hierarchy
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Proportioned category-branded preview tile (1:1 aspect ratio)
                  SizedBox(
                    width: m.thumbnailSize,
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: Container(
                        decoration: BoxDecoration(
                          color: listing.accentColor.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(
                            color: listing.accentColor.withValues(alpha: 0.28),
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (listing.imageUrl != null &&
                                  listing.imageUrl!.isNotEmpty)
                                Image.network(
                                  listing.imageUrl!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Center(
                                    child: Icon(
                                      listing.categoryIcon,
                                      size: m.isExtraCompact ? 22 : 26,
                                      color: listing.accentColor,
                                    ),
                                  ),
                                )
                              else
                                Center(
                                  child: Icon(
                                    listing.categoryIcon,
                                    size: m.isExtraCompact ? 22 : 26,
                                    color: listing.accentColor,
                                  ),
                                ),
                              if (listing.isVerifiedSeller)
                                PositionedDirectional(
                                  bottom: 4,
                                  end: 4,
                                  child: Container(
                                    width: 16,
                                    height: 16,
                                    decoration: BoxDecoration(
                                      color: BuyerJourneyTheme.surface(context),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.verified_rounded,
                                      size: 13,
                                      color: Color(0xFF22C55E),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: m.isExtraCompact ? 8 : 10),

                  // Public listing info column
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Compact category label + tappable interest status badge
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                isArabic
                                    ? listing.categoryNameAr
                                    : listing.categoryNameEn,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: m.metaSize,
                                  fontWeight: FontWeight.w600,
                                  color: listing.accentColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            InkWell(
                              key: Key('status_chip_${listing.id}'),
                              onTap: onChangeStatus,
                              borderRadius: BorderRadius.circular(999),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2.5,
                                ),
                                decoration: BoxDecoration(
                                  color: statusColor.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: statusColor.withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        color: statusColor,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    ConstrainedBox(
                                      constraints: BoxConstraints(
                                        maxWidth: m.isExtraCompact ? 76 : 104,
                                      ),
                                      child: Text(
                                        statusLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: statusColor,
                                        ),
                                      ),
                                    ),
                                    Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      size: 13,
                                      color: statusColor,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),

                        // Prominent listing title (max 2 lines)
                        Text(
                          listing.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: m.titleSize,
                            fontWeight: FontWeight.w700,
                            height: 1.3,
                            color: BuyerJourneyTheme.textPrimary(context),
                          ),
                        ),
                        const SizedBox(height: 4),

                        // Prominent price + optional previous price/discount + location inline
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                formattedPrice,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: m.priceSize,
                                  fontWeight: FontWeight.w800,
                                  color: BuyerJourneyTheme.priceColor(context),
                                ),
                              ),
                            ),
                            if (prevPrice != null) ...[
                              const SizedBox(width: 6),
                              Text(
                                formatEgpPrice(prevPrice, isArabic: isArabic),
                                style: TextStyle(
                                  fontSize: m.metaSize,
                                  decoration: TextDecoration.lineThrough,
                                  color: BuyerJourneyTheme.textMuted(context),
                                ),
                              ),
                            ],
                            if (discountPct != null) ...[
                              const SizedBox(width: 5),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEF4444).withValues(
                                    alpha: 0.14,
                                  ),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '-$discountPct%',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFFEF4444),
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(width: 6),
                            Icon(
                              Icons.location_on_outlined,
                              size: 12,
                              color: BuyerJourneyTheme.textMuted(context),
                            ),
                            const SizedBox(width: 2),
                            Flexible(
                              child: Text(
                                listing.cityAr,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: m.metaSize,
                                  color: BuyerJourneyTheme.textMuted(context),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        // Seller + Availability + Saved Date compact metadata row
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: availabilityColor.withValues(alpha: 0.13),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                availabilityText,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: availabilityColor,
                                ),
                              ),
                            ),
                            if (listing.sellerName.isNotEmpty) ...[
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  listing.sellerName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: m.metaSize,
                                    color: BuyerJourneyTheme.textSecondary(
                                      context,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(width: 6),
                            Text(
                              savedDateLabel,
                              style: TextStyle(
                                fontSize: 10,
                                color: BuyerJourneyTheme.textMuted(context),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // Visually distinguished Private Buyer Note strip (amber start accent)
              const SizedBox(height: 8),
              InkWell(
                key: Key('note_trigger_${listing.id}'),
                onTap: onEditNote,
                borderRadius: BorderRadius.circular(9),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: listing.privateNote.isNotEmpty
                        ? BuyerJourneyTheme.copperAmber.withValues(alpha: 0.09)
                        : BuyerJourneyTheme.surfaceElevated(context),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: listing.privateNote.isNotEmpty
                          ? BuyerJourneyTheme.copperAmber.withValues(alpha: 0.35)
                          : BuyerJourneyTheme.border(context),
                    ),
                  ),
                  child: Row(
                    children: [
                      if (listing.privateNote.isNotEmpty) ...[
                        Container(
                          width: 3,
                          height: 15,
                          decoration: BoxDecoration(
                            color: BuyerJourneyTheme.copperWarm,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Icon(
                        listing.privateNote.isNotEmpty
                            ? Icons.lock_outline_rounded
                            : Icons.note_add_outlined,
                        size: 13,
                        color: listing.privateNote.isNotEmpty
                            ? BuyerJourneyTheme.copperWarm
                            : BuyerJourneyTheme.textMuted(context),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          listing.privateNote.isNotEmpty
                              ? listing.privateNote
                              : (isArabic
                                    ? 'أضف ملاحظة خاصة (لا تظهر للبائع)...'
                                    : 'Add private buyer note...'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: m.metaSize,
                            color: listing.privateNote.isNotEmpty
                                ? BuyerJourneyTheme.textPrimary(context)
                                : BuyerJourneyTheme.textMuted(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Compact accessible action row + overflow menu
              const SizedBox(height: 7),
              Row(
                children: [
                  Flexible(
                    child: _CompactActionPill(
                      key: Key('compare_btn_${listing.id}'),
                      icon: Icons.compare_arrows_rounded,
                      label: isCompared
                          ? (isArabic ? 'بالمقارنة' : 'Compared')
                          : (isArabic ? 'قارن' : 'Compare'),
                      isHighlighted: isCompared,
                      fontSize: m.chipFontSize,
                      onTap: onToggleCompare,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: _CompactActionPill(
                      icon: Icons.folder_outlined,
                      label: isArabic
                          ? 'مجموعات (${listing.collectionIds.length})'
                          : 'Lists (${listing.collectionIds.length})',
                      fontSize: m.chipFontSize,
                      onTap: onManageCollections,
                    ),
                  ),
                  const SizedBox(width: 4),
                  SizedBox(
                    width: 34,
                    height: 34,
                    child: IconButton(
                      key: Key('quick_remove_fav_${listing.id}'),
                      padding: EdgeInsets.zero,
                      tooltip: isArabic
                          ? 'إزالة من المفضلة'
                          : 'Remove from favorites',
                      onPressed: onRemove,
                      icon: const Icon(
                        Icons.favorite_rounded,
                        size: 18,
                        color: Color(0xFFEF4444),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 34,
                    height: 34,
                    child: PopupMenuButton<String>(
                      padding: EdgeInsets.zero,
                      tooltip: isArabic ? 'المزيد من الخيارات' : 'More actions',
                      color: BuyerJourneyTheme.surface(context),
                      icon: Icon(
                        Icons.more_horiz_rounded,
                        size: 18,
                        color: BuyerJourneyTheme.textSecondary(context),
                      ),
                      onSelected: (value) {
                        switch (value) {
                          case 'status':
                            onChangeStatus();
                          case 'note':
                            onEditNote();
                          case 'collections':
                            onManageCollections();
                          case 'remove':
                            onRemove();
                        }
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'status',
                          child: Text(
                            isArabic ? 'تغيير حالة الاهتمام' : 'Change Status',
                            style: TextStyle(
                              fontSize: 13,
                              color: BuyerJourneyTheme.textPrimary(context),
                            ),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'note',
                          child: Text(
                            isArabic ? 'تعديل الملاحظة الخاصة' : 'Edit Note',
                            style: TextStyle(
                              fontSize: 13,
                              color: BuyerJourneyTheme.textPrimary(context),
                            ),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'collections',
                          child: Text(
                            isArabic ? 'إدارة المجموعات' : 'Manage Lists',
                            style: TextStyle(
                              fontSize: 13,
                              color: BuyerJourneyTheme.textPrimary(context),
                            ),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'remove',
                          child: Text(
                            isArabic ? 'إزالة من المفضلة' : 'Remove',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFFEF4444),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
      },
    );
  }
}

class _CompactActionPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isHighlighted;
  final double fontSize;
  final VoidCallback onTap;

  const _CompactActionPill({
    super.key,
    required this.icon,
    required this.label,
    this.isHighlighted = false,
    required this.fontSize,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = isHighlighted
        ? BuyerJourneyTheme.accentBlue(context)
        : BuyerJourneyTheme.textSecondary(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 32),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: isHighlighted
                ? accent.withValues(alpha: 0.14)
                : BuyerJourneyTheme.surfaceElevated(context),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: isHighlighted
                  ? accent.withValues(alpha: 0.45)
                  : BuyerJourneyTheme.border(context),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: accent),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w600,
                    color: accent,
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
