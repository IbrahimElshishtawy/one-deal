import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/fashion_accessories/domain/entities/fashion_home_entities.dart';
import 'package:market_space/features/fashion_accessories/presentation/theme/fashion_dark_tokens.dart';

/// Module 5: "الأقسام والفئات" 2-Column × 3-Row Compact Dark Categories Grid.
class FashionCategoriesGrid extends StatelessWidget {
  final List<FashionCategory> categories;
  final String? selectedCategorySlug;
  final ValueChanged<FashionCategory> onCategoryTap;
  final VoidCallback onViewAllTap;

  const FashionCategoriesGrid({
    super.key,
    required this.categories,
    required this.selectedCategorySlug,
    required this.onCategoryTap,
    required this.onViewAllTap,
  });

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) return const SizedBox.shrink();
    final visible = categories.take(6).toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'الأقسام والفئات',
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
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
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: visible.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              mainAxisExtent: 54,
            ),
            itemBuilder: (context, index) {
              final cat = visible[index];
              final isSelected = selectedCategorySlug == cat.slug;
              final icon = _iconForCategory(cat.iconKey);

              return Material(
                color: isSelected
                    ? FashionDarkTokens.amber.withValues(alpha: 0.14)
                    : FashionDarkTokens.surface,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  onTap: () => onCategoryTap(cat),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected
                            ? FashionDarkTokens.amber
                            : FashionDarkTokens.border,
                        width: isSelected ? 1.4 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          icon,
                          size: 20,
                          color: isSelected
                              ? FashionDarkTokens.amber
                              : FashionDarkTokens.textSecondary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            cat.nameAr,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isSelected
                                  ? FashionDarkTokens.amber
                                  : FashionDarkTokens.textPrimary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  IconData _iconForCategory(String iconKey) {
    switch (iconKey) {
      case 'men':
        return Icons.checkroom_outlined;
      case 'women':
        return Icons.dry_cleaning_outlined;
      case 'shoes_bags':
        return Icons.shopping_bag_outlined;
      case 'kids':
        return Icons.child_care_outlined;
      case 'sports':
        return Icons.directions_run_rounded;
      case 'watches':
        return Icons.watch_outlined;
      default:
        return Icons.checkroom_outlined;
    }
  }
}
