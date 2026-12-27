import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/widgets/cards/cards.dart' as shared;
import 'package:market_space/features/activity_hub/application/providers/cart_provider.dart';
import 'package:market_space/features/favorites/presentation/providers/favorites_providers.dart';
import 'package:market_space/features/listings/domain/entities/listing_entity.dart';
import 'package:market_space/features/listings/presentation/mappers/listing_item_card_mapper.dart';

/// Unified Construction & Building Materials Card delegating to
/// [shared.DealOneListingCard] with B2B RFQ / Cart quick action.
class ConstructionMaterialCard extends ConsumerWidget {
  final ListingItem item;

  const ConstructionMaterialCard({super.key, required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    final isFavorite = ref.watch(
      favoriteIdsProvider.select((ids) => ids.contains(item.id)),
    );

    final cartQuantity = ref.watch(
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

    final viewData = item
        .toCardViewData(isFavorite: isFavorite, isArabic: isArabic)
        .copyWith(
          sectionType: 'materials',
          actionType: shared.ListingCardActionType.addToRfq,
        );

    return shared.DealOneListingCard(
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
        final added = await ref
            .read(cartProvider.notifier)
            .addListingToCart(item);
        if (added && context.mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  isArabic ? 'تمت الإضافة لطلب التسعير' : 'Added to quote cart',
                ),
                duration: const Duration(seconds: 2),
              ),
            );
        }
      },
    );
  }
}
