import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/activity_hub/application/providers/bookings_provider.dart';
import 'package:market_space/features/activity_hub/application/providers/rfq_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/booking_entity.dart';
import 'package:market_space/features/activity_hub/domain/entities/rfq_entity.dart';
import 'package:market_space/shared/widgets/app_loading_indicator.dart';

/// Dedicated "طلباتي ومعايناتي" (My Requests & Inspections) page.
/// Displays ONLY the authenticated customer's own inspection appointments
/// (`GET /bookings`) and quotation requests (`GET /rfqs`), never seller listings.
class MyRequestsPage extends ConsumerStatefulWidget {
  final int initialTabIndex;

  const MyRequestsPage({super.key, this.initialTabIndex = 0});

  @override
  ConsumerState<MyRequestsPage> createState() => _MyRequestsPageState();
}

/// Alias entry point focused directly on Inspection Appointments tab.
class InspectionAppointmentsPage extends StatelessWidget {
  const InspectionAppointmentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const MyRequestsPage(initialTabIndex: 0);
  }
}

class _MyRequestsPageState extends ConsumerState<MyRequestsPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  BookingStatus? _statusFilter;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 1),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(bookingsProvider.notifier).loadBookings(refresh: true);
      ref.read(rfqProvider.notifier).loadRfqs(refresh: true);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _cancelBooking(BookingEntity booking) async {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isArabic ? 'إلغاء الموعد' : 'Cancel Appointment',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Text(
          isArabic
              ? 'هل أنت متأكد من إلغاء هذا الموعد؟'
              : 'Are you sure you want to cancel this appointment?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(isArabic ? 'تراجع' : 'Keep'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: DealOneTokens.dangerRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(isArabic ? 'إلغاء الموعد' : 'Cancel'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref.read(bookingsProvider.notifier).cancelBooking(booking.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تم إلغاء الموعد بنجاح'
                : 'Appointment cancelled successfully',
          ),
        ),
      );
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ErrorPresenter.present(err, isArabic: isArabic).message,
          ),
          backgroundColor: DealOneTokens.dangerRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hPad = context.horizontalScreenPadding;

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      body: SafeArea(
        child: Column(
          children: [
            DealOneSubPageHeader(
              title: isArabic
                  ? 'طلباتي ومعايناتي'
                  : 'My Requests & Inspections',
              showBackButton: true,
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: hPad),
              child: Container(
                decoration: BoxDecoration(
                  color: DealOneTokens.cardSurfaceOf(context),
                  borderRadius: AppRadii.lg,
                  border: Border.all(
                    color: DealOneTokens.cardBorderOf(context),
                  ),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  indicator: const BoxDecoration(
                    color: DealOneTokens.navy,
                    borderRadius: AppRadii.md,
                  ),
                  labelColor: Colors.white,
                  unselectedLabelColor: DealOneTokens.textSecondaryOf(context),
                  labelStyle: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                  ),
                  tabs: [
                    Tab(
                      text: isArabic
                          ? 'المعاينات والمواعيد'
                          : 'Inspections & Viewings',
                    ),
                    Tab(
                      text: isArabic ? 'طلبات الأسعار (RFQ)' : 'Quote Requests',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildBookingsTab(context, isArabic, hPad),
                  _buildRfqsTab(context, isArabic, hPad),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookingsTab(BuildContext context, bool isArabic, double hPad) {
    final bookingsState = ref.watch(bookingsProvider);
    final statuses = <BookingStatus?>[
      null,
      BookingStatus.pending,
      BookingStatus.confirmed,
      BookingStatus.completed,
      BookingStatus.rejected,
      BookingStatus.cancelled,
    ];

    String statusLabel(BookingStatus? st) {
      if (st == null) return isArabic ? 'الكل' : 'All';
      return switch (st) {
        BookingStatus.pending => isArabic ? 'قيد الانتظار' : 'Pending',
        BookingStatus.confirmed => isArabic ? 'مقبول' : 'Accepted',
        BookingStatus.rejected => isArabic ? 'مرفوض' : 'Rejected',
        BookingStatus.cancelled => isArabic ? 'ملغي' : 'Cancelled',
        BookingStatus.completed => isArabic ? 'مكتمل' : 'Completed',
        BookingStatus.unknown => isArabic ? 'غير محدد' : 'Unknown',
      };
    }

    return Column(
      children: [
        SizedBox(
          height: 42,
          child: ListView.separated(
            padding: EdgeInsets.symmetric(horizontal: hPad),
            scrollDirection: Axis.horizontal,
            itemCount: statuses.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, idx) {
              final st = statuses[idx];
              final selected = _statusFilter == st;
              return FilterChip(
                selected: selected,
                onSelected: (_) => setState(() => _statusFilter = st),
                label: Text(statusLabel(st)),
                selectedColor: DealOneTokens.navy,
                labelStyle: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? Colors.white
                      : DealOneTokens.textPrimaryOf(context),
                ),
                side: BorderSide(color: DealOneTokens.cardBorderOf(context)),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Expanded(
          child: bookingsState.items.when(
            loading: () => const Center(child: DealOneDotLoader()),
            error: (err, _) => DealOneErrorStateView(
              error: err,
              onRetry: () => ref
                  .read(bookingsProvider.notifier)
                  .loadBookings(refresh: true),
            ),
            data: (allItems) {
              final filtered = _statusFilter == null
                  ? allItems
                  : allItems.where((b) => b.status == _statusFilter).toList();

              if (filtered.isEmpty) {
                return DealOneEmptyStateView(
                  icon: Icons.event_busy_outlined,
                  title: isArabic
                      ? 'لا توجد معاينات أو مواعيد'
                      : 'No inspections or appointments',
                  description: isArabic
                      ? 'عند حجز معاينة لعقار أو سيارة أو خدمة، ستظهر هنا مع حالتها وتفاصيلها.'
                      : 'When you schedule an inspection or appointment, it will appear here.',
                );
              }

              return RefreshIndicator(
                color: DealOneTokens.navy,
                onRefresh: () => ref
                    .read(bookingsProvider.notifier)
                    .loadBookings(refresh: true),
                child: ListView.separated(
                  padding: EdgeInsets.fromLTRB(
                    hPad,
                    AppSpacing.xs,
                    hPad,
                    AppSpacing.xxxl,
                  ),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.md),
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    return _BookingRequestCard(
                      booking: item,
                      isArabic: isArabic,
                      statusLabel: statusLabel(item.status),
                      onOpenListing: item.listingId != null
                          ? () => context.push('/listings/${item.listingId}')
                          : null,
                      onChat: () => context.push(RouteNames.conversations),
                      onCancel: (item.status == BookingStatus.pending ||
                              item.status == BookingStatus.confirmed)
                          ? () => _cancelBooking(item)
                          : null,
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildRfqsTab(BuildContext context, bool isArabic, double hPad) {
    final rfqState = ref.watch(rfqProvider);

    return rfqState.items.when(
      loading: () => const Center(child: DealOneDotLoader()),
      error: (err, _) => DealOneErrorStateView(
        error: err,
        onRetry: () => ref.read(rfqProvider.notifier).loadRfqs(refresh: true),
      ),
      data: (items) {
        if (items.isEmpty) {
          return DealOneEmptyStateView(
            icon: Icons.request_quote_outlined,
            title: isArabic ? 'لا توجد طلبات أسعار' : 'No Quote Requests',
            description: isArabic
                ? 'طلبات عروض الأسعار الخاصة بك لمواد البناء والخدمات ستظهر هنا.'
                : 'Your building materials and service quote requests will appear here.',
          );
        }

        return RefreshIndicator(
          color: DealOneTokens.navy,
          onRefresh: () =>
              ref.read(rfqProvider.notifier).loadRfqs(refresh: true),
          child: ListView.separated(
            padding: EdgeInsets.fromLTRB(
              hPad,
              AppSpacing.xs,
              hPad,
              AppSpacing.xxxl,
            ),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, index) => _RfqSummaryCard(
              rfq: items[index],
              isArabic: isArabic,
            ),
          ),
        );
      },
    );
  }
}

class _BookingRequestCard extends StatelessWidget {
  final BookingEntity booking;
  final bool isArabic;
  final String statusLabel;
  final VoidCallback? onOpenListing;
  final VoidCallback onChat;
  final VoidCallback? onCancel;

  const _BookingRequestCard({
    required this.booking,
    required this.isArabic,
    required this.statusLabel,
    this.onOpenListing,
    required this.onChat,
    this.onCancel,
  });

  Color _statusColor(BuildContext context) {
    return switch (booking.status) {
      BookingStatus.confirmed || BookingStatus.completed =>
        AppColors.successOf(context),
      BookingStatus.rejected || BookingStatus.cancelled =>
        DealOneTokens.dangerRed,
      _ => AppColors.warningOf(context),
    };
  }

  @override
  Widget build(BuildContext context) {
    final badgeColor = _statusColor(context);
    final dateStr = booking.bookingDate != null
        ? '${booking.bookingDate!.year}-${booking.bookingDate!.month.toString().padLeft(2, '0')}-${booking.bookingDate!.day.toString().padLeft(2, '0')}'
        : null;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: DealOneTokens.cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  booking.title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: DealOneTokens.textPrimaryOf(context),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.14),
                  borderRadius: AppRadii.full,
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: badgeColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.storefront_outlined,
                size: 16,
                color: DealOneTokens.textSecondaryOf(context),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  booking.providerName,
                  style: TextStyle(
                    fontSize: 13,
                    color: DealOneTokens.textSecondaryOf(context),
                  ),
                ),
              ),
            ],
          ),
          if (dateStr != null) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 15,
                  color: DealOneTokens.textSecondaryOf(context),
                ),
                const SizedBox(width: 6),
                Text(
                  booking.bookingTime != null
                      ? '$dateStr • ${booking.bookingTime}'
                      : dateStr,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: DealOneTokens.textSecondaryOf(context),
                  ),
                ),
              ],
            ),
          ],
          if (booking.address.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 15,
                  color: DealOneTokens.textSecondaryOf(context),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    booking.address,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: DealOneTokens.textSecondaryOf(context),
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (onOpenListing != null)
                OutlinedButton.icon(
                  onPressed: onOpenListing,
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: Text(isArabic ? 'الإعلان' : 'Listing'),
                ),
              OutlinedButton.icon(
                onPressed: onChat,
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                label: Text(isArabic ? 'المحادثة' : 'Chat'),
              ),
              if (onCancel != null)
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: DealOneTokens.dangerRed,
                  ),
                  onPressed: onCancel,
                  icon: const Icon(Icons.cancel_outlined, size: 16),
                  label: Text(isArabic ? 'إلغاء' : 'Cancel'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RfqSummaryCard extends StatelessWidget {
  final RfqRequestEntity rfq;
  final bool isArabic;

  const _RfqSummaryCard({required this.rfq, required this.isArabic});

  @override
  Widget build(BuildContext context) {
    final dateStr =
        '${rfq.submittedAt.year}-${rfq.submittedAt.month.toString().padLeft(2, '0')}-${rfq.submittedAt.day.toString().padLeft(2, '0')}';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: DealOneTokens.cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  rfq.title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: DealOneTokens.textPrimaryOf(context),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: DealOneTokens.navy.withValues(alpha: 0.14),
                  borderRadius: AppRadii.full,
                ),
                child: Text(
                  rfq.rawStatus,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: DealOneTokens.navy,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${isArabic ? 'تاريخ الطلب:' : 'Requested:'} $dateStr • ${rfq.quotationsCount} ${isArabic ? 'عرض سعر' : 'quotes'}',
            style: TextStyle(
              fontSize: 12.5,
              color: DealOneTokens.textSecondaryOf(context),
            ),
          ),
          if (rfq.deliveryLocation.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              rfq.deliveryLocation,
              style: TextStyle(
                fontSize: 12.5,
                color: DealOneTokens.textSecondaryOf(context),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
