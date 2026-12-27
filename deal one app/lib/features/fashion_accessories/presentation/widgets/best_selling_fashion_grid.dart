import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/fashion_accessories/domain/entities/fashion_home_entities.dart';
import 'package:market_space/features/fashion_accessories/presentation/theme/fashion_dark_tokens.dart';

/// Module 6: "الأكثر مبيعاً من أشهر الماركات" Section Header + 2-Column Product Cards.
class BestSellingFashionSectionHeader extends StatelessWidget {
  final VoidCallback onViewAllTap;

  const BestSellingFashionSectionHeader({
    super.key,
    required this.onViewAllTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'الأكثر مبيعاً من أشهر الماركات',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: FashionDarkTokens.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          TextButton(
            onPressed: onViewAllTap,
            style: TextButton.styleFrom(
              foregroundColor: FashionDarkTokens.amber,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'عرض الكل',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class BestSellingFashionSliverGrid extends StatelessWidget {
  final List<FashionProduct> products;
  final ValueChanged<FashionProduct> onProductTap;
  final ValueChanged<FashionProduct> onQuickAddTap;

  const BestSellingFashionSliverGrid({
    super.key,
    required this.products,
    required this.onProductTap,
    required this.onQuickAddTap,
  });

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final extraExtent = textScale > 1.0 ? (textScale - 1.0) * 38.0 : 0.0;

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 10,
          mainAxisExtent: 142 + extraExtent,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) => _FashionCompactCard(
            product: products[index],
            onTap: () => onProductTap(products[index]),
            onQuickAddTap: () => onQuickAddTap(products[index]),
          ),
          childCount: products.length,
        ),
      ),
    );
  }
}

class _FashionCompactCard extends StatelessWidget {
  final FashionProduct product;
  final VoidCallback onTap;
  final VoidCallback onQuickAddTap;

  const _FashionCompactCard({
    required this.product,
    required this.onTap,
    required this.onQuickAddTap,
  });

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat('#,##0', 'en_US');

    return Material(
      color: FashionDarkTokens.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: FashionDarkTokens.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Top Row: Thumbnail + Title & Subtitle
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      width: 50,
                      height: 50,
                      child: product.imageUrl != null &&
                              product.imageUrl!.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: product.imageUrl!,
                              fit: BoxFit.cover,
                              placeholder: (_, _) =>
                                  const _FashionThumbFallback(),
                              errorWidget: (_, _, _) =>
                                  const _FashionThumbFallback(),
                            )
                          : const _FashionThumbFallback(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          product.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: FashionDarkTokens.textPrimary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          product.subtitleTag,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: FashionDarkTokens.textMuted,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // Bottom Row: Star rating + Amber Price + Compact Amber `+` Quick-Add
              Row(
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        size: 13,
                        color: FashionDarkTokens.amber,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        product.rating.toStringAsFixed(1),
                        style: const TextStyle(
                          color: FashionDarkTokens.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        '${formatter.format(product.price)} ج.م',
                        maxLines: 1,
                        style: const TextStyle(
                          color: FashionDarkTokens.amber,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Material(
                    color: FashionDarkTokens.amber,
                    borderRadius: BorderRadius.circular(8),
                    child: InkWell(
                      onTap: onQuickAddTap,
                      borderRadius: BorderRadius.circular(8),
                      child: const SizedBox(
                        width: 28,
                        height: 28,
                        child: Icon(
                          Icons.add_rounded,
                          color: Color(0xFF111317),
                          size: 18,
                        ),
                      ),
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

class _FashionThumbFallback extends StatelessWidget {
  const _FashionThumbFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: FashionDarkTokens.surfaceElevated,
      alignment: Alignment.center,
      child: const Icon(
        Icons.checkroom_rounded,
        color: FashionDarkTokens.amber,
        size: 22,
      ),
    );
  }
}

/// Quick Size/Color Variant Selector Sheet before adding to cart.
Future<({String? size, String? color})?> showFashionVariantSelectorSheet(
  BuildContext context, {
  required FashionProduct product,
}) {
  return showModalBottomSheet<({String? size, String? color})>(
    context: context,
    backgroundColor: FashionDarkTokens.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => _VariantSelectorBody(product: product),
  );
}

class _VariantSelectorBody extends StatefulWidget {
  final FashionProduct product;
  const _VariantSelectorBody({required this.product});

  @override
  State<_VariantSelectorBody> createState() => _VariantSelectorBodyState();
}

class _VariantSelectorBodyState extends State<_VariantSelectorBody> {
  String? _selectedSize;
  String? _selectedColor;

  @override
  void initState() {
    super.initState();
    _selectedSize = widget.product.availableSizes.firstOrNull;
    _selectedColor = widget.product.availableColors.firstOrNull;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: FashionDarkTokens.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              widget.product.title,
              style: const TextStyle(
                color: FashionDarkTokens.textPrimary,
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (widget.product.availableSizes.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text(
                'اختر المقاس',
                style: TextStyle(
                  color: FashionDarkTokens.textSecondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.product.availableSizes.map((s) {
                  final sel = _selectedSize == s;
                  return ChoiceChip(
                    label: Text(s),
                    selected: sel,
                    onSelected: (_) => setState(() => _selectedSize = s),
                    selectedColor: FashionDarkTokens.amber,
                    backgroundColor: FashionDarkTokens.surfaceElevated,
                    labelStyle: TextStyle(
                      color: sel
                          ? const Color(0xFF111317)
                          : FashionDarkTokens.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  );
                }).toList(),
              ),
            ],
            if (widget.product.availableColors.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text(
                'اختر اللون',
                style: TextStyle(
                  color: FashionDarkTokens.textSecondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.product.availableColors.map((c) {
                  final sel = _selectedColor == c;
                  return ChoiceChip(
                    label: Text(c),
                    selected: sel,
                    onSelected: (_) => setState(() => _selectedColor = c),
                    selectedColor: FashionDarkTokens.amber,
                    backgroundColor: FashionDarkTokens.surfaceElevated,
                    labelStyle: TextStyle(
                      color: sel
                          ? const Color(0xFF111317)
                          : FashionDarkTokens.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.of(context).pop((
                  size: _selectedSize,
                  color: _selectedColor,
                )),
                style: ElevatedButton.styleFrom(
                  backgroundColor: FashionDarkTokens.amber,
                  foregroundColor: const Color(0xFF111317),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.shopping_bag_outlined, size: 18),
                label: const Text(
                  'أضف إلى السلة',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
