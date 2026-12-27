import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/cars_maintenance/domain/entities/automotive_home_entities.dart';
import 'package:market_space/features/cars_maintenance/presentation/theme/automotive_dark_tokens.dart';

/// Module 6: "أحدث السيارات المعروضة" Section Header + 2-Column Car Cards Grid.
class RecentCarsSectionHeader extends StatelessWidget {
  final VoidCallback onViewAllTap;

  const RecentCarsSectionHeader({super.key, required this.onViewAllTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'أحدث السيارات المعروضة',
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
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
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
    );
  }
}

class RecentCarsSliverGrid extends StatelessWidget {
  final List<CarListing> cars;
  final ValueChanged<CarListing> onCarTap;

  const RecentCarsSliverGrid({
    super.key,
    required this.cars,
    required this.onCarTap,
  });

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final extraExtent = textScale > 1.0 ? (textScale - 1.0) * 42.0 : 0.0;

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 10,
          mainAxisExtent: 260 + extraExtent,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) => _CarCompactCard(
            car: cars[index],
            onTap: () => onCarTap(cars[index]),
          ),
          childCount: cars.length,
        ),
      ),
    );
  }
}

class _CarCompactCard extends StatelessWidget {
  final CarListing car;
  final VoidCallback onTap;

  const _CarCompactCard({required this.car, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat('#,##0', 'en_US');
    final specsParts = <String>[
      if (car.year != null) '${car.year}',
      car.transmissionAr,
      if (car.mileageKm != null) '${formatter.format(car.mileageKm)} كم',
    ];

    return Material(
      color: AutomotiveDarkTokens.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AutomotiveDarkTokens.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Car Photo + Condition Pill
              Expanded(
                flex: 12,
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(16),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (car.imageUrl != null && car.imageUrl!.isNotEmpty)
                        CachedNetworkImage(
                          imageUrl: car.imageUrl!,
                          fit: BoxFit.cover,
                          placeholder: (_, _) => const _CarThumbFallback(),
                          errorWidget: (_, _, _) => const _CarThumbFallback(),
                        )
                      else
                        const _CarThumbFallback(),
                      PositionedDirectional(
                        top: 8,
                        end: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AutomotiveDarkTokens.glassButtonBg,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: AutomotiveDarkTokens.glassButtonBorder,
                            ),
                          ),
                          child: Text(
                            car.conditionAr,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Car Details
              Expanded(
                flex: 10,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            car.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AutomotiveDarkTokens.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            specsParts.join(' • '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AutomotiveDarkTokens.textMuted,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),

                      // Bottom Row: Bold Amber Price + Star Rating
                      Row(
                        children: [
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                '${formatter.format(car.price)} ج.م',
                                maxLines: 1,
                                style: const TextStyle(
                                  color: AutomotiveDarkTokens.amber,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                size: 13,
                                color: AutomotiveDarkTokens.amber,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                car.rating.toStringAsFixed(1),
                                style: const TextStyle(
                                  color: AutomotiveDarkTokens.textSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CarThumbFallback extends StatelessWidget {
  const _CarThumbFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AutomotiveDarkTokens.surfaceElevated,
      alignment: Alignment.center,
      child: const Icon(
        Icons.directions_car_filled_rounded,
        color: AutomotiveDarkTokens.amber,
        size: 32,
      ),
    );
  }
}
