import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/fashion_accessories/domain/entities/fashion_home_entities.dart';
import 'package:market_space/features/fashion_accessories/presentation/theme/fashion_dark_tokens.dart';

/// Module 4: "متاجر وماركات موثقة" Horizontal Story-style Verified Brands Rail.
class VerifiedFashionBrandsRail extends StatelessWidget {
  final List<VerifiedFashionBrand> brands;
  final String? selectedBrandSlug;
  final VoidCallback onAllBrandsTap;
  final ValueChanged<VerifiedFashionBrand> onBrandTap;

  const VerifiedFashionBrandsRail({
    super.key,
    required this.brands,
    required this.selectedBrandSlug,
    required this.onAllBrandsTap,
    required this.onBrandTap,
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
                    'متاجر وماركات موثقة',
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
                  onPressed: onAllBrandsTap,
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
            height: 98,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: brands.length + 1,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _AllBrandsCircleItem(
                    isSelected: selectedBrandSlug == null,
                    onTap: onAllBrandsTap,
                  );
                }
                final brand = brands[index - 1];
                return _BrandAvatarItem(
                  brand: brand,
                  isSelected: selectedBrandSlug == brand.slug,
                  onTap: () => onBrandTap(brand),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AllBrandsCircleItem extends StatelessWidget {
  final bool isSelected;
  final VoidCallback onTap;

  const _AllBrandsCircleItem({required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: FashionDarkTokens.surface,
                border: Border.all(
                  color: FashionDarkTokens.amber,
                  width: isSelected ? 2 : 1.4,
                ),
              ),
              child: const Icon(
                Icons.grid_view_rounded,
                color: FashionDarkTokens.textSecondary,
                size: 26,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'الكل',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: FashionDarkTokens.textPrimary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandAvatarItem extends StatelessWidget {
  final VerifiedFashionBrand brand;
  final bool isSelected;
  final VoidCallback onTap;

  const _BrandAvatarItem({
    required this.brand,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 66,
              height: 64,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: FashionDarkTokens.amber,
                        width: isSelected ? 2.4 : 1.6,
                      ),
                    ),
                    child: ClipOval(
                      child: brand.logoUrl != null && brand.logoUrl!.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: brand.logoUrl!,
                              fit: BoxFit.cover,
                              placeholder: (_, _) =>
                                  _BrandLogoFallback(name: brand.name),
                              errorWidget: (_, _, _) =>
                                  _BrandLogoFallback(name: brand.name),
                            )
                          : _BrandLogoFallback(name: brand.name),
                    ),
                  ),
                  if (brand.isVerified)
                    PositionedDirectional(
                      bottom: 0,
                      end: 0,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: FashionDarkTokens.verifiedBlue,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: FashionDarkTokens.canvas,
                            width: 1.8,
                          ),
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 12,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              brand.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isSelected
                    ? FashionDarkTokens.amber
                    : FashionDarkTokens.textSecondary,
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

class _BrandLogoFallback extends StatelessWidget {
  final String name;

  const _BrandLogoFallback({required this.name});

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isNotEmpty ? name.trim().characters.first : 'م';
    return Container(
      color: Colors.white,
      alignment: Alignment.center,
      child: Text(
        initial,
        style: const TextStyle(
          color: Color(0xFF111317),
          fontSize: 22,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}
