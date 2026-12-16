import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/app/app_localization.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_navigation_shell.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/activity_hub/application/providers/activity_hub_provider.dart';
import 'package:market_space/features/activity_hub/application/providers/bookings_provider.dart';
import 'package:market_space/features/activity_hub/application/providers/cart_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/activity_hub_tab.dart';
import 'package:market_space/features/activity_hub/domain/entities/booking_entity.dart';
import 'package:market_space/features/activity_hub/presentation/theme/activity_hub_theme.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/activity_hub_header.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/activity_hub_tab_bar.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/activity_search_bar.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/bookings/bookings_tab_view.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/cart/cart_tab_view.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/favorites/favorites_tab_view.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/negotiations/negotiations_tab_view.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/rfq/rfq_tab_view.dart';

class ActivityHubPage extends ConsumerStatefulWidget {
  final ActivityHubTab initialTab;
  final String? initialCategorySlug;
  final bool isFavoritesOnly;

  const ActivityHubPage({
    super.key,
    this.initialTab = ActivityHubTab.cart,
    this.initialCategorySlug,
    this.isFavoritesOnly = false,
  });

  @override
  ConsumerState<ActivityHubPage> createState() => _ActivityHubPageState();
}

class _ActivityHubPageState extends ConsumerState<ActivityHubPage> {
  late final TextEditingController _searchController;

  void _applyInitialContext() {
    if (widget.isFavoritesOnly) return;
    ref
        .read(activityHubControllerProvider.notifier)
        .selectTab(widget.initialTab);
    final slug = widget.initialCategorySlug;
    if (widget.initialTab == ActivityHubTab.bookings &&
        slug != null &&
        slug.isNotEmpty) {
      ref
          .read(bookingsProvider.notifier)
          .setCategoryFilter(BookingCategory.fromBackend(slug));
    }
  }

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _applyInitialContext();
    });
  }

  @override
  void didUpdateWidget(covariant ActivityHubPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab ||
        oldWidget.initialCategorySlug != widget.initialCategorySlug) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _applyInitialContext();
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmClearCart() async {
    final l10n = AppLocalization.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.cartClearConfirmTitle),
        content: Text(l10n.cartClearConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.cartClearAction),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(cartProvider.notifier).clearCart();
    }
  }

  Future<void> _openStatusFilterSheet() async {
    final current = ref.read(activityHubControllerProvider).statusFilter;
    final selected = await ActivitySearchBar.showStatusFilterSheet(
      context,
      current: current,
    );
    if (selected != null && mounted) {
      ref
          .read(activityHubControllerProvider.notifier)
          .setStatusFilter(selected);
    }
  }

  void _selectHubTab(ActivityHubTab tab) {
    ref.read(activityHubControllerProvider.notifier).selectTab(tab);
    if (!DealOneNavigationShellScope.isInsideShell(context)) return;
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    final target = tab == ActivityHubTab.favorites
        ? RouteNames.favorites
        : RouteNames.activityHubFor(tab: tab.name);
    final currentUri = router.routerDelegate.currentConfiguration.uri
        .toString();
    if (currentUri != target) {
      router.go(target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hubState = ref.watch(activityHubControllerProvider);
    final canSell = ref.watch(canAccessSellerActivityProvider);
    final effectiveRole = ref.watch(effectiveActivityRoleProvider);
    final summary = ref.watch(activityHubSummaryProvider);
    final effectiveTab = widget.isFavoritesOnly
        ? ActivityHubTab.favorites
        : hubState.selectedTab;

    // Sync controller text if filters were reset externally.
    if (_searchController.text != hubState.searchQuery &&
        hubState.searchQuery.isEmpty) {
      _searchController.clear();
    }

    final supportsStatusFilter =
        !widget.isFavoritesOnly &&
        (effectiveTab != ActivityHubTab.cart ||
            effectiveRole == ActivityHubRoleMode.seller);

    return Scaffold(
      backgroundColor: ActivityHubTheme.backgroundOf(context),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ActivityHubHeader(
              isFavoritesOnly: widget.isFavoritesOnly,
              showRoleSwitch: !widget.isFavoritesOnly && canSell,
              roleMode: effectiveRole,
              onRoleModeChanged: (mode) => ref
                  .read(activityHubControllerProvider.notifier)
                  .setRoleMode(mode),
              showClearCart:
                  !widget.isFavoritesOnly &&
                  effectiveRole == ActivityHubRoleMode.buyer &&
                  effectiveTab == ActivityHubTab.cart &&
                  summary.cartCount > 0,
              onClearCartTap: _confirmClearCart,
            ),
            if (!widget.isFavoritesOnly)
              ActivityHubTabBar(
                selectedTab: effectiveTab,
                roleMode: effectiveRole,
                onTabSelected: _selectHubTab,
                badgeCounts: {
                  ActivityHubTab.cart: summary.cartCount,
                  ActivityHubTab.rfq: summary.rfqCount,
                  ActivityHubTab.bookings: summary.bookingsCount,
                  ActivityHubTab.purchaseRequests: summary.negotiationsCount,
                },
              ),
            ActivitySearchBar(
              controller: _searchController,
              showFilterButton: supportsStatusFilter,
              statusFilter: hubState.statusFilter,
              onFilterTap: _openStatusFilterSheet,
              onChanged: (value) {
                setState(() {});
                ref
                    .read(activityHubControllerProvider.notifier)
                    .setSearchQuery(value);
              },
              onClear: () {
                _searchController.clear();
                setState(() {});
                ref.read(activityHubControllerProvider.notifier).clearSearch();
              },
            ),
            Expanded(
              child: widget.isFavoritesOnly
                  ? const FavoritesTabView(
                      key: PageStorageKey('shell_favorites_tab_view'),
                    )
                  : IndexedStack(
                      index: effectiveTab.index,
                      children: const [
                        CartTabView(key: PageStorageKey('activity_cart_tab')),
                        BookingsTabView(
                          key: PageStorageKey('activity_bookings_tab'),
                        ),
                        RfqTabView(key: PageStorageKey('activity_rfq_tab')),
                        FavoritesTabView(
                          key: PageStorageKey('activity_favorites_tab'),
                        ),
                        NegotiationsTabView(
                          key: PageStorageKey('activity_negotiations_tab'),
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
