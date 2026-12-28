import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/construction_electrical/domain/entities/materials_home_entities.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';

/// Vertical stacked display modes for "الخامات الأكثر طلباً".
enum MaterialsListViewMode {
  /// Wide horizontal list card (84×84 thumbnail + full details + quick-add).
  list,

  /// Compact B2B rows for scanning more materials quickly.
  compact,

  /// Large editorial showcase card with 16:9 image banner on top.
  showcase,
}

/// Module 7: "الخامات الأكثر طلباً" Header with View-Mode Switcher & View All.
class MostRequestedMaterialsSectionHeader extends StatelessWidget {
  final VoidCallback onViewAllTap;
  final MaterialsListViewMode viewMode;
  final ValueChanged<MaterialsListViewMode>? onViewModeChanged;

  const MostRequestedMaterialsSectionHeader({
    super.key,
    required this.onViewAllTap,
    this.viewMode = MaterialsListViewMode.list,
    this.onViewModeChanged,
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
          if (onViewModeChanged != null) ...[
            _ViewModeSwitcher(
              current: viewMode,
              onChanged: onViewModeChanged!,
            ),
            const SizedBox(width: 8),
          ],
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

class _ViewModeSwitcher extends StatelessWidget {
  final MaterialsListViewMode current;
  final ValueChanged<MaterialsListViewMode> onChanged;

  const _ViewModeSwitcher({
    required this.current,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: MaterialsDarkTokens.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: MaterialsDarkTokens.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ViewModeIconButton(
            icon: Icons.view_agenda_outlined,
            tooltip: 'عرض بطاقات أفقية',
            selected: current == MaterialsListViewMode.list,
            onTap: () => onChanged(MaterialsListViewMode.list),
          ),
          _ViewModeIconButton(
            icon: Icons.view_list_rounded,
            tooltip: 'عرض صفوف مضغوطة',
            selected: current == MaterialsListViewMode.compact,
            onTap: () => onChanged(MaterialsListViewMode.compact),
          ),
          _ViewModeIconButton(
            icon: Icons.view_day_outlined,
            tooltip: 'عرض بصورة كبيرة',
            selected: current == MaterialsListViewMode.showcase,
            onTap: () => onChanged(MaterialsListViewMode.showcase),
          ),
        ],
      ),
    );
  }
}

class _ViewModeIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;

  const _ViewModeIconButton({
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: selected
            ? MaterialsDarkTokens.amber.withValues(alpha: 0.18)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 28,
            height: 26,
            child: Icon(
              icon,
              size: 16,
              color: selected
                  ? MaterialsDarkTokens.amber
                  : MaterialsDarkTokens.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class MostRequestedMaterialsSliverGrid extends StatelessWidget {
  final List<MaterialProduct> products;
  final Map<String, int> quickAddQuantities;
  final ValueChanged<MaterialProduct> onProductTap;
  final ValueChanged<MaterialProduct> onQuickAddTap;
  final MaterialsListViewMode viewMode;

  const MostRequestedMaterialsSliverGrid({
    super.key,
    required this.products,
    required this.quickAddQuantities,
    required this.onProductTap,
    required this.onQuickAddTap,
    this.viewMode = MaterialsListViewMode.list,
  });

  @override
  Widget build(BuildContext context) {
    final spacing = switch (viewMode) {
      MaterialsListViewMode.list => 12.0,
      MaterialsListViewMode.compact => 8.0,
      MaterialsListViewMode.showcase => 14.0,
    };

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverList.separated(
        itemCount: products.length,
        separatorBuilder: (_, _) => SizedBox(height: spacing),
        itemBuilder: (context, index) {
          final product = products[index];
          final qty = quickAddQuantities[product.id] ?? 0;
          return switch (viewMode) {
            MaterialsListViewMode.list => _MaterialHorizontalCard(
                product: product,
                quantity: qty,
                onTap: () => onProductTap(product),
                onQuickAddTap: () => onQuickAddTap(product),
              ),
            MaterialsListViewMode.compact => _MaterialCompactRowCard(
                product: product,
                quantity: qty,
                onTap: () => onProductTap(product),
                onQuickAddTap: () => onQuickAddTap(product),
              ),
            MaterialsListViewMode.showcase => _MaterialShowcaseCard(
                product: product,
                quantity: qty,
                onTap: () => onProductTap(product),
                onQuickAddTap: () => onQuickAddTap(product),
              ),
          };
        },
      ),
    );
  }
}

/// Mode 1 (Default): Wide horizontal list card with 84×84 thumbnail.
class _MaterialHorizontalCard extends StatelessWidget {
  final MaterialProduct product;
  final int quantity;
  final VoidCallback onTap;
  final VoidCallback onQuickAddTap;

  const _MaterialHorizontalCard({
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
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: MaterialsDarkTokens.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Start: 84×84 Thumbnail
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 84,
                  height: 84,
                  child: _ProductImage(imageUrl: product.imageUrl),
                ),
              ),
              const SizedBox(width: 12),

              // Body: Title, Brand/Fulfillment + Rating, Price + Quick-Add
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: MaterialsDarkTokens.textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${product.brandOrSupplier} • ${product.fulfillmentTag}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: MaterialsDarkTokens.textMuted,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        _RatingBadge(rating: product.rating),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '${formatter.format(product.price)} ج.م',
                                  style: const TextStyle(
                                    color: MaterialsDarkTokens.amber,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                TextSpan(
                                  text: ' / ${product.unitAr}',
                                  style: const TextStyle(
                                    color: MaterialsDarkTokens.textSecondary,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _QuickAddSquareButton(
                          quantity: quantity,
                          size: 32,
                          onTap: onQuickAddTap,
                        ),
                      ],
                    ),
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

/// Mode 2: Compact B2B row card for scanning more items stacked vertically.
class _MaterialCompactRowCard extends StatelessWidget {
  final MaterialProduct product;
  final int quantity;
  final VoidCallback onTap;
  final VoidCallback onQuickAddTap;

  const _MaterialCompactRowCard({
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
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: MaterialsDarkTokens.border),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: _ProductImage(imageUrl: product.imageUrl),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      product.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: MaterialsDarkTokens.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${formatter.format(product.price)} ج.م / ${product.unitAr}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: MaterialsDarkTokens.amber,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        _RatingBadge(rating: product.rating),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _QuickAddSquareButton(
                quantity: quantity,
                size: 30,
                onTap: onQuickAddTap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Mode 3: Large showcase card with full-width image header.
class _MaterialShowcaseCard extends StatelessWidget {
  final MaterialProduct product;
  final int quantity;
  final VoidCallback onTap;
  final VoidCallback onQuickAddTap;

  const _MaterialShowcaseCard({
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
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: MaterialsDarkTokens.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Image Banner with overlay badges
              SizedBox(
                height: 156,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _ProductImage(imageUrl: product.imageUrl),
                    PositionedDirectional(
                      top: 10,
                      start: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          product.fulfillmentTag,
                          style: const TextStyle(
                            color: MaterialsDarkTokens.textPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    PositionedDirectional(
                      top: 10,
                      end: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: _RatingBadge(rating: product.rating),
                      ),
                    ),
                  ],
                ),
              ),

              // Bottom Details
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: MaterialsDarkTokens.textPrimary,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      product.brandOrSupplier,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: MaterialsDarkTokens.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '${formatter.format(product.price)} ج.م',
                                  style: const TextStyle(
                                    color: MaterialsDarkTokens.amber,
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w900,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                TextSpan(
                                  text: ' / ${product.unitAr}',
                                  style: const TextStyle(
                                    color: MaterialsDarkTokens.textSecondary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Material(
                          color: MaterialsDarkTokens.amber,
                          borderRadius: BorderRadius.circular(10),
                          child: InkWell(
                            onTap: onQuickAddTap,
                            borderRadius: BorderRadius.circular(10),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    quantity > 0
                                        ? Icons.check_rounded
                                        : Icons.add_rounded,
                                    size: 16,
                                    color: const Color(0xFF111317),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    quantity > 0 ? 'مضاف ($quantity)' : 'أضف',
                                    style: const TextStyle(
                                      color: Color(0xFF111317),
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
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

class _RatingBadge extends StatelessWidget {
  final double rating;

  const _RatingBadge({required this.rating});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.star_rounded,
          size: 13,
          color: MaterialsDarkTokens.amber,
        ),
        const SizedBox(width: 2),
        Text(
          rating.toStringAsFixed(1),
          style: const TextStyle(
            color: MaterialsDarkTokens.textSecondary,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _QuickAddSquareButton extends StatelessWidget {
  final int quantity;
  final double size;
  final VoidCallback onTap;

  const _QuickAddSquareButton({
    required this.quantity,
    required this.size,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: MaterialsDarkTokens.amber,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: SizedBox(
          width: size,
          height: size,
          child: Center(
            child: quantity > 0
                ? Text(
                    '$quantity',
                    style: const TextStyle(
                      color: Color(0xFF111317),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  )
                : const Icon(
                    Icons.add_rounded,
                    color: Color(0xFF111317),
                    size: 19,
                  ),
          ),
        ),
      ),
    );
  }
}

class _ProductImage extends StatelessWidget {
  final String? imageUrl;

  const _ProductImage({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: imageUrl!,
        fit: BoxFit.cover,
        placeholder: (_, _) => const _ProductThumbFallback(),
        errorWidget: (_, _, _) => const _ProductThumbFallback(),
      );
    }
    return const _ProductThumbFallback();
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
        size: 24,
      ),
    );
  }
}
