import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/cars_maintenance/domain/entities/automotive_home_entities.dart';
import 'package:market_space/features/cars_maintenance/presentation/theme/automotive_dark_tokens.dart';

/// Module 5: "أقسام السيارات والصيانة" 2-Column × 3-Row Compact Categories Grid.
class AutomotiveCategoriesGrid extends StatelessWidget {
  final List<AutomotiveCategory> categories;
  final String? selectedCategorySlug;
  final ValueChanged<AutomotiveCategory> onCategoryTap;
  final VoidCallback onViewAllTap;

  const AutomotiveCategoriesGrid({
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
                  'أقسام السيارات والصيانة',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AutomotiveDarkTokens.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              TextButton(
                onPressed: onViewAllTap,
                style: TextButton.styleFrom(
                  foregroundColor: AutomotiveDarkTokens.amber,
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
                    ? AutomotiveDarkTokens.amber.withValues(alpha: 0.14)
                    : AutomotiveDarkTokens.surface,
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
                            ? AutomotiveDarkTokens.amber
                            : AutomotiveDarkTokens.border,
                        width: isSelected ? 1.4 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          icon,
                          size: 20,
                          color: isSelected
                              ? AutomotiveDarkTokens.amber
                              : AutomotiveDarkTokens.textSecondary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            cat.nameAr,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isSelected
                                  ? AutomotiveDarkTokens.amber
                                  : AutomotiveDarkTokens.textPrimary,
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
      case 'cars_sale':
        return Icons.directions_car_outlined;
      case 'rental':
        return Icons.car_rental_outlined;
      case 'parts':
        return Icons.settings_outlined;
      case 'motorcycles':
        return Icons.two_wheeler_rounded;
      case 'trucks':
        return Icons.local_shipping_outlined;
      case 'workshops':
        return Icons.build_outlined;
      default:
        return Icons.directions_car_outlined;
    }
  }
}
