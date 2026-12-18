import 'package:material_ui/material_ui.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/core/design_system/deal_one_section_chrome.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/features/comparison/domain/models/comparison_models.dart';
import 'package:market_space/features/comparison/presentation/widgets/compare_toggle_button.dart';
import 'package:market_space/features/favorites/presentation/widgets/favorite_heart_button.dart';
import 'package:market_space/features/listings/domain/entities/listing_entity.dart';

/// Popular Service / Listing Card matching `Home 1 - Main Hub.png`
/// and `Home 4 - Services and Engineering.png`:
/// - Top padded rounded image with top-right (start in RTL) dark navy category pill.
/// - Title + subtitle + amber price.
/// - Bottom row with overlapping reviewer avatars (`+115`), star icon, and `4.9` score.
class MainHubPopularCard extends StatelessWidget {
  final ListingItem item;

  const MainHubPopularCard({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final badgeText = isArabic ? item.categoryNameAr : item.categoryNameEn;

    return Material(
      color: isDark ? AppColors.darkSurface : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => context.push('/listings/${item.id}'),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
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
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Proportional rounded image with top-right navy category pill
              Expanded(
                flex: 10,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: double.infinity,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (item.primaryImageUrl != null &&
                              item.primaryImageUrl!.isNotEmpty)
                            AppNetworkImage(
                              imageUrl: item.primaryImageUrl!,
                              variantSize: ImageVariantSize.smallCard,
                              fit: BoxFit.cover,
                              fallbackIcon: Icons.handyman_outlined,
                            )
                          else
                            Container(
                              color: DealOneDesignColors.navy.withValues(
                                alpha: 0.1,
                              ),
                              child: const Icon(
                                Icons.handyman_outlined,
                                color: DealOneDesignColors.navy,
                              ),
                            ),
                          if (badgeText.isNotEmpty)
                            PositionedDirectional(
                              top: 6,
                              start: 6,
                              child: Container(
                                constraints: const BoxConstraints(maxWidth: 104),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: DealOneDesignColors.navy.withValues(
                                    alpha: 0.9,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  badgeText,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          PositionedDirectional(
                            top: 6,
                            end: 6,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                FavoriteHeartButton(
                                  listingId: item.id,
                                  listing: item,
                                  size: 30,
                                  iconSize: 16,
                                ),
                                const SizedBox(height: 5),
                                CompareToggleButton(
                                  candidate: ComparisonCandidate.fromListingItem(
                                    item,
                                  ),
                                  size: 30,
                                  iconSize: 15,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                flex: 11,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : DealOneDesignColors.navy,
                          ),
                        ),
                      ),
                      Flexible(
                        child: Text(
                          item.description.isNotEmpty
                              ? item.description
                              : item.localizedLocation(isArabic ? 'ar' : 'en'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textMutedOf(context),
                          ),
                        ),
                      ),
                      DealOneLivePriceText(
                        listingId: item.id,
                        cachedPrice: item.price,
                        currency: item.currency,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: DealOneDesignColors.amberPrice,
                        ),
                      ),
                      // Bottom Row: real seller verification & view count (no fabricated ratings)
                      Row(
                        children: [
                          if (item.isVerified) ...[
                            Icon(
                              Icons.verified_rounded,
                              size: 14,
                              color: AppColors.accent,
                            ),
                            const SizedBox(width: 4),
                          ],
                          Expanded(
                            child: Text(
                              item.sellerName.isNotEmpty
                                  ? item.sellerName
                                  : item.localizedLocation(
                                      isArabic ? 'ar' : 'en',
                                    ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMutedOf(context),
                              ),
                            ),
                          ),
                          if (item.viewsCount > 0) ...[
                            const SizedBox(width: 4),
                            Icon(
                              Icons.visibility_outlined,
                              size: 13,
                              color: AppColors.textMutedOf(context),
                            ),
                            const SizedBox(width: 2),
                            Text(
                              '${item.viewsCount}',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textMutedOf(context),
                              ),
                            ),
                          ],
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
