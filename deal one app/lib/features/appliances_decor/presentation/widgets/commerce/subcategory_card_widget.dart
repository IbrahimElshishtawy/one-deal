import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/domain/models/commerce_category_models.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';

class SubcategoryCardWidget extends StatelessWidget {
  final CommerceCategoryNode subcategory;
  final bool isArabic;
  final bool isSelected;
  final VoidCallback onTap;

  const SubcategoryCardWidget({
    super.key,
    required this.subcategory,
    required this.isArabic,
    this.isSelected = false,
    required this.onTap,
  });

  IconData _iconForSlug(String slug) {
    final s = slug.toLowerCase();
    if (s.contains('fridge') || s.contains('refrigerator')) return Icons.kitchen_rounded;
    if (s.contains('wash')) return Icons.local_laundry_service_rounded;
    if (s.contains('tv') || s.contains('audio')) return Icons.tv_rounded;
    if (s.contains('air') || s.contains('ac')) return Icons.ac_unit_rounded;
    if (s.contains('oven') || s.contains('cooker') || s.contains('microwave')) {
      return Icons.microwave_rounded;
    }
    if (s.contains('sofa') || s.contains('living')) return Icons.weekend_rounded;
    if (s.contains('bed')) return Icons.bed_rounded;
    if (s.contains('chair') || s.contains('office')) return Icons.chair_alt_rounded;
    if (s.contains('table') || s.contains('dining')) return Icons.table_restaurant_rounded;
    if (s.contains('light') || s.contains('lamp') || s.contains('chandelier')) {
      return Icons.lightbulb_outline_rounded;
    }
    if (s.contains('smart')) return Icons.sensors_rounded;
    if (s.contains('decor') || s.contains('art') || s.contains('mirror')) {
      return Icons.palette_outlined;
    }
    if (s.contains('storage') || s.contains('organiz') || s.contains('shelv')) {
      return Icons.inventory_2_outlined;
    }
    return Icons.category_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(CommerceDesignTokens.radiusMd),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? CommerceDesignTokens.primary
              : CommerceDesignTokens.surfaceOf(context),
          borderRadius: BorderRadius.circular(CommerceDesignTokens.radiusMd),
          border: Border.all(
            color: isSelected
                ? CommerceDesignTokens.primary
                : CommerceDesignTokens.borderOf(context),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.16)
                    : CommerceDesignTokens.surfaceMutedOf(context),
                borderRadius: BorderRadius.circular(
                  CommerceDesignTokens.radiusSm,
                ),
              ),
              child: Icon(
                _iconForSlug(subcategory.slug),
                size: 18,
                color: isSelected
                    ? Colors.white
                    : CommerceDesignTokens.primaryAccentOf(context),
              ),
            ),
            const SizedBox(width: CommerceDesignTokens.spaceSm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    subcategory.localizedName(isArabic: isArabic),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                      color: isSelected
                          ? Colors.white
                          : CommerceDesignTokens.textPrimaryOf(context),
                    ),
                  ),
                  if (subcategory.listingsCount > 0)
                    Text(
                      '${subcategory.listingsCount}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? Colors.white.withValues(alpha: 0.85)
                            : CommerceDesignTokens.textSecondaryOf(context),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
