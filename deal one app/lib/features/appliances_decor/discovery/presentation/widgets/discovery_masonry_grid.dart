import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/appliances_decor/discovery/domain/models/appliances_discovery_models.dart';
import 'package:market_space/features/appliances_decor/discovery/presentation/widgets/discovery_masonry_product_card.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';

/// Responsive Pinterest-style Masonry Grid for Appliances & Decor products.
/// - 2 columns on mobile (< 600px), 3 on tablet (600-1023px), 4 on desktop (>= 1024px).
/// - Greedily balances columns by estimated visual height so no column lags behind.
/// - Zero external dependencies; works cleanly inside CustomScrollView via SliverToBoxAdapter.
class DiscoveryMasonryGrid extends StatelessWidget {
  final List<DiscoveryProductItem> items;
  final EdgeInsetsGeometry padding;
  final double crossAxisSpacing;
  final double mainAxisSpacing;
  final void Function(DiscoveryProductItem item)? onItemTap;

  const DiscoveryMasonryGrid({
    super.key,
    required this.items,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
    this.crossAxisSpacing = 12,
    this.mainAxisSpacing = 18,
    this.onItemTap,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final colCount = CommerceDesignTokens.productGridColumnsForWidth(
          constraints.maxWidth,
        );
        final columns = List.generate(
          colCount,
          (_) => <DiscoveryProductItem>[],
        );
        final columnHeights = List<double>.filled(colCount, 0);

        for (final item in items) {
          var shortestIndex = 0;
          for (var i = 1; i < colCount; i++) {
            if (columnHeights[i] < columnHeights[shortestIndex]) {
              shortestIndex = i;
            }
          }
          columns[shortestIndex].add(item);
          // Estimated relative height: image (1 / aspectRatio) + text block (~0.52)
          columnHeights[shortestIndex] +=
              (1.0 / item.effectiveAspectRatio) + 0.52;
        }

        return Padding(
          key: const Key('discovery_masonry_grid'),
          padding: padding,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var col = 0; col < colCount; col++) ...[
                if (col > 0) SizedBox(width: crossAxisSpacing),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < columns[col].length; i++) ...[
                        if (i > 0) SizedBox(height: mainAxisSpacing),
                        DiscoveryMasonryProductCard(
                          item: columns[col][i],
                          onTap: onItemTap != null
                              ? () => onItemTap!(columns[col][i])
                              : null,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Lightweight staggered skeleton placeholder matching the Masonry Grid rhythm.
class DiscoveryMasonrySkeleton extends StatelessWidget {
  final EdgeInsetsGeometry padding;

  const DiscoveryMasonrySkeleton({
    super.key,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark
        ? const Color(0xFF1A1E24)
        : CommerceDesignTokens.surfaceMutedLight;

    return LayoutBuilder(
      builder: (context, constraints) {
        final colCount = CommerceDesignTokens.productGridColumnsForWidth(
          constraints.maxWidth,
        );
        const ratios = [0.78, 1.0, 0.85, 0.72];

        return Padding(
          padding: padding,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var col = 0; col < colCount; col++) ...[
                if (col > 0) const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    children: [
                      for (var row = 0; row < 2; row++) ...[
                        if (row > 0) const SizedBox(height: 18),
                        AspectRatio(
                          aspectRatio: ratios[(col + row) % ratios.length],
                          child: Container(
                            decoration: BoxDecoration(
                              color: baseColor,
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          height: 12,
                          decoration: BoxDecoration(
                            color: baseColor,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Container(
                            width: 72,
                            height: 12,
                            decoration: BoxDecoration(
                              color: baseColor,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
