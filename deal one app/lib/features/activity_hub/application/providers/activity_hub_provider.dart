import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/activity_hub/application/providers/bookings_provider.dart';
import 'package:market_space/features/activity_hub/application/providers/cart_provider.dart';
import 'package:market_space/features/activity_hub/application/providers/rfq_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/activity_hub_tab.dart';
import 'package:market_space/features/favorites/presentation/providers/favorites_providers.dart';
import 'package:market_space/features/orders/application/providers/orders_providers.dart';
import 'package:market_space/features/purchase_requests/application/providers/purchase_requests_providers.dart';

/// Whether the current user has verified seller permissions or a seller account
/// that allows switching the Activity Hub into Seller mode.
final canAccessSellerActivityProvider = Provider<bool>((ref) {
  final capabilities = ref.watch(accountCapabilitiesProvider);
  if (!capabilities.isAuthenticated || capabilities.isLoading) {
    return false;
  }
  return capabilities.hasVerifiedListingManagementRole ||
      capabilities.canRespondAsProvider;
});

class ActivityHubUiState {
  final ActivityHubTab selectedTab;
  final ActivityHubRoleMode roleMode;
  final String searchQuery;
  final ActivityStatusFilter statusFilter;
  final MarketplaceSectorCategory selectedCartSector;

  const ActivityHubUiState({
    this.selectedTab = ActivityHubTab.cart,
    this.roleMode = ActivityHubRoleMode.buyer,
    this.searchQuery = '',
    this.statusFilter = ActivityStatusFilter.all,
    this.selectedCartSector = MarketplaceSectorCategory.all,
  });

  bool get hasActiveFilters =>
      searchQuery.trim().isNotEmpty ||
      statusFilter != ActivityStatusFilter.all ||
      selectedCartSector != MarketplaceSectorCategory.all;

  ActivityHubUiState copyWith({
    ActivityHubTab? selectedTab,
    ActivityHubRoleMode? roleMode,
    String? searchQuery,
    ActivityStatusFilter? statusFilter,
    MarketplaceSectorCategory? selectedCartSector,
  }) {
    return ActivityHubUiState(
      selectedTab: selectedTab ?? this.selectedTab,
      roleMode: roleMode ?? this.roleMode,
      searchQuery: searchQuery ?? this.searchQuery,
      statusFilter: statusFilter ?? this.statusFilter,
      selectedCartSector: selectedCartSector ?? this.selectedCartSector,
    );
  }
}

class ActivityHubController extends StateNotifier<ActivityHubUiState> {
  ActivityHubController([ActivityHubTab initialTab = ActivityHubTab.cart])
    : super(ActivityHubUiState(selectedTab: initialTab));

  void selectTab(ActivityHubTab tab) {
    if (state.selectedTab == tab) return;
    state = state.copyWith(selectedTab: tab);
  }

  void setRoleMode(ActivityHubRoleMode mode) {
    if (state.roleMode == mode) return;
    state = state.copyWith(
      roleMode: mode,
      statusFilter: ActivityStatusFilter.all,
    );
  }

  void setSearchQuery(String query) {
    if (state.searchQuery == query) return;
    state = state.copyWith(searchQuery: query);
  }

  void clearSearch() {
    if (state.searchQuery.isEmpty) return;
    state = state.copyWith(searchQuery: '');
  }

  void setStatusFilter(ActivityStatusFilter filter) {
    if (state.statusFilter == filter) return;
    state = state.copyWith(statusFilter: filter);
  }

  void setCartSector(MarketplaceSectorCategory sector) {
    if (state.selectedCartSector == sector) return;
    state = state.copyWith(selectedCartSector: sector);
  }

  void resetFilters() {
    state = state.copyWith(
      searchQuery: '',
      statusFilter: ActivityStatusFilter.all,
      selectedCartSector: MarketplaceSectorCategory.all,
    );
  }
}

final activityHubControllerProvider =
    StateNotifierProvider<ActivityHubController, ActivityHubUiState>((ref) {
      return ActivityHubController();
    });

/// Effective role mode taking seller permissions into account.
/// Always resolves to [ActivityHubRoleMode.buyer] when seller access is unavailable.
final effectiveActivityRoleProvider = Provider<ActivityHubRoleMode>((ref) {
  final canSell = ref.watch(canAccessSellerActivityProvider);
  if (!canSell) return ActivityHubRoleMode.buyer;
  return ref.watch(activityHubControllerProvider.select((s) => s.roleMode));
});

class ActivityHubSummaryCounts {
  final int cartCount;
  final int bookingsCount;
  final int rfqCount;
  final int negotiationsCount;
  final int favoritesCount;

  const ActivityHubSummaryCounts({
    this.cartCount = 0,
    this.bookingsCount = 0,
    this.rfqCount = 0,
    this.negotiationsCount = 0,
    this.favoritesCount = 0,
  });
}

final activityHubSummaryProvider = Provider<ActivityHubSummaryCounts>((ref) {
  final effectiveRole = ref.watch(effectiveActivityRoleProvider);
  final favoritesCount = ref.watch(favoritesProvider).valueOrNull?.length ?? 0;

  if (effectiveRole == ActivityHubRoleMode.seller) {
    final isAuthenticated = ref.watch(
      sessionProvider.select((s) => s.isAuthenticated),
    );
    final sellerOrdersCount = isAuthenticated
        ? (ref.watch(sellerOrdersNotifierProvider).valueOrNull?.length ?? 0)
        : 0;
    final bookingsCount =
        ref.watch(sellerBookingsProvider).items.valueOrNull?.length ?? 0;
    final rfqCount =
        ref.watch(sellerRfqProvider).items.valueOrNull?.length ?? 0;
    final negotiationsCount =
        ref.watch(sellerPurchaseRequestsProvider).valueOrNull?.length ?? 0;

    return ActivityHubSummaryCounts(
      cartCount: sellerOrdersCount,
      bookingsCount: bookingsCount,
      rfqCount: rfqCount,
      negotiationsCount: negotiationsCount,
      favoritesCount: favoritesCount,
    );
  }

  final cartCount = ref.watch(cartSummaryProvider).totalQuantity;
  final bookingsCount =
      ref.watch(bookingsProvider).items.valueOrNull?.length ?? 0;
  final rfqCount = ref.watch(rfqProvider).items.valueOrNull?.length ?? 0;
  final negotiationsCount =
      ref.watch(buyerPurchaseRequestsProvider).valueOrNull?.length ?? 0;

  return ActivityHubSummaryCounts(
    cartCount: cartCount,
    bookingsCount: bookingsCount,
    rfqCount: rfqCount,
    negotiationsCount: negotiationsCount,
    favoritesCount: favoritesCount,
  );
});
