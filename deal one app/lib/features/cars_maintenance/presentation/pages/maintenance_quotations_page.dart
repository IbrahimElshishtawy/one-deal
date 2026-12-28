import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/cars_maintenance/presentation/providers/automotive_workspace_providers.dart';
import 'package:market_space/features/cars_maintenance/presentation/theme/automotive_dark_tokens.dart';

/// Buyer Maintenance Requests & Quotations comparison / negotiation screen.
class MaintenanceQuotationsPage extends ConsumerWidget {
  const MaintenanceQuotationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncRequests = ref.watch(buyerMaintenanceRequestsProvider);

    return Scaffold(
      backgroundColor: AutomotiveDarkTokens.canvas,
      appBar: AppBar(
        title: const Text('تقديرات وعروض أسعار الصيانة'),
        backgroundColor: AutomotiveDarkTokens.surface,
      ),
      body: asyncRequests.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: FilledButton(
            onPressed: () => ref.invalidate(buyerMaintenanceRequestsProvider),
            child: const Text('إعادة المحاولة'),
          ),
        ),
        data: (requests) {
          if (requests.isEmpty) {
            return const Center(
              child: Text(
                'لا توجد طلبات صيانة أو عروض أسعار حالياً',
                style: TextStyle(color: Colors.white70),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(buyerMaintenanceRequestsProvider),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: requests.length,
              itemBuilder: (context, index) {
                final req = requests[index];
                final quotations = (req['quotations'] as List? ?? const []).cast<Map>();
                final vehicle = req['vehicle'] as Map?;

                return Card(
                  color: AutomotiveDarkTokens.surface,
                  margin: const EdgeInsets.only(bottom: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: Colors.white12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${req['problemType'] ?? ''} • ${req['specialty'] ?? ''}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${req['status'] ?? ''}',
                              style: const TextStyle(
                                color: AutomotiveDarkTokens.amber,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        if (vehicle != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            '${vehicle['make']} ${vehicle['model']} (${vehicle['year']})',
                            style: const TextStyle(color: Colors.white60, fontSize: 12),
                          ),
                        ],
                        const SizedBox(height: 10),
                        for (final q in quotations)
                          Container(
                            margin: const EdgeInsets.only(top: 8),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AutomotiveDarkTokens.surfaceElevated,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'عرض #${q['quotationNumber']}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      '${q['totalAmount']} ${q['currency'] ?? 'EGP'}',
                                      style: const TextStyle(
                                        color: AutomotiveDarkTokens.amber,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'المرحلة: ${q['stage']} • الحالة: ${q['status']}',
                                  style: const TextStyle(
                                    color: Colors.white60,
                                    fontSize: 12,
                                  ),
                                ),
                                if (q['status'] == 'SENT' ||
                                    q['status'] == 'COUNTER_OFFERED') ...[
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: FilledButton(
                                          onPressed: () async {
                                            final ds = ref.read(
                                              automotiveGarageMaintenanceDataSourceProvider,
                                            );
                                            await ds.acceptQuotation('${q['id']}');
                                            ref.invalidate(buyerMaintenanceRequestsProvider);
                                            ref.invalidate(buyerWorkOrdersProvider);
                                          },
                                          child: const Text('قبول العرض'),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: OutlinedButton(
                                          onPressed: () async {
                                            final ds = ref.read(
                                              automotiveGarageMaintenanceDataSourceProvider,
                                            );
                                            await ds.rejectQuotation('${q['id']}');
                                            ref.invalidate(buyerMaintenanceRequestsProvider);
                                          },
                                          child: const Text('رفض'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
