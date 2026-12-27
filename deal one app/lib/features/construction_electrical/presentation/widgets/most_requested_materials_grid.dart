import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/construction_electrical/domain/entities/materials_home_entities.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';

/// Module 7: "الخامات الأكثر طلباً" Compact 2-Column Product Cards Grid.
///
/// Matches the reference screenshot layout:
/// - Compact dark card (`#1A1D21`, radius 16, fixed `mainAxisExtent: 146`).
/// - Top row: Square rounded thumbnail (Start) + 2-line title + brand/fulfillment tag.
/// - Bottom row: Star rating (`★ 4.9`), Amber price with unit (`38,500 ج.م / طن`)
///   using `FontFeature.tabularFigures()`, and compact Amber `+` quick-add button
///   with instant quantity state.
class MostRequestedMaterialsSectionHeader extends StatelessWidget {
  final VoidCallback onViewAllTap;

  const MostRequestedMaterialsSectionHeader({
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
              'الخامات الأكثر طلباً',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: MaterialsDarkTokens.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          TextButton(
            onPressed: onViewAllTap,
            style: TextButton.styleFrom(
              foregroundColor: MaterialsDarkTokens.amber,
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

class MostRequestedMaterialsSliverGrid extends StatelessWidget {
  final List<MaterialProduct> products;
  final Map<String, int> quickAddQuantities;
  final ValueChanged<MaterialProduct> onProductTap;
  final ValueChanged<MaterialProduct> onQuickAddTap;

  const MostRequestedMaterialsSliverGrid({
    super.key,
    required this.products,
    required this.quickAddQuantities,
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
          mainAxisExtent: 146 + extraExtent,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final product = products[index];
            final qty = quickAddQuantities[product.id] ?? 0;
            return _MaterialCompactCard(
              product: product,
              quantity: qty,
              onTap: () => onProductTap(product),
              onQuickAddTap: () => onQuickAddTap(product),
            );
          },
          childCount: products.length,
        ),
      ),
    );
  }
}

class _MaterialCompactCard extends StatelessWidget {
  final MaterialProduct product;
  final int quantity;
  final VoidCallback onTap;
  final VoidCallback onQuickAddTap;

  const _MaterialCompactCard({
    required this.product,
    required this.quantity,
    required this.onTap,
    required this.onQuickAddTap,
  });

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat('#,##0', 'en_US');

    return Material(
      color: MaterialsDarkTokens.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: MaterialsDarkTokens.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Top Row: Thumbnail + Title & Brand/Fulfillment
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
                              placeholder: (_, _) => const _ProductThumbFallback(),
                              errorWidget: (_, _, _) =>
                                  const _ProductThumbFallback(),
                            )
                          : const _ProductThumbFallback(),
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
                            color: MaterialsDarkTokens.textPrimary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${product.brandOrSupplier} • ${product.fulfillmentTag}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: MaterialsDarkTokens.textMuted,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // Bottom Row: Rating + Amber Price/Unit + Quick-Add Button
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Star rating
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        size: 13,
                        color: MaterialsDarkTokens.amber,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        product.rating.toStringAsFixed(1),
                        style: const TextStyle(
                          color: MaterialsDarkTokens.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 6),

                  // Price with unit
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        '${formatter.format(product.price)} ج.م / ${product.unitAr}',
                        maxLines: 1,
                        style: const TextStyle(
                          color: MaterialsDarkTokens.amber,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),

                  // Compact Amber `+` Quick-Add button
                  Material(
                    color: MaterialsDarkTokens.amber,
                    borderRadius: BorderRadius.circular(8),
                    child: InkWell(
                      onTap: onQuickAddTap,
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(
                        width: 28,
                        height: 28,
                        child: Center(
                          child: quantity > 0
                              ? Text(
                                  '$quantity',
                                  style: const TextStyle(
                                    color: Color(0xFF111317),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                )
                              : const Icon(
                                  Icons.add_rounded,
                                  color: Color(0xFF111317),
                                  size: 18,
                                ),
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

class _ProductThumbFallback extends StatelessWidget {
  const _ProductThumbFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: MaterialsDarkTokens.surfaceElevated,
      alignment: Alignment.center,
      child: const Icon(
        Icons.construction_rounded,
        color: MaterialsDarkTokens.amber,
        size: 22,
      ),
    );
  }
}
