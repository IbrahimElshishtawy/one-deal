import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/widgets/cards/cards.dart';
import 'package:market_space/features/favorites/presentation/providers/favorites_providers.dart';
import 'package:market_space/features/main_hub/domain/entities/main_home_entities.dart';
import 'package:market_space/features/main_hub/presentation/theme/main_home_dark_tokens.dart';

/// Module 5: "أحدث الإعلانات" Section Header + 2-Column Cross-Vertical Listing Cards.
class LatestGlobalListingsHeader extends StatelessWidget {
  final VoidCallback onFilterTap;

  const LatestGlobalListingsHeader({super.key, required this.onFilterTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'أحدث الإعلانات',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: MainHomeDarkTokens.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          TextButton(
            onPressed: onFilterTap,
            style: TextButton.styleFrom(
              foregroundColor: MainHomeDarkTokens.amber,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'تصفية',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class LatestGlobalListingsSliverGrid extends ConsumerWidget {
  final List<GlobalListingItem> items;
  final ValueChanged<GlobalListingItem> onItemTap;
  final ValueChanged<GlobalListingItem> onQuickActionTap;

  const LatestGlobalListingsSliverGrid({
    super.key,
    required this.items,
    required this.onItemTap,
    required this.onQuickActionTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverGrid(
        gridDelegate: dealOneListingGridDelegate(
          context,
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          baseMainAxisExtent: 292,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final item = items[index];
            return _GlobalListingAdaptiveCard(
              item: item,
              isArabic: isArabic,
              onTap: () => onItemTap(item),
              onQuickActionTap: () => onQuickActionTap(item),
            );
          },
          childCount: items.length,
        ),
      ),
    );
  }
}

class _GlobalListingAdaptiveCard extends ConsumerWidget {
  final GlobalListingItem item;
  final bool isArabic;
  final VoidCallback onTap;
  final VoidCallback onQuickActionTap;

  const _GlobalListingAdaptiveCard({
    required this.item,
    required this.isArabic,
    required this.onTap,
    required this.onQuickActionTap,
  });

  ListingCardViewData _toViewData(bool isFavorite) {
    final slug = item.sectionSlug.toLowerCase();
    final (sectionType, actionType, badgeLabel, badgeVariant) = switch (slug) {
      'cars' || 'automotive' => (
        'cars',
        ListingCardActionType.call,
        isArabic ? 'سيارات' : 'Cars',
        ListingBadgeVariant.warning,
      ),
      'real-estate' || 'real_estate' => (
        'real_estate',
        ListingCardActionType.chat,
        item.isVerifiedSeller
            ? (isArabic ? 'موثق' : 'Verified')
            : (isArabic ? 'عقارات' : 'Real Estate'),
        ListingBadgeVariant.info,
      ),
      'building-materials' || 'materials' => (
        'materials',
        ListingCardActionType.addToRfq,
        isArabic ? 'خصم كميات' : 'Bulk Discount',
        ListingBadgeVariant.warning,
      ),
      'services' => (
        'services',
        ListingCardActionType.chat,
        item.isVerifiedSeller
            ? (isArabic ? 'موثق' : 'Verified')
            : (isArabic ? 'خدمات' : 'Services'),
        ListingBadgeVariant.info,
      ),
      'fashion' => (
        'fashion',
        ListingCardActionType.addToCart,
        isArabic ? 'جديد' : 'New',
        ListingBadgeVariant.success,
      ),
      _ => (
        'appliances',
        ListingCardActionType.addToCart,
        isArabic ? 'جديد' : 'New',
        ListingBadgeVariant.success,
      ),
    };

    return ListingCardViewData(
      id: item.id,
      sectionType: sectionType,
      title: item.title,
      imageUrl: item.imageUrl ?? '',
      badgeLabel: badgeLabel,
      badgeVariant: badgeVariant,
      providerOrBrandName: item.categoryLabelAr.trim().isNotEmpty
          ? item.categoryLabelAr.trim()
          : (isArabic ? 'ديل وان' : 'Deal One'),
      isVerified: item.isVerifiedSeller,
      rating: item.rating > 0 ? item.rating : null,
      microSpecs: item.keySpecsLine.trim().isNotEmpty
          ? item.keySpecsLine.trim()
          : null,
      formattedPrice: formatListingCardPrice(
        item.price,
        currency: item.currency,
        isArabic: isArabic,
      ),
      actionType: actionType,
      isFavorite: isFavorite,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFavorite = ref.watch(
      favoriteIdsProvider.select((ids) => ids.contains(item.id)),
    );

    return DealOneListingCard(
      data: _toViewData(isFavorite),
      onTap: onTap,
      onFavoriteToggle: () {
        final isAuthenticated = ref.read(sessionProvider).isAuthenticated;
        if (!isAuthenticated) {
          ref.read(pendingFavoriteListingIdProvider.notifier).state = item.id;
          context.push(RouteNames.login);
          return;
        }
        ref.read(favoritesProvider.notifier).toggleFavorite(item.id);
      },
      onActionTap: onQuickActionTap,
    );
  }
}
