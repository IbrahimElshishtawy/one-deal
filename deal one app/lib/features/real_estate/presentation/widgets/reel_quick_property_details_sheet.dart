import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_section_chrome.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/features/favorites/presentation/providers/favorites_providers.dart';
import 'package:market_space/features/real_estate/domain/entities/reel_item_entity.dart';
import 'package:market_space/features/real_estate/presentation/pages/request_inspection_page.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Quick Property Details Bottom Sheet opened directly over Real Estate Reels.
///
/// Always uses `useRootNavigator: true`, `isScrollControlled: true`, and
/// `useSafeArea: true` so it renders cleanly above both the video surface and
/// the floating bottom navigation bar without resetting the user's reel index.
Future<void> showReelQuickPropertyDetailsSheet({
  required BuildContext context,
  required ReelItemEntity item,
  VoidCallback? onOpenFullDetails,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => ReelQuickPropertyDetailsSheet(
      item: item,
      onOpenFullDetails: onOpenFullDetails,
    ),
  );
}

class ReelQuickPropertyDetailsSheet extends ConsumerWidget {
  final ReelItemEntity item;
  final VoidCallback? onOpenFullDetails;

  const ReelQuickPropertyDetailsSheet({
    super.key,
    required this.item,
    this.onOpenFullDetails,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isFav = ref.watch(favoriteIdsProvider).contains(item.listingId);

    final bgColor = isDark ? AppColors.darkSurface : Colors.white;
    final borderColor = isDark
        ? AppColors.darkBorder
        : Colors.black.withValues(alpha: 0.08);
    final textPrimary = isDark
        ? AppColors.darkTextPrimary
        : DealOneDesignColors.navy;
    final textMuted = AppColors.textMutedOf(context);

    final isRent = item.isRent;
    final areaSqm = item.areaSqm;
    final rooms = item.attributes['rooms'];
    final baths = item.attributes['baths'];
    final finishing = item.attributes['finishing']?.toString().trim();
    final opLabel = isRent == null
        ? null
        : (isRent
              ? (isArabic ? 'للإيجار' : 'For Rent')
              : (isArabic ? 'للبيع' : 'For Sale'));

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        key: const Key('reel_quick_details_sheet'),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: borderColor),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.38),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Header Row: Thumbnail + Title + Price + Favorite
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        width: 96,
                        height: 96,
                        child: item.effectivePosterUrl != null
                            ? AppNetworkImage(
                                imageUrl: item.effectivePosterUrl,
                                fit: BoxFit.cover,
                                width: 96,
                                height: 96,
                                fallbackIcon: Icons.home_work_outlined,
                              )
                            : Container(
                                color: DealOneTokens.navy.withValues(
                                  alpha: 0.2,
                                ),
                                child: const Icon(
                                  Icons.home_work_outlined,
                                  color: Colors.white70,
                                  size: 32,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (opLabel != null) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: isRent == true
                                    ? const Color(0xFF0EA5E9)
                                    : DealOneTokens.amber,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                opLabel,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                          ],
                          Text(
                            item.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: textPrimary,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            formatDealOnePrice(
                              item.price,
                              currency: item.currency,
                              isArabic: isArabic,
                            ),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: DealOneDesignColors.amberPrice,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: const Key('quick_sheet_favorite_btn'),
                      tooltip: isArabic ? 'المفضلة' : 'Favorite',
                      onPressed: () => ref
                          .read(favoritesControllerProvider.notifier)
                          .toggleFavorite(item.listingId),
                      icon: Icon(
                        isFav
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: isFav ? DealOneTokens.dangerRed : textMuted,
                      ),
                    ),
                  ],
                ),

                if (item.locationDisplay.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 16,
                        color: DealOneTokens.amberWarm,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          item.locationDisplay,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                // Real Property Specs Chips (only show fields present in backend data)
                if (areaSqm != null ||
                    rooms != null ||
                    baths != null ||
                    (finishing != null && finishing.isNotEmpty)) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (areaSqm != null)
                        _QuickSpecChip(
                          icon: Icons.square_foot_rounded,
                          label: isArabic ? '$areaSqm م²' : '$areaSqm m²',
                        ),
                      if (rooms != null)
                        _QuickSpecChip(
                          icon: Icons.bed_outlined,
                          label: isArabic ? '$rooms غرف' : '$rooms Beds',
                        ),
                      if (baths != null)
                        _QuickSpecChip(
                          icon: Icons.bathtub_outlined,
                          label: isArabic ? '$baths حمام' : '$baths Baths',
                        ),
                      if (finishing != null && finishing.isNotEmpty)
                        _QuickSpecChip(
                          icon: Icons.brush_outlined,
                          label: finishing,
                        ),
                    ],
                  ),
                ],

                const SizedBox(height: 14),
                Divider(height: 1, color: borderColor),
                const SizedBox(height: 12),

                // Seller Info
                Row(
                  children: [
                    DealOneAvatar(
                      imageUrl: item.sellerAvatarUrl,
                      fallbackText: item.sellerName,
                      size: 38,
                      isVerified: true,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.sellerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: textPrimary,
                            ),
                          ),
                          Text(
                            isArabic ? 'معلن عقاري' : 'Property Advertiser',
                            style: TextStyle(fontSize: 11.5, color: textMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Action Row: Book Inspection + Full Property Details
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('quick_sheet_book_inspection_btn'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: textPrimary,
                          side: BorderSide(color: borderColor),
                          minimumSize: const Size(0, 48),
                          shape: const RoundedRectangleBorder(
                            borderRadius: AppRadii.md,
                          ),
                        ),
                        onPressed: () {
                          Navigator.of(context).pop();
                          context.push(
                            RouteNames.requestInspection,
                            extra: RequestInspectionArgs(
                              listingId: item.listingId,
                              title: item.title,
                              location: item.locationDisplay,
                              price: item.price,
                              currency: item.currency,
                              isRent: item.isRent ?? false,
                              imageUrl: item.effectivePosterUrl,
                              sellerName: item.sellerName,
                            ),
                          );
                        },
                        icon: const Icon(
                          Icons.calendar_month_outlined,
                          size: 18,
                        ),
                        label: Text(
                          isArabic ? 'حجز معاينة' : 'Book Tour',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        key: const Key('quick_sheet_full_details_btn'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: DealOneTokens.navy,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          minimumSize: const Size(0, 48),
                          shape: const RoundedRectangleBorder(
                            borderRadius: AppRadii.md,
                          ),
                        ),
                        onPressed: () {
                          Navigator.of(context).pop();
                          if (onOpenFullDetails != null) {
                            onOpenFullDetails!();
                          } else {
                            context.push('/listings/${item.listingId}');
                          }
                        },
                        icon: const Icon(Icons.open_in_new_rounded, size: 18),
                        label: Text(
                          isArabic ? 'التفاصيل الكاملة' : 'Full Details',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickSpecChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _QuickSpecChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkSurfaceElevated
            : DealOneTokens.softTileBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isDark
              ? AppColors.darkBorder
              : Colors.black.withValues(alpha: 0.06),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 15,
            color: isDark ? DealOneTokens.amberWarm : DealOneDesignColors.navy,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: isDark
                  ? AppColors.darkTextPrimary
                  : DealOneDesignColors.navy,
            ),
          ),
        ],
      ),
    );
  }
}
