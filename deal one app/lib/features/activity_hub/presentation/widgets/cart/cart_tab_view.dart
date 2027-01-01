import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/app/app_localization.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/security/auth_action_guard.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/activity_hub/application/providers/activity_hub_provider.dart';
import 'package:market_space/features/activity_hub/application/providers/cart_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/activity_hub_tab.dart';
import 'package:market_space/features/activity_hub/domain/entities/cart_item_entity.dart';
import 'package:market_space/features/activity_hub/presentation/theme/activity_hub_theme.dart';
import 'package:market_space/features/activity_hub/presentation/utils/activity_hub_l10n.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/activity_filter_bar.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/cart/cart_empty_state.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/cart/cart_item_card.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/cart/cart_price_summary.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/shared/activity_action_button.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/shared/activity_empty_widget.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/shared/activity_error_widget.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/shared/activity_loading_widget.dart';
import 'package:market_space/features/favorites/presentation/providers/favorites_providers.dart';
import 'package:market_space/features/listings/presentation/providers/listings_providers.dart';
import 'package:market_space/features/orders/application/providers/orders_providers.dart';
import 'package:market_space/features/orders/domain/entities/order_entity.dart';
import 'package:market_space/features/orders/presentation/widgets/checkout_sheet.dart';

class CartTabView extends ConsumerWidget {
  final String? lockedCategorySlug;
  final bool forceBuyerMode;

  const CartTabView({
    super.key,
    this.lockedCategorySlug,
    this.forceBuyerMode = false,
  });

  Future<void> _confirmRemove(
    BuildContext context,
    WidgetRef ref,
    CartItemEntity item,
  ) async {
    final l10n = AppLocalization.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.cartRemoveConfirmTitle),
        content: Text(l10n.cartRemoveConfirmMessage(item.title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.cartRemoveItem),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(cartProvider.notifier).removeItem(item.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.cartRemovedSuccess)));
      }
    }
  }

  Future<void> _saveForLater(
    BuildContext context,
    WidgetRef ref,
    CartItemEntity item,
  ) async {
    if (!AuthActionGuard.requireAuth(context, ref)) return;
    final l10n = AppLocalization.of(context);
    final favNotifier = ref.read(favoritesProvider.notifier);
    if (!favNotifier.isFavorited(item.listingId)) {
      await favNotifier.toggleFavorite(item.listingId);
    }
    await ref.read(cartProvider.notifier).removeItem(item.id);
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.cartSavedForLaterSuccess)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roleMode = forceBuyerMode
        ? ActivityHubRoleMode.buyer
        : ref.watch(effectiveActivityRoleProvider);
    if (roleMode == ActivityHubRoleMode.seller) {
      return const _SellerIncomingOrdersView();
    }

    final cartState = ref.watch(cartProvider);
    final query = ref
        .watch(activityHubControllerProvider.select((s) => s.searchQuery))
        .trim()
        .toLowerCase();
    final lockedSector = lockedCategorySlug == null
        ? null
        : MarketplaceSectorCategory.fromCategorySlug(lockedCategorySlug);
    final MarketplaceSectorCategory selectedSector =
        lockedSector ??
        ref.watch(
          activityHubControllerProvider.select((s) => s.selectedCartSector),
        ) ??
        MarketplaceSectorCategory.all;
    final hPad = context.horizontalScreenPadding;

    return cartState.items.when(
      loading: () => const ActivityLoadingWidget(),
      error: (err, _) => ActivityErrorWidget(
        error: err,
        onRetry: () => ref.read(cartProvider.notifier).loadCart(),
      ),
      data: (items) {
        // Compute only the categories that actually exist in loaded cart items.
        final presentSectors = <MarketplaceSectorCategory>{};
        for (final item in items) {
          if (item.sector != MarketplaceSectorCategory.all) {
            presentSectors.add(item.sector);
          }
        }
        if (selectedSector != MarketplaceSectorCategory.all) {
          presentSectors.add(selectedSector);
        }

        final orderedSectors = [
          MarketplaceSectorCategory.buildingMaterials,
          MarketplaceSectorCategory.carsMaintenance,
          MarketplaceSectorCategory.realEstate,
          MarketplaceSectorCategory.servicesEngineering,
          MarketplaceSectorCategory.homeAppliances,
          MarketplaceSectorCategory.fashionAccessories,
        ].where(presentSectors.contains).toList();

        final showCategoryChips =
            lockedSector == null && orderedSectors.isNotEmpty;

        final filtered = items.where((e) {
          if (selectedSector != MarketplaceSectorCategory.all &&
              e.sector != selectedSector) {
            return false;
          }
          if (query.isNotEmpty) {
            return e.title.toLowerCase().contains(query) ||
                e.sellerName.toLowerCase().contains(query) ||
                e.listingId.toLowerCase().contains(query) ||
                e.id.toLowerCase().contains(query);
          }
          return true;
        }).toList();

        final isFiltered =
            query.isNotEmpty ||
            (lockedSector == null &&
                selectedSector != MarketplaceSectorCategory.all);
        final summary = lockedSector == null
            ? ref.watch(cartSummaryProvider)
            : CartSummary.fromItems(filtered);

        return Column(
          children: [
            if (showCategoryChips) ...[
              const SizedBox(height: 4),
              ActivityFilterBar<MarketplaceSectorCategory>(
                options: [
                  ActivityFilterOption(
                    value: MarketplaceSectorCategory.all,
                    label: ActivityHubL10n.compactSectorLabel(
                      context,
                      MarketplaceSectorCategory.all,
                    ),
                  ),
                  ...orderedSectors.map(
                    (s) => ActivityFilterOption(
                      value: s,
                      label: ActivityHubL10n.compactSectorLabel(context, s),
                    ),
                  ),
                ],
                selectedValue: selectedSector,
                onSelected: (sector) => ref
                    .read(activityHubControllerProvider.notifier)
                    .setCartSector(sector),
              ),
            ],
            Expanded(
              child: filtered.isEmpty
                  ? RefreshIndicator(
                      onRefresh: () => ref
                          .read(cartProvider.notifier)
                          .loadCart(refresh: true),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          const SizedBox(height: 36),
                          CartEmptyState(
                            isFiltered: isFiltered && items.isNotEmpty,
                            onResetFilters: () => ref
                                .read(activityHubControllerProvider.notifier)
                                .resetFilters(),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () => ref
                          .read(cartProvider.notifier)
                          .loadCart(refresh: true),
                      child: ListView.separated(
                        padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 16),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          return CartItemCard(
                            item: item,
                            isMutating: cartState.isMutating,
                            onTap: () =>
                                context.push('/listings/${item.listingId}'),
                            onIncrement: () => ref
                                .read(cartProvider.notifier)
                                .updateQuantity(item.id, item.quantity + 1),
                            onDecrement: () => ref
                                .read(cartProvider.notifier)
                                .updateQuantity(item.id, item.quantity - 1),
                            onRemove: () => _confirmRemove(context, ref, item),
                            onSaveForLater: () =>
                                _saveForLater(context, ref, item),
                            onChatTap: () =>
                                context.push(RouteNames.conversations),
                          );
                        },
                      ),
                    ),
            ),
            if (filtered.isNotEmpty)
              CartPriceSummary(
                summary: summary,
                onCheckoutPressed: () async {
                  if (!AuthActionGuard.requireAuth(context, ref)) return;
                  final firstItem = filtered.first;
                  try {
                    final listing = await ref.read(
                      listingDetailsFamily(firstItem.listingId).future,
                    );
                    if (!context.mounted) return;
                    final sellerAccountId = listing.accountId;
                    if (sellerAccountId == null || sellerAccountId.isEmpty) {
                      context.push('/listings/${firstItem.listingId}');
                      return;
                    }
                    final createdOrder =
                        await showModalBottomSheet<OrderEntity>(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (_) => CheckoutSheet(
                            sellerAccountId: sellerAccountId,
                            sellerDisplayName: firstItem.sellerName,
                          ),
                        );
                    if (createdOrder != null && context.mounted) {
                      ref.read(cartProvider.notifier).loadCart(refresh: true);
                    }
                  } catch (_) {
                    if (context.mounted) {
                      context.push('/listings/${firstItem.listingId}');
                    }
                  }
                },
              ),
          ],
        );
      },
    );
  }
}

class _SellerIncomingOrdersView extends ConsumerStatefulWidget {
  const _SellerIncomingOrdersView();

  @override
  ConsumerState<_SellerIncomingOrdersView> createState() =>
      _SellerIncomingOrdersViewState();
}

class _SellerIncomingOrdersViewState
    extends ConsumerState<_SellerIncomingOrdersView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final isAuth = ref.read(sessionProvider).isAuthenticated;
      if (!isAuth) return;
      final current = ref.read(sellerOrdersNotifierProvider);
      if (current.isLoading && !current.hasValue) {
        ref.read(sellerOrdersNotifierProvider.notifier).load();
      }
    });
  }

  bool _matchesStatus(OrderEntity order, ActivityStatusFilter filter) {
    final s = order.status.toUpperCase();
    switch (filter) {
      case ActivityStatusFilter.all:
        return true;
      case ActivityStatusFilter.active:
        return s == 'PENDING' ||
            s == 'PENDING_PAYMENT' ||
            s == 'CONFIRMED' ||
            s == 'PROCESSING' ||
            s == 'SHIPPED';
      case ActivityStatusFilter.completed:
        return s == 'DELIVERED' || s == 'COMPLETED';
      case ActivityStatusFilter.cancelled:
        return s == 'CANCELLED' || s == 'CANCELED' || s == 'REJECTED';
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = ActivityHubL10n.isArabic(context);
    final isAuthenticated = ref.watch(
      sessionProvider.select((s) => s.isAuthenticated),
    );
    if (!isAuthenticated) {
      return ActivityEmptyWidget(
        title: ar ? 'لا توجد طلبات واردة حالياً' : 'No incoming orders yet',
        message: ar
            ? 'ستظهر هنا طلبات العملاء الجديدة لإدارتها.'
            : 'New customer orders will appear here for management.',
        icon: Icons.receipt_long_outlined,
      );
    }
    final ordersAsync = ref.watch(sellerOrdersNotifierProvider);
    final query = ref
        .watch(activityHubControllerProvider.select((s) => s.searchQuery))
        .trim()
        .toLowerCase();
    final statusFilter = ref.watch(
      activityHubControllerProvider.select((s) => s.statusFilter),
    );
    final hPad = context.horizontalScreenPadding;

    return ordersAsync.when(
      loading: () => const ActivityLoadingWidget(),
      error: (err, _) => ActivityErrorWidget(
        error: err,
        onRetry: () => ref.read(sellerOrdersNotifierProvider.notifier).load(),
      ),
      data: (orders) {
        final filtered = orders.where((o) {
          if (!_matchesStatus(o, statusFilter)) return false;
          if (query.isNotEmpty) {
            final matchesNum = o.orderNumber.toLowerCase().contains(query);
            final matchesItem = o.items.any(
              (it) => it.titleSnapshot.toLowerCase().contains(query),
            );
            return matchesNum || matchesItem;
          }
          return true;
        }).toList();

        if (filtered.isEmpty) {
          final isFiltered =
              query.isNotEmpty || statusFilter != ActivityStatusFilter.all;
          return RefreshIndicator(
            onRefresh: () =>
                ref.read(sellerOrdersNotifierProvider.notifier).load(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 36),
                ActivityEmptyWidget(
                  title: isFiltered
                      ? ActivityHubL10n.noMatchingResultsTitle(context)
                      : (ar
                            ? 'لا توجد طلبات واردة حالياً'
                            : 'No incoming orders yet'),
                  message: isFiltered
                      ? ActivityHubL10n.noMatchingResultsMessage(context)
                      : (ar
                            ? 'ستظهر هنا طلبات العملاء الجديدة لإدارتها.'
                            : 'New customer orders will appear here for management.'),
                  icon: isFiltered
                      ? Icons.search_off_rounded
                      : Icons.receipt_long_outlined,
                  actionLabel: isFiltered
                      ? ActivityHubL10n.resetFiltersLabel(context)
                      : null,
                  onActionTap: isFiltered
                      ? () => ref
                            .read(activityHubControllerProvider.notifier)
                            .resetFilters()
                      : null,
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () =>
              ref.read(sellerOrdersNotifierProvider.notifier).load(),
          child: ListView.separated(
            padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 20),
            itemCount: filtered.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final order = filtered[index];
              final statusUpper = order.status.toUpperCase();
              final statusColor =
                  (statusUpper == 'DELIVERED' ||
                      statusUpper == 'COMPLETED' ||
                      statusUpper == 'CONFIRMED')
                  ? ActivityHubTheme.successOf(context)
                  : (statusUpper == 'CANCELLED' || statusUpper == 'REJECTED')
                  ? ActivityHubTheme.errorOf(context)
                  : ActivityHubTheme.pendingOf(context);
              final firstTitle = order.items.isNotEmpty
                  ? order.items.first.titleSnapshot
                  : '#${order.orderNumber}';

              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: ActivityHubTheme.cardSurfaceOf(context),
                  borderRadius: BorderRadius.circular(
                    ActivityHubTheme.cardRadius,
                  ),
                  border: Border.all(color: ActivityHubTheme.borderOf(context)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '#${order.orderNumber}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: ActivityHubTheme.textSecondaryOf(context),
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: ActivityHubTheme.statusTintOf(
                              context,
                              statusColor,
                            ),
                            borderRadius: BorderRadius.circular(
                              ActivityHubTheme.pillRadius,
                            ),
                          ),
                          child: Text(
                            order.status,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: statusColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      firstTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: ActivityHubTheme.textPrimaryOf(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${order.items.length} ${ar ? 'منتج' : 'items'} • ${order.totalAmount} ${order.currency}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: ActivityHubTheme.textPrimaryOf(context),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        if (statusUpper == 'PENDING')
                          ActivityActionButton(
                            label: ar ? 'تأكيد الطلب' : 'Confirm',
                            onPressed: () => ref
                                .read(sellerOrdersNotifierProvider.notifier)
                                .transition(order.id, 'CONFIRMED'),
                          ),
                        if (statusUpper == 'CONFIRMED')
                          ActivityActionButton(
                            label: ar ? 'تم الشحن' : 'Mark Shipped',
                            onPressed: () => ref
                                .read(sellerOrdersNotifierProvider.notifier)
                                .transition(order.id, 'SHIPPED'),
                          ),
                        const Spacer(),
                        ActivityActionButton(
                          label: ActivityHubL10n.chatActionLabel(context),
                          icon: Icons.chat_bubble_outline_rounded,
                          isOutlined: true,
                          onPressed: () =>
                              context.push(RouteNames.conversations),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}
