import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/widgets/cards/cards.dart' as shared;
import 'package:market_space/features/activity_hub/application/providers/cart_provider.dart';
import 'package:market_space/features/favorites/presentation/providers/favorites_providers.dart';
import 'package:market_space/features/listings/domain/entities/listing_entity.dart';
import 'package:market_space/features/listings/presentation/mappers/listing_item_card_mapper.dart';

/// Unified Appliances & Decor Product Card delegating to [shared.DealOneListingCard].
///
/// Preserves ownership awareness (owned listings open detail/manage instead of
/// adding to cart) and per-item reactive cart quantity badge.
class ApplianceProductCard extends ConsumerWidget {
  final ListingItem item;

  const ApplianceProductCard({super.key, required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    final isOwnedByCurrentUser = ref.watch(
      accountCapabilitiesProvider.select((caps) {
        if (!caps.isAuthenticated) return false;
        final listingAccId = item.accountId?.trim();
        if (listingAccId == null || listingAccId.isEmpty) return false;
        if (caps.effectiveAccount?.id == listingAccId) return true;
        return caps.accounts.any((a) => a.id == listingAccId);
      }),
    );

    final isFavorite = ref.watch(
      favoriteIdsProvider.select((ids) => ids.contains(item.id)),
    );

    final cartQuantity = isOwnedByCurrentUser
        ? 0
        : ref.watch(
            cartProvider.select((state) {
              final items = state.items.valueOrNull;
              if (items == null) return 0;
              var qty = 0;
              for (final entry in items) {
                if (entry.listingId == item.id) {
                  qty += entry.quantity;
                }
              }
              return qty;
            }),
          );

    final baseViewData = item.toCardViewData(
      isFavorite: isFavorite,
      isArabic: isArabic,
    );

    final viewData = isOwnedByCurrentUser
        ? baseViewData.copyWith(
            badgeLabel: isArabic ? 'منتجك' : 'Yours',
            badgeVariant: shared.ListingBadgeVariant.info,
            actionType: shared.ListingCardActionType.chat,
          )
        : baseViewData.copyWith(
            actionType: shared.ListingCardActionType.addToCart,
          );

    return shared.DealOneListingCard(
      key: Key('appliance_product_card_${item.id}'),
      data: viewData,
      actionBadgeCount: cartQuantity,
      onTap: () => context.push(RouteNames.listingDetailFor(item.id)),
      onFavoriteToggle: () {
        final isAuthenticated = ref.read(sessionProvider).isAuthenticated;
        if (!isAuthenticated) {
          ref.read(pendingFavoriteListingIdProvider.notifier).state = item.id;
          context.push(RouteNames.login);
          return;
        }
        ref
            .read(favoritesProvider.notifier)
            .toggleFavorite(item.id, listing: item);
      },
      onActionTap: () async {
        if (isOwnedByCurrentUser) {
          context.push(RouteNames.listingDetailFor(item.id));
          return;
        }
        final added = await ref
            .read(cartProvider.notifier)
            .addListingToCart(item);
        if (added && context.mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  isArabic ? 'تمت الإضافة إلى السلة' : 'Added to cart',
                ),
                duration: const Duration(seconds: 2),
              ),
            );
        }
      },
    );
  }
}
