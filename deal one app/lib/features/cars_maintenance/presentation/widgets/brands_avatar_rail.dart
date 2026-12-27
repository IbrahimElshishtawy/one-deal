import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/cars_maintenance/domain/entities/automotive_home_entities.dart';
import 'package:market_space/features/cars_maintenance/presentation/theme/automotive_dark_tokens.dart';

/// Module 4: "تصفح حسب الماركة" Horizontal Circular Brand Logos Rail.
class BrandsAvatarRail extends StatelessWidget {
  final List<CarBrand> brands;
  final String? selectedBrandSlug;
  final ValueChanged<String?> onBrandSelected;
  final VoidCallback onViewAllTap;

  const BrandsAvatarRail({
    super.key,
    required this.brands,
    required this.selectedBrandSlug,
    required this.onBrandSelected,
    required this.onViewAllTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'تصفح حسب الماركة',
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
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 88,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: brands.length + 1,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                if (index == 0) {
                  final isSelected = selectedBrandSlug == null;
                  return _BrandCircleTile(
                    label: 'الكل',
                    isSelected: isSelected,
                    onTap: () => onBrandSelected(null),
                    child: Icon(
                      Icons.grid_view_rounded,
                      color: isSelected
                          ? AutomotiveDarkTokens.amber
                          : AutomotiveDarkTokens.textSecondary,
                      size: 24,
                    ),
                  );
                }

                final brand = brands[index - 1];
                final isSelected = selectedBrandSlug == brand.slug;
                return _BrandCircleTile(
                  label: brand.nameAr,
                  isSelected: isSelected,
                  onTap: () => onBrandSelected(brand.slug),
                  child: brand.logoUrl != null && brand.logoUrl!.isNotEmpty
                      ? ClipOval(
                          child: CachedNetworkImage(
                            imageUrl: brand.logoUrl!,
                            width: 34,
                            height: 34,
                            fit: BoxFit.contain,
                            errorWidget: (_, _, _) =>
                                _BrandMonogram(brand: brand),
                          ),
                        )
                      : _BrandMonogram(brand: brand),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandCircleTile extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Widget child;

  const _BrandCircleTile({
    required this.label,
    required this.isSelected,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 64,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AutomotiveDarkTokens.surface,
                border: Border.all(
                  color: isSelected
                      ? AutomotiveDarkTokens.amber
                      : AutomotiveDarkTokens.border,
                  width: isSelected ? 1.8 : 1.1,
                ),
              ),
              alignment: Alignment.center,
              child: child,
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isSelected
                    ? AutomotiveDarkTokens.amber
                    : AutomotiveDarkTokens.textSecondary,
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandMonogram extends StatelessWidget {
  final CarBrand brand;

  const _BrandMonogram({required this.brand});

  @override
  Widget build(BuildContext context) {
    final short = switch (brand.slug) {
      'toyota' => 'T',
      'hyundai' => 'H',
      'kia' => 'KIA',
      'nissan' => 'NISSAN',
      'mercedes' => 'MB',
      'bmw' => 'BMW',
      'mg' => 'MG',
      _ => brand.nameEn.isNotEmpty
          ? brand.nameEn.substring(0, brand.nameEn.length.clamp(1, 3)).toUpperCase()
          : 'CAR',
    };
    return Text(
      short,
      maxLines: 1,
      style: TextStyle(
        color: Colors.white,
        fontSize: short.length > 3 ? 9 : 13,
        fontWeight: FontWeight.w900,
        letterSpacing: 0.4,
      ),
    );
  }
}
