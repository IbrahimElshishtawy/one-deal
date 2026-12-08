import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/domain/models/commerce_category_models.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/product_condition_badge_widget.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/product_image_widget.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/product_price_widget.dart';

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
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(CommerceDesignTokens.radiusLg),
        child: Container(
          decoration: CommerceDesignTokens.cardDecoration(context),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                children: [
                  ProductImageWidget(
                    imageUrl: product.primaryImageUrl,
                    aspectRatio: 1.32,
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
                      top: 8,
                      end: 8,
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
                ],
              ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(10, 10, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (product.brand != null && product.brand!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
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
                      style: CommerceDesignTokens.titleSmall(context),
                    ),
                    const SizedBox(height: CommerceDesignTokens.spaceSm),
                    ProductPriceWidget(
                      price: product.price,
                      currency: product.currency,
                      isArabic: isArabic,
                    ),
                    if (product.location.isNotEmpty) ...[
                      const SizedBox(height: CommerceDesignTokens.spaceXs),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 13,
                            color: CommerceDesignTokens.textSecondaryOf(context),
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              product.location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: CommerceDesignTokens.caption(context),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
