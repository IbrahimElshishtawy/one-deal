import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/services_engineering/domain/entities/services_home_entities.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';

/// Module 6: "الخدمات الأكثر طلباً" Section Header + Compact 2-Column Service Cards.
class PopularServicesSectionHeader extends StatelessWidget {
  final VoidCallback onViewAllTap;

  const PopularServicesSectionHeader({super.key, required this.onViewAllTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'الخدمات الأكثر طلباً',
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

class PopularServicesSliverGrid extends StatelessWidget {
  final List<ServiceItem> services;
  final ValueChanged<ServiceItem> onServiceTap;
  final ValueChanged<ServiceItem> onQuickBookTap;

  const PopularServicesSliverGrid({
    super.key,
    required this.services,
    required this.onServiceTap,
    required this.onQuickBookTap,
  });

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final extraExtent = textScale > 1.0 ? (textScale - 1.0) * 38.0 : 0.0;

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 10,
          mainAxisExtent: 142 + extraExtent,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) => _ServiceCompactCard(
            service: services[index],
            onTap: () => onServiceTap(services[index]),
            onQuickBookTap: () => onQuickBookTap(services[index]),
          ),
          childCount: services.length,
        ),
      ),
    );
  }
}

class _ServiceCompactCard extends StatelessWidget {
  final ServiceItem service;
  final VoidCallback onTap;
  final VoidCallback onQuickBookTap;

  const _ServiceCompactCard({
    required this.service,
    required this.onTap,
    required this.onQuickBookTap,
  });

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat('#,##0', 'en_US');

    return Material(
      color: ServicesDarkTokens.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: ServicesDarkTokens.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Top Row: Thumbnail + Title & Warranty/Visit subtitle
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      width: 50,
                      height: 50,
                      child: service.imageUrl != null &&
                              service.imageUrl!.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: service.imageUrl!,
                              fit: BoxFit.cover,
                              placeholder: (_, _) =>
                                  const _ServiceThumbFallback(),
                              errorWidget: (_, _, _) =>
                                  const _ServiceThumbFallback(),
                            )
                          : const _ServiceThumbFallback(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          service.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: ServicesDarkTokens.textPrimary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          service.warrantyAndVisitTag,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: ServicesDarkTokens.textMuted,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // Bottom Row: Star rating + Amber Price + Compact Amber `+` quick-book button
              Row(
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        size: 13,
                        color: ServicesDarkTokens.amber,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        service.rating.toStringAsFixed(1),
                        style: const TextStyle(
                          color: ServicesDarkTokens.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        '${formatter.format(service.price)} ج.م',
                        maxLines: 1,
                        style: const TextStyle(
                          color: ServicesDarkTokens.amber,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Material(
                    color: ServicesDarkTokens.amber,
                    borderRadius: BorderRadius.circular(8),
                    child: InkWell(
                      onTap: onQuickBookTap,
                      borderRadius: BorderRadius.circular(8),
                      child: const SizedBox(
                        width: 28,
                        height: 28,
                        child: Icon(
                          Icons.add_rounded,
                          color: Color(0xFF111317),
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ServiceThumbFallback extends StatelessWidget {
  const _ServiceThumbFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: ServicesDarkTokens.surfaceElevated,
      alignment: Alignment.center,
      child: const Icon(
        Icons.home_repair_service_rounded,
        color: ServicesDarkTokens.amber,
        size: 22,
      ),
    );
  }
}
