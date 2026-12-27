import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/main_hub/domain/entities/main_home_entities.dart';
import 'package:market_space/features/main_hub/presentation/theme/main_home_dark_tokens.dart';

/// Module 5: "أحدث الإعلانات" Section Header + 2-Column Cross-Vertical Listing Cards.
class LatestGlobalListingsHeader extends StatelessWidget {
  final VoidCallback onFilterTap;

  const LatestGlobalListingsHeader({super.key, required this.onFilterTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'أحدث الإعلانات',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: MainHomeDarkTokens.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          TextButton(
            onPressed: onFilterTap,
            style: TextButton.styleFrom(
              foregroundColor: MainHomeDarkTokens.amber,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'تصفية',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class LatestGlobalListingsSliverGrid extends StatelessWidget {
  final List<GlobalListingItem> items;
  final ValueChanged<GlobalListingItem> onItemTap;
  final ValueChanged<GlobalListingItem> onQuickActionTap;

  const LatestGlobalListingsSliverGrid({
    super.key,
    required this.items,
    required this.onItemTap,
    required this.onQuickActionTap,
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
          mainAxisExtent: 152 + extraExtent,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) => _GlobalListingCompactCard(
            item: items[index],
            onTap: () => onItemTap(items[index]),
            onQuickActionTap: () => onQuickActionTap(items[index]),
          ),
          childCount: items.length,
        ),
      ),
    );
  }
}

class _GlobalListingCompactCard extends StatelessWidget {
  final GlobalListingItem item;
  final VoidCallback onTap;
  final VoidCallback onQuickActionTap;

  const _GlobalListingCompactCard({
    required this.item,
    required this.onTap,
    required this.onQuickActionTap,
  });

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat('#,##0', 'en_US');

    return Material(
      color: MainHomeDarkTokens.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: MainHomeDarkTokens.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Subtle dark-glass category pill
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: MainHomeDarkTokens.surfaceElevated,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: MainHomeDarkTokens.border),
                ),
                child: Text(
                  item.categoryLabelAr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: MainHomeDarkTokens.textSecondary,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),

              // Middle Row: Thumbnail + Title & Key Specs
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: item.imageUrl != null && item.imageUrl!.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: item.imageUrl!,
                              fit: BoxFit.cover,
                              placeholder: (_, _) =>
                                  const _ListingThumbFallback(),
                              errorWidget: (_, _, _) =>
                                  const _ListingThumbFallback(),
                            )
                          : const _ListingThumbFallback(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          item.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: MainHomeDarkTokens.textPrimary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            height: 1.18,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.keySpecsLine,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: MainHomeDarkTokens.textMuted,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // Bottom Row: Rating + Bold Amber Price + Compact Amber `+` button
              Row(
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        size: 13,
                        color: MainHomeDarkTokens.amber,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        item.rating.toStringAsFixed(1),
                        style: const TextStyle(
                          color: MainHomeDarkTokens.textSecondary,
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
                        '${formatter.format(item.price)} ج.م',
                        maxLines: 1,
                        style: const TextStyle(
                          color: MainHomeDarkTokens.amber,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Material(
                    color: MainHomeDarkTokens.amber,
                    borderRadius: BorderRadius.circular(8),
                    child: InkWell(
                      onTap: onQuickActionTap,
                      borderRadius: BorderRadius.circular(8),
                      child: const SizedBox(
                        width: 26,
                        height: 26,
                        child: Icon(
                          Icons.add_rounded,
                          color: Color(0xFF111317),
                          size: 17,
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

class _ListingThumbFallback extends StatelessWidget {
  const _ListingThumbFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: MainHomeDarkTokens.surfaceElevated,
      alignment: Alignment.center,
      child: const Icon(
        Icons.storefront_rounded,
        color: MainHomeDarkTokens.amber,
        size: 20,
      ),
    );
  }
}
