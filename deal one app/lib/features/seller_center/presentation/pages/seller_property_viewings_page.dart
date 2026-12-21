import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/activity_hub/application/providers/bookings_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/booking_entity.dart';
import 'package:market_space/features/live_viewings/application/providers/live_viewings_providers.dart';
import 'package:market_space/features/live_viewings/domain/models/property_viewing_models.dart';
import 'package:market_space/features/seller_center/application/providers/my_ads_providers.dart';
import 'package:market_space/features/seller_center/application/providers/property_workspace_providers.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/listing_states_widgets.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

enum PropertyViewingFilter { pending, confirmed, completed, cancelled }

/// Screen 2 — Property Viewing Requests (`/seller-center/listings/:listingId/viewings`).
/// Isolated strictly to [listingId].
class SellerPropertyViewingsPage extends ConsumerStatefulWidget {
  final String listingId;
  final PropertyViewingFilter initialFilter;

  const SellerPropertyViewingsPage({
    super.key,
    required this.listingId,
    this.initialFilter = PropertyViewingFilter.pending,
  });

  static PropertyViewingFilter parseFilter(String? raw) {
    return switch ((raw ?? '').toLowerCase().trim()) {
      'confirmed' => PropertyViewingFilter.confirmed,
      'completed' => PropertyViewingFilter.completed,
      'cancelled' || 'rejected' => PropertyViewingFilter.cancelled,
      _ => PropertyViewingFilter.pending,
    };
  }

  @override
  ConsumerState<SellerPropertyViewingsPage> createState() =>
      _SellerPropertyViewingsPageState();
}

class _SellerPropertyViewingsPageState
    extends ConsumerState<SellerPropertyViewingsPage> {
  static const _bg = Color(0xFF111315);
  static const _surface = Color(0xFF1A1D21);
  static const _border = Color(0xFF2A2F36);
  static const _amber = Color(0xFFF59E0B);
  static const _blue = Color(0xFF3B82F6);
  static const _textPrimary = Color(0xFFF9FAFB);
  static const _textSecondary = Color(0xFF9CA3AF);
  static const _success = Color(0xFF22C55E);
  static const _error = Color(0xFFEF4444);

  late PropertyViewingFilter _selectedFilter;
  final Set<String> _busyIds = {};

  @override
  void initState() {
    super.initState();
    _selectedFilter = widget.initialFilter;
  }

  List<BookingEntity> _filterForListing(List<BookingEntity> all) {
    return all.where((b) => b.listingId == widget.listingId).toList();
  }

  List<BookingEntity> _byFilter(
    List<BookingEntity> listingBookings,
    PropertyViewingFilter filter,
  ) {
    return listingBookings.where((b) {
      return switch (filter) {
        PropertyViewingFilter.pending => b.status == BookingStatus.pending,
        PropertyViewingFilter.confirmed => b.status == BookingStatus.confirmed,
        PropertyViewingFilter.completed => b.status == BookingStatus.completed,
        PropertyViewingFilter.cancelled =>
          b.status == BookingStatus.cancelled ||
              b.status == BookingStatus.rejected,
      };
    }).toList();
  }

  Future<void> _updateStatus(
    BookingEntity booking,
    String nextStatus,
    bool isArabic, {
    String? successMessage,
  }) async {
    if (_busyIds.contains(booking.id)) return;
    setState(() => _busyIds.add(booking.id));
    try {
      await ref
          .read(sellerBookingsProvider.notifier)
          .updateBookingStatus(booking.id, nextStatus);
      ref.invalidate(propertyWorkspaceProvider(widget.listingId));
      ref.invalidate(propertyInterestedProvider(widget.listingId));
      if (!mounted) return;
      _showSnack(
        successMessage ??
            (isArabic ? 'تم تحديث حالة المعاينة' : 'Viewing status updated'),
      );
    } catch (e) {
      if (!mounted) return;
      _showSnack(
        ErrorPresenter.present(e, isArabic: isArabic).message,
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _busyIds.remove(booking.id));
      }
    }
  }

  Future<void> _confirmComplete(BookingEntity booking, bool isArabic) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _surface,
        title: Text(
          isArabic ? 'تأكيد إتمام المعاينة' : 'Confirm Viewing Completed',
          style: const TextStyle(color: _textPrimary, fontSize: 16),
        ),
        content: Text(
          isArabic
              ? 'هل تمت معاينة العقار مع ${booking.providerName}؟'
              : 'Has the property viewing with ${booking.providerName} been completed?',
          style: const TextStyle(color: _textSecondary, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isArabic ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _success),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isArabic ? 'تمت المعاينة ✓' : 'Complete ✓'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await _updateStatus(
        booking,
        'completed',
        isArabic,
        successMessage:
            isArabic ? 'تم تسجيل إتمام المعاينة بنجاح' : 'Viewing marked completed',
      );
    }
  }

  Future<void> _showRejectSheet(BookingEntity booking, bool isArabic) async {
    final reasons = isArabic
        ? ['الموعد غير مناسب', 'العقار محجوز حالياً', 'سبب آخر']
        : ['Time not suitable', 'Property currently reserved', 'Other reason'];
    String selectedReason = reasons.first;
    final notesCtrl = TextEditingController();

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            MediaQuery.viewInsetsOf(ctx).bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isArabic ? 'سبب رفض طلب المعاينة' : 'Reject Viewing Request',
                style: const TextStyle(
                  color: _textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              for (final reason in reasons)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    selectedReason == reason
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: selectedReason == reason ? _amber : _textSecondary,
                  ),
                  title: Text(
                    reason,
                    style: const TextStyle(color: _textPrimary, fontSize: 13.5),
                  ),
                  onTap: () => setModalState(() => selectedReason = reason),
                ),
              const SizedBox(height: 8),
              TextField(
                controller: notesCtrl,
                maxLines: 2,
                style: const TextStyle(color: _textPrimary, fontSize: 13),
                decoration: InputDecoration(
                  hintText: isArabic
                      ? 'توضيح إضافي (اختياري)...'
                      : 'Optional explanation...',
                  hintStyle: const TextStyle(color: _textSecondary),
                  filled: true,
                  fillColor: _bg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: _border),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: _error),
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(isArabic ? 'تأكيد الرفض' : 'Confirm Reject'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    notesCtrl.dispose();
    if (confirmed == true && mounted) {
      await _updateStatus(
        booking,
        'rejected',
        isArabic,
        successMessage:
            isArabic ? 'تم رفض طلب المعاينة' : 'Viewing request rejected',
      );
    }
  }

  Future<void> _showSuggestTimeSheet(
    BookingEntity booking,
    bool isArabic,
  ) async {
    DateTime pickedDate = DateTime.now().add(const Duration(days: 1));
    TimeOfDay pickedTime = const TimeOfDay(hour: 15, minute: 0);
    final msgCtrl = TextEditingController();

    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            MediaQuery.viewInsetsOf(ctx).bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isArabic ? 'اقتراح موعد آخر' : 'Suggest Another Time',
                style: const TextStyle(
                  color: _textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.calendar_today_outlined, size: 16),
                      label: Text(
                        '${pickedDate.year}/${pickedDate.month}/${pickedDate.day}',
                      ),
                      onPressed: () async {
                        final d = await showDatePicker(
                          context: ctx,
                          initialDate: pickedDate,
                          firstDate: DateTime.now(),
                          lastDate:
                              DateTime.now().add(const Duration(days: 90)),
                        );
                        if (d != null) setModalState(() => pickedDate = d);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.access_time_rounded, size: 16),
                      label: Text(pickedTime.format(ctx)),
                      onPressed: () async {
                        final t = await showTimePicker(
                          context: ctx,
                          initialTime: pickedTime,
                        );
                        if (t != null) setModalState(() => pickedTime = t);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: msgCtrl,
                maxLines: 2,
                style: const TextStyle(color: _textPrimary, fontSize: 13),
                decoration: InputDecoration(
                  hintText: isArabic
                      ? 'رسالة اختيارية للمشتري...'
                      : 'Optional message to buyer...',
                  hintStyle: const TextStyle(color: _textSecondary),
                  filled: true,
                  fillColor: _bg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isArabic
                    ? 'ملاحظة: اقتراح موعد بديل عبر API مخصص غير مدعوم حالياً في الخادم، يمكنك إبلاغ المشتري عبر المحادثة أو إنشاء موعد مفتوح.'
                    : 'Note: Dedicated reschedule API is not yet available on the backend; you can message the buyer or create an open viewing slot.',
                style: const TextStyle(color: _textSecondary, fontSize: 11.5),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _amber,
                    foregroundColor: Colors.black,
                  ),
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(
                    isArabic ? 'فتح المحادثة لإرسال الموعد' : 'Open Chat',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    msgCtrl.dispose();
    if (submitted == true && mounted) {
      context.push(RouteNames.conversations);
    }
  }

  Future<void> _showOpenViewingSheet(bool isArabic, String propertyTitle) async {
    DateTime pickedDate = DateTime.now().add(const Duration(days: 1));
    TimeOfDay startTime = const TimeOfDay(hour: 14, minute: 0);
    TimeOfDay endTime = const TimeOfDay(hour: 16, minute: 0);
    PropertyViewingType viewingType = PropertyViewingType.values.first;
    int capacity = 10;
    final notesCtrl = TextEditingController();
    bool submitting = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final startMinutes = startTime.hour * 60 + startTime.minute;
          final endMinutes = endTime.hour * 60 + endTime.minute;
          final isValidRange = endMinutes > startMinutes;

          return Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              MediaQuery.viewInsetsOf(ctx).bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isArabic
                      ? 'إضافة موعد معاينة مفتوحة'
                      : 'Add Open Viewing Slot',
                  style: const TextStyle(
                    color: _textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.calendar_today_outlined, size: 16),
                  label: Text(
                    '${pickedDate.year}/${pickedDate.month.toString().padLeft(2, '0')}/${pickedDate.day.toString().padLeft(2, '0')}',
                  ),
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: ctx,
                      initialDate: pickedDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 90)),
                    );
                    if (d != null) setModalState(() => pickedDate = d);
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.schedule_rounded, size: 16),
                        label: Text(
                          '${isArabic ? "من" : "From"} ${startTime.format(ctx)}',
                        ),
                        onPressed: () async {
                          final t = await showTimePicker(
                            context: ctx,
                            initialTime: startTime,
                          );
                          if (t != null) setModalState(() => startTime = t);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.schedule_rounded, size: 16),
                        label: Text(
                          '${isArabic ? "إلى" : "To"} ${endTime.format(ctx)}',
                        ),
                        onPressed: () async {
                          final t = await showTimePicker(
                            context: ctx,
                            initialTime: endTime,
                          );
                          if (t != null) setModalState(() => endTime = t);
                        },
                      ),
                    ),
                  ],
                ),
                if (!isValidRange) ...[
                  const SizedBox(height: 6),
                  Text(
                    isArabic
                        ? 'وقت الانتهاء يجب أن يكون بعد وقت البداية'
                        : 'End time must be after start time',
                    style: const TextStyle(color: _error, fontSize: 12),
                  ),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text(isArabic ? 'جماعية' : 'Group'),
                      selected: capacity > 1,
                      onSelected: (_) => setModalState(() => capacity = 10),
                    ),
                    ChoiceChip(
                      label: Text(isArabic ? 'فردية' : 'Individual'),
                      selected: capacity == 1,
                      onSelected: (_) => setModalState(() => capacity = 1),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  maxLines: 2,
                  style: const TextStyle(color: _textPrimary, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: isArabic ? 'ملاحظات (اختياري)' : 'Notes (optional)',
                    hintStyle: const TextStyle(color: _textSecondary),
                    filled: true,
                    fillColor: _bg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: _amber,
                      foregroundColor: Colors.black,
                    ),
                    onPressed: (!isValidRange || submitting)
                        ? null
                        : () async {
                            setModalState(() => submitting = true);
                            try {
                              final dateIso =
                                  '${pickedDate.year}-${pickedDate.month.toString().padLeft(2, '0')}-${pickedDate.day.toString().padLeft(2, '0')}';
                              final startIso =
                                  '${startTime.hour.toString().padLeft(2, '0')}:${startTime.minute.toString().padLeft(2, '0')}';
                              final endIso =
                                  '${endTime.hour.toString().padLeft(2, '0')}:${endTime.minute.toString().padLeft(2, '0')}';
                              await ref
                                  .read(liveViewingsRepositoryProvider)
                                  .createViewing(
                                    CreateViewingRequest(
                                      propertyId: widget.listingId,
                                      title: propertyTitle.isNotEmpty
                                          ? propertyTitle
                                          : (isArabic
                                                ? 'معاينة مفتوحة'
                                                : 'Open Viewing'),
                                      description: notesCtrl.text.trim().isEmpty
                                          ? null
                                          : notesCtrl.text.trim(),
                                      viewingType: viewingType,
                                      scheduledDate: dateIso,
                                      startTime: startIso,
                                      endTime: endIso,
                                      capacity: capacity,
                                    ),
                                  );
                              if (!ctx.mounted) return;
                              Navigator.pop(ctx);
                              _showSnack(
                                isArabic
                                    ? 'تم نشر موعد المعاينة المفتوحة بنجاح'
                                    : 'Open viewing slot published',
                              );
                            } catch (e) {
                              setModalState(() => submitting = false);
                              _showSnack(
                                ErrorPresenter.present(e, isArabic: isArabic)
                                    .message,
                                isError: true,
                              );
                            }
                          },
                    child: submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.black,
                            ),
                          )
                        : Text(
                            isArabic ? 'نشر الموعد' : 'Publish Slot',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
    notesCtrl.dispose();
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? _error : _success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    if (widget.listingId.trim().isEmpty) {
      return Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _bg,
          foregroundColor: _textPrimary,
          title: Text(isArabic ? 'طلبات المعاينة' : 'Viewing Requests'),
        ),
        body: ListingErrorWidget(
          message: isArabic ? 'معرف العقار غير صالح' : 'Invalid listing ID',
          onRetry: () => context.pop(),
        ),
      );
    }

    final detailAsync = ref.watch(sellerListingDetailProvider(widget.listingId));
    final bookingsState = ref.watch(sellerBookingsProvider);
    final listingTitle = detailAsync.valueOrNull?.listing.title ?? '';

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        foregroundColor: _textPrimary,
        title: Text(
          isArabic ? 'طلبات المعاينة' : 'Viewing Requests',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        actions: [
          TextButton.icon(
            key: const Key('viewings_open_slot_button'),
            onPressed: () => _showOpenViewingSheet(isArabic, listingTitle),
            icon: const Icon(Icons.add_rounded, color: _amber, size: 18),
            label: Text(
              isArabic ? 'موعد مفتوح' : 'Open Slot',
              style: const TextStyle(
                color: _amber,
                fontWeight: FontWeight.w800,
                fontSize: 12.5,
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(sellerBookingsProvider.notifier).loadBookings(refresh: true),
        child: bookingsState.items.when(
          loading: () => const ListingLoadingWidget(itemCount: 3),
          error: (err, _) => ListingErrorWidget(
            message: ErrorPresenter.present(err, isArabic: isArabic).message,
            onRetry: () => ref
                .read(sellerBookingsProvider.notifier)
                .loadBookings(refresh: true),
          ),
          data: (allBookings) {
            final listingBookings = _filterForListing(allBookings);
            final pendingCount =
                _byFilter(listingBookings, PropertyViewingFilter.pending).length;
            final confirmedCount = _byFilter(
              listingBookings,
              PropertyViewingFilter.confirmed,
            ).length;
            final completedCount = _byFilter(
              listingBookings,
              PropertyViewingFilter.completed,
            ).length;
            final cancelledCount = _byFilter(
              listingBookings,
              PropertyViewingFilter.cancelled,
            ).length;

            final visible = _byFilter(listingBookings, _selectedFilter);

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                // Property Summary Header
                detailAsync.maybeWhen(
                  data: (detail) => Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _border),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(
                            width: 54,
                            height: 54,
                            child: detail.listing.thumbnailUrl != null &&
                                    detail.listing.thumbnailUrl!.isNotEmpty
                                ? AppNetworkImage(
                                    imageUrl: detail.listing.thumbnailUrl!,
                                    fit: BoxFit.cover,
                                  )
                                : Container(
                                    color: _bg,
                                    child: const Icon(
                                      Icons.home_work_outlined,
                                      color: _textSecondary,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                detail.listing.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _textPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${detail.listing.price.toStringAsFixed(0)} ${detail.listing.currency}',
                                style: const TextStyle(
                                  color: _amber,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  orElse: () => const SizedBox.shrink(),
                ),
                const SizedBox(height: 12),

                // Filter Chips
                SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _filterChip(
                        key: const Key('viewings_filter_pending'),
                        label: isArabic
                            ? 'معلقة ($pendingCount)'
                            : 'Pending ($pendingCount)',
                        selected:
                            _selectedFilter == PropertyViewingFilter.pending,
                        onTap: () => setState(
                          () => _selectedFilter = PropertyViewingFilter.pending,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _filterChip(
                        key: const Key('viewings_filter_confirmed'),
                        label: isArabic
                            ? 'مؤكدة ($confirmedCount)'
                            : 'Confirmed ($confirmedCount)',
                        selected:
                            _selectedFilter == PropertyViewingFilter.confirmed,
                        onTap: () => setState(
                          () =>
                              _selectedFilter = PropertyViewingFilter.confirmed,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _filterChip(
                        key: const Key('viewings_filter_completed'),
                        label: isArabic
                            ? 'مكتملة ($completedCount)'
                            : 'Completed ($completedCount)',
                        selected:
                            _selectedFilter == PropertyViewingFilter.completed,
                        onTap: () => setState(
                          () =>
                              _selectedFilter = PropertyViewingFilter.completed,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _filterChip(
                        key: const Key('viewings_filter_cancelled'),
                        label: isArabic
                            ? 'ملغاة ($cancelledCount)'
                            : 'Cancelled ($cancelledCount)',
                        selected:
                            _selectedFilter == PropertyViewingFilter.cancelled,
                        onTap: () => setState(
                          () =>
                              _selectedFilter = PropertyViewingFilter.cancelled,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                if (visible.isEmpty)
                  _buildEmptyState(isArabic, listingTitle)
                else
                  for (final b in visible) _buildBookingCard(b, isArabic),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _filterChip({
    required Key key,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: key,
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? _amber : _surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? _amber : _border),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.black : _textSecondary,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            fontSize: 12.5,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(bool isArabic, String propertyTitle) {
    final msg = switch (_selectedFilter) {
      PropertyViewingFilter.pending =>
        isArabic
            ? 'لا توجد طلبات معاينة معلقة حالياً.'
            : 'No pending viewing requests.',
      PropertyViewingFilter.confirmed =>
        isArabic
            ? 'لا توجد معاينات مؤكدة حالياً.'
            : 'No confirmed viewings.',
      PropertyViewingFilter.completed =>
        isArabic
            ? 'لا توجد معاينات مكتملة حتى الآن.'
            : 'No completed viewings yet.',
      PropertyViewingFilter.cancelled =>
        isArabic
            ? 'لا توجد طلبات معاينة ملغاة.'
            : 'No cancelled viewing requests.',
    };

    return Container(
      key: const Key('viewings_empty_state'),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          const Icon(Icons.event_available_outlined,
              color: _textSecondary, size: 40),
          const SizedBox(height: 12),
          Text(
            msg,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => _showOpenViewingSheet(isArabic, propertyTitle),
            icon: const Icon(Icons.add_rounded, color: _amber),
            label: Text(
              isArabic ? 'إضافة موعد معاينة مفتوحة' : 'Add Open Viewing Slot',
              style: const TextStyle(color: _amber),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingCard(BookingEntity booking, bool isArabic) {
    final isBusy = _busyIds.contains(booking.id);
    final dateStr = booking.bookingDate != null
        ? '${booking.bookingDate!.year}/${booking.bookingDate!.month.toString().padLeft(2, '0')}/${booking.bookingDate!.day.toString().padLeft(2, '0')}'
        : '-';
    final timeStr = booking.bookingTime ?? '';
    final isVideo = booking.type == BookingType.agentContact;

    return Container(
      key: Key('viewing_card_${booking.id}'),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.person_outline_rounded,
                  color: _amber, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  booking.providerName.isNotEmpty
                      ? booking.providerName
                      : (isArabic ? 'مشتري مهتم' : 'Interested Buyer'),
                  style: const TextStyle(
                    color: _textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
              _statusPill(booking.status, isArabic),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _metaChip(Icons.calendar_today_outlined, '$dateStr $timeStr'),
              _metaChip(
                isVideo ? Icons.videocam_outlined : Icons.location_on_outlined,
                isVideo
                    ? (isArabic ? 'معاينة فيديو' : 'Video Viewing')
                    : (isArabic ? 'معاينة ميدانية' : 'In-Person Viewing'),
              ),
            ],
          ),
          if (booking.notes != null && booking.notes!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              booking.notes!,
              style: const TextStyle(color: _textSecondary, fontSize: 12.5),
            ),
          ],
          const SizedBox(height: 12),

          // Status-specific actions
          if (booking.status == BookingStatus.pending)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  key: Key('viewing_accept_${booking.id}'),
                  style: FilledButton.styleFrom(backgroundColor: _success),
                  onPressed: isBusy
                      ? null
                      : () => _updateStatus(
                            booking,
                            'confirmed',
                            isArabic,
                            successMessage: isArabic
                                ? 'تم قبول موعد المعاينة'
                                : 'Viewing accepted',
                          ),
                  child: Text(isArabic ? 'قبول الموعد' : 'Accept'),
                ),
                OutlinedButton(
                  key: Key('viewing_suggest_${booking.id}'),
                  onPressed: isBusy
                      ? null
                      : () => _showSuggestTimeSheet(booking, isArabic),
                  child: Text(isArabic ? 'اقتراح موعد آخر' : 'Suggest Time'),
                ),
                TextButton(
                  key: Key('viewing_reject_${booking.id}'),
                  onPressed: isBusy
                      ? null
                      : () => _showRejectSheet(booking, isArabic),
                  child: Text(
                    isArabic ? 'رفض' : 'Reject',
                    style: const TextStyle(color: _error),
                  ),
                ),
              ],
            )
          else if (booking.status == BookingStatus.confirmed)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.phone_outlined, size: 16),
                  label: Text(isArabic ? 'اتصال' : 'Call'),
                  onPressed: () async {
                    final uri = Uri(scheme: 'tel');
                    if (await canLaunchUrl(uri)) await launchUrl(uri);
                  },
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                  label: Text(isArabic ? 'محادثة' : 'Chat'),
                  onPressed: () => context.push(RouteNames.conversations),
                ),
                FilledButton(
                  key: Key('viewing_complete_${booking.id}'),
                  style: FilledButton.styleFrom(backgroundColor: _success),
                  onPressed: isBusy
                      ? null
                      : () => _confirmComplete(booking, isArabic),
                  child: Text(isArabic ? 'تمت المعاينة ✓' : 'Complete ✓'),
                ),
              ],
            )
          else if (booking.status == BookingStatus.completed)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isArabic
                      ? 'بانتظار تقييم المشتري'
                      : 'Awaiting buyer review',
                  style: const TextStyle(color: _textSecondary, fontSize: 12),
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                  label: Text(isArabic ? 'فتح المحادثة' : 'Open Chat'),
                  onPressed: () => context.push(RouteNames.conversations),
                ),
              ],
            )
          else
            Text(
              isArabic
                  ? 'الحالة: ${booking.status == BookingStatus.rejected ? "مرفوض" : "ملغي"}'
                  : 'Status: ${booking.rawStatus}',
              style: const TextStyle(color: _textSecondary, fontSize: 12),
            ),
        ],
      ),
    );
  }

  Widget _metaChip(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: _textSecondary),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(color: _textSecondary, fontSize: 12),
        ),
      ],
    );
  }

  Widget _statusPill(BookingStatus status, bool isArabic) {
    final (label, color) = switch (status) {
      BookingStatus.pending => (isArabic ? 'معلقة' : 'Pending', _amber),
      BookingStatus.confirmed => (isArabic ? 'مؤكدة' : 'Confirmed', _blue),
      BookingStatus.completed => (isArabic ? 'مكتملة' : 'Completed', _success),
      BookingStatus.rejected => (isArabic ? 'مرفوضة' : 'Rejected', _error),
      BookingStatus.cancelled => (isArabic ? 'ملغاة' : 'Cancelled', _error),
      BookingStatus.unknown => (isArabic ? 'غير معروف' : 'Unknown', _textSecondary),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
