import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/activity_hub/domain/entities/booking_entity.dart';
import 'package:market_space/features/activity_hub/presentation/theme/activity_hub_theme.dart';
import 'package:market_space/features/activity_hub/presentation/utils/activity_hub_l10n.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/bookings/booking_status_badge.dart';

/// Booking Details & Lifecycle Stages Page.
/// Shows the real booking details and exact current stage in the workflow.
class BookingDetailPage extends StatelessWidget {
  final BookingEntity booking;
  final VoidCallback? onContactTap;
  final VoidCallback? onCancelTap;

  const BookingDetailPage({
    super.key,
    required this.booking,
    this.onContactTap,
    this.onCancelTap,
  });

  int _activeStageIndex(BookingStatus status) {
    return switch (status) {
      BookingStatus.pending => 0,
      BookingStatus.confirmed => 1,
      BookingStatus.completed => 3,
      BookingStatus.cancelled || BookingStatus.rejected => -1,
      BookingStatus.unknown => 0,
    };
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = ActivityHubL10n.isArabic(context);
    final primaryText = ActivityHubTheme.textPrimaryOf(context);
    final secondaryText = ActivityHubTheme.textSecondaryOf(context);
    final cardBg = ActivityHubTheme.cardSurfaceOf(context);
    final border = ActivityHubTheme.borderOf(context);

    final activeIdx = _activeStageIndex(booking.status);
    final isCancelled =
        booking.status == BookingStatus.cancelled ||
        booking.status == BookingStatus.rejected;

    final stages = [
      (
        title: isArabic ? 'تم إرسال الطلب' : 'Request Sent',
        subtitle: isArabic
            ? 'في انتظار مراجعة وتأكيد مقدم الخدمة على الموعد.'
            : 'Waiting for provider confirmation.',
      ),
      (
        title: isArabic ? 'تم تأكيد الموعد' : 'Confirmed',
        subtitle: isArabic
            ? 'تم قبول الحجز وجارٍ التجهيز لتنفيذ الخدمة.'
            : 'Booking accepted and scheduled.',
      ),
      (
        title: isArabic ? 'قيد التنفيذ' : 'In Progress',
        subtitle: isArabic
            ? 'مقدم الخدمة يعمل على تنفيذ الطلب في الموقع.'
            : 'Provider is executing the service.',
      ),
      (
        title: isArabic ? 'مكتمل' : 'Completed',
        subtitle: isArabic
            ? 'تم إنهاء الخدمة بنجاح.'
            : 'Service completed successfully.',
      ),
    ];

    final dateText = booking.bookingDate != null
        ? DateFormat('d MMMM yyyy', isArabic ? 'ar' : 'en')
            .format(booking.bookingDate!)
        : '-';
    final timeText = booking.bookingTime ?? '-';

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            booking.referenceCode ??
                (isArabic ? 'تفاصيل الحجز' : 'Booking Details'),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Header Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          booking.title,
                          style: TextStyle(
                            color: primaryText,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      BookingStatusBadge(status: booking.status),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${booking.providerName} • ${booking.referenceCode ?? booking.id}',
                    style: TextStyle(color: secondaryText, fontSize: 12.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Lifecycle Stages Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isArabic ? 'مراحل تنفيذ الطلب' : 'Booking Stages',
                    style: TextStyle(
                      color: primaryText,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (isCancelled)
                    Row(
                      children: [
                        const Icon(Icons.cancel_outlined, color: Colors.redAccent),
                        const SizedBox(width: 8),
                        Text(
                          isArabic ? 'تم إلغاء هذا الحجز.' : 'This booking was cancelled.',
                          style: const TextStyle(
                            color: Colors.redAccent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    )
                  else
                    for (int i = 0; i < stages.length; i++) ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Column(
                            children: [
                              Icon(
                                i <= activeIdx
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                size: 20,
                                color: i <= activeIdx
                                    ? Colors.amber
                                    : secondaryText.withValues(alpha: 0.5),
                              ),
                              if (i < stages.length - 1)
                                Container(
                                  width: 2,
                                  height: 28,
                                  color: i < activeIdx
                                      ? Colors.amber
                                      : border,
                                ),
                            ],
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  stages[i].title,
                                  style: TextStyle(
                                    color: i <= activeIdx
                                        ? primaryText
                                        : secondaryText,
                                    fontWeight: i == activeIdx
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  stages[i].subtitle,
                                  style: TextStyle(
                                    color: secondaryText,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Service Details Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isArabic ? 'تفاصيل الخدمة والموعد' : 'Service & Schedule Details',
                    style: TextStyle(
                      color: primaryText,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Divider(height: 20),
                  _DetailRow(
                    label: isArabic ? 'مقدم الخدمة' : 'Provider',
                    value: booking.providerName,
                    primary: primaryText,
                    secondary: secondaryText,
                  ),
                  _DetailRow(
                    label: isArabic ? 'التاريخ' : 'Date',
                    value: dateText,
                    primary: primaryText,
                    secondary: secondaryText,
                  ),
                  _DetailRow(
                    label: isArabic ? 'الوقت' : 'Time',
                    value: timeText,
                    primary: primaryText,
                    secondary: secondaryText,
                  ),
                  _DetailRow(
                    label: isArabic ? 'العنوان' : 'Address',
                    value: booking.address,
                    primary: primaryText,
                    secondary: secondaryText,
                  ),
                  if (booking.notes != null && booking.notes!.trim().isNotEmpty)
                    _DetailRow(
                      label: isArabic ? 'الملاحظات' : 'Notes',
                      value: booking.notes!.trim(),
                      primary: primaryText,
                      secondary: secondaryText,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Actions
            Row(
              children: [
                if (onContactTap != null)
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: onContactTap,
                      icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                      label: Text(isArabic ? 'محادثة مقدم الخدمة' : 'Chat'),
                    ),
                  ),
                if (onContactTap != null && onCancelTap != null)
                  const SizedBox(width: 10),
                if (onCancelTap != null)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        onCancelTap!();
                      },
                      icon: const Icon(Icons.cancel_outlined, size: 18, color: Colors.redAccent),
                      label: Text(
                        isArabic ? 'إلغاء الحجز' : 'Cancel',
                        style: const TextStyle(color: Colors.redAccent),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color primary;
  final Color secondary;

  const _DetailRow({
    required this.label,
    required this.value,
    required this.primary,
    required this.secondary,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(label, style: TextStyle(color: secondary, fontSize: 13)),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: primary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
