import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/cars_maintenance/domain/entities/automotive_home_entities.dart';
import 'package:market_space/features/cars_maintenance/presentation/theme/automotive_dark_tokens.dart';

/// Display layout modes for Cars & Maintenance listings.
enum CarsDisplayMode { grid, list, large }

/// Persists the selected display mode inside Cars & Maintenance.
final carsDisplayModeProvider = StateProvider<CarsDisplayMode>(
  (ref) => CarsDisplayMode.grid,
);

/// Module 6: "أحدث السيارات المعروضة" Section Header with multi-layout switcher.
class RecentCarsSectionHeader extends ConsumerWidget {
  final VoidCallback onViewAllTap;

  const RecentCarsSectionHeader({super.key, required this.onViewAllTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(carsDisplayModeProvider);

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
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: AutomotiveDarkTokens.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AutomotiveDarkTokens.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ModeIconButton(
                  icon: Icons.grid_view_rounded,
                  tooltip: 'عرض شبكة',
                  selected: mode == CarsDisplayMode.grid,
                  onTap: () => ref.read(carsDisplayModeProvider.notifier).state =
                      CarsDisplayMode.grid,
                ),
                _ModeIconButton(
                  icon: Icons.view_list_rounded,
                  tooltip: 'عرض قائمة',
                  selected: mode == CarsDisplayMode.list,
                  onTap: () => ref.read(carsDisplayModeProvider.notifier).state =
                      CarsDisplayMode.list,
                ),
                _ModeIconButton(
                  icon: Icons.view_agenda_outlined,
                  tooltip: 'عرض كبير',
                  selected: mode == CarsDisplayMode.large,
                  onTap: () => ref.read(carsDisplayModeProvider.notifier).state =
                      CarsDisplayMode.large,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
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

class _ModeIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;

  const _ModeIconButton({
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(7),
        child: Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: selected
                ? AutomotiveDarkTokens.amber.withValues(alpha: 0.18)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Icon(
            icon,
            size: 16,
            color: selected
                ? AutomotiveDarkTokens.amber
                : AutomotiveDarkTokens.textMuted,
          ),
        ),
      ),
    );
  }
}

class RecentCarsSliverGrid extends ConsumerWidget {
  final List<CarListing> cars;
  final ValueChanged<CarListing> onCarTap;

  const RecentCarsSliverGrid({
    super.key,
    required this.cars,
    required this.onCarTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(carsDisplayModeProvider);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final extraExtent = textScale > 1.0 ? (textScale - 1.0) * 42.0 : 0.0;

    if (mode == CarsDisplayMode.list) {
      return SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _CarListCard(
                car: cars[index],
                onTap: () => onCarTap(cars[index]),
              ),
            ),
            childCount: cars.length,
          ),
        ),
      );
    }

    if (mode == CarsDisplayMode.large) {
      return SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _CarLargeCard(
                car: cars[index],
                onTap: () => onCarTap(cars[index]),
              ),
            ),
            childCount: cars.length,
          ),
        ),
      );
    }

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

class _CarListCard extends StatelessWidget {
  final CarListing car;
  final VoidCallback onTap;

  const _CarListCard({required this.car, required this.onTap});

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
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 112,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AutomotiveDarkTokens.border),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: const BorderRadiusDirectional.horizontal(
                  start: Radius.circular(14),
                ),
                child: SizedBox(
                  width: 126,
                  height: double.infinity,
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
                        top: 6,
                        start: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AutomotiveDarkTokens.glassButtonBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            car.conditionAr,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        car.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AutomotiveDarkTokens.textPrimary,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        specsParts.join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AutomotiveDarkTokens.textMuted,
                          fontSize: 11.5,
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${formatter.format(car.price)} ج.م',
                            style: const TextStyle(
                              color: AutomotiveDarkTokens.amber,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Row(
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                size: 14,
                                color: AutomotiveDarkTokens.amber,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                car.rating.toStringAsFixed(1),
                                style: const TextStyle(
                                  color: AutomotiveDarkTokens.textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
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

class _CarLargeCard extends StatelessWidget {
  final CarListing car;
  final VoidCallback onTap;

  const _CarLargeCard({required this.car, required this.onTap});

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
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AutomotiveDarkTokens.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(18),
                ),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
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
                        top: 10,
                        end: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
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
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      car.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AutomotiveDarkTokens.textPrimary,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      specsParts.join(' • '),
                      style: const TextStyle(
                        color: AutomotiveDarkTokens.textMuted,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${formatter.format(car.price)} ج.م',
                          style: const TextStyle(
                            color: AutomotiveDarkTokens.amber,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Row(
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              size: 16,
                              color: AutomotiveDarkTokens.amber,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              car.rating.toStringAsFixed(1),
                              style: const TextStyle(
                                color: AutomotiveDarkTokens.textSecondary,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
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
