import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/core/design_system/deal_one_header.dart';
import 'package:market_space/core/design_system/deal_one_promo_banner.dart';
import 'package:market_space/core/design_system/deal_one_search_bar.dart';
import 'package:market_space/core/design_system/deal_one_section_chrome.dart';
import 'package:market_space/core/marketplace/section_home_models.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/appliances_decor/application/providers/commerce_categories_providers.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/home_category_section_widget.dart';
import 'package:market_space/features/listings/presentation/providers/listings_providers.dart';
import 'package:market_space/features/listings/presentation/widgets/deal_one_listing_card.dart';
import 'package:market_space/features/main_hub/domain/entities/home_cms_config.dart';
import 'package:market_space/features/main_hub/presentation/widgets/home_widgets/home_promo_banners_widget.dart';
import 'package:market_space/features/main_hub/presentation/widgets/home_widgets/home_trust_verification_widget.dart';
import 'package:market_space/features/main_hub/presentation/widgets/main_hub_categories_grid.dart';
import 'package:market_space/features/main_hub/presentation/widgets/main_hub_service_card.dart';
import 'package:market_space/shared/widgets/app_loading_indicator.dart';

/// Modular Home Widget Registry:
/// Translates each Admin-configured [HomeWidgetConfigModel] into independent Slivers
/// with its own loading, empty, error, layout, and itemLimit behavior.
/// Unknown or disabled widgets are skipped gracefully. Reservations are never rendered.
class HomeWidgetRegistry {
  HomeWidgetRegistry._();

  static List<Widget> buildSliversForWidget({
    required BuildContext context,
    required WidgetRef ref,
    required HomeWidgetConfigModel widgetConfig,
    required HomeCmsConfigModel cmsConfig,
    required MainHubFeed? feed,
    required bool isHubLoading,
    required Object? hubError,
    required PaginatedListingsState latestState,
    required bool isArabic,
    required VoidCallback onRefreshAll,
    required void Function({String? categorySlug, bool openFilters}) onOpenSearch,
    required ValueChanged<String> onOpenSectionHome,
    required ValueChanged<HomeShortcutModel> onShortcutTap,
    required ValueChanged<HomePromoBannerModel> onBannerTap,
  }) {
    final hPad = context.horizontalScreenPadding;

    switch (widgetConfig.widgetKey) {
      case 'header':
        return const [
          SliverToBoxAdapter(
            key: Key('home_widget_header'),
            child: DealOneHomeHeader(showBackToHub: false),
          ),
        ];

      case 'search':
        return [
          SliverToBoxAdapter(
            key: const Key('home_widget_search'),
            child: DealOneSearchBar(
              hintText: isArabic
                  ? 'أبحث عن عقار، خدمة صيانة، أو جهاز...'
                  : 'Search property, service, car, or appliance...',
              onSearchTap: () => onOpenSearch(),
              onFilterTap: () => onOpenSearch(openFilters: true),
            ),
          ),
        ];

      case 'promo_banners':
        if (cmsConfig.banners.isNotEmpty) {
          return [
            SliverToBoxAdapter(
              child: HomePromoBannersWidget(
                config: widgetConfig,
                banners: cmsConfig.banners,
                isArabic: isArabic,
                onBannerTap: onBannerTap,
              ),
            ),
          ];
        }
        if (feed != null && feed.promotions.isNotEmpty) {
          return [
            SliverToBoxAdapter(
              child: DealOnePromoBannerCarousel(
                promotions: feed.promotions,
                onActionTap: (promo) => onOpenSectionHome(promo.categorySlug),
              ),
            ),
          ];
        }
        return const [];

      case 'quick_shortcuts':
        // Removed from the Home screen per product design (Categories grid follows Promo Banners directly).
        return const [];

      case 'categories':
        if (feed == null) return const [];
        return [
          SliverToBoxAdapter(
            key: const Key('home_widget_categories'),
            child: DealOneSectionHeader(
              title: widgetConfig.title(isArabic: isArabic),
              actionLabel: isArabic ? 'عرض الكل' : 'View All',
              onActionTap: () => onOpenSearch(),
            ),
          ),
          if (feed.categories.isEmpty)
            SliverToBoxAdapter(
              child: DealOneSectionEmptyCard(
                message: isArabic
                    ? 'لا توجد أقسام متاحة حالياً'
                    : 'No categories available yet',
              ),
            )
          else
            SliverToBoxAdapter(
              child: MainHubCategoriesGrid(
                categories:
                    feed.categories.take(widgetConfig.itemLimit).toList(),
                onCategoryTap: (cat) => onOpenSectionHome(cat.slug),
              ),
            ),
        ];

      case 'showcase_categories':
        final maxSections =
            (widgetConfig.settings['maxSections'] as num?)?.toInt() ??
                widgetConfig.itemLimit;
        return ref.watch(homeShowcaseSectionsProvider).maybeWhen(
              data: (sections) => sections
                  .take(maxSections)
                  .map(
                    (section) => SliverToBoxAdapter(
                      child: HomeCategorySectionWidget(
                        section: section,
                        isArabic: isArabic,
                        onSeeMore: () => context.push(
                          RouteNames.categoryLandingFor(section.category.id),
                          extra: section.category
                              .localizedName(isArabic: isArabic),
                        ),
                        onSubcategoryTap: (sub) => context.push(
                          RouteNames.categoryLandingFor(sub.id),
                          extra: sub.localizedName(isArabic: isArabic),
                        ),
                        onProductTap: (product) => context.push(
                          RouteNames.listingDetailFor(product.id),
                        ),
                      ),
                    ),
                  )
                  .toList(),
              orElse: () => const <Widget>[],
            );

      case 'most_requested_services':
        if (feed == null) return const [];
        final serviceItems = feed.mostRequestedServices
            .take(widgetConfig.itemLimit)
            .toList();
        if (serviceItems.isEmpty) return const [];
        return [
          SliverToBoxAdapter(
            key: const Key('home_widget_most_requested_services'),
            child: DealOneSectionHeader(
              title: widgetConfig.title(isArabic: isArabic),
              actionLabel: isArabic ? 'عرض الكل' : 'View All',
              onActionTap: () => onOpenSectionHome('services'),
            ),
          ),
          if (widgetConfig.layout == 'horizontal')
            SliverToBoxAdapter(
              child: SizedBox(
                height: context.responsiveFeaturedCarouselHeight,
                child: ListView.separated(
                  padding: EdgeInsets.symmetric(horizontal: hPad),
                  scrollDirection: Axis.horizontal,
                  itemCount: serviceItems.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, index) => SizedBox(
                    width: context.isSmallPhone ? 168 : 192,
                    child: MainHubPopularCard(item: serviceItems[index]),
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: hPad),
              sliver: SliverGrid(
                gridDelegate: context.responsiveProductGridDelegate(
                  baseMainAxisExtent: 238,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) =>
                      MainHubPopularCard(item: serviceItems[index]),
                  childCount: serviceItems.length,
                ),
              ),
            ),
        ];

      case 'most_requested_offers':
        if (feed == null) return const [];
        final offerItems = feed.mostRequestedOffers
            .take(widgetConfig.itemLimit)
            .toList();
        if (offerItems.isEmpty) return const [];
        return [
          SliverToBoxAdapter(
            key: const Key('home_widget_most_requested_offers'),
            child: DealOneSectionHeader(
              title: widgetConfig.title(isArabic: isArabic),
              actionLabel: isArabic ? 'عرض الكل' : 'View All',
              onActionTap: () => onOpenSearch(),
            ),
          ),
          if (widgetConfig.layout == 'grid')
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: hPad),
              sliver: SliverGrid(
                gridDelegate: context.responsiveProductGridDelegate(
                  baseMainAxisExtent: 256,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) => DealOneListingCard(
                    item: offerItems[index],
                  ),
                  childCount: offerItems.length,
                ),
              ),
            )
          else
            SliverToBoxAdapter(
              child: SizedBox(
                height: context.responsiveFeaturedCarouselHeight,
                child: ListView.separated(
                  padding: EdgeInsets.symmetric(horizontal: hPad),
                  scrollDirection: Axis.horizontal,
                  itemCount: offerItems.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, index) => SizedBox(
                    width: context.isSmallPhone ? 168 : 192,
                    child: DealOneListingCard(
                      item: offerItems[index],
                      compact: true,
                    ),
                  ),
                ),
              ),
            ),
        ];

      case 'recommended_listings':
        if (feed == null) return const [];
        final items = feed.recommended.take(widgetConfig.itemLimit).toList();
        if (items.isEmpty) return const [];
        return [
          SliverToBoxAdapter(
            key: const Key('home_widget_recommended'),
            child: DealOneSectionHeader(
              title: widgetConfig.title(isArabic: isArabic),
              actionLabel: isArabic ? 'عرض الكل' : 'View All',
              onActionTap: () => onOpenSearch(),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: hPad),
            sliver: SliverGrid(
              gridDelegate: context.responsiveProductGridDelegate(
                baseMainAxisExtent: 238,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) => MainHubPopularCard(item: items[index]),
                childCount: items.length,
              ),
            ),
          ),
        ];

      case 'featured_listings':
      case 'popular_listings':
        if (feed == null) return const [];
        final source = widgetConfig.widgetKey == 'popular_listings'
            ? feed.recommended
            : feed.featured.where((item) => item.isFeatured).toList();
        final items = source.take(widgetConfig.itemLimit).toList();
        if (items.isEmpty) return const [];
        return [
          SliverToBoxAdapter(
            key: Key('home_widget_${widgetConfig.widgetKey}'),
            child: DealOneSectionHeader(
              title: widgetConfig.title(isArabic: isArabic),
              actionLabel: isArabic ? 'عرض الكل' : 'View All',
              onActionTap: () => onOpenSearch(),
            ),
          ),
          if (widgetConfig.layout == 'grid')
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: hPad),
              sliver: SliverGrid(
                gridDelegate: context.responsiveProductGridDelegate(
                  baseMainAxisExtent: 256,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) => DealOneListingCard(item: items[index]),
                  childCount: items.length,
                ),
              ),
            )
          else
            SliverToBoxAdapter(
              child: SizedBox(
                height: context.responsiveFeaturedCarouselHeight,
                child: ListView.separated(
                  padding: EdgeInsets.symmetric(horizontal: hPad),
                  scrollDirection: Axis.horizontal,
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, index) => SizedBox(
                    width: context.isSmallPhone ? 168 : 192,
                    child: DealOneListingCard(
                      item: items[index],
                      compact: true,
                    ),
                  ),
                ),
              ),
            ),
        ];

      case 'trust_verification':
        final route = widgetConfig.settings['ctaRoute']?.toString() ??
            RouteNames.sellerVerification;
        return [
          SliverToBoxAdapter(
            child: HomeTrustVerificationWidget(
              config: widgetConfig,
              isArabic: isArabic,
              onActionTap: () => context.push(
                route.startsWith('/') ? route : RouteNames.sellerVerification,
              ),
            ),
          ),
        ];

      case 'latest_listings':
        if (feed == null && hubError != null) return const [];
        return [
          SliverToBoxAdapter(
            key: const Key('home_widget_latest'),
            child: DealOneSectionHeader(
              title: widgetConfig.title(isArabic: isArabic),
              actionLabel: isArabic ? 'تصفية' : 'Filter',
              onActionTap: () => onOpenSearch(openFilters: true),
            ),
          ),
          if (latestState.isLoadingInitial)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: AppLoadingIndicator(),
              ),
            )
          else if (latestState.error != null && latestState.items.isEmpty)
            SliverToBoxAdapter(
              child: DealOneSectionErrorCard(
                error: latestState.error!,
                onRetry: () => ref
                    .read(paginatedLatestListingsProvider.notifier)
                    .loadInitial(),
              ),
            )
          else if (latestState.items.isEmpty)
            SliverToBoxAdapter(
              child: DealOneSectionEmptyCard(
                message: isArabic
                    ? 'لا توجد إعلانات في هذا الموقع حالياً'
                    : 'No listings available in this location',
              ),
            )
          else ...[
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: hPad),
              sliver: SliverGrid(
                gridDelegate: context.responsiveProductGridDelegate(
                  baseMainAxisExtent: 256,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) =>
                      DealOneListingCard(item: latestState.items[index]),
                  childCount: latestState.items.length,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: latestState.isLoadingMore
                      ? const CircularProgressIndicator.adaptive()
                      : latestState.hasMore
                          ? OutlinedButton.icon(
                              onPressed: () => ref
                                  .read(
                                    paginatedLatestListingsProvider.notifier,
                                  )
                                  .loadMore(),
                              icon: const Icon(Icons.expand_more_rounded),
                              label: Text(
                                isArabic ? 'عرض المزيد' : 'Load More',
                              ),
                            )
                          : Text(
                              isArabic
                                  ? 'تم عرض جميع الإعلانات المتاحة'
                                  : 'You have reached the end',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textMutedOf(context),
                              ),
                            ),
                ),
              ),
            ),
          ],
        ];

      default:
        // Gracefully ignore unknown/unsupported future widget types without crashing
        return const [];
    }
  }
}
