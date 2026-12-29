import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/app/app_localization.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/activity_hub/application/providers/activity_hub_provider.dart';
import 'package:market_space/features/activity_hub/application/providers/bookings_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/activity_hub_tab.dart';
import 'package:market_space/features/activity_hub/domain/entities/booking_entity.dart';
import 'package:market_space/features/activity_hub/presentation/utils/activity_hub_l10n.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/activity_filter_bar.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/bookings/booking_card.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/bookings/booking_detail_page.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/bookings/booking_empty_state.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/shared/activity_backend_notice_banner.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/shared/activity_error_widget.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/shared/activity_loading_widget.dart';

class BookingsTabView extends ConsumerWidget {
  const BookingsTabView({super.key});

  bool _matchesStatus(BookingStatus status, ActivityStatusFilter filter) {
    switch (filter) {
      case ActivityStatusFilter.all:
        return true;
      case ActivityStatusFilter.active:
        return status == BookingStatus.pending ||
            status == BookingStatus.confirmed;
      case ActivityStatusFilter.completed:
        return status == BookingStatus.completed;
      case ActivityStatusFilter.cancelled:
        return status == BookingStatus.cancelled ||
            status == BookingStatus.rejected;
    }
  }

  Future<void> _confirmCancel(
    BuildContext context,
    WidgetRef ref,
    String bookingId,
    bool isSeller,
  ) async {
    final l10n = AppLocalization.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.bookingsCancelConfirmTitle),
        content: Text(l10n.bookingsCancelConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      if (isSeller) {
        await ref.read(sellerBookingsProvider.notifier).cancelBooking(bookingId);
      } else {
        await ref.read(bookingsProvider.notifier).cancelBooking(bookingId);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalization.of(context);
    final roleMode = ref.watch(effectiveActivityRoleProvider);
    final isSeller = roleMode == ActivityHubRoleMode.seller;
    final state = isSeller
        ? ref.watch(sellerBookingsProvider)
        : ref.watch(bookingsProvider);
    final query = ref
        .watch(activityHubControllerProvider.select((s) => s.searchQuery))
        .trim()
        .toLowerCase();
    final statusFilter = ref.watch(
      activityHubControllerProvider.select((s) => s.statusFilter),
    );
    final hPad = context.horizontalScreenPadding;

    void selectCategory(BookingCategory? cat) {
      if (isSeller) {
        ref.read(sellerBookingsProvider.notifier).setCategoryFilter(cat);
      } else {
        ref.read(bookingsProvider.notifier).setCategoryFilter(cat);
      }
    }

    Future<void> refresh() => isSeller
        ? ref.read(sellerBookingsProvider.notifier).loadBookings(refresh: true)
        : ref.read(bookingsProvider.notifier).loadBookings(refresh: true);

    return Column(
      children: [
        if (!state.isBackendSupported)
          Padding(
            padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 0),
            child: ActivityBackendNoticeBanner(
              message: l10n.activityBackendPendingNotice,
            ),
          ),
        Expanded(
          child: state.items.when(
            loading: () => const ActivityLoadingWidget(),
            error: (err, _) => ActivityErrorWidget(
              error: err,
              onRetry: () => isSeller
                  ? ref.read(sellerBookingsProvider.notifier).loadBookings()
                  : ref.read(bookingsProvider.notifier).loadBookings(),
            ),
            data: (bookings) {
              // Show only categories actually present in loaded bookings (or active filter).
              final presentCategories = <BookingCategory>{
                for (final b in bookings) b.category,
                if (state.selectedCategory != null) state.selectedCategory!,
              };
              final orderedCategories = BookingCategory.values
                  .where(presentCategories.contains)
                  .toList();

              final filtered = bookings.where((b) {
                if (state.selectedCategory != null &&
                    b.category != state.selectedCategory) {
                  return false;
                }
                if (!_matchesStatus(b.status, statusFilter)) {
                  return false;
                }
                if (query.isNotEmpty) {
                  return b.title.toLowerCase().contains(query) ||
                      b.providerName.toLowerCase().contains(query) ||
                      b.address.toLowerCase().contains(query) ||
                      (b.referenceCode?.toLowerCase().contains(query) ??
                          false) ||
                      b.id.toLowerCase().contains(query);
                }
                return true;
              }).toList();

              final isFiltered =
                  query.isNotEmpty ||
                  statusFilter != ActivityStatusFilter.all ||
                  state.selectedCategory != null;

              return Column(
                children: [
                  if (orderedCategories.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    ActivityFilterBar<BookingCategory?>(
                      options: [
                        ActivityFilterOption(
                          value: null,
                          label: l10n.activityFilterAll,
                        ),
                        ...orderedCategories.map(
                          (cat) => ActivityFilterOption(
                            value: cat,
                            label: ActivityHubL10n.bookingCategoryLabel(
                              context,
                              cat,
                            ),
                          ),
                        ),
                      ],
                      selectedValue: state.selectedCategory,
                      onSelected: selectCategory,
                    ),
                  ],
                  Expanded(
                    child: filtered.isEmpty
                        ? RefreshIndicator(
                            onRefresh: refresh,
                            child: ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: [
                                const SizedBox(height: 36),
                                BookingEmptyState(
                                  isSellerMode: isSeller,
                                  isFiltered: isFiltered && bookings.isNotEmpty,
                                  onResetFilters: () {
                                    selectCategory(null);
                                    ref
                                        .read(
                                          activityHubControllerProvider
                                              .notifier,
                                        )
                                        .resetFilters();
                                  },
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: refresh,
                            child: ListView.separated(
                              padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 20),
                              itemCount: filtered.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final booking = filtered[index];
                                return GestureDetector(
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (detailCtx) => BookingDetailPage(
                                        booking: booking,
                                        onContactTap: booking.canContactProvider
                                            ? () {
                                                Navigator.of(detailCtx).pop();
                                                context.go(
                                                  RouteNames.conversations,
                                                );
                                              }
                                            : null,
                                        onCancelTap: booking.canCancel
                                            ? () => _confirmCancel(
                                                context,
                                                ref,
                                                booking.id,
                                                isSeller,
                                              )
                                            : null,
                                      ),
                                    ),
                                  ),
                                  child: BookingCard(
                                    booking: booking,
                                    onViewListingTap: booking.listingId != null
                                        ? () => context.push(
                                            '/listings/${booking.listingId}',
                                          )
                                        : null,
                                    onContactTap: booking.canContactProvider
                                        ? () => context.push(
                                            RouteNames.conversations,
                                          )
                                        : null,
                                    onCancelTap: booking.canCancel
                                        ? () => _confirmCancel(
                                            context,
                                            ref,
                                            booking.id,
                                            isSeller,
                                          )
                                        : null,
                                  ),
                                );
                              },
                            ),
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
