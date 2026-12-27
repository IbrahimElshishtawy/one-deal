import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/main_hub/domain/entities/main_home_entities.dart';
import 'package:market_space/features/main_hub/presentation/theme/main_home_dark_tokens.dart';

/// Module 3: "الأقسام الرئيسية" 2-Column × 3-Row Grid of the 6 Super-App Verticals.
class MainSectionsGrid extends StatelessWidget {
  final List<SuperAppSection> sections;
  final ValueChanged<SuperAppSection> onSectionTap;
  final VoidCallback onViewAllTap;

  const MainSectionsGrid({
    super.key,
    required this.sections,
    required this.onSectionTap,
    required this.onViewAllTap,
  });

  @override
  Widget build(BuildContext context) {
    if (sections.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'الأقسام الرئيسية',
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
                onPressed: onViewAllTap,
                style: TextButton.styleFrom(
                  foregroundColor: MainHomeDarkTokens.amber,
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
            itemCount: sections.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              mainAxisExtent: 58,
            ),
            itemBuilder: (context, index) {
              final section = sections[index];
              final icon = _iconForSection(section.iconKey);

              return Material(
                color: MainHomeDarkTokens.surface,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  onTap: () => onSectionTap(section),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: MainHomeDarkTokens.border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: MainHomeDarkTokens.surfaceElevated,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            icon,
                            size: 19,
                            color: MainHomeDarkTokens.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            section.nameAr,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: MainHomeDarkTokens.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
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

  IconData _iconForSection(String key) {
    switch (key) {
      case 'real_estate':
        return Icons.home_work_rounded;
      case 'appliances':
        return Icons.weekend_rounded;
      case 'services':
        return Icons.handyman_rounded;
      case 'materials':
        return Icons.construction_rounded;
      case 'cars':
        return Icons.directions_car_rounded;
      case 'fashion':
        return Icons.shopping_bag_rounded;
      default:
        return Icons.category_rounded;
    }
  }
}
