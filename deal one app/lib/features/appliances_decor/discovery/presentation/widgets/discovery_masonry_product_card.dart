import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/appliances_decor/discovery/domain/models/appliances_discovery_models.dart';
import 'package:market_space/features/appliances_decor/discovery/presentation/widgets/similar_appliances_section.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/features/comparison/domain/models/comparison_models.dart';
import 'package:market_space/features/comparison/presentation/widgets/compare_toggle_button.dart';
import 'package:market_space/features/favorites/presentation/widgets/favorite_heart_button.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Pinterest-inspired, borderless-feel Masonry Product Card for Appliances & Decor.
/// - Natural image aspect ratio (no forced uniform height).
/// - Clean Premium Dark typography with generous breathing room.
/// - Independent Favorite action that never triggers card navigation.
/// - Explicit Sponsored badge when `item.isSponsored` is true.
class DiscoveryMasonryProductCard extends StatelessWidget {
  final DiscoveryProductItem item;
  final VoidCallback? onTap;

  const DiscoveryMasonryProductCard({
    super.key,
    required this.item,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final listing = item.listing;

    final formattedPrice = _formatPrice(listing.price, listing.currency, isArabic);
    final formattedOldPrice = item.hasRealDiscount
        ? _formatPrice(item.originalPrice!, listing.currency, isArabic)
        : null;

    return GestureDetector(
      key: Key('discovery_masonry_card_${listing.id}'),
      onTap: onTap ?? () => context.push(RouteNames.listingDetailFor(listing.id)),
      onLongPress: () => _showQuickActionsSheet(context, isArabic),
      behavior: HitTestBehavior.opaque,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Natural aspect-ratio image container (visual hero)
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: AspectRatio(
              aspectRatio: item.effectiveAspectRatio,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (listing.primaryImageUrl != null &&
                      listing.primaryImageUrl!.trim().isNotEmpty)
                    AppNetworkImage(
                      imageUrl: listing.primaryImageUrl!,
                      fit: BoxFit.cover,
                      variantSize: ImageVariantSize.smallCard,
                      backgroundColor: isDark
                          ? const Color(0xFF16191E)
                          : CommerceDesignTokens.surfaceMutedLight,
                    )
                  else
                    Container(
                      color: isDark
                          ? const Color(0xFF16191E)
                          : CommerceDesignTokens.surfaceMutedLight,
                      child: Icon(
                        Icons.chair_outlined,
                        size: 30,
                        color: CommerceDesignTokens.textSecondaryOf(context),
                      ),
                    ),

                  // Subtle top scrim for icon legibility
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 48,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.32),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Independent Favorite + Compare Buttons
                  PositionedDirectional(
                    top: 8,
                    end: 8,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FavoriteHeartButton(
                          listingId: listing.id,
                          listing: listing,
                          size: 32,
                          iconSize: 16,
                        ),
                        const SizedBox(height: 6),
                        CompareToggleButton(
                          candidate: ComparisonCandidate.fromListingItem(listing),
                          size: 32,
                          iconSize: 16,
                        ),
                      ],
                    ),
                  ),

                  // Top-start: Sponsored label (explicitly separated) or Real Discount
                  if (item.isSponsored)
                    PositionedDirectional(
                      top: 8,
                      start: 8,
                      child: Container(
                        key: Key('discovery_sponsored_badge_${listing.id}'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.68),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          isArabic ? 'إعلان ممول' : 'Sponsored',
                          style: const TextStyle(
                            color: Color(0xFFFBBF24),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    )
                  else if (item.hasRealDiscount)
                    PositionedDirectional(
                      top: 8,
                      start: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDC2626).withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '-${item.discountPercent}%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 8),

          // Product Title (clean, uncluttered)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              listing.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.3,
                color: CommerceDesignTokens.textPrimaryOf(context),
              ),
            ),
          ),

          const SizedBox(height: 4),

          // Price Row (Current + Optional Real Old Price)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              children: [
                Text(
                  formattedPrice,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: CommerceDesignTokens.priceAccentOf(context),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (formattedOldPrice != null)
                  Text(
                    formattedOldPrice,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      decoration: TextDecoration.lineThrough,
                      color: CommerceDesignTokens.textSecondaryOf(context),
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
              ],
            ),
          ),

          // Seller / Store Name + Verified check
          if (listing.sellerName.trim().isNotEmpty) ...[
            const SizedBox(height: 3),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Row(
                children: [
                  if (listing.isVerified) ...[
                    const Icon(
                      Icons.verified_rounded,
                      size: 13,
                      color: Color(0xFF60A5FA),
                    ),
                    const SizedBox(width: 4),
                  ],
                  Expanded(
                    child: Text(
                      listing.sellerName.trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: CommerceDesignTokens.textSecondaryOf(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showQuickActionsSheet(BuildContext context, bool isArabic) {
    final listing = item.listing;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: CommerceDesignTokens.surfaceOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.open_in_new_rounded),
                title: Text(isArabic ? 'عرض تفاصيل المنتج' : 'View Product Details'),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  context.push(RouteNames.listingDetailFor(listing.id));
                },
              ),
              ListTile(
                leading: const Icon(Icons.auto_awesome_outlined),
                title: Text(isArabic ? 'اكتشف منتجات مشابهة' : 'Discover Similar'),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: CommerceDesignTokens.backgroundOf(context),
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    builder: (_) => DraggableScrollableSheet(
                      expand: false,
                      initialChildSize: 0.65,
                      maxChildSize: 0.9,
                      builder: (_, scrollCtrl) => SingleChildScrollView(
                        controller: scrollCtrl,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 24),
                          child: SimilarAppliancesSection(productId: listing.id),
                        ),
                      ),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.share_outlined),
                title: Text(isArabic ? 'مشاركة المنتج' : 'Share Product'),
                onTap: () async {
                  Navigator.pop(sheetCtx);
                  final text = isArabic
                      ? '${listing.title} — على Deal One'
                      : '${listing.title} — on Deal One';
                  await Clipboard.setData(ClipboardData(text: text));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isArabic
                              ? 'تم نسخ تفاصيل المنتج للمشاركة'
                              : 'Product link copied',
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatPrice(double price, String currency, bool isArabic) {
    final formatted = NumberFormat('#,##0', isArabic ? 'ar_EG' : 'en_US')
        .format(price.round());
    final unit = currency.toUpperCase() == 'EGP'
        ? (isArabic ? 'ج.م' : 'EGP')
        : currency;
    return '$formatted $unit';
  }
}
