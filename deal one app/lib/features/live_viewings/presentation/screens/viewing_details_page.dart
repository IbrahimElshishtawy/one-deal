import 'package:material_ui/material_ui.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:url_launcher/url_launcher.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/conversations/presentation/providers/conversations_providers.dart';
import 'package:market_space/features/live_viewings/application/providers/live_viewings_providers.dart';
import 'package:market_space/features/live_viewings/domain/models/property_viewing_models.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_date_time_widget.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_error_widget.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_location_widget.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_seller_widget.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_status_badge_widget.dart';

class ViewingDetailsPage extends ConsumerStatefulWidget {
  final String viewingId;

  const ViewingDetailsPage({super.key, required this.viewingId});

  @override
  ConsumerState<ViewingDetailsPage> createState() => _ViewingDetailsPageState();
}

class _ViewingDetailsPageState extends ConsumerState<ViewingDetailsPage> {
  bool _isBusy = false;

  Future<void> _bookViewing(PropertyViewingEntity viewing, bool isArabic) async {
    final session = ref.read(sessionProvider);
    if (!session.isAuthenticated) {
      context.push(RouteNames.login);
      return;
    }

    final notesCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isArabic ? 'تأكيد حجز المعاينة' : 'Confirm Viewing Booking'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isArabic
                  ? 'هل تريد حجز مقعد في "${viewing.title}" بتاريخ ${viewing.scheduledDate} الساعة ${viewing.startTime}؟'
                  : 'Reserve a seat in "${viewing.title}" on ${viewing.scheduledDate} at ${viewing.startTime}?',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: notesCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: isArabic ? 'ملاحظات للبائع (اختياري)' : 'Notes (optional)',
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
            child: Text(isArabic ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: DealOneTokens.navy,
              foregroundColor: Colors.white,
            ),
            child: Text(isArabic ? 'تأكيد الحجز' : 'Confirm'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isBusy = true);
    try {
      await ref.read(liveViewingsRepositoryProvider).bookViewing(
            viewing.id,
            notes: notesCtrl.text,
          );
      ref.invalidate(viewingDetailProvider(widget.viewingId));
      ref.invalidate(myBookedViewingsProvider);
      ref.invalidate(propertyUpcomingViewingsProvider(viewing.propertyId));
      ref.read(liveViewingsControllerProvider.notifier).refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: DealOneTokens.successGreen,
          content: Text(
            isArabic
                ? 'تم تأكيد حجزك في المعاينة بنجاح'
                : 'Your viewing slot is confirmed',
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
    } finally {
      notesCtrl.dispose();
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _cancelBooking(
    PropertyViewingEntity viewing,
    bool isArabic,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isArabic ? 'إلغاء الحجز' : 'Cancel Booking'),
        content: Text(
          isArabic
              ? 'هل أنت متأكد من إلغاء حجزك في هذه المعاينة؟ سيتم إتاحة مقعدك لمشترٍ آخر.'
              : 'Are you sure you want to cancel your booking? Your seat will be released.',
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
            child: Text(isArabic ? 'إلغاء الحجز' : 'Cancel Booking'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isBusy = true);
    try {
      await ref.read(liveViewingsRepositoryProvider).cancelBooking(viewing.id);
      ref.invalidate(viewingDetailProvider(widget.viewingId));
      ref.invalidate(myBookedViewingsProvider);
      ref.invalidate(propertyUpcomingViewingsProvider(viewing.propertyId));
      ref.read(liveViewingsControllerProvider.notifier).refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic ? 'تم إلغاء حجزك بنجاح' : 'Booking cancelled successfully',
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
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _contactSeller(
    PropertyViewingEntity viewing,
    bool isArabic,
  ) async {
    final session = ref.read(sessionProvider);
    if (!session.isAuthenticated) {
      context.push(RouteNames.login);
      return;
    }

    setState(() => _isBusy = true);
    try {
      final conv = await ref
          .read(conversationsRepositoryProvider)
          .startOrGetConversation(
            viewing.propertyId,
            currentUserId: session.userId,
          );
      if (!mounted) return;
      context.push('/conversations/${conv.id}', extra: conv);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: DealOneTokens.dangerRed,
          content: Text(ErrorPresenter.present(e, isArabic: isArabic).message),
        ),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _reportViewing(
    PropertyViewingEntity viewing,
    bool isArabic,
  ) async {
    final session = ref.read(sessionProvider);
    if (!session.isAuthenticated) {
      context.push(RouteNames.login);
      return;
    }

    String selectedReason = 'misleading';
    final detailsCtrl = TextEditingController();

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isArabic ? 'الإبلاغ عن المعاينة' : 'Report Viewing'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: selectedReason,
                items: [
                  DropdownMenuItem(
                    value: 'misleading',
                    child: Text(isArabic ? 'معلومات مضللة' : 'Misleading info'),
                  ),
                  DropdownMenuItem(
                    value: 'unavailable_property',
                    child: Text(
                      isArabic ? 'العقار غير متاح' : 'Property unavailable',
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'scam',
                    child: Text(isArabic ? 'احتيال' : 'Scam'),
                  ),
                  DropdownMenuItem(
                    value: 'inappropriate',
                    child: Text(isArabic ? 'محتوى غير لائق' : 'Inappropriate'),
                  ),
                  DropdownMenuItem(
                    value: 'other',
                    child: Text(isArabic ? 'أخرى' : 'Other'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setDialogState(() => selectedReason = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: detailsCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: isArabic ? 'تفاصيل البلاغ' : 'Details',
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
              child: Text(isArabic ? 'إلغاء' : 'Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: DealOneTokens.dangerRed,
                foregroundColor: Colors.white,
              ),
              child: Text(isArabic ? 'إرسال البلاغ' : 'Submit Report'),
            ),
          ],
        ),
      ),
    );

    if (submitted == true && mounted) {
      try {
        await ref.read(liveViewingsRepositoryProvider).reportViewing(
              viewing.id,
              reason: selectedReason,
              details: detailsCtrl.text,
            );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isArabic
                  ? 'تم استلام بلاغك وسيتم مراجعته من الإدارة'
                  : 'Report submitted for admin review',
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
    detailsCtrl.dispose();
  }

  Future<void> _openMeetingUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final detailAsync = ref.watch(viewingDetailProvider(widget.viewingId));

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      appBar: AppBar(
        backgroundColor: DealOneTokens.cardSurfaceOf(context),
        elevation: 0,
        title: Text(
          isArabic ? 'تفاصيل المعاينة' : 'Viewing Details',
          style: TextStyle(
            color: DealOneTokens.textPrimaryOf(context),
            fontWeight: FontWeight.w800,
            fontSize: 16.5,
          ),
        ),
        actions: [
          detailAsync.maybeWhen(
            data: (viewing) => IconButton(
              tooltip: isArabic ? 'إبلاغ' : 'Report',
              onPressed: () => _reportViewing(viewing, isArabic),
              icon: Icon(
                Icons.flag_outlined,
                color: DealOneTokens.textSecondaryOf(context),
              ),
            ),
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      ),
      body: detailAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => ViewingErrorWidget(
          isArabic: isArabic,
          message: ErrorPresenter.present(err, isArabic: isArabic).message,
          onRetry: () => ref.invalidate(viewingDetailProvider(widget.viewingId)),
        ),
        data: (viewing) {
          final priceText =
              '${NumberFormat('#,###').format(viewing.property.price)} ${viewing.property.currency}';

          return Column(
            children: [
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(viewingDetailProvider(widget.viewingId));
                  },
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Property Hero Image
                        Stack(
                          children: [
                            Hero(
                              tag: 'viewing-property-img-${viewing.id}',
                              child: SizedBox(
                                height: 220,
                                width: double.infinity,
                                child: viewing.property.primaryImageUrl != null &&
                                        viewing.property.primaryImageUrl!.isNotEmpty
                                    ? AppNetworkImage(
                                        imageUrl: viewing.property.primaryImageUrl!,
                                        height: 220,
                                        variantSize: ImageVariantSize.largeDetails,
                                        fit: BoxFit.cover,
                                        enableRetry: true,
                                      )
                                    : Container(
                                        color: DealOneTokens.softTileBgOf(context),
                                        child: const Icon(
                                          Icons.home_work_rounded,
                                          size: 64,
                                          color: DealOneTokens.mutedText,
                                        ),
                                      ),
                              ),
                            ),
                            PositionedDirectional(
                              top: 12,
                              start: 12,
                              child: ViewingStatusBadgeWidget(
                                status: viewing.status,
                                isArabic: isArabic,
                              ),
                            ),
                            PositionedDirectional(
                              bottom: 12,
                              end: 12,
                              child: ElevatedButton.icon(
                                onPressed: () => context.push(
                                  RouteNames.listingDetailFor(
                                    viewing.propertyId,
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.open_in_new_rounded,
                                  size: 16,
                                ),
                                label: Text(
                                  isArabic
                                      ? 'فتح العقار الأصلي'
                                      : 'Open Property',
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      DealOneTokens.navy.withValues(alpha: 0.92),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Viewing title & type
                              Text(
                                viewing.title,
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  color: DealOneTokens.textPrimaryOf(context),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  Chip(
                                    avatar: Icon(
                                      viewing.viewingType ==
                                              PropertyViewingType.physical
                                          ? Icons.location_on_rounded
                                          : viewing.viewingType ==
                                                  PropertyViewingType.liveVideo
                                              ? Icons.videocam_rounded
                                              : Icons.threesixty_rounded,
                                      size: 16,
                                      color: DealOneTokens.amber,
                                    ),
                                    label: Text(
                                      viewing.viewingType
                                          .label(isArabic: isArabic),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  Chip(
                                    avatar: const Icon(
                                      Icons.groups_rounded,
                                      size: 16,
                                      color: DealOneTokens.successGreen,
                                    ),
                                    label: Text(
                                      isArabic
                                          ? 'الأماكن المتاحة: ${viewing.availableSlots} / ${viewing.capacity}'
                                          : 'Available: ${viewing.availableSlots} / ${viewing.capacity}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              // Schedule & Location card
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(14),
                                decoration: DealOneTokens.cardDecoration(context),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ViewingDateTimeWidget(
                                      scheduledDate: viewing.scheduledDate,
                                      startTime: viewing.startTime,
                                      endTime: viewing.endTime,
                                    ),
                                    const SizedBox(height: 10),
                                    ViewingLocationWidget(
                                      location: viewing.location,
                                      maxLines: 3,
                                    ),
                                    if (viewing.meetingUrl != null &&
                                        viewing.meetingUrl!.isNotEmpty) ...[
                                      const SizedBox(height: 10),
                                      OutlinedButton.icon(
                                        onPressed: () =>
                                            _openMeetingUrl(viewing.meetingUrl!),
                                        icon: const Icon(
                                          Icons.link_rounded,
                                          size: 17,
                                        ),
                                        label: Text(
                                          isArabic
                                              ? 'فتح رابط الجلسة / الجولة'
                                              : 'Open Meeting / Tour Link',
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                              // Property summary card
                              InkWell(
                                onTap: () => context.push(
                                  RouteNames.listingDetailFor(
                                    viewing.propertyId,
                                  ),
                                ),
                                borderRadius: BorderRadius.circular(16),
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(14),
                                  decoration:
                                      DealOneTokens.cardDecoration(context),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.apartment_rounded,
                                        color: DealOneTokens.navy,
                                        size: 26,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              isArabic
                                                  ? 'العقار المرتبط'
                                                  : 'Linked Property',
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                color: DealOneTokens
                                                    .textSecondaryOf(context),
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              viewing.property.title,
                                              style: TextStyle(
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w800,
                                                color: DealOneTokens
                                                    .textPrimaryOf(context),
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              priceText,
                                              style: const TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w800,
                                                color: DealOneTokens.amber,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Icon(Icons.chevron_right_rounded),
                                    ],
                                  ),
                                ),
                              ),
                              if (viewing.description != null &&
                                  viewing.description!.isNotEmpty) ...[
                                const SizedBox(height: 14),
                                _infoCard(
                                  context,
                                  title: isArabic
                                      ? 'وصف المعاينة'
                                      : 'Viewing Description',
                                  body: viewing.description!,
                                ),
                              ],
                              if (viewing.meetingInstructions != null &&
                                  viewing.meetingInstructions!.isNotEmpty) ...[
                                const SizedBox(height: 14),
                                _infoCard(
                                  context,
                                  title: isArabic
                                      ? 'تعليمات الحضور'
                                      : 'Attendance Instructions',
                                  body: viewing.meetingInstructions!,
                                ),
                              ],
                              const SizedBox(height: 14),
                              // Seller card
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: DealOneTokens.cardDecoration(context),
                                child: ViewingSellerWidget(
                                  seller: viewing.seller,
                                  isArabic: isArabic,
                                  onContactPressed: viewing.isOwner
                                      ? null
                                      : () => _contactSeller(viewing, isArabic),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // Bottom action bar
              SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  decoration: BoxDecoration(
                    color: DealOneTokens.cardSurfaceOf(context),
                    border: Border(
                      top: BorderSide(
                        color: DealOneTokens.cardBorderOf(context),
                      ),
                    ),
                  ),
                  child: viewing.isOwner
                      ? Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => context.push(
                                  RouteNames.editLiveViewingFor(viewing.id),
                                  extra: viewing,
                                ),
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                label: Text(
                                  isArabic ? 'تعديل المعاينة' : 'Edit Viewing',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () => context.push(
                                  RouteNames.listingDetailFor(
                                    viewing.propertyId,
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.apartment_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  isArabic ? 'صفحة العقار' : 'Property Page',
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: DealOneTokens.navy,
                                  foregroundColor: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        )
                      : Row(
                          children: [
                            Expanded(
                              child: viewing.isBookedByMe
                                  ? ElevatedButton.icon(
                                      onPressed: _isBusy
                                          ? null
                                          : () => _cancelBooking(
                                                viewing,
                                                isArabic,
                                              ),
                                      icon: const Icon(
                                        Icons.cancel_outlined,
                                        size: 18,
                                      ),
                                      label: Text(
                                        isArabic
                                            ? 'إلغاء حجزي'
                                            : 'Cancel My Booking',
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: DealOneTokens.dangerRed,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 14,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                      ),
                                    )
                                  : ElevatedButton.icon(
                                      onPressed: (_isBusy ||
                                              !viewing.isBookable ||
                                              viewing.isFull)
                                          ? null
                                          : () =>
                                              _bookViewing(viewing, isArabic),
                                      icon: const Icon(
                                        Icons.event_available_rounded,
                                        size: 18,
                                      ),
                                      label: Text(
                                        viewing.isFull
                                            ? (isArabic
                                                ? 'اكتمل العدد'
                                                : 'Viewing Full')
                                            : !viewing.isBookable
                                                ? (isArabic
                                                    ? 'غير متاح للحجز'
                                                    : 'Not Bookable')
                                                : (isArabic
                                                    ? 'احجز مقعدك الآن'
                                                    : 'Book Viewing Slot'),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: DealOneTokens.navy,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 14,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                      ),
                                    ),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _infoCard(
    BuildContext context, {
    required String title,
    required String body,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: DealOneTokens.cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: DealOneTokens.textPrimaryOf(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: DealOneTokens.textSecondaryOf(context),
            ),
          ),
        ],
      ),
    );
  }
}
