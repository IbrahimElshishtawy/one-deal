import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/services_engineering/domain/entities/services_home_entities.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';

/// Module 5: "الأقسام والخدمات" 2-Column × 3-Row Compact Dark Categories Grid.
class ServicesCategoriesGrid extends StatelessWidget {
  final List<ServiceCategory> categories;
  final String? selectedCategorySlug;
  final ValueChanged<ServiceCategory> onCategoryTap;
  final VoidCallback onViewAllTap;

  const ServicesCategoriesGrid({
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
                  'الأقسام والخدمات',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: ServicesDarkTokens.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              TextButton(
                onPressed: onViewAllTap,
                style: TextButton.styleFrom(
                  foregroundColor: ServicesDarkTokens.amber,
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
                    ? ServicesDarkTokens.amber.withValues(alpha: 0.14)
                    : ServicesDarkTokens.surface,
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
                            ? ServicesDarkTokens.amber
                            : ServicesDarkTokens.border,
                        width: isSelected ? 1.4 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          icon,
                          size: 20,
                          color: isSelected
                              ? ServicesDarkTokens.amber
                              : ServicesDarkTokens.textSecondary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            cat.nameAr,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isSelected
                                  ? ServicesDarkTokens.amber
                                  : ServicesDarkTokens.textPrimary,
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
      case 'ac':
        return Icons.ac_unit_rounded;
      case 'finishing':
        return Icons.format_paint_outlined;
      case 'plumbing':
        return Icons.plumbing_rounded;
      case 'electrical':
        return Icons.electric_bolt_rounded;
      case 'carpentry':
        return Icons.carpenter_outlined;
      case 'moving':
        return Icons.local_shipping_outlined;
      default:
        return Icons.home_repair_service_outlined;
    }
  }
}
