import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/navigation/drawer/config/categories/appliances_drawer.dart';
import 'package:market_space/features/appliances_decor/buyer_center/data/repositories/appliances_buyer_quick_actions_repository.dart';

final _appliancesReturnsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  return ref.read(appliancesBuyerQuickActionsRepositoryProvider).listReturns();
});

class AppliancesReturnsScreen extends ConsumerWidget {
  const AppliancesReturnsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_appliancesReturnsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      drawer: const AppliancesDrawer(),
      appBar: AppBar(title: const Text('المرتجعات والاسترداد')),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(_appliancesReturnsProvider),
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('تعذر تحميل طلبات الإرجاع'),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => ref.invalidate(_appliancesReturnsProvider),
                  child: const Text('إعادة المحاولة'),
                ),
              ],
            ),
          ),
          data: (items) {
            if (items.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                children: const [
                  SizedBox(height: 64),
                  Icon(Icons.assignment_return_outlined, size: 56),
                  SizedBox(height: 12),
                  Text('لا توجد طلبات إرجاع حالياً', textAlign: TextAlign.center),
                ],
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final r = items[index];
                final status = (r['status'] ?? 'REQUESTED').toString();
                final canCancel =
                    status == 'REQUESTED' || status == 'UNDER_REVIEW';

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'طلب #${r['referenceNumber'] ?? ''}',
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            Chip(
                              label: Text(status),
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text('السبب: ${r['reasonCode'] ?? '-'} • الكمية: ${r['quantity'] ?? 1}'),
                        if ((r['description'] ?? '').toString().isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(r['description'].toString()),
                          ),
                        if (r['history'] is List && (r['history'] as List).isNotEmpty) ...[
                          const Divider(height: 16),
                          ...(r['history'] as List).take(3).whereType<Map>().map(
                                (h) => Text(
                                  '• ${h['toStatus'] ?? ''} (${(h['createdAt'] ?? '').toString().split('T').first})',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ),
                        ],
                        if (canCancel) ...[
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: () async {
                              final ok = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text('إلغاء طلب الإرجاع'),
                                  content: const Text(
                                    'هل أنت متأكد من إلغاء طلب الإرجاع؟',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(ctx, false),
                                      child: const Text('تراجع'),
                                    ),
                                    FilledButton(
                                      onPressed: () => Navigator.pop(ctx, true),
                                      child: const Text('تأكيد الإلغاء'),
                                    ),
                                  ],
                                ),
                              );
                              if (ok == true) {
                                await ref
                                    .read(appliancesBuyerQuickActionsRepositoryProvider)
                                    .cancelReturn(r['id'].toString());
                                ref.invalidate(_appliancesReturnsProvider);
                              }
                            },
                            icon: const Icon(Icons.cancel_outlined, size: 18),
                            label: const Text('إلغاء الطلب'),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
