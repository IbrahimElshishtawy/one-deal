import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_section_chrome.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/security/auth_action_guard.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/comparison/domain/models/comparison_models.dart';
import 'package:market_space/features/comparison/presentation/widgets/compare_toggle_button.dart';
import 'package:market_space/features/conversations/presentation/providers/conversations_providers.dart';
import 'package:market_space/features/favorites/presentation/widgets/favorite_heart_button.dart';
import 'package:market_space/features/listings/domain/entities/listing_entity.dart';
import 'package:market_space/features/real_estate/presentation/providers/real_estate_view_mode_provider.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Real Estate Property Card supporting all three buyer display modes:
/// - [PropertyViewMode.large]: Airbnb-inspired 16:9 visual card with quick actions.
/// - [PropertyViewMode.list]: Compact comparison row with 100x100 start thumbnail.
/// - [PropertyViewMode.grid]: Balanced 2-column grid tile with zero overflow.
class RealEstatePropertyCard extends ConsumerWidget {
  final ListingItem item;
  final PropertyViewMode mode;

  const RealEstatePropertyCard({
    super.key,
    required this.item,
    this.mode = PropertyViewMode.large,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    switch (mode) {
      case PropertyViewMode.large:
        return _LargePropertyCard(item: item);
      case PropertyViewMode.list:
        return _CompactListPropertyCard(item: item);
      case PropertyViewMode.grid:
        return _GridPropertyCard(item: item);
    }
  }
}

/// Computes a safe, overflow-free `mainAxisExtent` for the 2-column Grid mode
/// based on available card width and effective text scale.
double computeRealEstateGridMainAxisExtent(
  BuildContext context, {
  required double horizontalPadding,
  double crossAxisSpacing = 10,
}) {
  final screenW = MediaQuery.sizeOf(context).width;
  final cardW = ((screenW - (horizontalPadding * 2) - crossAxisSpacing) / 2)
      .clamp(130.0, 260.0);
  final imageH = (cardW * 0.86).clamp(112.0, 176.0);
  final textScale = context.effectiveTextScale.clamp(1.0, 2.0);
  // Price + Property Type + 2-line Title + Location + vertical paddings
  final infoH = 122.0 + ((textScale - 1.0) * 66.0);
  return imageH + infoH;
}

bool _isRentListing(ListingItem item) =>
    item.listingKind.toLowerCase() == 'rent' ||
    item.categorySlug.contains('rent');

String _operationBadgeLabel(ListingItem item, bool isArabic) =>
    _isRentListing(item)
    ? (isArabic ? 'للإيجار' : 'For Rent')
    : (isArabic ? 'للبيع' : 'For Sale');

String _fullLocationLabel(ListingItem item, bool isArabic) {
  final parts = <String>[];
  if (item.areaNameAr.trim().isNotEmpty) parts.add(item.areaNameAr.trim());
  if (item.cityNameAr.trim().isNotEmpty &&
      !parts.contains(item.cityNameAr.trim())) {
    parts.add(item.cityNameAr.trim());
  }
  if (item.governorateNameAr.trim().isNotEmpty &&
      !parts.contains(item.governorateNameAr.trim())) {
    parts.add(item.governorateNameAr.trim());
  }
  if (parts.isEmpty) {
    return item.localizedLocation(isArabic ? 'ar' : 'en');
  }
  return parts.join('، ');
}

String _shortLocationLabel(ListingItem item, bool isArabic) {
  final loc = item.localizedLocation(isArabic ? 'ar' : 'en');
  if (loc.isNotEmpty) return loc;
  return item.governorateNameAr;
}

String _cleanPropertyTypeLabel(ListingItem item, bool isArabic) {
  final raw = isArabic
      ? (item.categoryNameAr.isNotEmpty
            ? item.categoryNameAr
            : item.categoryNameEn)
      : (item.categoryNameEn.isNotEmpty
            ? item.categoryNameEn
            : item.categoryNameAr);
  if (raw.isEmpty) return isArabic ? 'عقار' : 'Property';
  return raw
      .replaceAll(' للبيع', '')
      .replaceAll(' للإيجار', '')
      .replaceAll(' for Sale', '')
      .replaceAll(' for Rent', '')
      .trim();
}

Future<void> _startQuickChat(
  BuildContext context,
  WidgetRef ref,
  ListingItem item,
) async {
  if (!AuthActionGuard.requireAuth(context, ref)) return;
  final session = ref.read(sessionProvider);
  try {
    final conv = await ref
        .read(conversationsRepositoryProvider)
        .startOrGetConversation(item.id, currentUserId: session.userId);
    if (context.mounted) {
      context.push('/conversations/${conv.id}', extra: conv);
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }
}

// ---------------------------------------------------------------------------
// MODE A — Large Visual Card (Airbnb-inspired, 16:9 image, quick actions)
// ---------------------------------------------------------------------------
class _LargePropertyCard extends ConsumerWidget {
  final ListingItem item;

  const _LargePropertyCard({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hPad = context.horizontalScreenPadding;

    final isRent = _isRentListing(item);
    final badgeLabel = _operationBadgeLabel(item, isArabic);
    final unitSuffix = isRent ? (isArabic ? 'شهرياً' : 'mo') : null;

    final attrs = item.attributes;
    final rooms = attrs['rooms'];
    final baths = attrs['baths'];
    final areaSqm = attrs['area_sqm'] ?? attrs['land_area_sqm'];
    final finishing = attrs['finishing']?.toString();
    final floor = attrs['floor'];

    final specs = <(IconData, String)>[
      if (rooms != null)
        (Icons.bed_outlined, isArabic ? '$rooms غرف' : '$rooms Rooms'),
      if (baths != null)
        (Icons.bathtub_outlined, isArabic ? '$baths حمام' : '$baths Baths'),
      if (areaSqm != null)
        (Icons.square_foot_rounded, isArabic ? '$areaSqm م²' : '$areaSqm m²'),
      if (floor != null)
        (Icons.apartment_rounded, isArabic ? 'الدور $floor' : 'Floor $floor'),
      if (finishing != null && finishing.isNotEmpty)
        (Icons.brush_outlined, finishing),
    ];

    final mediaCount = item.media.isEmpty ? 1 : item.media.length;
    final locationText = _fullLocationLabel(item, isArabic);

    return Container(
      key: Key('property_card_large_${item.id}'),
      margin: EdgeInsets.symmetric(horizontal: hPad, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark
              ? AppColors.darkBorder
              : Colors.black.withValues(alpha: 0.06),
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/listings/${item.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 16:9 Hero Image
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _PropertyImage(
                    imageUrl: item.primaryImageUrl,
                    variantSize: ImageVariantSize.mediumCard,
                    iconSize: 40,
                  ),
                  PositionedDirectional(
                    top: 10,
                    start: 10,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FavoriteHeartButton(
                          listingId: item.id,
                          listing: item,
                          size: 34,
                          iconSize: 18,
                        ),
                        const SizedBox(width: 6),
                        CompareToggleButton(
                          candidate: ComparisonCandidate.fromListingItem(item),
                          size: 34,
                          iconSize: 17,
                        ),
                      ],
                    ),
                  ),
                  PositionedDirectional(
                    top: 10,
                    end: 10,
                    child: _OperationBadge(label: badgeLabel, isRent: isRent),
                  ),
                  PositionedDirectional(
                    bottom: 10,
                    start: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.58),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.photo_camera_outlined,
                            color: Colors.white,
                            size: 13,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '1 / $mediaCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Prominent Price + Property Type
                  Row(
                    children: [
                      Expanded(
                        child: DealOneLivePriceText(
                          listingId: item.id,
                          cachedPrice: item.price,
                          currency: item.currency,
                          unitSuffix: unitSuffix,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: DealOneDesignColors.amberPrice,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkSurfaceElevated
                              : DealOneTokens.softTileBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _cleanPropertyTypeLabel(item, isArabic),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : DealOneDesignColors.navy,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),

                  // Property Title
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      height: 1.25,
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : DealOneDesignColors.navy,
                    ),
                  ),
                  if (locationText.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: AppColors.textMutedOf(context),
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            locationText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textMutedOf(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],

                  // Spec Pills
                  if (specs.isNotEmpty) ...[
                    const SizedBox(height: 9),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: specs.map((spec) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.darkSurfaceElevated
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(
                              color: isDark
                                  ? AppColors.darkBorder
                                  : Colors.black.withValues(alpha: 0.07),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                spec.$1,
                                size: 14,
                                color: isDark
                                    ? Colors.white70
                                    : DealOneDesignColors.navy,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                spec.$2,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: isDark
                                      ? AppColors.darkTextPrimary
                                      : DealOneDesignColors.navy,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ],

                  const SizedBox(height: 11),

                  // Quick Actions Row (Details + Real Quick Chat)
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 40),
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: DealOneDesignColors.navy,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                            onPressed: () =>
                                context.push('/listings/${item.id}'),
                            icon: const Icon(
                              Icons.arrow_forward_rounded,
                              size: 16,
                            ),
                            label: Text(
                              isArabic ? 'التفاصيل' : 'View Details',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 40),
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: isDark
                                  ? AppColors.darkTextPrimary
                                  : DealOneDesignColors.navy,
                              side: BorderSide(
                                color: isDark
                                    ? AppColors.darkBorder
                                    : DealOneDesignColors.navy.withValues(
                                        alpha: 0.25,
                                      ),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                            onPressed: () => _startQuickChat(context, ref, item),
                            icon: const Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 16,
                            ),
                            label: Text(
                              isArabic ? 'محادثة' : 'Chat',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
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

// ---------------------------------------------------------------------------
// MODE B — Compact List Card (100x100 square thumbnail on start / right in RTL)
// ---------------------------------------------------------------------------
class _CompactListPropertyCard extends ConsumerWidget {
  final ListingItem item;

  const _CompactListPropertyCard({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hPad = context.horizontalScreenPadding;

    final isRent = _isRentListing(item);
    final badgeLabel = _operationBadgeLabel(item, isArabic);
    final unitSuffix = isRent ? (isArabic ? 'شهرياً' : 'mo') : null;

    final attrs = item.attributes;
    final rooms = attrs['rooms'];
    final baths = attrs['baths'];
    final areaSqm = attrs['area_sqm'] ?? attrs['land_area_sqm'];
    final locationText = _shortLocationLabel(item, isArabic);

    return Container(
      key: Key('property_card_list_${item.id}'),
      margin: EdgeInsets.symmetric(horizontal: hPad, vertical: 4.5),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark
              ? AppColors.darkBorder
              : Colors.black.withValues(alpha: 0.06),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/listings/${item.id}'),
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 100x100 Square Thumbnail on Start (Right in RTL)
              ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: SizedBox(
                  width: 98,
                  height: 98,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _PropertyImage(
                        imageUrl: item.primaryImageUrl,
                        variantSize: ImageVariantSize.thumbnail,
                        width: 98,
                        height: 98,
                        iconSize: 28,
                      ),
                      PositionedDirectional(
                        bottom: 5,
                        start: 5,
                        child: _OperationBadge(
                          label: badgeLabel,
                          isRent: isRent,
                          compact: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // Compact Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: DealOneLivePriceText(
                            listingId: item.id,
                            cachedPrice: item.price,
                            currency: item.currency,
                            unitSuffix: unitSuffix,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w900,
                              color: DealOneDesignColors.amberPrice,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        FavoriteHeartButton(
                          listingId: item.id,
                          listing: item,
                          size: 30,
                          iconSize: 16,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : DealOneDesignColors.navy,
                      ),
                    ),
                    if (locationText.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 13,
                            color: AppColors.textMutedOf(context),
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              locationText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textMutedOf(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (areaSqm != null || rooms != null || baths != null) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        children: [
                          if (areaSqm != null)
                            _TinyMetric(
                              icon: Icons.square_foot_rounded,
                              text: isArabic ? '$areaSqm م²' : '$areaSqm m²',
                            ),
                          if (rooms != null)
                            _TinyMetric(
                              icon: Icons.bed_outlined,
                              text: '$rooms',
                            ),
                          if (baths != null)
                            _TinyMetric(
                              icon: Icons.bathtub_outlined,
                              text: '$baths',
                            ),
                        ],
                      ),
                    ],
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

// ---------------------------------------------------------------------------
// MODE C — Grid 2x2 Card (Square-ish top image, consistent height, no overflow)
// ---------------------------------------------------------------------------
class _GridPropertyCard extends ConsumerWidget {
  final ListingItem item;

  const _GridPropertyCard({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isRent = _isRentListing(item);
    final badgeLabel = _operationBadgeLabel(item, isArabic);
    final unitSuffix = isRent ? (isArabic ? 'شهرياً' : 'mo') : null;
    final locationText = _shortLocationLabel(item, isArabic);
    final typeLabel = _cleanPropertyTypeLabel(item, isArabic);

    return Container(
      key: Key('property_card_grid_${item.id}'),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark
              ? AppColors.darkBorder
              : Colors.black.withValues(alpha: 0.06),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/listings/${item.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Square-proportioned Image
            Expanded(
              flex: 11,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _PropertyImage(
                    imageUrl: item.primaryImageUrl,
                    variantSize: ImageVariantSize.smallCard,
                    iconSize: 30,
                  ),
                  PositionedDirectional(
                    top: 6,
                    start: 6,
                    child: FavoriteHeartButton(
                      listingId: item.id,
                      listing: item,
                      size: 30,
                      iconSize: 16,
                    ),
                  ),
                  PositionedDirectional(
                    top: 6,
                    end: 6,
                    child: _OperationBadge(
                      label: badgeLabel,
                      isRent: isRent,
                      compact: true,
                    ),
                  ),
                ],
              ),
            ),

            // Card Info (fixed flex with ellipsis so it never overflows)
            Expanded(
              flex: 10,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(9, 7, 9, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    DealOneLivePriceText(
                      listingId: item.id,
                      cachedPrice: item.price,
                      currency: item.currency,
                      unitSuffix: unitSuffix,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                        color: DealOneDesignColors.amberPrice,
                      ),
                    ),
                    Text(
                      typeLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? const Color(0xFF93C5FD)
                            : DealOneDesignColors.navy,
                      ),
                    ),
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : DealOneDesignColors.navy,
                      ),
                    ),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 12,
                          color: AppColors.textMutedOf(context),
                        ),
                        const SizedBox(width: 2),
                        Expanded(
                          child: Text(
                            locationText.isNotEmpty ? locationText : '—',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textMutedOf(context),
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
}

class _PropertyImage extends StatelessWidget {
  final String? imageUrl;
  final ImageVariantSize variantSize;
  final double? width;
  final double? height;
  final double iconSize;

  const _PropertyImage({
    required this.imageUrl,
    required this.variantSize,
    this.width,
    this.height,
    this.iconSize = 36,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      return AppNetworkImage(
        imageUrl: imageUrl!,
        width: width,
        height: height,
        variantSize: variantSize,
        fit: BoxFit.cover,
        fallbackIcon: Icons.home_work_outlined,
      );
    }
    return Container(
      color: isDark
          ? AppColors.darkSurfaceElevated
          : DealOneDesignColors.navy.withValues(alpha: 0.10),
      alignment: Alignment.center,
      child: Icon(
        Icons.home_work_outlined,
        size: iconSize,
        color: isDark ? Colors.white38 : DealOneDesignColors.navy,
      ),
    );
  }
}

class _OperationBadge extends StatelessWidget {
  final String label;
  final bool isRent;
  final bool compact;

  const _OperationBadge({
    required this.label,
    required this.isRent,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: (isRent ? const Color(0xFF0F766E) : DealOneDesignColors.navy)
            .withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(compact ? 8 : 14),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: Colors.white,
          fontSize: compact ? 10 : 11.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _TinyMetric extends StatelessWidget {
  final IconData icon;
  final String text;

  const _TinyMetric({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 13,
          color: isDark ? AppColors.darkTextSecondary : DealOneDesignColors.navy,
        ),
        const SizedBox(width: 3),
        Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: isDark
                ? AppColors.darkTextPrimary
                : DealOneDesignColors.navy,
          ),
        ),
      ],
    );
  }
}
