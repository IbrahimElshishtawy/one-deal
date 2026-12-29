import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/automotive_ecosystem_providers.dart';
import '../theme/automotive_dark_tokens.dart';

class VehicleAppointmentsPage extends ConsumerStatefulWidget {
  const VehicleAppointmentsPage({super.key});

  @override
  ConsumerState<VehicleAppointmentsPage> createState() =>
      _VehicleAppointmentsPageState();
}

class _VehicleAppointmentsPageState
    extends ConsumerState<VehicleAppointmentsPage> {
  String? _status;

  bool get _isAr => Localizations.localeOf(context).languageCode == 'ar';

  static const _statuses = <String?>[
    null,
    'UPCOMING',
    'COMPLETED',
    'NO_SHOW',
    'CANCELLED',
  ];

  @override
  Widget build(BuildContext context) {
    final asyncData = ref.watch(automotiveAppointmentsProvider(_status));

    return Scaffold(
      backgroundColor: AutomotiveDarkTokens.canvas,
      appBar: AppBar(
        backgroundColor: AutomotiveDarkTokens.surface,
        foregroundColor: AutomotiveDarkTokens.textPrimary,
        title: Text(_isAr ? 'سجل المعاينات' : 'Vehicle Viewing Appointments'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              scrollDirection: Axis.horizontal,
              itemCount: _statuses.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final st = _statuses[i];
                final active = _status == st;
                return ChoiceChip(
                  label: Text(st ?? (_isAr ? 'الكل' : 'All')),
                  selected: active,
                  selectedColor: AutomotiveDarkTokens.amber,
                  backgroundColor: AutomotiveDarkTokens.surfaceElevated,
                  labelStyle: TextStyle(
                    color: active ? Colors.black : AutomotiveDarkTokens.textPrimary,
                  ),
                  onSelected: (_) => setState(() => _status = st),
                );
              },
            ),
          ),
          Expanded(
            child: asyncData.when(
              loading: () => const LinearProgressIndicator(
                  color: AutomotiveDarkTokens.amber),
              error: (_, __) => Center(
                child: ElevatedButton(
                  onPressed: () =>
                      ref.invalidate(automotiveAppointmentsProvider(_status)),
                  child: Text(_isAr ? 'إعادة المحاولة' : 'Retry'),
                ),
              ),
              data: (data) {
                final items = (data['items'] as List<dynamic>? ?? const []);
                if (items.isEmpty) {
                  return Center(
                    child: Text(
                      _isAr ? 'لا توجد مواعيد معاينة بعد' : 'No appointments yet',
                      style: const TextStyle(
                          color: AutomotiveDarkTokens.textSecondary),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final appt = items[i] as Map<String, dynamic>;
                    final id = appt['id'].toString();
                    final st = appt['status']?.toString() ?? 'UPCOMING';
                    final isUpcoming = st == 'UPCOMING';

                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AutomotiveDarkTokens.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  appt['reference']?.toString() ?? '',
                                  style: const TextStyle(
                                    color: AutomotiveDarkTokens.textPrimary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Chip(
                                label:
                                    Text(st, style: const TextStyle(fontSize: 11)),
                                backgroundColor:
                                    AutomotiveDarkTokens.surfaceElevated,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${_isAr ? 'الموعد:' : 'Scheduled:'} ${appt['scheduledAt'] ?? ''}',
                            style: const TextStyle(
                                color: AutomotiveDarkTokens.amber),
                          ),
                          if (appt['locationAddress'] != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                appt['locationAddress'].toString(),
                                style: const TextStyle(
                                    color: AutomotiveDarkTokens.textSecondary),
                              ),
                            ),
                          if (isUpcoming) ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              children: [
                                ElevatedButton(
                                  onPressed: () => _showCompleteDialog(id),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AutomotiveDarkTokens.amber,
                                    foregroundColor: Colors.black,
                                  ),
                                  child: Text(_isAr ? 'إتمام وتقييم' : 'Complete & Rate'),
                                ),
                                OutlinedButton(
                                  onPressed: () => _reschedule(id),
                                  child: Text(_isAr ? 'إعادة جدولة' : 'Reschedule'),
                                ),
                                TextButton(
                                  onPressed: () async {
                                    await ref
                                        .read(
                                            automotiveEcosystemDatasourceProvider)
                                        .cancelAppointment(id);
                                    ref.invalidate(
                                        automotiveAppointmentsProvider(_status));
                                  },
                                  child: Text(
                                    _isAr ? 'إلغاء الموعد' : 'Cancel',
                                    style: const TextStyle(
                                        color: AutomotiveDarkTokens.sosAccent),
                                  ),
                                ),
                              ],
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
    );
  }

  Future<void> _reschedule(String id) async {
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime.now().add(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 90)),
      initialDate: DateTime.now().add(const Duration(days: 2)),
    );
    if (picked == null) return;
    await ref
        .read(automotiveEcosystemDatasourceProvider)
        .rescheduleAppointment(id, picked.toUtc().toIso8601String());
    ref.invalidate(automotiveAppointmentsProvider(_status));
  }

  Future<void> _showCompleteDialog(String id) async {
    final notesCtrl = TextEditingController();
    int rating = 5;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          backgroundColor: AutomotiveDarkTokens.surface,
          title: Text(
            _isAr ? 'ملاحظات وتقييم المعاينة' : 'Post-Viewing Notes & Rating',
            style: const TextStyle(color: AutomotiveDarkTokens.textPrimary),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (idx) {
                  final star = idx + 1;
                  return IconButton(
                    icon: Icon(
                      star <= rating ? Icons.star : Icons.star_border,
                      color: AutomotiveDarkTokens.amber,
                    ),
                    onPressed: () => setDlgState(() => rating = star),
                  );
                }),
              ),
              TextField(
                controller: notesCtrl,
                style: const TextStyle(color: AutomotiveDarkTokens.textPrimary),
                decoration: InputDecoration(
                  labelText: _isAr ? 'ملاحظات بعد المعاينة' : 'Post-viewing notes',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(_isAr ? 'إلغاء' : 'Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await ref
                    .read(automotiveEcosystemDatasourceProvider)
                    .completeAppointment(
                      id,
                      experienceRating: rating,
                      postViewingNotes: notesCtrl.text.trim().isEmpty
                          ? null
                          : notesCtrl.text.trim(),
                    );
                ref.invalidate(automotiveAppointmentsProvider(_status));
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AutomotiveDarkTokens.amber,
                foregroundColor: Colors.black,
              ),
              child: Text(_isAr ? 'حفظ' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }
}
