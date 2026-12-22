import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/activity_hub/application/providers/cart_provider.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/features/favorites/presentation/widgets/favorite_heart_button.dart';
import 'package:market_space/features/listings/domain/entities/listing_entity.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Production-grade, Role-Aware Appliances & Decor Product Card.
///
/// - Dark-first premium container (`#1A1D21` surface, `#2A2F36` border, radius `16`).
/// - ~55% image area with `ClipRRect`, `BoxFit.cover`, circular Favorite action,
///   and Dark Glass Condition badge (New `#22C55E`, Used `#F59E0B`).
/// - Tabular Arabic price formatting with thousands separators and optional old price.
/// - Compact 36x36 action button:
///   - Owned listing -> `منتجك` badge + Manage/Edit button (never Add to Cart).
///   - Other seller listing -> Add-to-Cart with per-item reactive quantity state
///     (isolated via `cartProvider.select` so grid never rebuilds on single item change).
class ApplianceProductCard extends ConsumerWidget {
  final ListingItem item;

  const ApplianceProductCard({super.key, required this.item});

  static const Color _darkCardBg = Color(0xFF1A1D21);
  static const Color _darkCardBorder = Color(0xFF2A2F36);
  static const Color _usedColor = Color(0xFFF59E0B);
  static const Color _newColor = Color(0xFF22C55E);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Ownership check via backend-resolved account capabilities.
    final isOwnedByCurrentUser = ref.watch(
      accountCapabilitiesProvider.select((caps) {
        if (!caps.isAuthenticated) return false;
        final listingAccId = item.accountId?.trim();
        if (listingAccId == null || listingAccId.isEmpty) return false;
        if (caps.effectiveAccount?.id == listingAccId) return true;
        return caps.accounts.any((a) => a.id == listingAccId);
      }),
    );

    // Per-item cart quantity selector (prevents full-grid rebuilds).
    final cartQuantity = isOwnedByCurrentUser
        ? 0
        : ref.watch(
            cartProvider.select((state) {
              final items = state.items.valueOrNull;
              if (items == null) return 0;
              var qty = 0;
              for (final entry in items) {
                if (entry.listingId == item.id) {
                  qty += entry.quantity;
                }
              }
              return qty;
            }),
          );

    final brand = item.attributes['brand']?.toString().trim();
    final city = item.cityNameAr.trim().isNotEmpty
        ? item.cityNameAr.trim()
        : item.governorateNameAr.trim();
    final ratingNum = (item.attributes['rating'] as num?)?.toDouble();
    final ratingText = (ratingNum != null && ratingNum > 0)
        ? ratingNum.toStringAsFixed(1)
        : null;

    final metaParts = <String>[
      if (brand != null && brand.isNotEmpty) brand,
      if (city.isNotEmpty) city,
    ];
    final metaLine = metaParts.join(' • ');

    final originalPriceNum =
        (item.attributes['originalPrice'] as num?)?.toDouble();
    final hasDiscount =
        originalPriceNum != null && originalPriceNum > item.price;
    final discountPercent = hasDiscount
        ? (((originalPriceNum - item.price) / originalPriceNum) * 100).round()
        : ((item.attributes['discountPercent'] as num?)?.toInt() ?? 0);

    final isOutOfStock =
        item.availabilityStatus.toLowerCase() == 'out_of_stock' ||
        item.availabilityStatus.toLowerCase() == 'sold' ||
        item.availabilityStatus.toLowerCase() == 'discontinued' ||
        (item.attributes['availableQuantity'] is num &&
            (item.attributes['availableQuantity'] as num) <= 0);

    final rawCondition = item.condition.isNotEmpty
        ? item.condition
        : item.attributes['condition']?.toString();
    final normalizedCondition = rawCondition?.trim().toUpperCase() ?? '';
    final isNewCondition =
        normalizedCondition == 'NEW' ||
        (rawCondition != null && rawCondition.contains('جديد'));
    final hasCondition = rawCondition != null && rawCondition.trim().isNotEmpty;

    final cardBg = isDark ? _darkCardBg : CommerceDesignTokens.surfaceLight;
    final cardBorder =
        isDark ? _darkCardBorder : CommerceDesignTokens.borderLight;
    final formattedPrice = _formatPrice(item.price, item.currency, isArabic);
    final formattedOldPrice = hasDiscount
        ? _formatPrice(originalPriceNum, item.currency, isArabic)
        : null;

    return Material(
      key: Key('appliance_product_card_${item.id}'),
      color: cardBg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => context.push(RouteNames.listingDetailFor(item.id)),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cardBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ~55% Image Area
              Expanded(
                flex: 55,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(15),
                      ),
                      child:
                          (item.primaryImageUrl != null &&
                              item.primaryImageUrl!.trim().isNotEmpty)
                          ? AppNetworkImage(
                              imageUrl: item.primaryImageUrl!,
                              fit: BoxFit.cover,
                              variantSize: ImageVariantSize.smallCard,
                              backgroundColor: isDark
                                  ? const Color(0xFF121519)
                                  : CommerceDesignTokens.surfaceMutedLight,
                            )
                          : Container(
                              color: isDark
                                  ? const Color(0xFF121519)
                                  : CommerceDesignTokens.surfaceMutedLight,
                              child: Icon(
                                Icons.devices_other_rounded,
                                size: 32,
                                color: CommerceDesignTokens.textSecondaryOf(
                                  context,
                                ),
                              ),
                            ),
                    ),
                    // Dark Glass Condition Badge
                    if (hasCondition)
                      PositionedDirectional(
                        top: 8,
                        start: 8,
                        child: _DarkGlassConditionBadge(
                          key: Key('product_condition_badge_${item.id}'),
                          isNew: isNewCondition,
                          isArabic: isArabic,
                        ),
                      ),
                    // Favorite Circular Action
                    PositionedDirectional(
                      top: 6,
                      end: 6,
                      child: FavoriteHeartButton(
                        listingId: item.id,
                        listing: item,
                        size: 32,
                        iconSize: 16,
                      ),
                    ),
                    // Bottom-Start Badge: Own product OR Discount
                    if (isOwnedByCurrentUser)
                      PositionedDirectional(
                        bottom: 8,
                        start: 8,
                        child: Container(
                          key: Key('product_owned_badge_${item.id}'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1D4ED8).withValues(
                              alpha: 0.92,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            isArabic ? 'منتجك' : 'Your Product',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      )
                    else if (discountPercent > 0)
                      PositionedDirectional(
                        bottom: 8,
                        start: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDC2626),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '-$discountPercent%',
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

              // ~45% Information Area
              Expanded(
                flex: 45,
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(10, 8, 10, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (metaLine.isNotEmpty || ratingText != null)
                        Row(
                          children: [
                            if (metaLine.isNotEmpty)
                              Expanded(
                                child: Text(
                                  metaLine,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: CommerceDesignTokens.textSecondaryOf(
                                      context,
                                    ),
                                  ),
                                ),
                              ),
                            if (ratingText != null) ...[
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.star_rounded,
                                size: 12,
                                color: _usedColor,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                ratingText,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: CommerceDesignTokens.textPrimaryOf(
                                    context,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      if (metaLine.isNotEmpty || ratingText != null)
                        const SizedBox(height: 3),
                      Expanded(
                        child: Text(
                          item.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                            color: CommerceDesignTokens.textPrimaryOf(context),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (formattedOldPrice != null)
                                  Text(
                                    formattedOldPrice,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10,
                                      decoration: TextDecoration.lineThrough,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                      color:
                                          CommerceDesignTokens.textSecondaryOf(
                                            context,
                                          ),
                                    ),
                                  ),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: AlignmentDirectional.centerStart,
                                  child: Text(
                                    formattedPrice,
                                    key: Key('product_price_${item.id}'),
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w900,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                      color: CommerceDesignTokens.priceAccentOf(
                                        context,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          if (isOwnedByCurrentUser)
                            _CompactActionButton(
                              key: Key('product_manage_button_${item.id}'),
                              tooltip: isArabic ? 'إدارة المنتج' : 'Manage',
                              backgroundColor: const Color(0xFF2563EB),
                              foregroundColor: Colors.white,
                              onTap: () => context.push(
                                RouteNames.sellerListingEditFor(item.id),
                              ),
                              child: const Icon(Icons.edit_outlined, size: 18),
                            )
                          else
                            _CompactActionButton(
                              key: Key('product_cart_button_${item.id}'),
                              tooltip: isOutOfStock
                                  ? (isArabic ? 'غير متاح' : 'Unavailable')
                                  : (isArabic ? 'أضف للسلة' : 'Add to Cart'),
                              backgroundColor: isOutOfStock
                                  ? (isDark
                                        ? const Color(0xFF2A2F36)
                                        : Colors.grey.shade300)
                                  : (cartQuantity > 0
                                        ? _newColor
                                        : CommerceDesignTokens.primary),
                              foregroundColor: isOutOfStock
                                  ? CommerceDesignTokens.textSecondaryOf(
                                      context,
                                    )
                                  : Colors.white,
                              onTap: isOutOfStock
                                  ? null
                                  : () async {
                                      final router = GoRouter.maybeOf(context);
                                      final messenger =
                                          ScaffoldMessenger.maybeOf(context);
                                      final added = await ref
                                          .read(cartProvider.notifier)
                                          .addListingToCart(item);
                                      if (!added || messenger == null) return;
                                      messenger
                                        ..hideCurrentSnackBar()
                                        ..showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              isArabic
                                                  ? 'تمت الإضافة إلى السلة'
                                                  : 'Added to cart',
                                            ),
                                            action: router == null
                                                ? null
                                                : SnackBarAction(
                                                    label: isArabic
                                                        ? 'عرض السلة'
                                                        : 'View Cart',
                                                    onPressed: () => router.go(
                                                      RouteNames.activityHubFor(
                                                        tab: 'cart',
                                                        categorySlug:
                                                            'home-appliances',
                                                      ),
                                                    ),
                                                  ),
                                          ),
                                        );
                                    },
                              child: isOutOfStock
                                  ? const Icon(
                                      Icons.remove_shopping_cart_outlined,
                                      size: 17,
                                    )
                                  : (cartQuantity > 0
                                        ? Text(
                                            '$cartQuantity',
                                            key: Key(
                                              'product_cart_qty_${item.id}',
                                            ),
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w900,
                                              fontFeatures: [
                                                FontFeature.tabularFigures(),
                                              ],
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.add_shopping_cart_rounded,
                                            size: 18,
                                          )),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatPrice(double price, String currency, bool isArabic) {
    final formatted = NumberFormat('#,###').format(price.round());
    final curr = currency.toUpperCase() == 'EGP'
        ? (isArabic ? 'ج.م' : 'EGP')
        : currency;
    return '$formatted $curr';
  }
}

class _DarkGlassConditionBadge extends StatelessWidget {
  final bool isNew;
  final bool isArabic;

  const _DarkGlassConditionBadge({
    super.key,
    required this.isNew,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final accent = isNew
        ? ApplianceProductCard._newColor
        : ApplianceProductCard._usedColor;
    final label = isNew
        ? (isArabic ? 'جديد' : 'New')
        : (isArabic ? 'مستعمل' : 'Used');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withValues(alpha: 0.65), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: accent,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactActionButton extends StatelessWidget {
  final String tooltip;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback? onTap;
  final Widget child;

  const _CompactActionButton({
    super.key,
    required this.tooltip,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 36,
            height: 36,
            child: Center(
              child: IconTheme(
                data: IconThemeData(color: foregroundColor),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
