import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_section_chrome.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/marketplace/section_home_controller.dart';
import 'package:market_space/core/navigation/config/deal_one_navigation_tokens.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/favorites/presentation/widgets/favorite_heart_button.dart';
import 'package:market_space/features/real_estate/domain/models/real_estate_explore_models.dart';
import 'package:market_space/features/real_estate/presentation/pages/real_estate_home_page.dart';
import 'package:market_space/features/real_estate/presentation/providers/real_estate_explore_provider.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Explore Tab C — Verified Real Estate Hot Deals.
///
/// Strict data integrity:
/// - Only renders quick filters that can actually match loaded real items.
/// - Never shows discount % or struck-through price unless `original_price > price`.
/// - Below-market badge requires >= 2 real reference listings in the same area.
class RealEstateDealsTab extends ConsumerStatefulWidget {
  final double topInset;

  const RealEstateDealsTab({super.key, this.topInset = 0});

  @override
  ConsumerState<RealEstateDealsTab> createState() => _RealEstateDealsTabState();
}

class _RealEstateDealsTabState extends ConsumerState<RealEstateDealsTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  String _filterLabel(HotDealFilter filter, bool isArabic) {
    switch (filter) {
      case HotDealFilter.all:
        return isArabic ? 'الكل' : 'All';
      case HotDealFilter.belowMarket:
        return isArabic ? 'أقل من سعر السوق' : 'Below Market';
      case HotDealFilter.immediateDelivery:
        return isArabic ? 'استلام فوري' : 'Immediate Delivery';
      case HotDealFilter.cashOnly:
        return isArabic ? 'كاش فوري' : 'Cash Only';
      case HotDealFilter.noBroker:
        return isArabic ? 'بدون وسيط' : 'No Broker';
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hPad = context.horizontalScreenPadding;
    final bottomSafe = DealOneBottomNavTokens.safeScrollBottomPadding(context);

    final sectionState = ref.watch(
      sectionHomeControllerProvider(RealEstateHomePage.sectionSlug),
    );
    final allDeals = ref.watch(realEstateHotDealsProvider);
    final availableFilters = availableHotDealFilters(allDeals);
    final activeFilter = ref.watch(realEstateHotDealFilterProvider);
    final effectiveFilter = availableFilters.contains(activeFilter)
        ? activeFilter
        : HotDealFilter.all;
    final filteredDeals = allDeals
        .where((d) => d.matchesFilter(effectiveFilter))
        .toList(growable: false);

    if (sectionState.isInitialLoading && sectionState.feed == null) {
      return const Center(child: CircularProgressIndicator.adaptive());
    }

    if (sectionState.error != null && sectionState.feed == null) {
      return Padding(
        padding: EdgeInsets.only(top: widget.topInset, bottom: bottomSafe),
        child: DealOneErrorStateView(
          error: sectionState.error!,
          onRetry: () => ref
              .read(
                sectionHomeControllerProvider(
                  RealEstateHomePage.sectionSlug,
                ).notifier,
              )
              .loadInitial(forceRefresh: true),
        ),
      );
    }

    return RefreshIndicator(
      color: DealOneDesignColors.navy,
      onRefresh: () => ref
          .read(
            sectionHomeControllerProvider(
              RealEstateHomePage.sectionSlug,
            ).notifier,
          )
          .loadInitial(forceRefresh: true),
      child: CustomScrollView(
        key: const PageStorageKey<String>('real_estate_explore_deals_scroll'),
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(top: widget.topInset + 10),
            sliver: SliverToBoxAdapter(
              child: availableFilters.length > 1
                  ? SizedBox(
                      height: 40,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: EdgeInsets.symmetric(horizontal: hPad),
                        itemCount: availableFilters.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final filter = availableFilters[index];
                          final selected = filter == effectiveFilter;
                          return Material(
                            color: selected
                                ? (isDark
                                      ? const Color(0xFF2B4268)
                                      : DealOneDesignColors.navy)
                                : (isDark
                                      ? AppColors.darkSurface
                                      : Colors.white),
                            borderRadius: BorderRadius.circular(10),
                            child: InkWell(
                              key: Key('hot_deal_filter_${filter.name}'),
                              onTap: () =>
                                  ref
                                          .read(
                                            realEstateHotDealFilterProvider
                                                .notifier,
                                          )
                                          .state =
                                      filter,
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                alignment: Alignment.center,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: selected
                                        ? (isDark
                                              ? const Color(0xFF4B6FA8)
                                              : DealOneDesignColors.navy)
                                        : (isDark
                                              ? AppColors.darkBorder
                                              : Colors.black.withValues(
                                                  alpha: 0.08,
                                                )),
                                  ),
                                ),
                                child: Text(
                                  _filterLabel(filter, isArabic),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: selected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: selected
                                        ? Colors.white
                                        : (isDark
                                              ? AppColors.darkTextSecondary
                                              : DealOneDesignColors.navy),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),

          if (filteredDeals.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: EdgeInsets.only(bottom: bottomSafe),
                child: DealOneEmptyStateView(
                  icon: Icons.local_offer_outlined,
                  title: isArabic
                      ? 'لا توجد عروض لقطة موثقة حالياً'
                      : 'No Verified Hot Deals Right Now',
                  description: isArabic
                      ? 'نعرض فقط العقارات ذات الخصم الحقيقي أو السعر الأقل من متوسط المنطقة المرجعي.'
                      : 'We only list properties with verified discounts or prices below the area reference average.',
                ),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(hPad, 12, hPad, bottomSafe),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final deal = filteredDeals[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _HotDealCard(
                        deal: deal,
                        onTap: () =>
                            context.push('/listings/${deal.listing.id}'),
                      ),
                    );
                  },
                  childCount: filteredDeals.length,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HotDealCard extends StatelessWidget {
  final HotDealItem deal;
  final VoidCallback onTap;

  const _HotDealCard({required this.deal, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final item = deal.listing;
    final isRent =
        item.listingKind.toLowerCase() == 'rent' ||
        item.categorySlug.contains('rent');
    final opLabel = isRent
        ? (isArabic ? 'للإيجار' : 'For Rent')
        : (isArabic ? 'للبيع' : 'For Sale');
    final typeLabel = (isArabic ? item.categoryNameAr : item.categoryNameEn)
        .replaceAll(' للبيع', '')
        .replaceAll(' للإيجار', '')
        .replaceAll(' for Sale', '')
        .replaceAll(' for Rent', '')
        .trim();
    final location = item.localizedLocation(isArabic ? 'ar' : 'en');
    final textPrimary = isDark
        ? AppColors.darkTextPrimary
        : DealOneDesignColors.navy;

    final badgeLabel = deal.hasValidDiscount
        ? (isArabic
              ? 'خصم ${deal.discountPercent}%'
              : '-${deal.discountPercent}%')
        : deal.isBelowMarket
        ? (isArabic ? 'سعر لقطة' : 'Below Market')
        : deal.isImmediateDelivery
        ? (isArabic ? 'استلام فوري' : 'Ready Now')
        : deal.isCashOnly
        ? (isArabic ? 'كاش فوري' : 'Cash Deal')
        : (isArabic ? 'بدون وسيط' : 'No Broker');

    return Container(
      key: Key('hot_deal_card_${item.id}'),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark
              ? AppColors.darkBorder
              : Colors.black.withValues(alpha: 0.08),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (item.primaryImageUrl != null &&
                      item.primaryImageUrl!.isNotEmpty)
                    AppNetworkImage(
                      imageUrl: item.primaryImageUrl,
                      fit: BoxFit.cover,
                      fallbackIcon: Icons.home_work_outlined,
                    )
                  else
                    Container(
                      color: isDark
                          ? AppColors.darkSurfaceElevated
                          : DealOneTokens.softTileBg,
                      child: const Icon(
                        Icons.home_work_outlined,
                        size: 42,
                        color: DealOneTokens.navy,
                      ),
                    ),
                  PositionedDirectional(
                    top: 10,
                    start: 10,
                    child: FavoriteHeartButton(
                      listingId: item.id,
                      listing: item,
                      size: 34,
                      iconSize: 18,
                    ),
                  ),
                  PositionedDirectional(
                    top: 10,
                    end: 10,
                    child: Container(
                      key: Key('hot_deal_badge_${item.id}'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: deal.hasValidDiscount
                            ? const Color(0xFFDC2626)
                            : DealOneTokens.amber,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        badgeLabel,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Prices Row (wraps cleanly on narrow screens)
                  Wrap(
                    spacing: 8,
                    runSpacing: 2,
                    crossAxisAlignment: WrapCrossAlignment.end,
                    children: [
                      Text(
                        formatDealOnePrice(
                          item.price,
                          currency: item.currency,
                          isArabic: isArabic,
                        ),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: DealOneDesignColors.amberPrice,
                        ),
                      ),
                      if (deal.hasValidDiscount)
                        Text(
                          formatDealOnePrice(
                            deal.originalPrice!,
                            currency: item.currency,
                            isArabic: isArabic,
                          ),
                          key: Key('hot_deal_original_price_${item.id}'),
                          style: TextStyle(
                            fontSize: 12.5,
                            decoration: TextDecoration.lineThrough,
                            color: AppColors.textMutedOf(context),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (location.isNotEmpty)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 14,
                              color: AppColors.textMutedOf(context),
                            ),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                location,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMutedOf(context),
                                ),
                              ),
                            ),
                          ],
                        ),
                      if (typeLabel.isNotEmpty)
                        _DealTag(label: typeLabel),
                      _DealTag(label: opLabel),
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

class _DealTag extends StatelessWidget {
  final String label;

  const _DealTag({required this.label});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkSurfaceElevated
            : DealOneTokens.softTileBg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: isDark
              ? AppColors.darkTextSecondary
              : DealOneDesignColors.navy,
        ),
      ),
    );
  }
}
