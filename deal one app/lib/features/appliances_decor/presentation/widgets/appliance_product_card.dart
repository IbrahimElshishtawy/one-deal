import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/activity_hub/application/providers/cart_provider.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/product_condition_badge_widget.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/product_image_widget.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/product_price_widget.dart';
import 'package:market_space/features/favorites/presentation/widgets/favorite_heart_button.dart';
import 'package:market_space/features/listings/domain/entities/listing_entity.dart';

/// Redesigned Appliances, Furniture & Home Decor Product Card.
/// Fixes previous flex stretching, fabricated brand/price/installment data,
/// and WCAG AA contrast issues.
class ApplianceProductCard extends ConsumerWidget {
  final ListingItem item;

  const ApplianceProductCard({super.key, required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final brand = item.attributes['brand']?.toString().trim();
    final storeName = item.attributes['storeName']?.toString().trim();
    final originalPriceNum =
        (item.attributes['originalPrice'] as num?)?.toDouble();
    final hasDiscount =
        originalPriceNum != null && originalPriceNum > item.price;
    final discountPercent = hasDiscount
        ? (((originalPriceNum - item.price) / originalPriceNum) * 100).round()
        : ((item.attributes['discountPercent'] as num?)?.toInt() ?? 0);
    final isOutOfStock =
        item.availabilityStatus.toLowerCase() == 'out_of_stock' ||
        (item.attributes['availableQuantity'] is num &&
            (item.attributes['availableQuantity'] as num) <= 0);
    final condition = item.condition.isNotEmpty
        ? item.condition
        : item.attributes['condition']?.toString();

    return Material(
      color: CommerceDesignTokens.surfaceOf(context),
      borderRadius: BorderRadius.circular(CommerceDesignTokens.radiusLg),
      child: InkWell(
        onTap: () => context.push(RouteNames.listingDetailFor(item.id)),
        borderRadius: BorderRadius.circular(CommerceDesignTokens.radiusLg),
        child: Container(
          decoration: CommerceDesignTokens.cardDecoration(context),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  ProductImageWidget(
                    imageUrl: item.primaryImageUrl,
                    aspectRatio: 1.38,
                    borderRadius: CommerceDesignTokens.radiusLg,
                  ),
                  if (condition != null && condition.isNotEmpty)
                    PositionedDirectional(
                      top: 8,
                      start: 8,
                      child: ProductConditionBadgeWidget(
                        condition: condition,
                        isArabic: isArabic,
                      ),
                    ),
                  if (discountPercent > 0)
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
                          borderRadius: BorderRadius.circular(
                            CommerceDesignTokens.radiusSm,
                          ),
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
                    )
                  else if (item.isFeatured)
                    PositionedDirectional(
                      bottom: 8,
                      start: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: CommerceDesignTokens.primary,
                          borderRadius: BorderRadius.circular(
                            CommerceDesignTokens.radiusSm,
                          ),
                        ),
                        child: Text(
                          isArabic ? 'مميز' : 'Featured',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  PositionedDirectional(
                    top: 6,
                    end: 6,
                    child: FavoriteHeartButton(
                      listingId: item.id,
                      listing: item,
                      size: 32,
                      iconSize: 17,
                    ),
                  ),
                ],
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(10, 7, 10, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (brand != null && brand.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text(
                            brand,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: CommerceDesignTokens.caption(context),
                          ),
                        ),
                      Flexible(
                        child: Text(
                          item.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: CommerceDesignTokens.titleSmall(context),
                        ),
                      ),
                      if (storeName != null && storeName.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            storeName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: CommerceDesignTokens.caption(context),
                          ),
                        ),
                      const Spacer(),
                      Row(
                        children: [
                          Expanded(
                            child: ProductPriceWidget(
                              price: item.price,
                              currency: item.currency,
                              isArabic: isArabic,
                            ),
                          ),
                          if (hasDiscount)
                            Text(
                              originalPriceNum.toStringAsFixed(0),
                              style: TextStyle(
                                fontSize: 11,
                                decoration: TextDecoration.lineThrough,
                                color: CommerceDesignTokens.textSecondaryOf(
                                  context,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        width: double.infinity,
                        height: 36,
                        child: ElevatedButton.icon(
                          onPressed: isOutOfStock
                              ? null
                              : () async {
                                  final added = await ref
                                      .read(cartProvider.notifier)
                                      .addListingToCart(item);
                                  if (!added || !context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        isArabic
                                            ? 'تمت الإضافة إلى السلة'
                                            : 'Added to cart',
                                      ),
                                      action: SnackBarAction(
                                        label: isArabic
                                            ? 'عرض السلة'
                                            : 'View Cart',
                                        onPressed: () => context.go(
                                          RouteNames.activityHubFor(
                                            tab: 'cart',
                                            categorySlug: 'home-appliances',
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                          icon: Icon(
                            isOutOfStock
                                ? Icons.remove_shopping_cart_outlined
                                : Icons.add_shopping_cart_rounded,
                            size: 15,
                          ),
                          label: Text(
                            isOutOfStock
                                ? (isArabic ? 'نفد المخزون' : 'Out of Stock')
                                : (isArabic ? 'أضف للسلة' : 'Add to Cart'),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: CommerceDesignTokens.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                CommerceDesignTokens.radiusSm,
                              ),
                            ),
                          ),
                        ),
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
}
