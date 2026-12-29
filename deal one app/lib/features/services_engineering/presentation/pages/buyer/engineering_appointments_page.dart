import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/drawer/config/categories/services_drawer.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/services_engineering/application/providers/engineering_buyer_providers.dart';
import 'package:market_space/features/services_engineering/domain/entities/engineering_buyer_entities.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';

/// Engineering Inspections & Appointments Center (Phase 6 — Enhanced Management UI).
///
/// Backed by `/api/v1/engineering-services/appointments` with localized status
/// badges, date/time/duration/address/notes details, reschedule, and cancel.
class EngineeringAppointmentsPage extends ConsumerStatefulWidget {
  const EngineeringAppointmentsPage({super.key});

  @override
  ConsumerState<EngineeringAppointmentsPage> createState() =>
      _EngineeringAppointmentsPageState();
}

class _EngineeringAppointmentsPageState
    extends ConsumerState<EngineeringAppointmentsPage> {
  String _selectedStatus = 'ALL';

  static const _statuses = <(String, String, String)>[
    ('ALL', 'الكل', 'All'),
    ('PENDING_CONFIRMATION', 'بانتظار التأكيد', 'Pending'),
    ('CONFIRMED', 'مؤكد', 'Confirmed'),
    ('RESCHEDULE_REQUESTED', 'طلب إعادة جدولة', 'Reschedule'),
    ('COMPLETED', 'مكتمل', 'Completed'),
    ('CANCELLED', 'ملغى', 'Cancelled'),
  ];

  String _localizedType(String raw, bool isArabic) {
    switch (raw.toUpperCase()) {
      case 'SITE_INSPECTION':
        return isArabic ? 'معاينة / تنفيذ بالموقع' : 'Site Inspection';
      case 'CONSULTATION':
        return isArabic ? 'استشارة هندسية' : 'Engineering Consultation';
      case 'HANDOVER_INSPECTION':
        return isArabic ? 'معاينة استلام' : 'Handover Inspection';
      case 'SUPERVISION_VISIT':
        return isArabic ? 'زيارة إشراف هندسي' : 'Supervision Visit';
      default:
        return raw;
    }
  }

  IconData _iconForType(String raw) {
    switch (raw.toUpperCase()) {
      case 'CONSULTATION':
        return Icons.engineering_rounded;
      case 'HANDOVER_INSPECTION':
        return Icons.fact_check_outlined;
      case 'SUPERVISION_VISIT':
        return Icons.visibility_outlined;
      default:
        return Icons.home_repair_service_outlined;
    }
  }

  (String, Color) _statusBadge(String raw, bool isArabic) {
    switch (raw.toUpperCase()) {
      case 'PENDING_CONFIRMATION':
        return (
          isArabic ? 'بانتظار التأكيد' : 'Pending',
          ServicesDarkTokens.amber,
        );
      case 'CONFIRMED':
        return (
          isArabic ? 'مؤكد' : 'Confirmed',
          const Color(0xFF10B981),
        );
      case 'RESCHEDULE_REQUESTED':
      case 'RESCHEDULED':
        return (
          isArabic ? 'طلب إعادة جدولة' : 'Reschedule Requested',
          const Color(0xFF38BDF8),
        );
      case 'COMPLETED':
        return (
          isArabic ? 'مكتمل' : 'Completed',
          const Color(0xFF22C55E),
        );
      case 'CANCELLED':
        return (
          isArabic ? 'ملغى' : 'Cancelled',
          const Color(0xFFEF4444),
        );
      default:
        return (raw, ServicesDarkTokens.textSecondary);
    }
  }

  String _formatDateTime(DateTime? dt, bool isArabic) {
    if (dt == null) return isArabic ? 'غير محدد' : 'Not scheduled';
    final local = dt.toLocal();
    final d =
        '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';
    final t =
        '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
    return '$d  •  $t';
  }

  Future<void> _rescheduleAppointment(
    EngineeringAppointmentEntity appt,
    bool isArabic,
  ) async {
    final baseDate =
        appt.scheduledAt?.toLocal() ?? DateTime.now().add(const Duration(days: 1));
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: baseDate.isAfter(DateTime.now())
          ? baseDate
          : DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );
    if (pickedDate == null || !mounted) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(baseDate),
    );
    if (pickedTime == null || !mounted) return;

    final newDate = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    try {
      await ref.read(apiClientProvider).post(
        '/engineering-services/appointments/${appt.id}/reschedule',
        data: {
          'scheduledAt': newDate.toUtc().toIso8601String(),
          'expectedVersion': appt.version,
        },
      );
      ref.invalidate(engineeringAppointmentsProvider(_selectedStatus));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isArabic
                  ? 'تم إرسال طلب إعادة الجدولة بنجاح'
                  : 'Reschedule request sent',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isArabic
                  ? 'تعذر إعادة جدولة الموعد، اختر وقتاً آخر'
                  : 'Unable to reschedule; try another slot',
            ),
          ),
        );
      }
    }
  }

  Future<void> _cancelAppointment(String id, bool isArabic) async {
    await ref.read(engineeringBuyerRepositoryProvider).cancelAppointment(
          appointmentId: id,
          reason: isArabic ? 'تم الإلغاء من قبل العميل' : 'Cancelled by buyer',
        );
    ref.invalidate(engineeringAppointmentsProvider(_selectedStatus));
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final appointmentsAsync =
        ref.watch(engineeringAppointmentsProvider(_selectedStatus));

    return Scaffold(
      key: const Key('engineering_appointments_page'),
      backgroundColor: ServicesDarkTokens.canvas,
      drawer: const ServicesDrawer(),
      appBar: AppBar(
        backgroundColor: ServicesDarkTokens.surface,
        foregroundColor: ServicesDarkTokens.textPrimary,
        elevation: 0,
        title: Text(
          isArabic ? 'المعاينات والمواعيد الهندسية' : 'Inspections & Appointments',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 50,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                itemCount: _statuses.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final (id, ar, en) = _statuses[idx];
                  final selected = id == _selectedStatus;
                  return ChoiceChip(
                    key: Key('eng_appt_status_$id'),
                    label: Text(isArabic ? ar : en),
                    selected: selected,
                    selectedColor: ServicesDarkTokens.amber,
                    backgroundColor: ServicesDarkTokens.surface,
                    labelStyle: TextStyle(
                      color: selected
                          ? Colors.black
                          : ServicesDarkTokens.textPrimary,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      fontSize: 12,
                    ),
                    onSelected: (_) => setState(() => _selectedStatus = id),
                  );
                },
              ),
            ),
            Expanded(
              child: appointmentsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => Center(
                  child: ElevatedButton(
                    onPressed: () => ref.invalidate(
                      engineeringAppointmentsProvider(_selectedStatus),
                    ),
                    child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                  ),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.calendar_month_outlined,
                              size: 46,
                              color: ServicesDarkTokens.textSecondary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              isArabic
                                  ? 'لا توجد معاينات أو مواعيد في هذه الحالة'
                                  : 'No appointments in this status',
                              style: const TextStyle(
                                color: ServicesDarkTokens.textSecondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  return RefreshIndicator(
                    color: ServicesDarkTokens.amber,
                    onRefresh: () async => ref.invalidate(
                      engineeringAppointmentsProvider(_selectedStatus),
                    ),
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, idx) {
                        final appt = items[idx];
                        final canManage = appt.status != 'COMPLETED' &&
                            appt.status != 'CANCELLED';
                        final (statusText, statusColor) =
                            _statusBadge(appt.status, isArabic);
                        final shortRef = appt.id.length > 8
                            ? appt.id.substring(0, 8).toUpperCase()
                            : appt.id.toUpperCase();

                        return Container(
                          key: Key('eng_appt_card_${appt.id}'),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: ServicesDarkTokens.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: ServicesDarkTokens.border,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Header: Icon + Localized Type + Status Pill
                              Row(
                                children: [
                                  Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: ServicesDarkTokens.amber
                                          .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      _iconForType(appt.appointmentType),
                                      color: ServicesDarkTokens.amber,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _localizedType(
                                            appt.appointmentType,
                                            isArabic,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color:
                                                ServicesDarkTokens.textPrimary,
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          isArabic
                                              ? 'رقم الحجز #$shortRef'
                                              : 'Booking #$shortRef',
                                          style: const TextStyle(
                                            color: ServicesDarkTokens
                                                .textSecondary,
                                            fontSize: 11.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          statusColor.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color:
                                            statusColor.withValues(alpha: 0.45),
                                      ),
                                    ),
                                    child: Text(
                                      statusText,
                                      style: TextStyle(
                                        color: statusColor,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(
                                height: 22,
                                color: ServicesDarkTokens.border,
                              ),
                              // Structured Details
                              _InfoRow(
                                icon: Icons.schedule_rounded,
                                label: isArabic ? 'الموعد' : 'Scheduled',
                                value: _formatDateTime(
                                  appt.scheduledAt,
                                  isArabic,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _InfoRow(
                                icon: Icons.timer_outlined,
                                label: isArabic ? 'المدة' : 'Duration',
                                value: isArabic
                                    ? '${appt.durationMinutes} دقيقة'
                                    : '${appt.durationMinutes} min',
                              ),
                              const SizedBox(height: 8),
                              _InfoRow(
                                icon: Icons.location_on_outlined,
                                label: isArabic ? 'الموقع' : 'Location',
                                value: appt.address,
                              ),
                              if (appt.notes != null &&
                                  appt.notes!.trim().isNotEmpty) ...[
                                const SizedBox(height: 8),
                                _InfoRow(
                                  icon: Icons.notes_rounded,
                                  label: isArabic ? 'ملاحظات' : 'Notes',
                                  value: appt.notes!.trim(),
                                ),
                              ],
                              if (canManage) ...[
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        key: Key(
                                          'eng_appt_reschedule_${appt.id}',
                                        ),
                                        onPressed: () => _rescheduleAppointment(
                                          appt,
                                          isArabic,
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor:
                                              ServicesDarkTokens.amber,
                                          side: const BorderSide(
                                            color: ServicesDarkTokens.amber,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
                                        ),
                                        icon: const Icon(
                                          Icons.edit_calendar_rounded,
                                          size: 16,
                                        ),
                                        label: Text(
                                          isArabic
                                              ? 'إعادة جدولة'
                                              : 'Reschedule',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        key: Key('eng_appt_cancel_${appt.id}'),
                                        onPressed: () => _cancelAppointment(
                                          appt.id,
                                          isArabic,
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor:
                                              const Color(0xFFEF4444),
                                          side: const BorderSide(
                                            color: Color(0xFFEF4444),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
                                        ),
                                        icon: const Icon(
                                          Icons.cancel_outlined,
                                          size: 16,
                                        ),
                                        label: Text(
                                          isArabic ? 'إلغاء الموعد' : 'Cancel',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: ServicesDarkTokens.textSecondary),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(
            color: ServicesDarkTokens.textSecondary,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: ServicesDarkTokens.textPrimary,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
