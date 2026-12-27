import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/construction_electrical/domain/entities/materials_home_entities.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';

/// Module 5: "أقسام مواد البناء والتأسيس" 2x3 Compact Dark Categories Grid.
///
/// Every category has a distinct, domain-appropriate icon & accent badge —
/// never repeating the same icon across tiles.
class MaterialsCategoriesGrid extends StatelessWidget {
  final List<MaterialCategory> categories;
  final String? selectedCategorySlug;
  final ValueChanged<MaterialCategory> onCategoryTap;
  final VoidCallback onViewAllTap;

  const MaterialsCategoriesGrid({
    super.key,
    required this.categories,
    this.selectedCategorySlug,
    required this.onCategoryTap,
    required this.onViewAllTap,
  });

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) return const SizedBox.shrink();
    final visible = categories.take(6).toList();
    final screenWidth = MediaQuery.sizeOf(context).width;
    final crossAxisCount = screenWidth < 340 ? 2 : 3;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'أقسام مواد البناء والتأسيس',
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
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              mainAxisExtent: 56,
            ),
            itemBuilder: (context, index) {
              final category = visible[index];
              final isSelected = selectedCategorySlug == category.slug;
              final visual = _visualForCategory(category.iconKey, index);

              return Material(
                color: isSelected
                    ? MaterialsDarkTokens.amberTintBg
                    : MaterialsDarkTokens.surface,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  onTap: () => onCategoryTap(category),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected
                            ? MaterialsDarkTokens.amber
                            : MaterialsDarkTokens.border,
                        width: isSelected ? 1.4 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: visual.color.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Icon(
                            visual.icon,
                            size: 17,
                            color: visual.color,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            category.nameAr,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isSelected
                                  ? MaterialsDarkTokens.amber
                                  : MaterialsDarkTokens.textPrimary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              height: 1.15,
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

  _CategoryVisual _visualForCategory(String key, int fallbackIndex) {
    switch (key) {
      case 'steel':
        return const _CategoryVisual(
          icon: Icons.view_stream_rounded,
          color: Color(0xFF94A3B8),
        );
      case 'cement':
        return const _CategoryVisual(
          icon: Icons.inventory_2_rounded,
          color: Color(0xFFD6B98C),
        );
      case 'bricks':
        return const _CategoryVisual(
          icon: Icons.grid_view_rounded,
          color: Color(0xFFEA580C),
        );
      case 'electrical':
        return const _CategoryVisual(
          icon: Icons.electric_bolt_rounded,
          color: Color(0xFFF59E0B),
        );
      case 'plumbing':
        return const _CategoryVisual(
          icon: Icons.plumbing_rounded,
          color: Color(0xFF38BDF8),
        );
      case 'paints':
        return const _CategoryVisual(
          icon: Icons.format_paint_rounded,
          color: Color(0xFFA855F7),
        );
      default:
        const fallbacks = [
          _CategoryVisual(
            icon: Icons.view_stream_rounded,
            color: Color(0xFF94A3B8),
          ),
          _CategoryVisual(
            icon: Icons.inventory_2_rounded,
            color: Color(0xFFD6B98C),
          ),
          _CategoryVisual(
            icon: Icons.grid_view_rounded,
            color: Color(0xFFEA580C),
          ),
          _CategoryVisual(
            icon: Icons.electric_bolt_rounded,
            color: Color(0xFFF59E0B),
          ),
          _CategoryVisual(
            icon: Icons.plumbing_rounded,
            color: Color(0xFF38BDF8),
          ),
          _CategoryVisual(
            icon: Icons.format_paint_rounded,
            color: Color(0xFFA855F7),
          ),
        ];
        return fallbacks[fallbackIndex % fallbacks.length];
    }
  }
}

class _CategoryVisual {
  final IconData icon;
  final Color color;

  const _CategoryVisual({required this.icon, required this.color});
}
