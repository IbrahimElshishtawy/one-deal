import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/listings/domain/entities/listing_entity.dart';
import 'package:market_space/features/locations/domain/entities/location_entity.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';
import 'package:market_space/features/real_estate/presentation/providers/reels_providers.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Quick Property Categories strip for Real Estate Discover Home:
/// شقق • فيلات • أراضٍ • عقارات تجارية • عقارات إدارية
class RealEstateCategoryStrip extends StatelessWidget {
  final String? selectedCategoryId;
  final ValueChanged<String?> onCategorySelected;

  const RealEstateCategoryStrip({
    super.key,
    required this.selectedCategoryId,
    required this.onCategorySelected,
  });

  static const List<({String id, String labelAr, String labelEn, IconData icon})>
      _categories = [
    (
      id: 'apartments',
      labelAr: 'شقق',
      labelEn: 'Apartments',
      icon: Icons.apartment_rounded,
    ),
    (
      id: 'villas',
      labelAr: 'فيلات',
      labelEn: 'Villas',
      icon: Icons.villa_rounded,
    ),
    (
      id: 'lands',
      labelAr: 'أراضٍ',
      labelEn: 'Lands',
      icon: Icons.landscape_rounded,
    ),
    (
      id: 'commercial',
      labelAr: 'عقارات تجارية',
      labelEn: 'Commercial',
      icon: Icons.storefront_rounded,
    ),
    (
      id: 'administrative',
      labelAr: 'عقارات إدارية',
      labelEn: 'Administrative',
      icon: Icons.business_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = AppColors.isDark(context);
    final hPad = context.horizontalScreenPadding;

    return SizedBox(
      height: 44,
      child: ListView.separated(
        key: const Key('real_estate_categories_strip'),
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: hPad),
        itemCount: _categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final cat = _categories[index];
          final isSelected = selectedCategoryId == cat.id;
          return FilterChip(
            key: Key('re_cat_chip_${cat.id}'),
            selected: isSelected,
            showCheckmark: false,
            avatar: Icon(
              cat.icon,
              size: 16,
              color: isSelected
                  ? Colors.white
                  : (isDark ? Colors.white70 : DealOneDesignColors.navy),
            ),
            label: Text(
              isArabic ? cat.labelAr : cat.labelEn,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: isSelected
                    ? Colors.white
                    : (isDark ? Colors.white : DealOneDesignColors.navy),
              ),
            ),
            selectedColor: DealOneDesignColors.navy,
            backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
            side: BorderSide(
              color: isSelected
                  ? DealOneDesignColors.navy
                  : isDark ? AppColors.darkBorder : const Color(0xFFE2E8F0),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            onSelected: (_) =>
                onCategorySelected(isSelected ? null : cat.id),
          );
        },
      ),
    );
  }
}

/// Reusable horizontal property carousel backed strictly by real backend [ListingItem]s.
class RealEstateHorizontalListingsSection extends StatelessWidget {
  final String titleAr;
  final String titleEn;
  final List<ListingItem> listings;
  final VoidCallback? onSeeAll;
  final IconData? icon;

  const RealEstateHorizontalListingsSection({
    super.key,
    required this.titleAr,
    required this.titleEn,
    required this.listings,
    this.onSeeAll,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    if (listings.isEmpty) return const SizedBox.shrink();
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = AppColors.isDark(context);
    final hPad = context.horizontalScreenPadding;

    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: hPad),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 18,
                    color: DealOneTokens.amberWarm,
                  ),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text(
                    isArabic ? titleAr : titleEn,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : DealOneDesignColors.navy,
                    ),
                  ),
                ),
                if (onSeeAll != null)
                  TextButton(
                    onPressed: onSeeAll,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      isArabic ? 'عرض الكل' : 'See All',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 214,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: hPad),
              itemCount: listings.length.clamp(0, 12),
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final item = listings[index];
                return _CompactPropertyDiscoveryCard(item: item);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactPropertyDiscoveryCard extends StatelessWidget {
  final ListingItem item;

  const _CompactPropertyDiscoveryCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final imageUrl = item.primaryImageUrl;
    final priceText = item.price > 0
        ? '${item.price.toStringAsFixed(0)} ${item.currency}'
        : '';
    final locationText = item.cityNameAr.isNotEmpty
        ? item.cityNameAr
        : item.governorateNameAr;

    return InkWell(
      onTap: () => context.push(
        '${RouteNames.realEstateDetail}/${item.id}',
        extra: item,
      ),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 210,
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : const Color(0xFFE2E8F0),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 118,
              width: double.infinity,
              child: imageUrl != null && imageUrl.isNotEmpty
                  ? AppNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                    )
                  : Container(
                      color: isDark
                          ? AppColors.darkSurfaceElevated
                          : const Color(0xFFE2E8F0),
                      child: const Icon(
                        Icons.apartment_rounded,
                        size: 32,
                        color: Colors.grey,
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : DealOneDesignColors.navy,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (locationText.isNotEmpty)
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 13,
                          color: DealOneTokens.amberWarm,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            locationText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: isDark
                                  ? Colors.white70
                                  : Colors.grey.shade600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 6),
                  if (priceText.isNotEmpty)
                    Text(
                      priceText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: DealOneTokens.amberWarm,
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

/// Explore by Location strip backed by real backend [governoratesProvider].
class RealEstateExploreByLocationSection extends ConsumerWidget {
  final ValueChanged<GovernorateEntity> onGovernorateSelected;

  const RealEstateExploreByLocationSection({
    super.key,
    required this.onGovernorateSelected,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final govsAsync = ref.watch(governoratesProvider);
    final selectedGov = ref.watch(selectedGovernorateProvider);
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = AppColors.isDark(context);
    final hPad = context.horizontalScreenPadding;

    return govsAsync.when(
      data: (govs) {
        if (govs.isEmpty) return const SizedBox.shrink();
        final topGovs = govs.take(10).toList(growable: false);
        return Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: hPad),
                child: Row(
                  children: [
                    const Icon(
                      Icons.location_city_rounded,
                      size: 18,
                      color: DealOneTokens.amberWarm,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        isArabic
                            ? 'استكشف حسب المنطقة'
                            : 'Explore by Location',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color:
                              isDark ? Colors.white : DealOneDesignColors.navy,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  key: const Key('real_estate_locations_strip'),
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: hPad),
                  itemCount: topGovs.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final gov = topGovs[index];
                    final isSelected = selectedGov?.id == gov.id;
                    return ActionChip(
                      label: Text(
                        isArabic ? gov.nameAr : gov.nameEn,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? Colors.white
                              : (isDark
                                  ? Colors.white
                                  : DealOneDesignColors.navy),
                        ),
                      ),
                      backgroundColor: isSelected
                          ? DealOneDesignColors.navy
                          : (isDark ? AppColors.darkSurface : Colors.white),
                  side: BorderSide(
                        color: isSelected
                            ? DealOneDesignColors.navy
                            : isDark ? AppColors.darkBorder : const Color(0xFFE2E8F0),
                      ),
                      onPressed: () => onGovernorateSelected(gov),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
    );
  }
}

/// Property Reels preview strip backed by real backend [reelsFeedControllerProvider].
class RealEstateReelsPreviewStrip extends ConsumerWidget {
  const RealEstateReelsPreviewStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reelsState = ref.watch(reelsFeedControllerProvider);
    if (reelsState.items.isEmpty) return const SizedBox.shrink();

    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = AppColors.isDark(context);
    final hPad = context.horizontalScreenPadding;
    final items = reelsState.items.take(8).toList(growable: false);

    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: hPad),
            child: Row(
              children: [
                const Icon(
                  Icons.play_circle_filled_rounded,
                  size: 18,
                  color: DealOneTokens.amberWarm,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    isArabic ? 'جولات وريلز العقارات' : 'Property Reels & Tours',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : DealOneDesignColors.navy,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => context.push(RouteNames.realEstateReels),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    isArabic ? 'كل الجولات' : 'All Tours',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 176,
            child: ListView.separated(
              key: const Key('real_estate_reels_strip'),
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: hPad),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final reel = items[index];
                final thumb = reel.effectivePosterUrl;
                return InkWell(
                  onTap: () => context.push(
                    RouteNames.realEstateReels,
                    extra: {'initialIndex': index, 'items': items},
                  ),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 122,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: AppColors.darkSurface,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (thumb != null && thumb.isNotEmpty)
                          AppNetworkImage(
                            imageUrl: thumb,
                            fit: BoxFit.cover,
                          )
                        else
                          Container(color: DealOneDesignColors.navy),
                        Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Color(0xCC0B132B),
                              ],
                            ),
                          ),
                        ),
                        const Positioned(
                          top: 8,
                          right: 8,
                          child: Icon(
                            Icons.play_circle_fill_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        Positioned(
                          left: 8,
                          right: 8,
                          bottom: 8,
                          child: Text(
                            reel.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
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
      ),
    );
  }
}
