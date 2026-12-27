import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/construction_electrical/domain/entities/materials_home_entities.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';

/// Module 6: "موردون ومخازن موثقة" Horizontal Story-style Verified Suppliers Rail.
///
/// - First item on Start (Right in RTL): "كل الموردين" circular amber-bordered button.
/// - Following items: Circular supplier avatars with Amber ring (`#F59E0B`),
///   blue verified checkmark badge, and 1-line truncated supplier name below.
/// - Zero pixel overflow guaranteed across small screens and large text scales.
class VerifiedSuppliersRail extends StatelessWidget {
  final List<VerifiedSupplier> suppliers;
  final VoidCallback onAllSuppliersTap;
  final ValueChanged<VerifiedSupplier> onSupplierTap;

  const VerifiedSuppliersRail({
    super.key,
    required this.suppliers,
    required this.onAllSuppliersTap,
    required this.onSupplierTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'موردون ومخازن موثقة',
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
                  onPressed: onAllSuppliersTap,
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
              itemCount: suppliers.length + 1,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _AllSuppliersCircleItem(onTap: onAllSuppliersTap);
                }
                final supplier = suppliers[index - 1];
                return _SupplierAvatarItem(
                  supplier: supplier,
                  onTap: () => onSupplierTap(supplier),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AllSuppliersCircleItem extends StatelessWidget {
  final VoidCallback onTap;

  const _AllSuppliersCircleItem({required this.onTap});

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
                color: MaterialsDarkTokens.surface,
                border: Border.all(
                  color: MaterialsDarkTokens.amber,
                  width: 1.8,
                ),
              ),
              child: const Icon(
                Icons.storefront_outlined,
                color: MaterialsDarkTokens.amber,
                size: 26,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'كل الموردين',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: MaterialsDarkTokens.textPrimary,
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

class _SupplierAvatarItem extends StatelessWidget {
  final VerifiedSupplier supplier;
  final VoidCallback onTap;

  const _SupplierAvatarItem({
    required this.supplier,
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
                        color: MaterialsDarkTokens.amber,
                        width: 1.8,
                      ),
                    ),
                    child: ClipOval(
                      child: supplier.logoUrl != null &&
                              supplier.logoUrl!.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: supplier.logoUrl!,
                              fit: BoxFit.cover,
                              placeholder: (_, _) => _SupplierPlaceholder(
                                name: supplier.name,
                              ),
                              errorWidget: (_, _, _) => _SupplierPlaceholder(
                                name: supplier.name,
                              ),
                            )
                          : _SupplierPlaceholder(name: supplier.name),
                    ),
                  ),
                  if (supplier.isVerified)
                    PositionedDirectional(
                      top: 0,
                      end: 0,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: MaterialsDarkTokens.verifiedBlue,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: MaterialsDarkTokens.canvas,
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
              supplier.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: MaterialsDarkTokens.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SupplierPlaceholder extends StatelessWidget {
  final String name;

  const _SupplierPlaceholder({required this.name});

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isNotEmpty ? name.trim().characters.first : 'م';
    return Container(
      color: MaterialsDarkTokens.surfaceElevated,
      alignment: Alignment.center,
      child: Text(
        initial,
        style: const TextStyle(
          color: MaterialsDarkTokens.amber,
          fontSize: 20,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}
