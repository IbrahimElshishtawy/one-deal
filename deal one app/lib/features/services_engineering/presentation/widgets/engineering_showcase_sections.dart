import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/services_engineering/domain/entities/services_home_entities.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Style 1: Premium Featured Services Horizontal Carousel with image header,
/// floating rating/warranty pills, amber price, and styled Book Now CTA.
class EngineeringFeaturedCarousel extends StatelessWidget {
  final List<ServiceItem> services;
  final ValueChanged<ServiceItem> onServiceTap;
  final ValueChanged<ServiceItem> onQuickBookTap;

  const EngineeringFeaturedCarousel({
    super.key,
    required this.services,
    required this.onServiceTap,
    required this.onQuickBookTap,
  });

  @override
  Widget build(BuildContext context) {
    if (services.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: Row(
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                size: 18,
                color: ServicesDarkTokens.amber,
              ),
              SizedBox(width: 6),
              Text(
                'خدمات هندسية مختارة',
                style: TextStyle(
                  color: ServicesDarkTokens.textPrimary,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 242,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: services.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final srv = services[index];
              return _FeaturedServiceCard(
                service: srv,
                onTap: () => onServiceTap(srv),
                onQuickBook: () => onQuickBookTap(srv),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _FeaturedServiceCard extends StatelessWidget {
  final ServiceItem service;
  final VoidCallback onTap;
  final VoidCallback onQuickBook;

  const _FeaturedServiceCard({
    required this.service,
    required this.onTap,
    required this.onQuickBook,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        width: 256,
        decoration: BoxDecoration(
          color: ServicesDarkTokens.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: ServicesDarkTokens.amber.withValues(alpha: 0.25),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image header with gradient scrim + floating badges
            SizedBox(
              height: 112,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (service.imageUrl != null && service.imageUrl!.isNotEmpty)
                    AppNetworkImage(
                      imageUrl: service.imageUrl!,
                      fit: BoxFit.cover,
                      variantSize: ImageVariantSize.thumbnail,
                      errorWidget: _placeholderArt(),
                    )
                  else
                    _placeholderArt(),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.15),
                          Colors.black.withValues(alpha: 0.68),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: ServicesDarkTokens.amber.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            size: 13,
                            color: ServicesDarkTokens.amber,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            service.rating.toStringAsFixed(1),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (service.isVerifiedProvider)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.verified_rounded,
                              size: 12,
                              color: Colors.white,
                            ),
                            SizedBox(width: 3),
                            Text(
                              'معتمد',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Content body
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      service.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: ServicesDarkTokens.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.verified_user_outlined,
                          size: 12.5,
                          color: ServicesDarkTokens.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            service.warrantyAndVisitTag,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: ServicesDarkTokens.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Text(
                          '${service.price.toStringAsFixed(0)} ج.م',
                          style: const TextStyle(
                            color: ServicesDarkTokens.amber,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const Spacer(),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: ServicesDarkTokens.amber,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            minimumSize: const Size(0, 30),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: onQuickBook,
                          child: const Text(
                            'احجز الآن',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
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
    );
  }

  Widget _placeholderArt() {
    return Container(
      color: ServicesDarkTokens.surfaceElevated,
      child: const Center(
        child: Icon(
          Icons.engineering_rounded,
          color: ServicesDarkTokens.amber,
          size: 34,
        ),
      ),
    );
  }
}

/// Style 2: Specialized Engineering Companies & Offices Storefront Cards
/// (with Logo, Verified Badge, Specialty, Rating, and Visit Office CTA).
class EngineeringOfficesShowcase extends StatelessWidget {
  final List<VerifiedServiceProvider> providers;
  final VoidCallback onViewAllTap;
  final ValueChanged<VerifiedServiceProvider> onProviderTap;

  const EngineeringOfficesShowcase({
    super.key,
    required this.providers,
    required this.onViewAllTap,
    required this.onProviderTap,
  });

  @override
  Widget build(BuildContext context) {
    if (providers.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
          child: Row(
            children: [
              const Icon(
                Icons.business_rounded,
                size: 18,
                color: ServicesDarkTokens.amber,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'الشركات والمكاتب الهندسية المتخصصة',
                  style: TextStyle(
                    color: ServicesDarkTokens.textPrimary,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              TextButton(
                onPressed: onViewAllTap,
                child: const Text(
                  'عرض الكل',
                  style: TextStyle(
                    color: ServicesDarkTokens.amber,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 168,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: providers.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final provider = providers[index];
              return InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => onProviderTap(provider),
                child: Container(
                  width: 196,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [
                        ServicesDarkTokens.surfaceElevated,
                        ServicesDarkTokens.surface,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: ServicesDarkTokens.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: 48,
                              height: 48,
                              color: ServicesDarkTokens.amber.withValues(
                                alpha: 0.14,
                              ),
                              child:
                                  (provider.avatarUrl != null &&
                                      provider.avatarUrl!.isNotEmpty)
                                  ? AppNetworkImage(
                                      imageUrl: provider.avatarUrl!,
                                      width: 48,
                                      height: 48,
                                      fit: BoxFit.cover,
                                      variantSize: ImageVariantSize.thumbnail,
                                      errorWidget: const Icon(
                                        Icons.apartment_rounded,
                                        color: ServicesDarkTokens.amber,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.apartment_rounded,
                                      color: ServicesDarkTokens.amber,
                                    ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    if (provider.isVerified)
                                      const Padding(
                                        padding: EdgeInsets.only(left: 4),
                                        child: Icon(
                                          Icons.verified_rounded,
                                          size: 14,
                                          color: Color(0xFF38BDF8),
                                        ),
                                      ),
                                    Expanded(
                                      child: Text(
                                        provider.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: ServicesDarkTokens.textPrimary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.star_rounded,
                                      size: 13,
                                      color: ServicesDarkTokens.amber,
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      provider.rating.toStringAsFixed(1),
                                      style: const TextStyle(
                                        color: ServicesDarkTokens.textSecondary,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        provider.specialtyAr.isNotEmpty
                            ? provider.specialtyAr
                            : 'مكتب وشركة خدمات هندسية معتمدة',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: ServicesDarkTokens.textSecondary,
                          fontSize: 11.5,
                          height: 1.3,
                        ),
                      ),
                      const Spacer(),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: ServicesDarkTokens.amber,
                            side: BorderSide(
                              color: ServicesDarkTokens.amber.withValues(
                                alpha: 0.45,
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            minimumSize: const Size(0, 32),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: () => onProviderTap(provider),
                          child: const Text(
                            'زيارة المكتب / المتجر',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Style 3: Wide Spotlight Editorial Card for a single standout service.
class EngineeringSpotlightCard extends StatelessWidget {
  final ServiceItem service;
  final VoidCallback onTap;
  final VoidCallback onQuickBook;

  const EngineeringSpotlightCard({
    super.key,
    required this.service,
    required this.onTap,
    required this.onQuickBook,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 148),
          decoration: BoxDecoration(
            color: ServicesDarkTokens.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: ServicesDarkTokens.amber.withValues(alpha: 0.35),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 124,
                  child:
                      (service.imageUrl != null && service.imageUrl!.isNotEmpty)
                      ? AppNetworkImage(
                          imageUrl: service.imageUrl!,
                          fit: BoxFit.cover,
                          variantSize: ImageVariantSize.thumbnail,
                        )
                      : Container(
                          color: ServicesDarkTokens.surfaceElevated,
                          child: const Icon(
                            Icons.architecture_rounded,
                            color: ServicesDarkTokens.amber,
                            size: 36,
                          ),
                        ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: ServicesDarkTokens.amber.withValues(
                              alpha: 0.16,
                            ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'عرض مميز',
                            style: TextStyle(
                              color: ServicesDarkTokens.amber,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          service.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: ServicesDarkTokens.textPrimary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            height: 1.25,
                          ),
                        ),
                        const Spacer(),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Text(
                              '${service.price.toStringAsFixed(0)} ج.م',
                              style: const TextStyle(
                                color: ServicesDarkTokens.amber,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const Spacer(),
                            IconButton.filled(
                              style: IconButton.styleFrom(
                                backgroundColor: ServicesDarkTokens.amber,
                                foregroundColor: Colors.black,
                                minimumSize: const Size(32, 32),
                                padding: EdgeInsets.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: onQuickBook,
                              icon: const Icon(Icons.add_rounded, size: 18),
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
      ),
    );
  }
}

/// Style 4: Compact Vertical List Section for dense browsing.
class EngineeringCompactListSection extends StatelessWidget {
  final List<ServiceItem> services;
  final ValueChanged<ServiceItem> onServiceTap;
  final ValueChanged<ServiceItem> onQuickBookTap;

  const EngineeringCompactListSection({
    super.key,
    required this.services,
    required this.onServiceTap,
    required this.onQuickBookTap,
  });

  @override
  Widget build(BuildContext context) {
    if (services.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Text(
              'المزيد من الخدمات الهندسية',
              style: TextStyle(
                color: ServicesDarkTokens.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          ...services.map(
            (srv) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => onServiceTap(srv),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: ServicesDarkTokens.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: ServicesDarkTokens.border),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox(
                          width: 64,
                          height: 64,
                          child:
                              (srv.imageUrl != null && srv.imageUrl!.isNotEmpty)
                              ? AppNetworkImage(
                                  imageUrl: srv.imageUrl!,
                                  fit: BoxFit.cover,
                                  variantSize: ImageVariantSize.thumbnail,
                                )
                              : Container(
                                  color: ServicesDarkTokens.surfaceElevated,
                                  child: const Icon(
                                    Icons.engineering_rounded,
                                    color: ServicesDarkTokens.amber,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              srv.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: ServicesDarkTokens.textPrimary,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              srv.warrantyAndVisitTag,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: ServicesDarkTokens.textSecondary,
                                fontSize: 11.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Text(
                                  '${srv.price.toStringAsFixed(0)} ج.م',
                                  style: const TextStyle(
                                    color: ServicesDarkTokens.amber,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                const Icon(
                                  Icons.star_rounded,
                                  size: 13,
                                  color: ServicesDarkTokens.amber,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  srv.rating.toStringAsFixed(1),
                                  style: const TextStyle(
                                    color: ServicesDarkTokens.textSecondary,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: ServicesDarkTokens.amber,
                          foregroundColor: Colors.black,
                          minimumSize: const Size(34, 34),
                        ),
                        onPressed: () => onQuickBookTap(srv),
                        icon: const Icon(Icons.add_rounded, size: 18),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
