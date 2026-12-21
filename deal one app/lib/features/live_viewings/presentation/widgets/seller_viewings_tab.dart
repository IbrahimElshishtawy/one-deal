import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/navigation/config/deal_one_navigation_tokens.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/activity_hub/application/providers/bookings_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/booking_entity.dart';
import 'package:market_space/features/live_viewings/application/providers/live_viewings_providers.dart';
import 'package:market_space/features/live_viewings/domain/models/property_viewing_models.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_date_time_widget.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_empty_state_widget.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_error_widget.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_loading_widget.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_status_badge_widget.dart';

class SellerViewingsTab extends ConsumerStatefulWidget {
  const SellerViewingsTab({super.key});

  @override
  ConsumerState<SellerViewingsTab> createState() => _SellerViewingsTabState();
}

class _SellerViewingsTabState extends ConsumerState<SellerViewingsTab> {
  int _segmentIndex = 0; // 0 = Live Open-House Viewings, 1 = Individual Bookings

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(sellerViewingsControllerProvider.notifier).load();
      ref.read(sellerBookingsProvider.notifier).loadBookings();
    });
  }

  Future<void> _updateIndividualBookingStatus(
    BookingEntity booking,
    String nextStatus,
    bool isArabic,
  ) async {
    try {
      await ref
          .read(sellerBookingsProvider.notifier)
          .updateBookingStatus(booking.id, nextStatus);
      if (!mounted) return;
      final label = switch (nextStatus) {
        'confirmed' => isArabic ? 'تم قبول طلب المعاينة' : 'Booking accepted',
        'rejected' => isArabic ? 'تم رفض طلب المعاينة' : 'Booking rejected',
        'completed' => isArabic ? 'تم إتمام المعاينة' : 'Booking completed',
        _ => isArabic ? 'تم تحديث الحالة' : 'Status updated',
      };
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(label)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: DealOneTokens.dangerRed,
          content: Text(ErrorPresenter.present(e, isArabic: isArabic).message),
        ),
      );
    }
  }

  Future<void> _cancelViewing(
    PropertyViewingEntity viewing,
    bool isArabic,
  ) async {
    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isArabic ? 'إلغاء المعاينة' : 'Cancel Viewing'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isArabic
                  ? 'سيتم إشعار جميع الحاجزين بإلغاء "${viewing.title}".'
                  : 'All confirmed attendees will be notified of cancelling "${viewing.title}".',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              decoration: InputDecoration(
                labelText: isArabic ? 'سبب الإلغاء' : 'Reason',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(isArabic ? 'تراجع' : 'Keep'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: DealOneTokens.dangerRed,
              foregroundColor: Colors.white,
            ),
            child: Text(isArabic ? 'إلغاء المعاينة' : 'Cancel Viewing'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await ref.read(liveViewingsRepositoryProvider).cancelViewing(
              viewing.id,
              reason: reasonCtrl.text,
            );
        ref.read(sellerViewingsControllerProvider.notifier).load(refresh: true);
        ref.read(liveViewingsControllerProvider.notifier).refresh();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isArabic ? 'تم إلغاء المعاينة وإشعار الحاجزين' : 'Viewing cancelled',
            ),
          ),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: DealOneTokens.dangerRed,
            content: Text(ErrorPresenter.present(e, isArabic: isArabic).message),
          ),
        );
      }
    }
    reasonCtrl.dispose();
  }

  void _showAttendeesSheet(PropertyViewingEntity viewing, bool isArabic) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: DealOneTokens.cardSurfaceOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        builder: (ctx, scrollCtrl) {
          return Consumer(
            builder: (context, ref, _) {
              final async = ref.watch(viewingBookingsProvider(viewing.id));
              return Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: DealOneTokens.cardBorderOf(context),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            isArabic
                                ? 'الحاجزون (${viewing.bookedCount}/${viewing.capacity})'
                                : 'Attendees (${viewing.bookedCount}/${viewing.capacity})',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: async.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (e, _) => ViewingErrorWidget(
                        isArabic: isArabic,
                        message:
                            ErrorPresenter.present(e, isArabic: isArabic).message,
                        onRetry: () =>
                            ref.invalidate(viewingBookingsProvider(viewing.id)),
                      ),
                      data: (res) {
                        if (res.items.isEmpty) {
                          return ViewingEmptyStateWidget(
                            isArabic: isArabic,
                            title: isArabic
                                ? 'لا توجد حجوزات حتى الآن'
                                : 'No bookings yet',
                            subtitle: isArabic
                                ? 'سيظهر هنا المشترون المهتمون فور حجزهم.'
                                : 'Interested buyers will appear here once booked.',
                          );
                        }
                        return ListView.separated(
                          controller: scrollCtrl,
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                          itemCount: res.items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (_, idx) {
                            final b = res.items[idx];
                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: DealOneTokens.cardDecoration(context),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor:
                                        DealOneTokens.softTileBgOf(context),
                                    child: Text(
                                      b.buyerName.isNotEmpty
                                          ? b.buyerName[0].toUpperCase()
                                          : '?',
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          b.buyerName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        Text(
                                          b.status.label(isArabic: isArabic),
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: b.status ==
                                                    ViewingBookingStatus
                                                        .confirmed
                                                ? DealOneTokens.successGreen
                                                : DealOneTokens.dangerRed,
                                          ),
                                        ),
                                        if (b.notes != null &&
                                            b.notes!.isNotEmpty)
                                          Text(
                                            b.notes!,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: DealOneTokens
                                                  .textSecondaryOf(context),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  if (b.buyerPhone != null &&
                                      b.buyerPhone!.isNotEmpty)
                                    IconButton(
                                      tooltip: isArabic ? 'اتصال' : 'Call',
                                      icon: const Icon(
                                        Icons.call_outlined,
                                        color: DealOneTokens.navy,
                                      ),
                                      onPressed: () async {
                                        final uri = Uri(
                                          scheme: 'tel',
                                          path: b.buyerPhone,
                                        );
                                        if (await canLaunchUrl(uri)) {
                                          await launchUrl(uri);
                                        }
                                      },
                                    ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final state = ref.watch(sellerViewingsControllerProvider);
    final ctrl = ref.read(sellerViewingsControllerProvider.notifier);
    final bookingsState = ref.watch(sellerBookingsProvider);
    final bookingsCtrl = ref.read(sellerBookingsProvider.notifier);
    final bottomPad = DealOneBottomNavTokens.safeScrollBottomPadding(context);

    if (_segmentIndex == 1) {
      return RefreshIndicator(
        onRefresh: () => bookingsCtrl.loadBookings(refresh: true),
        child: ListView(
          padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPad),
          children: [
            _buildSegmentBar(isArabic),
            const SizedBox(height: 16),
            bookingsState.items.when(
              loading: () => const ViewingLoadingWidget(),
              error: (err, _) => ViewingErrorWidget(
                message: ErrorPresenter.present(err, isArabic: isArabic).message,
                isArabic: isArabic,
                onRetry: () => bookingsCtrl.loadBookings(refresh: true),
              ),
              data: (bookings) {
                if (bookings.isEmpty) {
                  return ViewingEmptyStateWidget(
                    isArabic: isArabic,
                    title: isArabic
                        ? 'لا توجد طلبات معاينة فردية'
                        : 'No individual booking requests',
                    subtitle: isArabic
                        ? 'ستظهر هنا طلبات المعاينة الفردية الواردة من المشترين'
                        : 'Individual viewing requests from buyers will appear here',
                  );
                }
                return Column(
                  children: bookings
                      .map((b) => _buildIndividualBookingCard(b, isArabic))
                      .toList(),
                );
              },
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ctrl.load(refresh: true),
      child: ListView(
        padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPad),
        children: [
          _buildSegmentBar(isArabic),
          const SizedBox(height: 14),
          // Header + Create CTA
          Row(
            children: [
              Expanded(
                child: Text(
                  isArabic ? 'إدارة المعاينات الحية' : 'Manage Live Viewings',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: DealOneTokens.textPrimaryOf(context),
                  ),
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => context.push(RouteNames.createLiveViewing),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(isArabic ? 'إضافة معاينة' : 'New Viewing'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: DealOneTokens.navy,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // KPI Row
          Row(
            children: [
              _kpiTile(
                context,
                label: isArabic ? 'الإجمالي' : 'Total',
                value: '${state.summary.totalViewings}',
              ),
              const SizedBox(width: 8),
              _kpiTile(
                context,
                label: isArabic ? 'القادمة' : 'Upcoming',
                value: '${state.summary.upcomingCount}',
              ),
              const SizedBox(width: 8),
              _kpiTile(
                context,
                label: isArabic ? 'الحجوزات' : 'Bookings',
                value: '${state.summary.totalConfirmedBookings}',
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (state.status == LiveViewingsLoadStatus.loading ||
              state.status == LiveViewingsLoadStatus.initial)
            const ViewingLoadingWidget(itemCount: 2)
          else if (state.status == LiveViewingsLoadStatus.error)
            ViewingErrorWidget(
              isArabic: isArabic,
              message: state.error != null
                  ? ErrorPresenter.present(state.error!, isArabic: isArabic)
                      .message
                  : (isArabic ? 'حدث خطأ' : 'Error'),
              onRetry: () => ctrl.load(refresh: true),
            )
          else if (state.items.isEmpty)
            ViewingEmptyStateWidget(
              isArabic: isArabic,
              title: isArabic ? 'لم تنشئ معاينات بعد' : 'No viewings yet',
              subtitle: isArabic
                  ? 'أنشئ أول معاينة حية لأحد عقاراتك المنشورة لاستقبال حجوزات المشترين.'
                  : 'Create your first live viewing for a published property.',
              actionLabel: isArabic ? 'إنشاء معاينة' : 'Create Viewing',
              onAction: () => context.push(RouteNames.createLiveViewing),
            )
          else
            ...state.items.map((v) {
              final canModify = v.status == PropertyViewingStatus.scheduled ||
                  v.status == PropertyViewingStatus.live;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: DealOneTokens.cardDecoration(context),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              v.title,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: DealOneTokens.textPrimaryOf(context),
                              ),
                            ),
                          ),
                          ViewingStatusBadgeWidget(
                            status: v.status,
                            isArabic: isArabic,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        v.property.title,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: DealOneTokens.primaryAccentOf(context),
                        ),
                      ),
                      const SizedBox(height: 8),
                      ViewingDateTimeWidget(
                        scheduledDate: v.scheduledDate,
                        startTime: v.startTime,
                        endTime: v.endTime,
                        compact: true,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isArabic
                            ? 'المهتمون الحاجزون: ${v.bookedCount} • المتاح: ${v.availableSlots} من ${v.capacity}'
                            : 'Booked: ${v.bookedCount} • Available: ${v.availableSlots}/${v.capacity}',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: DealOneTokens.textSecondaryOf(context),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => _showAttendeesSheet(v, isArabic),
                            icon: const Icon(Icons.groups_outlined, size: 16),
                            label: Text(
                              isArabic
                                  ? 'الحجوزات (${v.bookedCount})'
                                  : 'Bookings (${v.bookedCount})',
                            ),
                          ),
                          if (canModify)
                            OutlinedButton.icon(
                              onPressed: () => context.push(
                                RouteNames.editLiveViewingFor(v.id),
                                extra: v,
                              ),
                              icon: const Icon(Icons.edit_outlined, size: 16),
                              label: Text(isArabic ? 'تعديل' : 'Edit'),
                            ),
                          if (canModify)
                            OutlinedButton.icon(
                              onPressed: () => _cancelViewing(v, isArabic),
                              icon: const Icon(
                                Icons.cancel_outlined,
                                size: 16,
                                color: DealOneTokens.dangerRed,
                              ),
                              label: Text(
                                isArabic ? 'إلغاء' : 'Cancel',
                                style: const TextStyle(
                                  color: DealOneTokens.dangerRed,
                                ),
                              ),
                            ),
                          TextButton.icon(
                            onPressed: () => context.push(
                              RouteNames.listingDetailFor(v.propertyId),
                            ),
                            icon: const Icon(Icons.apartment_rounded, size: 16),
                            label: Text(isArabic ? 'العقار' : 'Property'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildSegmentBar(bool isArabic) {
    return SegmentedButton<int>(
      segments: [
        ButtonSegment<int>(
          value: 0,
          icon: const Icon(Icons.event_available_outlined, size: 16),
          label: Text(isArabic ? 'معاينات حية' : 'Live Viewings'),
        ),
        ButtonSegment<int>(
          value: 1,
          icon: const Icon(Icons.calendar_month_outlined, size: 16),
          label: Text(isArabic ? 'طلبات فردية' : 'Individual Requests'),
        ),
      ],
      selected: {_segmentIndex},
      onSelectionChanged: (selection) {
        setState(() => _segmentIndex = selection.first);
      },
    );
  }

  Widget _buildIndividualBookingCard(BookingEntity b, bool isArabic) {
    final isPending = b.status == BookingStatus.pending;
    final isConfirmed = b.status == BookingStatus.confirmed;
    final statusLabel = switch (b.status) {
      BookingStatus.pending => isArabic ? 'قيد الانتظار' : 'Pending',
      BookingStatus.confirmed => isArabic ? 'مقبول' : 'Confirmed',
      BookingStatus.completed => isArabic ? 'مكتمل' : 'Completed',
      BookingStatus.cancelled => isArabic ? 'ملغى' : 'Cancelled',
      BookingStatus.rejected => isArabic ? 'مرفوض' : 'Rejected',
      BookingStatus.unknown => b.rawStatus,
    };
    final statusColor = switch (b.status) {
      BookingStatus.pending => const Color(0xFFF59E0B),
      BookingStatus.confirmed => DealOneTokens.successGreen,
      BookingStatus.completed => const Color(0xFF22C55E),
      BookingStatus.cancelled || BookingStatus.rejected =>
        DealOneTokens.dangerRed,
      BookingStatus.unknown => DealOneTokens.textSecondaryOf(context),
    };

    final dateText = b.bookingDate != null
        ? '${b.bookingDate!.year}-${b.bookingDate!.month.toString().padLeft(2, '0')}-${b.bookingDate!.day.toString().padLeft(2, '0')}'
        : '';
    final scheduleLabel = [
      if (dateText.isNotEmpty) dateText,
      if (b.bookingTime != null && b.bookingTime!.isNotEmpty) b.bookingTime!,
    ].join(' • ');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: DealOneTokens.cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  b.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: DealOneTokens.textPrimaryOf(context),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 11.5,
                  ),
                ),
              ),
            ],
          ),
          if (scheduleLabel.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              scheduleLabel,
              style: TextStyle(
                fontSize: 12.5,
                color: DealOneTokens.textSecondaryOf(context),
              ),
            ),
          ],
          if (b.notes != null && b.notes!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              b.notes!,
              style: TextStyle(
                fontSize: 12.5,
                color: DealOneTokens.textPrimaryOf(context),
              ),
            ),
          ],
          if (isPending || isConfirmed) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (isPending) ...[
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _updateIndividualBookingStatus(
                        b,
                        'confirmed',
                        isArabic,
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: DealOneTokens.successGreen,
                        foregroundColor: Colors.white,
                      ),
                      child: Text(isArabic ? 'قبول' : 'Accept'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _updateIndividualBookingStatus(
                        b,
                        'rejected',
                        isArabic,
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: DealOneTokens.dangerRed,
                        side: const BorderSide(color: DealOneTokens.dangerRed),
                      ),
                      child: Text(isArabic ? 'رفض' : 'Reject'),
                    ),
                  ),
                ],
                if (isConfirmed)
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _updateIndividualBookingStatus(
                        b,
                        'completed',
                        isArabic,
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: DealOneTokens.navy,
                        foregroundColor: Colors.white,
                      ),
                      child: Text(isArabic ? 'إتمام المعاينة' : 'Complete'),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _kpiTile(
    BuildContext context, {
    required String label,
    required String value,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: DealOneTokens.cardDecoration(context),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: DealOneTokens.textPrimaryOf(context),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                color: DealOneTokens.textSecondaryOf(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
