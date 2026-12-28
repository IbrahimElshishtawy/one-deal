import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/cars_maintenance/presentation/providers/automotive_workspace_providers.dart';
import 'package:market_space/features/cars_maintenance/presentation/theme/automotive_dark_tokens.dart';

/// Vehicle Profile & Unified Vehicle History Timeline.
/// Displays basic/technical specs, protected documents, and chronological history
/// with explicit Data Trust badges (OWNER_ADDED, PROVIDER_RECORDED, VERIFIED, IMPORTED).
class VehicleProfileAndHistoryPage extends ConsumerWidget {
  final String vehicleId;

  const VehicleProfileAndHistoryPage({super.key, required this.vehicleId});

  (String, Color) _trustBadge(String status) {
    switch (status) {
      case 'VERIFIED':
        return ('موثق', Colors.greenAccent);
      case 'PROVIDER_RECORDED':
        return ('سجله مقدم خدمة', Colors.lightBlueAccent);
      case 'IMPORTED':
        return ('مستورد', Colors.orangeAccent);
      default:
        return ('أضافه المالك', Colors.white70);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncProfile = ref.watch(vehicleProfileProvider(vehicleId));
    final asyncHistory = ref.watch(vehicleHistoryProvider(vehicleId));

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AutomotiveDarkTokens.canvas,
        appBar: AppBar(
          title: const Text('ملف السيارة وتاريخها'),
          backgroundColor: AutomotiveDarkTokens.surface,
          bottom: const TabBar(
            tabs: [
              Tab(text: 'الملف والمواصفات'),
              Tab(text: 'تاريخ السيارة'),
              Tab(text: 'المستندات'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Tab 1: Vehicle Profile
            asyncProfile.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => const Center(
                child: Text('تعذر تحميل ملف السيارة', style: TextStyle(color: Colors.white)),
              ),
              data: (v) => ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _SpecRow('الشركة والموديل', '${v['make']} ${v['model']}'),
                  _SpecRow('سنة الصنع', '${v['year']}'),
                  _SpecRow('قراءة العداد', '${v['odometerKm'] ?? 0} كم'),
                  if (v['fuelType'] != null) _SpecRow('نوع الوقود', '${v['fuelType']}'),
                  if (v['transmission'] != null)
                    _SpecRow('ناقل الحركة', '${v['transmission']}'),
                  if (v['plateNumber'] != null)
                    _SpecRow('رقم اللوحة', '${v['plateNumber']}'),
                  if (v['vin'] != null) _SpecRow('رقم الشاسيه (VIN)', '${v['vin']}'),
                  if (v['engineCapacity'] != null)
                    _SpecRow('سعة المحرك', '${v['engineCapacity']}'),
                  if (v['warrantyStatus'] != null)
                    _SpecRow('حالة الضمان', '${v['warrantyStatus']}'),
                ],
              ),
            ),

            // Tab 2: Unified Vehicle History Timeline
            asyncHistory.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => const Center(
                child: Text('تعذر تحميل تاريخ السيارة', style: TextStyle(color: Colors.white)),
              ),
              data: (hist) {
                final records = (hist['records'] as List? ?? const []).cast<Map>();
                final notice = (hist['completenessNoticeAr'] ?? '').toString();

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (notice.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: Text(
                          notice,
                          style: const TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ),
                    if (records.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 40),
                        child: Center(
                          child: Text(
                            'لا توجد سجلات في تاريخ السيارة حتى الآن',
                            style: TextStyle(color: Colors.white60),
                          ),
                        ),
                      )
                    else
                      for (final r in records) ...[
                        Builder(
                          builder: (_) {
                            final (label, color) =
                                _trustBadge((r['trustStatus'] ?? 'OWNER_ADDED').toString());
                            return Card(
                              color: AutomotiveDarkTokens.surface,
                              margin: const EdgeInsets.only(bottom: 10),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            (r['title'] ?? '').toString(),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: color.withValues(alpha: 0.16),
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(color: color, width: 0.7),
                                          ),
                                          child: Text(
                                            label,
                                            style: TextStyle(
                                              color: color,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (r['description'] != null) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        '${r['description']}',
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 6),
                                    Text(
                                      'النوع: ${r['recordType']}'
                                      '${r['odometerKm'] != null ? ' • العداد: ${r['odometerKm']} كم' : ''}'
                                      '${r['costAmount'] != null ? ' • التكلفة: ${r['costAmount']} ${r['currency'] ?? 'EGP'}' : ''}',
                                      style: const TextStyle(
                                        color: Colors.white54,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                  ],
                );
              },
            ),

            // Tab 3: Protected Vehicle Documents
            asyncProfile.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => const SizedBox.shrink(),
              data: (v) {
                final docs = (v['documents'] as List? ?? const []).cast<Map>();
                if (docs.isEmpty) {
                  return const Center(
                    child: Text(
                      'لا توجد مستندات مرفوعة لهذه السيارة.\nالمستندات محمية ولا تُشارك إلا بموافقتك الصريحة.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white60),
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (_, i) {
                    final doc = docs[i];
                    return Card(
                      color: AutomotiveDarkTokens.surface,
                      child: ListTile(
                        leading: const Icon(
                          Icons.lock_outline_rounded,
                          color: AutomotiveDarkTokens.amber,
                        ),
                        title: Text(
                          (doc['title'] ?? '').toString(),
                          style: const TextStyle(color: Colors.white),
                        ),
                        subtitle: Text(
                          '${doc['documentType'] ?? ''}',
                          style: const TextStyle(color: Colors.white60, fontSize: 12),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SpecRow extends StatelessWidget {
  final String label;
  final String value;

  const _SpecRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AutomotiveDarkTokens.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white60)),
          Text(
            value,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
