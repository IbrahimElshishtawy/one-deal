import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/features/appliances_decor/shop_the_look/domain/models/look_design_model.dart';

/// Interactive Shop The Look viewer with RTL-safe percentage hotspot positioning.
///
/// Coordinates (xPercent, yPercent) are always anchored to the physical left/top
/// of the image canvas via [Positioned] (not PositionedDirectional), ensuring
/// identical pin accuracy across RTL and LTR locales and all screen widths.
class InteractiveLookViewer extends StatefulWidget {
  final LookDesignModel look;
  final ValueChanged<LookHotspotProductModel>? onProductTap;
  final ValueChanged<LookHotspotProductModel>? onAddToCart;
  final ValueChanged<List<LookHotspotProductModel>>? onAddAllToCart;

  const InteractiveLookViewer({
    super.key,
    required this.look,
    this.onProductTap,
    this.onAddToCart,
    this.onAddAllToCart,
  });

  @override
  State<InteractiveLookViewer> createState() => _InteractiveLookViewerState();
}

class _InteractiveLookViewerState extends State<InteractiveLookViewer> {
  String? _selectedHotspotId;

  LookHotspotModel? get _selectedHotspot {
    if (_selectedHotspotId == null) return null;
    for (final h in widget.look.hotspots) {
      if (h.id == _selectedHotspotId) return h;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final title = isArabic ? widget.look.titleAr : widget.look.titleEn;
    final availableProducts = widget.look.availableProducts;
    final selected = _selectedHotspot;

    return Container(
      decoration: CommerceDesignTokens.featuredCardDecoration(context),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: CommerceDesignTokens.lookDesignAspectRatio,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final height = constraints.maxHeight;
                const pinSize = 28.0;

                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      widget.look.imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: CommerceDesignTokens.surfaceMutedOf(context),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.chair_outlined,
                          size: 42,
                          color: CommerceDesignTokens.textSecondaryOf(context),
                        ),
                      ),
                    ),
                    // Physical-coordinate hotspot pins (RTL-invariant)
                    for (final hotspot in widget.look.hotspots)
                      Positioned(
                        left: ((hotspot.xPercent / 100.0) * width - pinSize / 2)
                            .clamp(0.0, width - pinSize),
                        top: ((hotspot.yPercent / 100.0) * height - pinSize / 2)
                            .clamp(0.0, height - pinSize),
                        child: GestureDetector(
                          key: Key('look_hotspot_${hotspot.id}'),
                          onTap: () {
                            setState(() {
                              _selectedHotspotId =
                                  _selectedHotspotId == hotspot.id
                                      ? null
                                      : hotspot.id;
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: pinSize,
                            height: pinSize,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _selectedHotspotId == hotspot.id
                                  ? CommerceDesignTokens.primary
                                  : CommerceDesignTokens.hotspotPin.withValues(
                                      alpha: 0.92,
                                    ),
                              border: Border.all(
                                color: _selectedHotspotId == hotspot.id
                                    ? Colors.white
                                    : CommerceDesignTokens.hotspotPinBorder,
                                width: 2.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.28),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.shopping_bag_outlined,
                              size: 14,
                              color: _selectedHotspotId == hotspot.id
                                  ? Colors.white
                                  : CommerceDesignTokens.primary,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(CommerceDesignTokens.spaceMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: CommerceDesignTokens.titleMedium(context),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: CommerceDesignTokens.spaceSm),
                    Text(
                      isArabic
                          ? '${widget.look.hotspots.length} منتجات'
                          : '${widget.look.hotspots.length} items',
                      style: CommerceDesignTokens.caption(context),
                    ),
                  ],
                ),
                if (selected != null) ...[
                  const SizedBox(height: CommerceDesignTokens.spaceMd),
                  _SelectedHotspotCard(
                    hotspot: selected,
                    isArabic: isArabic,
                    onProductTap: widget.onProductTap,
                    onAddToCart: widget.onAddToCart,
                  ),
                ],
                if (availableProducts.isNotEmpty &&
                    widget.onAddAllToCart != null) ...[
                  const SizedBox(height: CommerceDesignTokens.spaceMd),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: Key('look_add_all_${widget.look.id}'),
                      style: CommerceDesignTokens.primaryButtonStyle(context),
                      onPressed: () =>
                          widget.onAddAllToCart!(availableProducts),
                      icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                      label: Text(
                        isArabic
                            ? 'أضف المتاح للسلة (${availableProducts.length})'
                            : 'Add Available to Cart (${availableProducts.length})',
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectedHotspotCard extends StatelessWidget {
  final LookHotspotModel hotspot;
  final bool isArabic;
  final ValueChanged<LookHotspotProductModel>? onProductTap;
  final ValueChanged<LookHotspotProductModel>? onAddToCart;

  const _SelectedHotspotCard({
    required this.hotspot,
    required this.isArabic,
    this.onProductTap,
    this.onAddToCart,
  });

  @override
  Widget build(BuildContext context) {
    final product = hotspot.product;
    if (product == null) {
      return Container(
        key: const Key('look_hotspot_unavailable_card'),
        padding: const EdgeInsets.all(CommerceDesignTokens.spaceMd),
        decoration: BoxDecoration(
          color: CommerceDesignTokens.surfaceMutedOf(context),
          borderRadius: BorderRadius.circular(CommerceDesignTokens.radiusMd),
        ),
        child: Text(
          isArabic
              ? 'هذا المنتج لم يعد متاحاً حالياً'
              : 'This product is no longer available',
          style: CommerceDesignTokens.bodyMedium(context),
        ),
      );
    }

    return Container(
      key: Key('look_hotspot_product_${product.id}'),
      padding: const EdgeInsets.all(CommerceDesignTokens.spaceSm),
      decoration: BoxDecoration(
        color: CommerceDesignTokens.surfaceMutedOf(context),
        borderRadius: BorderRadius.circular(CommerceDesignTokens.radiusMd),
        border: Border.all(color: CommerceDesignTokens.borderOf(context)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(CommerceDesignTokens.radiusSm),
            child: SizedBox(
              width: 56,
              height: 56,
              child: product.imageUrl != null
                  ? Image.network(
                      product.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(Icons.image_outlined),
                    )
                  : const Icon(Icons.image_outlined),
            ),
          ),
          const SizedBox(width: CommerceDesignTokens.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.title,
                  style: CommerceDesignTokens.titleSmall(context),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${product.price.toStringAsFixed(0)} ${product.currency}',
                  style: CommerceDesignTokens.priceStyle(context, fontSize: 13.5),
                ),
                const SizedBox(height: 2),
                Text(
                  product.isAvailable
                      ? (isArabic ? 'متاح الآن' : 'In Stock')
                      : (isArabic ? 'غير متاح حالياً' : 'Out of Stock'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: product.isAvailable
                        ? CommerceDesignTokens.success
                        : CommerceDesignTokens.error,
                  ),
                ),
              ],
            ),
          ),
          if (onProductTap != null)
            IconButton(
              tooltip: isArabic ? 'عرض المنتج' : 'View Product',
              onPressed: () => onProductTap!(product),
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
            ),
          if (product.isAvailable && onAddToCart != null)
            IconButton(
              key: Key('look_hotspot_add_cart_${product.id}'),
              tooltip: isArabic ? 'أضف للسلة' : 'Add to Cart',
              onPressed: () => onAddToCart!(product),
              icon: const Icon(
                Icons.add_shopping_cart_rounded,
                size: 20,
                color: CommerceDesignTokens.primary,
              ),
            ),
        ],
      ),
    );
  }
}
