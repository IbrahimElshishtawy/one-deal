import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/cars_maintenance/presentation/providers/automotive_workspace_providers.dart';
import 'package:market_space/features/cars_maintenance/presentation/theme/automotive_dark_tokens.dart';

/// Repair Approval & Work Authorization screen for Buyers.
/// Allows authorizing work after diagnostics, approving/rejecting additional
/// repair change orders, and confirming delivery (which logs to Vehicle History).
class RepairWorkOrdersPage extends ConsumerWidget {
  const RepairWorkOrdersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncOrders = ref.watch(buyerWorkOrdersProvider);

    return Scaffold(
      backgroundColor: AutomotiveDarkTokens.canvas,
      appBar: AppBar(
        title: const Text('موافقات الإصلاح وأوامر العمل'),
        backgroundColor: AutomotiveDarkTokens.surface,
      ),
      body: asyncOrders.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: FilledButton(
            onPressed: () => ref.invalidate(buyerWorkOrdersProvider),
            child: const Text('إعادة المحاولة'),
          ),
        ),
        data: (orders) {
          if (orders.isEmpty) {
            return const Center(
              child: Text(
                'لا توجد أوامر عمل صيانة نشطة حالياً',
                style: TextStyle(color: Colors.white70),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(buyerWorkOrdersProvider),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: orders.length,
              itemBuilder: (context, index) {
                final order = orders[index];
                final status = (order['status'] ?? '').toString();
                final changeOrders =
                    (order['changeOrders'] as List? ?? const []).cast<Map>();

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
                              'أمر عمل #${order['workOrderNumber']}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              status,
                              style: const TextStyle(
                                color: AutomotiveDarkTokens.amber,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'التكلفة المعتمدة: ${order['authorizedAmount']} ${order['currency'] ?? 'EGP'}',
                          style: const TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                        if (order['diagnosticReport'] != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            'تقرير التشخيص: ${order['diagnosticReport']}',
                            style: const TextStyle(color: Colors.white, fontSize: 13),
                          ),
                        ],
                        if (status == 'AWAITING_APPROVAL' || status == 'SCHEDULED') ...[
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: () async {
                                final ds = ref.read(
                                  automotiveGarageMaintenanceDataSourceProvider,
                                );
                                await ds.authorizeWorkOrder('${order['id']}');
                                ref.invalidate(buyerWorkOrdersProvider);
                              },
                              icon: const Icon(Icons.verified_outlined),
                              label: const Text('اعتماد بدء الإصلاح'),
                            ),
                          ),
                        ],
                        for (final co in changeOrders.where(
                          (c) => c['status'] == 'PENDING_APPROVAL',
                        ))
                          Container(
                            margin: const EdgeInsets.only(top: 10),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.amber.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: Colors.amber.withValues(alpha: 0.5),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'طلب موافقة على إصلاح إضافي',
                                  style: TextStyle(
                                    color: Colors.amber,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${co['description']} (+${co['additionalAmount']} ${co['currency'] ?? 'EGP'})',
                                  style: const TextStyle(color: Colors.white, fontSize: 13),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: FilledButton(
                                        onPressed: () async {
                                          final ds = ref.read(
                                            automotiveGarageMaintenanceDataSourceProvider,
                                          );
                                          await ds.decideChangeOrder(
                                            '${order['id']}',
                                            '${co['id']}',
                                            approve: true,
                                          );
                                          ref.invalidate(buyerWorkOrdersProvider);
                                        },
                                        child: const Text('موافقة'),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () async {
                                          final ds = ref.read(
                                            automotiveGarageMaintenanceDataSourceProvider,
                                          );
                                          await ds.decideChangeOrder(
                                            '${order['id']}',
                                            '${co['id']}',
                                            approve: false,
                                          );
                                          ref.invalidate(buyerWorkOrdersProvider);
                                        },
                                        child: const Text('رفض'),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        if (status == 'COMPLETED') ...[
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: () async {
                                final ds = ref.read(
                                  automotiveGarageMaintenanceDataSourceProvider,
                                );
                                await ds.confirmWorkOrderDelivery('${order['id']}');
                                ref.invalidate(buyerWorkOrdersProvider);
                                ref.invalidate(myGarageDashboardProvider);
                              },
                              icon: const Icon(Icons.check_circle_outline),
                              label: const Text('تأكيد الاستلام وإضافة السجل لتاريخ السيارة'),
                            ),
                          ),
                        ],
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
