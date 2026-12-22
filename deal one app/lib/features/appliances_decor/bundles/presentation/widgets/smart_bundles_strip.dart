import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/bundles/domain/models/smart_bundle_model.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';

class SmartBundlesStrip extends StatelessWidget {
  final List<SmartBundleModel> bundles;
  final ValueChanged<SmartBundleModel>? onBundleTap;
  final ValueChanged<SmartBundleModel>? onAddBundleToCart;
  final double horizontalPadding;

  const SmartBundlesStrip({
    super.key,
    required this.bundles,
    this.onBundleTap,
    this.onAddBundleToCart,
    this.horizontalPadding = CommerceDesignTokens.spaceLg,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return SizedBox(
      height: 248,
      child: ListView.separated(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        scrollDirection: Axis.horizontal,
        itemCount: bundles.length,
        separatorBuilder: (_, _) =>
            const SizedBox(width: CommerceDesignTokens.spaceMd),
        itemBuilder: (context, index) {
          final bundle = bundles[index];
          final title = isArabic ? bundle.titleAr : bundle.titleEn;

          return InkWell(
            key: Key('bundle_card_${bundle.id}'),
            borderRadius: BorderRadius.circular(CommerceDesignTokens.radiusLg),
            onTap: onBundleTap != null ? () => onBundleTap!(bundle) : null,
            child: Container(
              width: 264,
              decoration: CommerceDesignTokens.featuredCardDecoration(
                context,
                radius: CommerceDesignTokens.radiusLg,
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 112,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (bundle.coverImageUrl != null &&
                            bundle.coverImageUrl!.isNotEmpty)
                          Image.network(
                            bundle.coverImageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              color: CommerceDesignTokens.bundleAccentSoft,
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.inventory_2_outlined,
                                size: 36,
                                color: CommerceDesignTokens.bundleAccent,
                              ),
                            ),
                          )
                        else
                          Container(
                            color: CommerceDesignTokens.bundleAccentSoft,
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.inventory_2_outlined,
                              size: 36,
                              color: CommerceDesignTokens.bundleAccent,
                            ),
                          ),
                        if (bundle.discountPercent > 0)
                          PositionedDirectional(
                            top: 8,
                            start: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: CommerceDesignTokens.bundleAccent,
                                borderRadius: BorderRadius.circular(
                                  CommerceDesignTokens.radiusPill,
                                ),
                              ),
                              child: Text(
                                isArabic
                                    ? 'وفر ${bundle.discountPercent}%'
                                    : 'Save ${bundle.discountPercent}%',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(CommerceDesignTokens.spaceMd),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: CommerceDesignTokens.titleSmall(context),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isArabic
                                ? '${bundle.items.length} منتجات في الباقة'
                                : '${bundle.items.length} items in bundle',
                            style: CommerceDesignTokens.caption(context),
                          ),
                          const Spacer(),
                          Row(
                            children: [
                              Text(
                                '${bundle.bundlePrice.toStringAsFixed(0)} EGP',
                                style: CommerceDesignTokens.priceStyle(context),
                              ),
                              if (bundle.originalTotalPrice >
                                  bundle.bundlePrice) ...[
                                const SizedBox(width: 6),
                                Text(
                                  bundle.originalTotalPrice.toStringAsFixed(0),
                                  style: CommerceDesignTokens.caption(context)
                                      .copyWith(
                                        decoration: TextDecoration.lineThrough,
                                      ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  bundle.isAvailable
                                      ? (isArabic ? 'متاحة الآن' : 'Available')
                                      : (isArabic
                                            ? 'غير متاحة حالياً'
                                            : 'Unavailable'),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: bundle.isAvailable
                                        ? CommerceDesignTokens.success
                                        : CommerceDesignTokens.error,
                                  ),
                                ),
                              ),
                              if (bundle.isAvailable &&
                                  onAddBundleToCart != null)
                                TextButton(
                                  key: Key('bundle_add_cart_${bundle.id}'),
                                  onPressed: () => onAddBundleToCart!(bundle),
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: Text(
                                    isArabic ? 'أضف للسلة' : 'Add to Cart',
                                  ),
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
          );
        },
      ),
    );
  }
}
