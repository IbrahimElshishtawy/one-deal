import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/drawer/config/categories/services_drawer.dart';
import 'package:market_space/features/services_engineering/application/providers/engineering_buyer_providers.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';

/// Engineering Inspections & Appointments Center (Phase 6).
///
/// Backed by `/api/v1/engineering-services/appointments` with DB-level
/// double-booking protection, status lifecycle filters, and cancel workflow.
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
                      child: Text(
                        isArabic
                            ? 'لا توجد معاينات أو مواعيد في هذه الحالة'
                            : 'No appointments in this status',
                        style: const TextStyle(
                          color: ServicesDarkTokens.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, idx) {
                      final appt = items[idx];
                      final canCancel = appt.status != 'COMPLETED' &&
                          appt.status != 'CANCELLED';
                      return Container(
                        key: Key('eng_appt_card_${appt.id}'),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: ServicesDarkTokens.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: ServicesDarkTokens.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    appt.appointmentType,
                                    style: const TextStyle(
                                      color: ServicesDarkTokens.textPrimary,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                Text(
                                  appt.status,
                                  style: const TextStyle(
                                    color: ServicesDarkTokens.amber,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              appt.address,
                              style: const TextStyle(
                                color: ServicesDarkTokens.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                            if (canCancel) ...[
                              const SizedBox(height: 8),
                              TextButton.icon(
                                key: Key('eng_appt_cancel_${appt.id}'),
                                onPressed: () =>
                                    _cancelAppointment(appt.id, isArabic),
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFFEF4444),
                                ),
                                icon: const Icon(Icons.cancel_outlined, size: 16),
                                label: Text(isArabic ? 'إلغاء الموعد' : 'Cancel'),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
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
