import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/domain/models/commerce_category_models.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/product_condition_badge_widget.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/product_image_widget.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/product_price_widget.dart';
import 'package:market_space/features/comparison/domain/models/comparison_models.dart';
import 'package:market_space/features/comparison/presentation/widgets/compare_toggle_button.dart';
import 'package:market_space/features/favorites/presentation/widgets/favorite_heart_button.dart';

class ProductCardWidget extends StatelessWidget {
  final CommerceProductItem product;
  final bool isArabic;
  final VoidCallback onTap;
  final double? width;

  const ProductCardWidget({
    super.key,
    required this.product,
    required this.isArabic,
    required this.onTap,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isBounded = constraints.hasBoundedHeight;
          final body = Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(10, 7, 10, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: isBounded ? MainAxisSize.max : MainAxisSize.min,
              children: [
                if (product.brand != null && product.brand!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      product.brand!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: CommerceDesignTokens.caption(context),
                    ),
                  ),
                Text(
                  product.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: CommerceDesignTokens.titleSmall(context).copyWith(
                    fontSize: 12.5,
                    height: 1.22,
                  ),
                ),
                const SizedBox(height: 5),
                Builder(
                  builder: (ctx) {
                    final specs = product.specHighlights(isArabic: isArabic);
                    if (specs.isEmpty) return const SizedBox.shrink();
                    return Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: specs
                          .map(
                            (spec) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: CommerceDesignTokens.surfaceMutedOf(ctx),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: CommerceDesignTokens.borderOf(ctx),
                                  width: 0.6,
                                ),
                              ),
                              child: Text(
                                spec,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    CommerceDesignTokens.caption(ctx).copyWith(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color:
                                      CommerceDesignTokens.textPrimaryOf(ctx),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
                if (isBounded) const Spacer() else const SizedBox(height: 6),
                ProductPriceWidget(
                  price: product.price,
                  currency: product.currency,
                  isArabic: isArabic,
                ),
                if (product.location.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 12.5,
                        color: CommerceDesignTokens.textSecondaryOf(context),
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          product.location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: CommerceDesignTokens.caption(context)
                              .copyWith(fontSize: 10.5),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          );

          return InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(CommerceDesignTokens.radiusLg),
            child: Container(
              decoration: CommerceDesignTokens.cardDecoration(context),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: isBounded ? MainAxisSize.max : MainAxisSize.min,
                children: [
                  Stack(
                    children: [
                      ProductImageWidget(
                        imageUrl: product.primaryImageUrl,
                        aspectRatio: 1.42,
                        borderRadius: CommerceDesignTokens.radiusLg,
                      ),
                      if (product.condition != null &&
                          product.condition!.isNotEmpty)
                        PositionedDirectional(
                          top: 8,
                          start: 8,
                          child: ProductConditionBadgeWidget(
                            condition: product.condition,
                            isArabic: isArabic,
                          ),
                        ),
                      if (product.isFeatured)
                        PositionedDirectional(
                          bottom: 8,
                          start: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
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
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FavoriteHeartButton(
                              listingId: product.id,
                              size: 32,
                              iconSize: 17,
                            ),
                            const SizedBox(height: 6),
                            CompareToggleButton(
                              candidate:
                                  ComparisonCandidate.fromCommerceProduct(
                                    product,
                                  ),
                              size: 32,
                              iconSize: 16,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (isBounded) Expanded(child: body) else body,
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
